/**
 * Gunarok Zero-Dependency WebSocket Room-Code & Matchmaking Relay Server
 *
 * Pure Node.js RFC 6455 WebSocket relay (ZERO npm dependencies — runs with `node server.js`!).
 * Works over wss:// (port 443) through ANY Wi-Fi, mobile hotspot, CGNAT, or firewall.
 * Deploy for free on Render, Railway, Fly.io, or Koyeb.
 *
 * Binary frame protocol:
 *   [0..3] Magic: "GNRK" (0x47 0x4E 0x52 0x4B)
 *   [4]    Opcode:
 *            1 = CREATE_ROOM         (C->S)
 *            2 = ROOM_CREATED        (S->C, payload = 4-byte ASCII code)
 *            3 = JOIN_ROOM           (C->S, payload = 4-byte ASCII code)
 *            4 = ROOM_JOINED         (S->C, payload = 4-byte ASCII code)
 *            5 = PEER_JOINED         (S->C, sent to Host when Guest joins)
 *            6 = ROOM_ERROR          (S->C, payload = UTF-8 error text)
 *            7 = RELAY_DATA          (C<->S<->C, opaque game packet bytes)
 *            8 = LEAVE_ROOM          (C->S)
 *            9 = PEER_LEFT           (S->C)
 *           10 = KEEPALIVE           (C<->S)
 *           11 = QUEUE_JOIN          (C->S, payload = [mode, ...optional UTF-8 player name])
 *           12 = QUEUE_LEAVE         (C->S)
 *           13 = QUEUE_STATUS        (S->C, payload = [waiting_in_mode, total_1v1, total_3v3, total_tourney])
 *           14 = QUEUE_MATCH_FOUND   (S->C, payload = [mode, role(1=host,2=guest), timeout_sec, ...opp_name])
 *           15 = QUEUE_ACCEPT        (C->S, payload = [1=accept, 0=decline])
 *           16 = QUEUE_ACCEPT_STATE  (S->C, payload = [host_state, guest_state])
 *           17 = QUEUE_REQUEUED      (S->C, payload = UTF-8 reason)
 *           18 = QUEUE_COUNTS        (S->C, payload = [c_1v1, c_3v3, c_tourney])
 */

const http = require("http");
const crypto = require("crypto");

const portArgIdx = process.argv.indexOf("--port");
const PORT = parseInt(
  (portArgIdx !== -1 && process.argv[portArgIdx + 1]) || process.env.PORT || "7778",
  10
);
const WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
const MAGIC = Buffer.from([0x47, 0x4e, 0x52, 0x4b]); // "GNRK"
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

const ROP_CREATE_ROOM = 1;
const ROP_ROOM_CREATED = 2;
const ROP_JOIN_ROOM = 3;
const ROP_ROOM_JOINED = 4;
const ROP_PEER_JOINED = 5;
const ROP_ROOM_ERROR = 6;
const ROP_RELAY_DATA = 7;
const ROP_LEAVE_ROOM = 8;
const ROP_PEER_LEFT = 9;
const ROP_KEEPALIVE = 10;
const ROP_QUEUE_JOIN = 11;
const ROP_QUEUE_LEAVE = 12;
const ROP_QUEUE_STATUS = 13;
const ROP_QUEUE_MATCH_FOUND = 14;
const ROP_QUEUE_ACCEPT = 15;
const ROP_QUEUE_ACCEPT_STATE = 16;
const ROP_QUEUE_REQUEUED = 17;
const ROP_QUEUE_COUNTS = 18;

const MODE_VERSUS = 1;
const MODE_TAG_TEAM = 5;
const MODE_TOURNAMENT = 6;
const VALID_QUEUE_MODES = new Set([MODE_VERSUS, MODE_TAG_TEAM, MODE_TOURNAMENT]);

const ROOM_IDLE_MS = 5 * 60 * 1000;
const QUEUE_STALE_MS = 25 * 1000;
const CLIENT_STALE_MS = 30 * 1000;
const READY_CHECK_SEC = 12;
const READY_CHECK_MS = READY_CHECK_SEC * 1000;
const PING_INTERVAL_MS = 10 * 1000;
const MAX_FRAME_LEN = 256 * 1024; // 256 KB so compressed authoritative PKT_STATE_SYNC never kills the socket

