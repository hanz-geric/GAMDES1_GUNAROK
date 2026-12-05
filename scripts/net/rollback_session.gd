class_name RollbackSession
extends RefCounted
## Deterministic GGPO-style Rollback Netcode Engine for Gunarok (60 Hz).
## - Configurable local input delay (0..4f, default 2f)
## - Up to MAX_ROLLBACK (8) frames of deterministic snapshot rollback & re-simulation
## - Redundant input bundles (last 6 frames) so single UDP drops cause zero stalls
## - Frame-advantage smoothing so faster/slower clocks stay tightly aligned

const MAX_ROLLBACK := 8
const RING_SIZE := 16
const REDUNDANT_FRAMES := 6
const STALL_TIMEOUT_MSEC := 8000

var local_player := 1          # 1 = Host (P1), 2 = Client (P2)
var input_delay := 2           # 0..4 frames
var active := false

var current_frame := 0         # Next simulation frame index to run (0-based)
var last_confirmed_remote := -1
var remote_latest_frame := 0
var peer_acked_local := -1     # Highest local frame the remote peer confirmed receiving
var _local_inputs: Dictionary = {}        # frame -> int bits
var _remote_inputs: Dictionary = {}       # frame -> int bits (confirmed)
var _remote_predicted: Dictionary = {}    # frame -> int bits (used during sim)
var _snapshots: Dictionary = {}           # frame -> Match.export_state() before stepping frame
var _last_remote_packet_msec := 0
var _drift_skip_cd := 0

# Telemetry exposed for HUD & diagnostics
var last_rollback_depth := 0
var total_rollbacks := 0
var frame_advantage := 0
var is_stalled := false
var timed_out := false


func start(p_local_player: int, p_input_delay: int = 2) -> void:
	local_player = clampi(p_local_player, 1, 2)
	input_delay = clampi(p_input_delay, 0, 4)
	active = true
	current_frame = 0
	last_confirmed_remote = -1
	remote_latest_frame = 0
	peer_acked_local = -1
	_local_inputs.clear()
	_remote_inputs.clear()
	_remote_predicted.clear()
	_snapshots.clear()
	_last_remote_packet_msec = Time.get_ticks_msec()
	_drift_skip_cd = 0
	last_rollback_depth = 0
	total_rollbacks = 0
	frame_advantage = 0
	is_stalled = false
	timed_out = false
	# Pre-fill delay frames with neutral (0) inputs for both peers so frames 0..delay-1 are immediately valid
	for f in range(input_delay):
		_local_inputs[f] = 0
		_remote_inputs[f] = 0
		last_confirmed_remote = f


func stop() -> void:
	active = false
	_snapshots.clear()
	_local_inputs.clear()
	_remote_inputs.clear()
	_remote_predicted.clear()


## Records local input for (current_frame + input_delay) and returns a compact
## array of [frame, bits] pairs starting from whichever is older:
##   - target_frame - REDUNDANT_FRAMES + 1, OR
##   - peer_acked_local + 1 (so any dropped/late frame is ALWAYS resent — zero deadlock!)
func record_local_input(bits: int) -> Array:
	var target_frame := current_frame + input_delay
	_local_inputs[target_frame] = bits
	var bundle: Array = []
	var start_f := maxi(0, target_frame - REDUNDANT_FRAMES + 1)
	if peer_acked_local + 1 < start_f:
		start_f = maxi(0, maxi(peer_acked_local + 1, target_frame - 15))
	for f in range(start_f, target_frame + 1):
		if _local_inputs.has(f):
			bundle.append([f, int(_local_inputs[f])])
	return bundle


## Ingests a remote input bundle received from the peer.
func receive_remote_bundle(peer_latest_frame: int, entries: Array, p_peer_acked_local: int = -1) -> void:
	_last_remote_packet_msec = Time.get_ticks_msec()
	if peer_latest_frame > remote_latest_frame:
		remote_latest_frame = peer_latest_frame
	if p_peer_acked_local > peer_acked_local:
		peer_acked_local = p_peer_acked_local
	for pair in entries:
		if pair is Array and (pair as Array).size() >= 2:
			var f := int(pair[0])
			var b := int(pair[1])
			if f >= 0 and not _remote_inputs.has(f):
				_remote_inputs[f] = b
	# Advance contiguous confirmed remote frame pointer
	while _remote_inputs.has(last_confirmed_remote + 1):
		last_confirmed_remote += 1


