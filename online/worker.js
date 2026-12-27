// Skydive online rooms. The host's game stays in charge of the world. A room
// only passes messages between the host and up to three guests, and stores nothing.
// The daily leaderboard is in board.js.
//
// Static files (the browser build) never reach this script, so they are free.
import { DurableObject } from "cloudflare:workers";
import { Board, daily } from "./board.js";

export { Board };

const PROTOCOL = "2";
const GUESTS = 3;
const MAX_FRAME = 512 * 1024;
const MAX_RATE = 60; // Messages per second. The game sends about 15.
const SILENT = 40_000; // Drop a connection that has said nothing for this long.
const CODE = /^\/api\/room\/([A-HJ-NP-Z]{5})$/;

// Reasons the game can show. Browsers hide HTTP errors on a failed WebSocket.
const CLOSE = {
  taken: [4001, "CODE IN USE"],
  missing: [4002, "NO ROOM WITH THAT CODE"],
  full: [4003, "THE ROOM IS FULL"],
  version: [4004, "REFRESH OR UPDATE THE GAME"],
  ended: [4005, "THE HOST LEFT"],
  abuse: [4006, "CONNECTION CLOSED"],
  silent: [4007, "CONNECTION TIMED OUT"],
};

function allowed(request, env) {
  const origin = request.headers.get("Origin");
  if (!origin) return true; // The desktop game sends none.
  if (origin === new URL(request.url).origin) return true;
  return (env.ALLOWED_ORIGINS || "").split(",").map((s) => s.trim()).includes(origin);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/api/health") return Response.json({ ok: true, protocol: PROTOCOL });
    const board = await daily(request, env, allowed(request, env));
    if (board) return board;
    const match = CODE.exec(url.pathname);
    if (!match) return new Response("Not found", { status: 404 });
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket")
      return new Response("Expected a WebSocket", { status: 426 });
    if (!allowed(request, env)) return new Response("Origin not allowed", { status: 403 });
    return env.ROOMS.get(env.ROOMS.idFromName(match[1])).fetch(request);
  },
};

// Hibernation keeps an idle room from using the daily allowance. Everything that
// has to survive it lives in the socket attachments: { id, host }.
export class Room extends DurableObject {
  seen = new Map();
  rates = new Map();

  members() {
    return this.ctx
      .getWebSockets()
      .filter((ws) => ws.readyState === WebSocket.OPEN)
      .map((ws) => ({ ws, ...ws.deserializeAttachment() }))
      .filter((m) => m.id);
  }

  async fetch(request) {
    const query = new URL(request.url).searchParams;
    const [client, server] = Object.values(new WebSocketPair());
    const members = this.members();
    const host = members.find((m) => m.host);
    const hosting = query.get("role") === "host";
    let refuse = null;
    if (query.get("v") !== PROTOCOL) refuse = CLOSE.version;
    else if (hosting && host) refuse = CLOSE.taken;
    else if (!hosting && !host) refuse = CLOSE.missing;
    else if (!hosting && members.length > GUESTS) refuse = CLOSE.full;
    if (refuse) {
      server.accept();
      server.close(...refuse);
      return new Response(null, { status: 101, webSocket: client });
    }
    let id = 1;
    while (!hosting && (id < 2 || members.some((m) => m.id === id)))
      id = crypto.getRandomValues(new Uint32Array(1))[0] & 0x7fffffff;
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({ id, host: hosting });
    this.seen.set(id, Date.now());
    server.send(JSON.stringify({ t: "welcome", id }));
    if (host) host.ws.send(JSON.stringify({ t: "join", id }));
    return new Response(null, { status: 101, webSocket: client });
  }

  // Client frames hold records:  u8 count, u32 target x count, u32 size, payload.
  // Relayed frames hold records: u32 sender, u32 size, payload. Little endian.
  webSocketMessage(ws, message) {
    const me = ws.deserializeAttachment();
    if (!me) return;
    const now = Date.now();
    this.seen.set(me.id, now);
    const rate = this.rates.get(me.id) || { since: now, count: 0 };
    if (now - rate.since >= 1000) Object.assign(rate, { since: now, count: 0 });
    rate.count++;
    this.rates.set(me.id, rate);
    if (typeof message === "string" || message.byteLength > MAX_FRAME || rate.count > MAX_RATE)
      return this.drop(ws, CLOSE.abuse);

    const members = this.members();
    const inbox = new Map(members.map((m) => [m.id, { ws: m.ws, parts: [], size: 0 }]));
    const bytes = new Uint8Array(message);
    const view = new DataView(message);
    let at = 0;
    try {
      while (at < bytes.length) {
        const count = view.getUint8(at++);
        const targets = [];
        for (let i = 0; i < count; i++, at += 4) targets.push(view.getUint32(at, true));
        const size = view.getUint32(at, true);
        at += 4;
        if (!count || count > GUESTS || at + size > bytes.length) return this.drop(ws, CLOSE.abuse);
        const record = new Uint8Array(8 + size);
        const head = new DataView(record.buffer);
        head.setUint32(0, me.id, true);
        head.setUint32(4, size, true);
        record.set(bytes.subarray(at, at + size), 8);
        at += size;
        for (const target of targets) {
          // Guests can only reach the host.
          const box = inbox.get(target);
          if (!box || target === me.id || (!me.host && target !== 1)) continue;
          box.parts.push(record);
          box.size += record.length;
        }
      }
    } catch {
      return this.drop(ws, CLOSE.abuse);
    }
    for (const box of inbox.values()) {
      if (!box.parts.length) continue;
      const out = new Uint8Array(box.size);
      let to = 0;
      for (const part of box.parts) {
        out.set(part, to);
        to += part.length;
      }
      try {
        box.ws.send(out);
      } catch {
        // The close event tidies up.
      }
    }
    for (const m of members) {
      if (!this.seen.has(m.id)) this.seen.set(m.id, now);
      if (now - this.seen.get(m.id) > SILENT) this.drop(m.ws, CLOSE.silent);
    }
  }

  drop(ws, reason) {
    this.leave(ws);
    try {
      ws.close(...reason);
    } catch {
      // Already closed.
    }
  }

  leave(ws) {
    const me = ws.deserializeAttachment();
    if (!me) return;
    ws.serializeAttachment(null);
    this.seen.delete(me.id);
    this.rates.delete(me.id);
    for (const m of this.members()) {
      try {
        if (me.host) {
          m.ws.serializeAttachment(null);
          m.ws.close(...CLOSE.ended);
        } else if (m.host) m.ws.send(JSON.stringify({ t: "leave", id: me.id }));
      } catch {
        // Already closed.
      }
    }
  }

  webSocketClose(ws) {
    this.leave(ws);
    try {
      ws.close(1000);
    } catch {
      // Already closed.
    }
  }

  webSocketError(ws) {
    this.leave(ws);
  }
}