/** @type {Set<WsClient>} */
const allClients = new Set();
/** @type {Map<string, { code: string, host: WsClient, guest: WsClient | null, lastActive: number }>} */
const rooms = new Map();
/** @type {Map<WsClient, { code: string, role: "host" | "guest" }>} */
const clientMeta = new Map();
/** @type {Map<number, WsClient[]>} */
const queues = new Map();
/** @type {Map<number, { id: number, mode: number, host: WsClient, guest: WsClient, hostAccept: number, guestAccept: number, expiresAt: number }>} */
const pendingMatches = new Map();
/** @type {Map<WsClient, number>} */
const clientPendingMatch = new Map();
let nextPendingId = 1;

function encodeWsFrame(opcode, payloadBuf) {
  const len = payloadBuf.length;
  let header;
  if (len < 126) {
    header = Buffer.allocUnsafe(2);
    header[0] = 0x80 | (opcode & 0x0f);
    header[1] = len;
  } else if (len < 65536) {
    header = Buffer.allocUnsafe(4);
    header[0] = 0x80 | (opcode & 0x0f);
    header[1] = 126;
    header.writeUInt16BE(len, 2);
  } else {
    header = Buffer.allocUnsafe(10);
    header[0] = 0x80 | (opcode & 0x0f);
    header[1] = 127;
    header.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([header, payloadBuf]);
}

class WsClient {
  constructor(socket) {
    this.socket = socket;
    this.open = true;
    this.buf = Buffer.alloc(0);
    this.fragOp = 0;
    this.fragChunks = [];
    this.fragBytes = 0;
    this.lastActive = Date.now();
    this.playerName = "OPPONENT";
    this.queuedMode = 0;
  }

  touch() {
    this.lastActive = Date.now();
  }

  sendBinary(payloadBuf) {
    if (!this.open || this.socket.destroyed) return;
    try {
      this.socket.write(encodeWsFrame(0x02, payloadBuf));
    } catch (_) {
      this.close();
    }
  }

  sendPing() {
    if (!this.open || this.socket.destroyed) return;
    try {
      this.socket.write(encodeWsFrame(0x09, Buffer.from("G")));
    } catch (_) {
      this.close();
    }
  }

  sendPong(payloadBuf) {
    if (!this.open || this.socket.destroyed) return;
    try {
      this.socket.write(encodeWsFrame(0x0a, payloadBuf));
    } catch (_) {}
  }

  close() {
    if (!this.open) return;
    this.open = false;
    try {
      this.socket.write(encodeWsFrame(0x08, Buffer.alloc(0)));
    } catch (_) {}
    try {
      this.socket.destroy();
    } catch (_) {}
  }

  feed(chunk, onMessage) {
    if (!this.open) return;
    this.touch();
    this.buf = this.buf.length === 0 ? chunk : Buffer.concat([this.buf, chunk]);
    while (this.open && this.buf.length >= 2) {
      const b0 = this.buf[0];
      const b1 = this.buf[1];
      const fin = (b0 & 0x80) !== 0;
      const opcode = b0 & 0x0f;
      const masked = (b1 & 0x80) !== 0;
      let payloadLen = b1 & 0x7f;
      let offset = 2;

      if (payloadLen === 126) {
        if (this.buf.length < 4) return;
        payloadLen = this.buf.readUInt16BE(2);
        offset = 4;
      } else if (payloadLen === 127) {
        if (this.buf.length < 10) return;
        const bigLen = this.buf.readBigUInt64BE(2);
        if (bigLen > BigInt(MAX_FRAME_LEN)) {
          this.close();
          return;
        }
        payloadLen = Number(bigLen);
        offset = 10;
      }

      if (payloadLen > MAX_FRAME_LEN) {
        this.close();
        return;
      }

      const maskLen = masked ? 4 : 0;
      if (this.buf.length < offset + maskLen + payloadLen) return;

      let payload;
      if (masked) {
        const mask = this.buf.subarray(offset, offset + 4);
        const raw = this.buf.subarray(offset + 4, offset + 4 + payloadLen);
        payload = Buffer.allocUnsafe(payloadLen);
        for (let i = 0; i < payloadLen; i++) {
          payload[i] = raw[i] ^ mask[i & 3];
        }
      } else {
        payload = Buffer.from(this.buf.subarray(offset, offset + payloadLen));
      }

      this.buf = this.buf.subarray(offset + maskLen + payloadLen);

      if (opcode === 0x08) {
        this.close();
        return;
      } else if (opcode === 0x09) {
        this.sendPong(payload);
      } else if (opcode === 0x0a) {
        // Pong already refreshed this.touch()
      } else if (opcode === 0x02 || opcode === 0x01) {
        if (fin) {
          this.fragOp = 0;
          this.fragChunks = [];
          this.fragBytes = 0;
          onMessage(payload);
        } else {
          this.fragOp = opcode;
          this.fragChunks = [payload];
          this.fragBytes = payload.length;
        }
      } else if (opcode === 0x00 && this.fragOp !== 0) {
        this.fragBytes += payload.length;
        if (this.fragBytes > MAX_FRAME_LEN) {
          this.fragOp = 0;
          this.fragChunks = [];
          this.fragBytes = 0;
          this.close();
          return;
        }
        this.fragChunks.push(payload);
        if (fin) {
          const full = Buffer.concat(this.fragChunks);
          this.fragOp = 0;
          this.fragChunks = [];
          this.fragBytes = 0;
          onMessage(full);
        }
      }
    }
  }
}

function makeFrame(op, payload = null) {
  const payBuf = payload ? Buffer.from(payload) : Buffer.alloc(0);
  const out = Buffer.allocUnsafe(5 + payBuf.length);
  MAGIC.copy(out, 0);
  out[4] = op;
  if (payBuf.length > 0) {
    payBuf.copy(out, 5);
  }
  return out;
}

function sendFrame(client, op, payload = null) {
  if (client && client.open) {
    client.sendBinary(makeFrame(op, payload));
  }
}

function genCode() {
  for (let attempt = 0; attempt < 256; attempt++) {
    let code = "";
    for (let i = 0; i < 4; i++) {
      code += ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
    }
    if (!rooms.has(code)) return code;
  }
  return null;
}

function getQueueCounts() {
  const c1 = (queues.get(MODE_VERSUS) || []).length;
  const c5 = (queues.get(MODE_TAG_TEAM) || []).length;
  const c6 = (queues.get(MODE_TOURNAMENT) || []).length;
  return { c1, c5, c6, total: c1 + c5 + c6 };
}

function broadcastQueueStatusForMode(mode) {
  const counts = getQueueCounts();
  const list = queues.get(mode);
  if (list && list.length > 0) {
    const payload = Buffer.from([
      Math.min(255, list.length),
      Math.min(255, counts.c1),
      Math.min(255, counts.c5),
      Math.min(255, counts.c6),
    ]);
    for (const waiter of list) {
      sendFrame(waiter, ROP_QUEUE_STATUS, payload);
    }
  }
}

function removeFromQueues(client) {
  let removedMode = 0;
  for (const [mode, list] of queues.entries()) {
    const idx = list.indexOf(client);
    if (idx !== -1) {
      list.splice(idx, 1);
      removedMode = mode;
      if (list.length === 0) {
        queues.delete(mode);
      } else {
        broadcastQueueStatusForMode(mode);
      }
    }
  }
  client.queuedMode = 0;
  return removedMode;
}

function enqueueClient(client, mode, priorityFront = false) {
  if (!client || !client.open) return;
  let list = queues.get(mode);
  if (!list) {
    list = [];
    queues.set(mode, list);
  }
  // Prune closed or ghost sockets before pairing
  const now = Date.now();
  while (
    list.length > 0 &&
    (!list[0] || !list[0].open || list[0] === client || now - list[0].lastActive > QUEUE_STALE_MS)
  ) {
    const dead = list.shift();
    if (dead && dead !== client) {
      dead.queuedMode = 0;
      if (dead.open) dead.close();
    }
  }

  if (list.length > 0) {
    const hostClient = list.shift();
    hostClient.queuedMode = 0;
    client.queuedMode = 0;
    if (list.length === 0) queues.delete(mode);
    else broadcastQueueStatusForMode(mode);
    startReadyCheck(mode, hostClient, client);
  } else {
    client.queuedMode = mode;
    if (priorityFront) list.unshift(client);
    else list.push(client);
    broadcastQueueStatusForMode(mode);
    console.log(`[QUEUE] Client queued for mode=${mode} (priority=${priorityFront}). Waiting: ${list.length}`);
  }
}

function startReadyCheck(mode, hostClient, guestClient) {
  const id = nextPendingId++;
  const pm = {
    id,
    mode,
    host: hostClient,
    guest: guestClient,
    hostAccept: 0,
    guestAccept: 0,
    expiresAt: Date.now() + READY_CHECK_MS,
  };
  pendingMatches.set(id, pm);
  clientPendingMatch.set(hostClient, id);
  clientPendingMatch.set(guestClient, id);

  const hostPayload = Buffer.concat([
    Buffer.from([mode & 0xff, 1, READY_CHECK_SEC]),
    Buffer.from((guestClient.playerName || "OPPONENT").slice(0, 14), "utf8"),
  ]);
  const guestPayload = Buffer.concat([
    Buffer.from([mode & 0xff, 2, READY_CHECK_SEC]),
    Buffer.from((hostClient.playerName || "OPPONENT").slice(0, 14), "utf8"),
  ]);
  sendFrame(hostClient, ROP_QUEUE_MATCH_FOUND, hostPayload);
  sendFrame(guestClient, ROP_QUEUE_MATCH_FOUND, guestPayload);
  console.log(`[QUEUE] Ready Check #${id} started (mode=${mode}: ${hostClient.playerName} vs ${guestClient.playerName}).`);
}

function finalizeReadyCheck(pm) {
  const hostAlive = pm.host && pm.host.open && !pm.host.socket.destroyed;
  const guestAlive = pm.guest && pm.guest.open && !pm.guest.socket.destroyed;
  if (!hostAlive || !guestAlive) {
    cancelReadyCheck(
      pm,
      !hostAlive ? pm.host : pm.guest,
      "OPPONENT DISCONNECTED — RETURNED TO PRIORITY QUEUE!",
      "DISCONNECTED"
    );
    return;
  }
  pendingMatches.delete(pm.id);
  clientPendingMatch.delete(pm.host);
  clientPendingMatch.delete(pm.guest);

  const code = genCode();
  if (!code) {
    sendFrame(pm.host, ROP_ROOM_ERROR, Buffer.from("SERVER AT CAPACITY — TRY AGAIN", "utf8"));
    sendFrame(pm.guest, ROP_ROOM_ERROR, Buffer.from("SERVER AT CAPACITY — TRY AGAIN", "utf8"));
    return;
  }
  const now = Date.now();
  rooms.set(code, { code, host: pm.host, guest: pm.guest, lastActive: now });
  clientMeta.set(pm.host, { code, role: "host" });
  clientMeta.set(pm.guest, { code, role: "guest" });
  sendFrame(pm.host, ROP_ROOM_CREATED, Buffer.from(code, "ascii"));
  sendFrame(pm.host, ROP_PEER_JOINED, Buffer.from(code, "ascii"));
  sendFrame(pm.guest, ROP_ROOM_JOINED, Buffer.from(code, "ascii"));
  console.log(`[QUEUE] Ready Check #${pm.id} ACCEPTED! Mode=${pm.mode} -> room ${code}. Active rooms: ${rooms.size}`);
}

function cancelReadyCheck(pm, failingClient, reasonForInnocent, reasonForFailing) {
  if (!pendingMatches.has(pm.id)) return;
  pendingMatches.delete(pm.id);
  clientPendingMatch.delete(pm.host);
  clientPendingMatch.delete(pm.guest);

  const peers = [
    { client: pm.host, accepted: pm.hostAccept === 1 },
    { client: pm.guest, accepted: pm.guestAccept === 1 },
  ];
  for (const entry of peers) {
    const c = entry.client;
    if (!c || !c.open) continue;
    const isOffender =
      (failingClient && c === failingClient) || (!failingClient && !entry.accepted);
    if (isOffender) {
      sendFrame(c, ROP_ROOM_ERROR, Buffer.from(reasonForFailing, "utf8"));
    } else {
      sendFrame(c, ROP_QUEUE_REQUEUED, Buffer.from(reasonForInnocent, "utf8"));
      // Put the innocent/ready player straight back at the FRONT of the queue!
      enqueueClient(c, pm.mode, true);
    }
  }
  console.log(`[QUEUE] Ready Check #${pm.id} cancelled (${reasonForFailing}).`);
}

function detachClient(client, notifyPeer = true) {
  removeFromQueues(client);

  const pmId = clientPendingMatch.get(client);
  if (pmId !== undefined) {
    const pm = pendingMatches.get(pmId);
    if (pm) {
      cancelReadyCheck(
        pm,
        client,
        "OPPONENT LEFT READY CHECK — PRIORITY RE-QUEUE!",
        "LEFT READY CHECK"
      );
    } else {
      clientPendingMatch.delete(client);
    }
  }

  const meta = clientMeta.get(client);
  if (!meta) return;
  clientMeta.delete(client);

  const room = rooms.get(meta.code);
  if (!room) return;

  if (meta.role === "host") {
    if (room.host !== client) return;
    if (notifyPeer && room.guest) {
      sendFrame(room.guest, ROP_PEER_LEFT);
      clientMeta.delete(room.guest);
    }
    rooms.delete(meta.code);
    console.log(`[RELAY] Room ${meta.code} closed (host left). Active rooms: ${rooms.size}`);
  } else if (meta.role === "guest") {
    if (room.guest !== client) return;
    room.guest = null;
    room.lastActive = Date.now();
    if (notifyPeer && room.host) {
      sendFrame(room.host, ROP_PEER_LEFT);
    }
    console.log(`[RELAY] Guest left room ${meta.code}.`);
  }
}

function handleGnrkMessage(client, buf) {
  client.touch();
  if (buf.length < 5) return;
  if (
    buf[0] !== MAGIC[0] ||
    buf[1] !== MAGIC[1] ||
    buf[2] !== MAGIC[2] ||
    buf[3] !== MAGIC[3]
  ) {
    return;
  }

  const op = buf[4];
  const payload = buf.subarray(5);
  const now = Date.now();

  if (op === ROP_CREATE_ROOM) {
    const existing = clientMeta.get(client);
    if (existing && existing.role === "host" && rooms.has(existing.code)) {
      rooms.get(existing.code).lastActive = now;
      sendFrame(client, ROP_ROOM_CREATED, Buffer.from(existing.code, "ascii"));
      return;
    }
    detachClient(client, true);
    const code = genCode();
    if (!code) {
      sendFrame(client, ROP_ROOM_ERROR, Buffer.from("SERVER AT CAPACITY — TRY AGAIN", "utf8"));
      return;
    }
    rooms.set(code, { code, host: client, guest: null, lastActive: now });
    clientMeta.set(client, { code, role: "host" });
    sendFrame(client, ROP_ROOM_CREATED, Buffer.from(code, "ascii"));
    console.log(`[RELAY] Room ${code} created. Active rooms: ${rooms.size}`);
    return;
  }

  if (op === ROP_JOIN_ROOM) {
    const code = payload.toString("ascii").trim().toUpperCase();
    if (code.length !== 4 || !rooms.has(code)) {
      sendFrame(client, ROP_ROOM_ERROR, Buffer.from("ROOM NOT FOUND", "utf8"));
      return;
    }
    const room = rooms.get(code);
    if (room.guest && room.guest !== client && room.guest.open) {
      sendFrame(client, ROP_ROOM_ERROR, Buffer.from("ROOM IS FULL", "utf8"));
      return;
    }
    if (room.host === client) {
      sendFrame(client, ROP_ROOM_ERROR, Buffer.from("CANNOT JOIN OWN ROOM", "utf8"));
      return;
    }
    detachClient(client, true);
    if (room.guest && room.guest !== client) {
      clientMeta.delete(room.guest);
    }
    room.guest = client;
    room.lastActive = now;
    clientMeta.set(client, { code, role: "guest" });
    sendFrame(client, ROP_ROOM_JOINED, Buffer.from(code, "ascii"));
    sendFrame(room.host, ROP_PEER_JOINED, Buffer.from(code, "ascii"));
    console.log(`[RELAY] Guest joined room ${code}.`);
    return;
  }

  if (op === ROP_RELAY_DATA) {
    const meta = clientMeta.get(client);
    if (!meta) return;
    const room = rooms.get(meta.code);
    if (!room) return;
    room.lastActive = now;
    const peer = meta.role === "host" ? room.guest : room.host;
    if (peer && peer.open) {
      peer.sendBinary(buf);
    }
    return;
  }

  if (op === ROP_KEEPALIVE) {
    const meta = clientMeta.get(client);
    if (meta && rooms.has(meta.code)) {
      rooms.get(meta.code).lastActive = now;
    }
    sendFrame(client, ROP_KEEPALIVE);
    return;
  }

  if (op === ROP_LEAVE_ROOM) {
    detachClient(client, true);
    return;
  }

  if (op === ROP_QUEUE_LEAVE) {
    detachClient(client, true);
    return;
  }

  if (op === ROP_QUEUE_JOIN) {
    const mode = payload.length >= 1 ? payload[0] : MODE_VERSUS;
    if (!VALID_QUEUE_MODES.has(mode)) {
      sendFrame(client, ROP_ROOM_ERROR, Buffer.from("INVALID QUEUE GAMEMODE", "utf8"));
      return;
    }
    if (payload.length > 1) {
      const pname = payload.subarray(1).toString("utf8").trim().toUpperCase().slice(0, 14);
      if (pname.length > 0) client.playerName = pname;
    }
    detachClient(client, true);
    enqueueClient(client, mode, false);
    return;
  }

  if (op === ROP_QUEUE_ACCEPT) {
    const pmId = clientPendingMatch.get(client);
    if (pmId === undefined) return;
    const pm = pendingMatches.get(pmId);
    if (!pm) {
      clientPendingMatch.delete(client);
      return;
    }
    const accepted = payload.length >= 1 && payload[0] === 1;
    if (!accepted) {
      cancelReadyCheck(
        pm,
        client,
        "OPPONENT DECLINED — RETURNED TO PRIORITY QUEUE!",
        "YOU DECLINED THE MATCH"
      );
      return;
    }
    if (client === pm.host) pm.hostAccept = 1;
    else if (client === pm.guest) pm.guestAccept = 1;
    const statePayload = Buffer.from([pm.hostAccept, pm.guestAccept]);
    sendFrame(pm.host, ROP_QUEUE_ACCEPT_STATE, statePayload);
    sendFrame(pm.guest, ROP_QUEUE_ACCEPT_STATE, statePayload);
    if (pm.hostAccept === 1 && pm.guestAccept === 1) {
      finalizeReadyCheck(pm);
    }
    return;
  }

  if (op === ROP_QUEUE_COUNTS) {
    const counts = getQueueCounts();
    sendFrame(
      client,
      ROP_QUEUE_COUNTS,
      Buffer.from([
        Math.min(255, counts.c1),
        Math.min(255, counts.c5),
        Math.min(255, counts.c6),
      ])
    );
    return;
  }
}

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
  "Access-Control-Allow-Headers": "Accept, Content-Type",
};

