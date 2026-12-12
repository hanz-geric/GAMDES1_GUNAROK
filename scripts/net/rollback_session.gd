class_name RollbackSession
extends RefCounted
## Deterministic GGPO-style Rollback Netcode Engine for Gunarok (60 Hz).
## - Configurable local input delay (0..4f, default 2f)
## - Up to MAX_ROLLBACK (8) frames of deterministic snapshot rollback & re-simulation
## - Redundant input bundles (last 6 frames) so single UDP drops cause zero stalls
## - Frame-advantage smoothing so faster/slower clocks stay tightly aligned

const MAX_ROLLBACK := 12
const RING_SIZE := 32
const REDUNDANT_FRAMES := 8
const STALL_TIMEOUT_MSEC := 12000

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
var _stall_started_msec := 0
var _drift_skip_cd := 0
var _avg_frame_advantage := 0.0
var resync_epoch := 0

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
	_stall_started_msec = 0
	_drift_skip_cd = 0
	_avg_frame_advantage = 0.0
	resync_epoch = 0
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


func touch_remote_clock() -> void:
	_last_remote_packet_msec = Time.get_ticks_msec()
	_stall_started_msec = 0


func stall_duration_msec() -> int:
	if not is_stalled or _stall_started_msec <= 0:
		return 0
	return maxi(0, Time.get_ticks_msec() - _stall_started_msec)


static func compute_state_hash(state: Dictionary) -> int:
	if state.is_empty():
		return -1
	var h: int = 2166136261
	var rm: Dictionary = state.get("round_manager", {})
	var rw: Array = rm.get("rounds_won", [0, 0])
	var vals: Array[int] = [
		int(rm.get("round_no", 0)),
		int(rm.get("phase", 0)),
		int(rm.get("phase_frames", 0)),
		int(rw[0]) if rw.size() >= 2 else 0,
		int(rw[1]) if rw.size() >= 2 else 0,
	]
	for key in ["fighter1", "fighter2"]:
		var fd: Dictionary = state.get(key, {})
		var p: Vector2 = fd.get("sim_pos", Vector2.ZERO)
		vals.append(int(roundf(p.x * 10.0)))
		vals.append(int(roundf(p.y * 10.0)))
		vals.append(int(roundf(float(fd.get("health", 0.0)) * 10.0)))
		vals.append(int(roundf(float(fd.get("meter", 0.0)) * 10.0)))
		vals.append(int(fd.get("facing", 1)))
		vals.append(int(fd.get("attack_phase", 0)))
	for v in vals:
		h = int((h ^ (v & 0xFFFFFFFF)) * 16777619) & 0x7FFFFFFF
	return h


func get_snapshot_hash(frame: int) -> int:
	if not _snapshots.has(frame):
		return -1
	return compute_state_hash(_snapshots[frame] as Dictionary)


func apply_authoritative_resync(match_node: Match, sync_frame: int, state: Dictionary, preserve_future_remote: bool = false) -> void:
	if match_node == null or state.is_empty():
		return
	match_node.set_rollback_resim(true)
	match_node.import_state(state)
	match_node.set_rollback_resim(false)

	var new_frame := maxi(0, sync_frame)
	var kept_remote: Dictionary = {}
	if preserve_future_remote:
		for k in _remote_inputs.keys():
			var kf := int(k)
			if kf >= new_frame + input_delay:
				kept_remote[kf] = _remote_inputs[k]

	current_frame = new_frame
	last_confirmed_remote = current_frame - 1
	remote_latest_frame = maxi(current_frame, remote_latest_frame) if preserve_future_remote else current_frame
	peer_acked_local = current_frame - 1
	_local_inputs.clear()
	_remote_inputs.clear()
	_remote_predicted.clear()
	_snapshots.clear()
	_drift_skip_cd = 0
	_avg_frame_advantage = 0.0
	is_stalled = false
	_stall_started_msec = 0
	_last_remote_packet_msec = Time.get_ticks_msec()

	# Pre-fill the next input_delay frames with neutral inputs on BOTH peers so both resume locked in step!
	for off in range(input_delay):
		var f := current_frame + off
		_local_inputs[f] = 0
		_remote_inputs[f] = 0
		last_confirmed_remote = f

	if preserve_future_remote and not kept_remote.is_empty():
		for kf in kept_remote.keys():
			_remote_inputs[kf] = kept_remote[kf]
		while _remote_inputs.has(last_confirmed_remote + 1):
			last_confirmed_remote += 1

	if match_node.has_method(&"sync_hud_after_rollback"):
		match_node.call(&"sync_hud_after_rollback")
	elif match_node.hud != null:
		match_node.hud._on_health_changed(match_node.fighter1, match_node.fighter1.health)
		match_node.hud._on_health_changed(match_node.fighter2, match_node.fighter2.health)
		match_node.hud._on_meter_changed(match_node.fighter1, match_node.fighter1.meter)
		match_node.hud._on_meter_changed(match_node.fighter2, match_node.fighter2.meter)
		if match_node.hud.has_method(&"sync_from_round_manager"):
			match_node.hud.call(&"sync_from_round_manager", match_node.round_manager)


