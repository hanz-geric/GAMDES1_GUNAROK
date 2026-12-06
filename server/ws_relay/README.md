# Gunarok WebSocket Room-Code Relay (Free Cross-Internet Play)

Works over **`wss://` (port 443)** through **any Wi-Fi, mobile hotspot, CGNAT, or campus firewall** — zero port-forwarding required.

## Option 1: Free Permanent Hosting on Render.com (2 Minutes)
1. Push your repo to GitHub (including `server/ws_relay/`).
2. Go to [render.com](https://render.com) → **New +** → **Web Service** → connect your GitHub repo.
3. Set:
   - **Root Directory**: `server/ws_relay`
   - **Build Command**: `npm install --omit=dev`
   - **Start Command**: `npm start`
   - **Instance Type**: **Free**
4. Click **Create Web Service**. Render gives you a permanent HTTPS URL like:
   `https://gunarok-relay.onrender.com`
5. In Gunarok → **ONLINE / LAN** → **ROOM CODE** → **RELAY SERVER**, enter:
   `wss://gunarok-relay.onrender.com`
   *(You can also paste that URL into `DEFAULT_RELAY_URL` in `scripts/autoload/network_manager.gd` so every exported copy of the game connects automatically without typing anything!)*

## Option 2: Instant Test Right Now (No Cloud Account Needed!)
Run the relay locally and expose it with a free Cloudflare Quick Tunnel:
```bash
cd server/ws_relay
npm install
npm start
```
In a second terminal:
```bash
cloudflared tunnel --url http://localhost:7778
```
Cloudflare prints a public URL like `https://random-words.trycloudflare.com`.
Paste **`wss://random-words.trycloudflare.com`** into **RELAY SERVER** on both laptops — Laptop 1 (Wi-Fi) clicks **CREATE ROOM CODE**, Laptop 2 (Hotspot) enters the 4-letter code and joins immediately!