const server = http.createServer((req, res) => {
  if (req.method === "OPTIONS") {
    res.writeHead(204, CORS_HEADERS);
    res.end();
    return;
  }
  const urlStr = req.url || "/";
  if (urlStr.startsWith("/health") || urlStr === "/") {
    const counts = getQueueCounts();
    const wantsJson =
      urlStr.includes("json=1") ||
      String(req.headers["accept"] || "").toLowerCase().includes("application/json");
    if (wantsJson) {
      res.writeHead(200, {
        ...CORS_HEADERS,
        "Content-Type": "application/json; charset=utf-8",
        "Cache-Control": "no-store",
      });
      res.end(
        JSON.stringify({
          ok: true,
          rooms: rooms.size,
          pending: pendingMatches.size,
          queued_total: counts.total,
          queues: {
            "1": counts.c1,
            "5": counts.c5,
            "6": counts.c6,
          },
        })
      );
      return;
    }
    res.writeHead(200, {
      ...CORS_HEADERS,
      "Content-Type": "text/plain; charset=utf-8",
    });
    res.end(
      `Gunarok WebSocket Relay Online | Active Rooms: ${rooms.size} | Queued: ${counts.total} (1v1:${counts.c1} 3v3:${counts.c5} Tourney:${counts.c6})\n`
    );
    return;
  }
  res.writeHead(404, CORS_HEADERS);
  res.end("Not found");
});