## Records local input for (current_frame + input_delay) and returns a compact
## array of [frame, bits] pairs starting from whichever is older:
##   - target_frame - REDUNDANT_FRAMES + 1, OR
##   - peer_acked_local + 1 (so any dropped/late frame is ALWAYS resent — zero deadlock!)
## CRITICAL GGPO RULE: NEVER overwrite an already-recorded & transmitted frame while stalled!
func record_local_input(bits: int) -> Array:
	var target_frame := current_frame + input_delay
	if not _local_inputs.has(target_frame):
		_local_inputs[target_frame] = bits
	var bundle: Array = []
	var start_f := maxi(0, target_frame - REDUNDANT_FRAMES + 1)
	if peer_acked_local + 1 < start_f:
		start_f = maxi(0, peer_acked_local + 1)
	var end_f := mini(target_frame, start_f + 29)
	for f in range(start_f, end_f + 1):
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
	var prev_confirmed := last_confirmed_remote
	while _remote_inputs.has(last_confirmed_remote + 1):
		last_confirmed_remote += 1
	if last_confirmed_remote > prev_confirmed:
		_stall_started_msec = 0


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
		if not is_stalled or _stall_started_msec <= 0:
			_stall_started_msec = Time.get_ticks_msec()
		is_stalled = true
		var now_ms := Time.get_ticks_msec()
		if (now_ms - _last_remote_packet_msec > STALL_TIMEOUT_MSEC) or (now_ms - _stall_started_msec > STALL_TIMEOUT_MSEC):
			timed_out = true
		return false
	is_stalled = false
	_stall_started_msec = 0

	# 3. Smoothed GGPO clock-drift pacing: EMA absorbs TCP/WebSocket micro-bursts so gameplay never micro-stutters!
	var half_rtt_frames := (float(ping_ms) * 0.5) / 16.6667
	var raw_adv := float(current_frame) - (float(remote_latest_frame) + half_rtt_frames)
	frame_advantage = int(round(raw_adv))
	_avg_frame_advantage = lerpf(_avg_frame_advantage, raw_adv, 0.16)
	if _drift_skip_cd > 0:
		_drift_skip_cd -= 1
	elif _avg_frame_advantage >= 2.5 and current_frame > input_delay + 6:
		_drift_skip_cd = 6
		_avg_frame_advantage = maxf(0.0, _avg_frame_advantage - 1.0)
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

	# Sync HUD bars, 3v3 tag team, & round markers once after rollback settles
	if match_node.has_method(&"sync_hud_after_rollback"):
		match_node.call(&"sync_hud_after_rollback")
	elif match_node.hud != null:
		match_node.hud._on_health_changed(match_node.fighter1, match_node.fighter1.health)
		match_node.hud._on_health_changed(match_node.fighter2, match_node.fighter2.health)
		match_node.hud._on_meter_changed(match_node.fighter1, match_node.fighter1.meter)
		match_node.hud._on_meter_changed(match_node.fighter2, match_node.fighter2.meter)
		if match_node.hud.has_method(&"sync_from_round_manager"):
			match_node.hud.call(&"sync_from_round_manager", match_node.round_manager)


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
