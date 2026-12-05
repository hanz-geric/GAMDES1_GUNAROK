# Gunarok Online Room-Code Relay Server

Zero-dependency UDP Room-Code Relay Server for **Gunarok** online play (no port forwarding needed!).

## Quick Local Test (Windows PowerShell)
```powershell
godot --headless --script res://server/gunarok_relay.gd
```
Then open two instances of Gunarok:
1. **Instance 1**: `ONLINE / LAN` → `ROOM CODE` tab → Server `127.0.0.1:7778` → **CREATE ROOM** → note the 4-letter code (e.g. `K7XM`).
2. **Instance 2**: `ONLINE / LAN` → `ROOM CODE` tab → enter `K7XM` → **JOIN ROOM**.
3. Pick champions & stage → play with full GGPO rollback netcode!

## Cloud Deployment (Play With Friends Anywhere Over the Internet)
Deploy `server/` to **Fly.io** (supports UDP natively on a tiny free/low-cost VM) or any Linux VPS with Godot headless:
```bash
cd server
fly launch --no-deploy
fly ips allocate-v4
fly deploy
```
Then enter `gunarok-relay.fly.dev` (port `7778`) in Gunarok's **ROOM CODE** tab — it saves automatically!

## Protocol Summary
- UDP Magic: `"GNRK"` (4 bytes) + 1-byte opcode
- `0x01 CREATE_ROOM` → `0x02 ROOM_CREATED` (4-char code)
- `0x03 JOIN_ROOM` (4-char code) → `0x04 ROOM_JOINED` (joiner) + `0x05 PEER_JOINED` (host)
- `0x07 RELAY_DATA` → forwards raw rollback/lobby packet directly to the paired peer
- `0x08 LEAVE_ROOM` / `0x0A KEEPALIVE` (120s idle timeout)