server.on("upgrade", (req, socket, head) => {
  const key = req.headers["sec-websocket-key"];
  if (!key) {
    socket.destroy();
    return;
  }
  const accept = crypto
    .createHash("sha1")
    .update(key + WS_GUID)
    .digest("base64");

  socket.setNoDelay(true);
  socket.write(
    "HTTP/1.1 101 Switching Protocols\r\n" +
      "Upgrade: websocket\r\n" +
      "Connection: Upgrade\r\n" +
      `Sec-WebSocket-Accept: ${accept}\r\n\r\n`
  );

  const client = new WsClient(socket);
  allClients.add(client);

  const cleanup = () => {
    client.open = false;
    allClients.delete(client);
    detachClient(client, true);
  };

  socket.on("data", (chunk) => {
    client.feed(chunk, (msg) => handleGnrkMessage(client, msg));
  });
  socket.on("end", () => {
    client.close();
    cleanup();
  });
  socket.on("close", cleanup);
  socket.on("error", cleanup);
  if (head && head.length > 0) {
    client.feed(head, (msg) => handleGnrkMessage(client, msg));
  }
});

// Fast 1s tick: expire Ready Checks cleanly so nobody EVER hangs on an AFK matched peer
setInterval(() => {
  const now = Date.now();
  for (const pm of Array.from(pendingMatches.values())) {
    if (now >= pm.expiresAt) {
      cancelReadyCheck(
        pm,
        null,
        "OPPONENT DID NOT ACCEPT — RETURNED TO PRIORITY QUEUE!",
        "MATCH READY CHECK TIMED OUT"
      );
    }
  }
}, 1000).unref();

