/**
 * Gunarok Zero-Dependency WebSocket Room-Code Relay Server
 *
 * Pure Node.js RFC 6455 WebSocket relay (ZERO npm dependencies — runs with `node server.js`!).
 * Works over wss:// (port 443) through ANY Wi-Fi, mobile hotspot, CGNAT, or firewall.
 * Deploy for free on Render, Railway, Fly.io, or Koyeb.
 *
 * Binary frame protocol (identical to server/relay_core.gd):
 *   [0..3] Magic: "GNRK" (0x47 0x4E 0x52 0x4B)
 *   [4]    Opcode:
 *            1 = CREATE_ROOM      (C->S)
 *            2 = ROOM_CREATED     (S->C, payload = 4-byte ASCII code)
 *            3 = JOIN_ROOM        (C->S, payload = 4-byte ASCII code)
 *            4 = ROOM_JOINED      (S->C, payload = 4-byte ASCII code)
 *            5 = PEER_JOINED      (S->C, sent to Host when Guest joins)
 *            6 = ROOM_ERROR       (S->C, payload = UTF-8 error text)
 *            7 = RELAY_DATA       (C<->S<->C, opaque game packet bytes)
 *            8 = LEAVE_ROOM       (C->S)
 *            9 = PEER_LEFT        (S->C)
 *           10 = KEEPALIVE        (C<->S)
 */

const http = require("http");
const crypto = require("crypto");

const PORT = parseInt(process.env.PORT || "7778", 10);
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

const ROOM_IDLE_MS = 5 * 60 * 1000;
const MAX_FRAME_LEN = 64 * 1024;

/** @type {Map<string, { code: string, host: WsClient, guest: WsClient | null, lastActive: number }>} */
const rooms = new Map();
/** @type {Map<WsClient, { code: string, role: "host" | "guest" }>} */
const clientMeta = new Map();
/** @type {Map<number, WsClient[]>} */
const queues = new Map();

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
  }

  sendBinary(payloadBuf) {
    if (!this.open || this.socket.destroyed) return;
    try {
      this.socket.write(encodeWsFrame(0x02, payloadBuf));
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
    this.buf = this.buf.length === 0 ? chunk : Buffer.concat([this.buf, chunk]);
    while (this.buf.length >= 2) {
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
        // Close
        this.close();
        return;
      } else if (opcode === 0x09) {
        // Ping -> Pong
        this.sendPong(payload);
      } else if (opcode === 0x0a) {
        // Pong (ignore)
      } else if (opcode === 0x02 || opcode === 0x01) {
        if (fin) {
          onMessage(payload);
        } else {
          this.fragOp = opcode;
          this.fragChunks = [payload];
        }
      } else if (opcode === 0x00 && this.fragOp !== 0) {
        this.fragChunks.push(payload);
        if (fin) {
          const full = Buffer.concat(this.fragChunks);
          this.fragOp = 0;
          this.fragChunks = [];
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
  for (let attempt = 0; attempt < 128; attempt++) {
    let code = "";
    for (let i = 0; i < 4; i++) {
      code += ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
    }
    if (!rooms.has(code)) return code;
  }
  return "GN99";
}

function removeFromQueues(client) {
  for (const [mode, list] of queues.entries()) {
    const idx = list.indexOf(client);
    if (idx !== -1) {
      list.splice(idx, 1);
      if (list.length === 0) {
        queues.delete(mode);
      } else {
        for (const waiter of list) {
          sendFrame(waiter, ROP_QUEUE_STATUS, Buffer.from([Math.min(255, list.length)]));
        }
      }
    }
  }
}

function detachClient(client, notifyPeer = true) {
  removeFromQueues(client);
  const meta = clientMeta.get(client);
  if (!meta) return;
  clientMeta.delete(client);

  const room = rooms.get(meta.code);
  if (!room) return;

  if (meta.role === "host") {
    if (notifyPeer && room.guest) {
      sendFrame(room.guest, ROP_PEER_LEFT);
      clientMeta.delete(room.guest);
    }
    rooms.delete(meta.code);
    console.log(`[RELAY] Room ${meta.code} closed (host left). Active rooms: ${rooms.size}`);
  } else if (meta.role === "guest") {
    room.guest = null;
    room.lastActive = Date.now();
    if (notifyPeer && room.host) {
      sendFrame(room.host, ROP_PEER_LEFT);
    }
    console.log(`[RELAY] Guest left room ${meta.code}.`);
  }
}

function handleGnrkMessage(client, buf) {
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
    removeFromQueues(client);
    return;
  }

  if (op === ROP_QUEUE_JOIN) {
    const mode = payload.length >= 1 ? payload[0] : 1;
    detachClient(client, true);

    let list = queues.get(mode);
    if (!list) {
      list = [];
      queues.set(mode, list);
    }
    // Prune closed sockets before matching
    while (list.length > 0 && (!list[0] || !list[0].open || list[0] === client)) {
      list.shift();
    }

    if (list.length > 0) {
      const hostClient = list.shift();
      if (list.length === 0) queues.delete(mode);
      const code = genCode();
      rooms.set(code, { code, host: hostClient, guest: client, lastActive: now });
      clientMeta.set(hostClient, { code, role: "host" });
      clientMeta.set(client, { code, role: "guest" });
      sendFrame(hostClient, ROP_ROOM_CREATED, Buffer.from(code, "ascii"));
      sendFrame(hostClient, ROP_PEER_JOINED, Buffer.from(code, "ascii"));
      sendFrame(client, ROP_ROOM_JOINED, Buffer.from(code, "ascii"));
      console.log(`[QUEUE] Matched mode=${mode} into room ${code}. Active rooms: ${rooms.size}`);
    } else {
      list.push(client);
      sendFrame(client, ROP_QUEUE_STATUS, Buffer.from([Math.min(255, list.length)]));
      console.log(`[QUEUE] Client queued for mode=${mode}. Waiting: ${list.length}`);
    }
    return;
  }
}

const server = http.createServer((req, res) => {
  if (req.url === "/health" || req.url === "/") {
    let queued = 0;
    for (const list of queues.values()) queued += list.length;
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end(`Gunarok WebSocket Relay Online | Active Rooms: ${rooms.size} | Queued: ${queued}\n`);
    return;
  }
  res.writeHead(404);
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
  if (head && head.length > 0) {
    client.feed(head, (msg) => handleGnrkMessage(client, msg));
  }
  socket.on("data", (chunk) => {
    client.feed(chunk, (msg) => handleGnrkMessage(client, msg));
  });
  socket.on("close", () => {
    client.open = false;
    detachClient(client, true);
  });
  socket.on("error", () => {
    client.open = false;
    detachClient(client, true);
  });
});

setInterval(() => {
  const now = Date.now();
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
}, 30000).unref();

server.listen(PORT, "0.0.0.0", () => {
  console.log(`[GUNAROK WS RELAY] Zero-dep server listening on port ${PORT} (ws:// & wss:// ready)`);
});