## Runs rollback (if any earlier predicted frame was mispredicted) and steps
## one 60 Hz frame forward on `match_node`. Returns true if a frame advanced.
func tick(match_node: Match, local_bits: int, ping_ms: int) -> bool:
	if not active or match_node == null:
		return false

	# 1. Perform rollback if any confirmed remote input disagrees with what we predicted
	_apply_pending_rollbacks(match_node)

	# 2. Check stall / timeout if peer stopped sending packets beyond MAX_ROLLBACK
	var unconfirmed_gap := current_frame - (last_confirmed_remote + 1)
	if unconfirmed_gap >= MAX_ROLLBACK:
		is_stalled = true
		if Time.get_ticks_msec() - _last_remote_packet_msec > STALL_TIMEOUT_MSEC:
			timed_out = true
		return false
	is_stalled = false

	# 3. Gentle clock-drift smoothing: if we are >2f ahead of remote (+ half RTT), pause 1 tick occasionally
	var half_rtt_frames := int(round((float(ping_ms) * 0.5) / 16.6667))
	frame_advantage = current_frame - (remote_latest_frame + half_rtt_frames)
	if _drift_skip_cd > 0:
		_drift_skip_cd -= 1
	elif frame_advantage >= 3 and current_frame > input_delay + 4:
		_drift_skip_cd = 3
		return false

	# 4. Ensure local input for current_frame exists (if delay == 0, record_local_input already stored it)
	if not _local_inputs.has(current_frame):
		_local_inputs[current_frame] = local_bits

	# 5. Save deterministic snapshot BEFORE stepping current_frame
	_snapshots[current_frame] = match_node.export_state()

	# 6. Resolve inputs for current_frame (use confirmed remote or predict last confirmed)
	var l_bits := int(_local_inputs.get(current_frame, 0))
	var r_bits := _get_or_predict_remote_input(current_frame)
	var bits1 := l_bits if local_player == 1 else r_bits
	var bits2 := r_bits if local_player == 1 else l_bits

	match_node.step_simulation(bits1, bits2)
	current_frame += 1

	# 7. Prune old ring-buffer entries safely behind both current_frame and last_confirmed_remote
	_prune_history()
	return true


func _get_or_predict_remote_input(frame: int) -> int:
	if _remote_inputs.has(frame):
		var c := int(_remote_inputs[frame])
		_remote_predicted[frame] = c
		return c
	# Repeat last confirmed input (classic GGPO prediction: held buttons & walks predict accurately!)
	var pred := 0
	if last_confirmed_remote >= 0 and _remote_inputs.has(last_confirmed_remote):
		pred = int(_remote_inputs[last_confirmed_remote])
	_remote_predicted[frame] = pred
	return pred


func _apply_pending_rollbacks(match_node: Match) -> void:
	var earliest_bad := -1
	var check_start := maxi(0, current_frame - MAX_ROLLBACK - 1)
	for f in range(check_start, current_frame):
		if _remote_inputs.has(f) and _remote_predicted.has(f):
			if int(_remote_inputs[f]) != int(_remote_predicted[f]):
				earliest_bad = f
				break
	if earliest_bad < 0 or not _snapshots.has(earliest_bad):
		return

	var depth := current_frame - earliest_bad
	last_rollback_depth = depth
	total_rollbacks += 1

	# Restore exact world state at earliest_bad and re-simulate cleanly up to current_frame - 1
	match_node.set_rollback_resim(true)
	match_node.import_state(_snapshots[earliest_bad])
	for f in range(earliest_bad, current_frame):
		_snapshots[f] = match_node.export_state()
		var l_bits := int(_local_inputs.get(f, 0))
		var r_bits := _get_or_predict_remote_input(f)
		var bits1 := l_bits if local_player == 1 else r_bits
		var bits2 := r_bits if local_player == 1 else l_bits
		match_node.step_simulation(bits1, bits2)
	match_node.set_rollback_resim(false)

	# Sync HUD bars once after rollback settles
	if match_node.hud != null:
		match_node.hud._on_health_changed(match_node.fighter1, match_node.fighter1.health)
		match_node.hud._on_health_changed(match_node.fighter2, match_node.fighter2.health)
		match_node.hud._on_meter_changed(match_node.fighter1, match_node.fighter1.meter)
		match_node.hud._on_meter_changed(match_node.fighter2, match_node.fighter2.meter)


func _prune_history() -> void:
	var keep_from := maxi(0, current_frame - RING_SIZE)
	var old_snaps: Array = []
	for k in _snapshots.keys():
		if int(k) < keep_from:
			old_snaps.append(k)
	for k in old_snaps:
		_snapshots.erase(k)
	var keep_inputs := maxi(0, mini(current_frame, peer_acked_local + 1) - RING_SIZE - 4)
	for dict in [_local_inputs, _remote_inputs, _remote_predicted]:
		var old_k: Array = []
		for k in (dict as Dictionary).keys():
			if int(k) < keep_inputs:
				old_k.append(k)
		for k in old_k:
			(dict as Dictionary).erase(k)