// 10s heartbeat: RFC 6455 WS Ping + dead/ghost queue eviction + idle room expiry
setInterval(() => {
  const now = Date.now();
  for (const client of Array.from(allClients)) {
    if (!client.open || client.socket.destroyed) {
      allClients.delete(client);
      detachClient(client, true);
      continue;
    }
    client.sendPing();
    const silentMs = now - client.lastActive;
    if (client.queuedMode !== 0 && silentMs > QUEUE_STALE_MS) {
      console.log(`[QUEUE] Evicting silent ghost socket (mode=${client.queuedMode}).`);
      client.close();
      allClients.delete(client);
      detachClient(client, true);
    } else if (silentMs > CLIENT_STALE_MS) {
      console.log(`[RELAY] Evicting unresponsive client socket (silent ${Math.round(silentMs / 1000)}s).`);
      client.close();
      allClients.delete(client);
      detachClient(client, true);
    }
  }
  for (const [code, room] of rooms.entries()) {
    if (now - room.lastActive > ROOM_IDLE_MS) {
      if (room.host) {
        clientMeta.delete(room.host);
        room.host.close();
      }
      if (room.guest) {
        clientMeta.delete(room.guest);
        room.guest.close();
      }
      rooms.delete(code);
      console.log(`[RELAY] Room ${code} expired (idle).`);
    }
  }
}, PING_INTERVAL_MS).unref();

server.listen(PORT, "0.0.0.0", () => {
  console.log(`[GUNAROK WS RELAY] Zero-dep server listening on port ${PORT} (ws:// & wss:// ready)`);
});
