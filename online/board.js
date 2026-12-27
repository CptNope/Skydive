// The daily leaderboard. One object holds one day, then deletes itself.
//
// Results come from players' own games, so they cannot be proven. The board
// checks what it can: a run needs a start stamp signed by this object, it cannot
// last longer than the time since that stamp, and an escape cannot be faster
// than anyone could walk it. See docs/ONLINE.md.
import { DurableObject } from "cloudflare:workers";

const DAY = 86_400_000;
const GRACE = 2 * 3_600_000; // Runs that started before midnight UTC can still count.
const KEEP = 7; // Days a board can be read before it is erased.
const NAMES = 576; // Preset names, 24 x 24. The game holds the words.
const FASTEST = [1, 60, 45]; // Seconds: any loss, an escape by radio, by truck.
const LONGEST = 86_400;
const SLACK = 15; // The stamp can arrive a little after the run begins.
const ROWS = 1000;
const TOP = 10;
const RATE = 60; // Requests a minute from one address, for one day's board.
const NEWCOMERS = 30; // New players from one address. A school shares one.
const PATH = /^\/api\/daily\/(20\d\d-\d\d-\d\d)(\/start)?$/;
const HEX = /^[0-9a-f]{64}$/;

const whole = (n, low, high) => Number.isInteger(n) && n >= low && n <= high;
const hex = (bytes) => [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
const digest = async (text) => hex(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)));

// An escape beats any loss. Then the faster escape, or the longer loss. First come wins a tie.
export const order = (a, b) =>
  !!b.route - !!a.route || (a.route ? a.time - b.time : b.time - a.time) || a.at - b.at;

function reply(body, status, origin) {
  const headers = { "Cache-Control": "no-store", Vary: "Origin" };
  if (origin) headers["Access-Control-Allow-Origin"] = origin;
  return Response.json(body, { status, headers });
}

// Returns null when the address is not about a board.
export async function daily(request, env, allowed) {
  const url = new URL(request.url);
  const match = PATH.exec(url.pathname);
  if (!match) return null;
  const origin = request.headers.get("Origin");
  if (!allowed) return reply({ error: "ORIGIN" }, 403);
  const start = Date.parse(match[1] + "T00:00:00Z");
  const age = Date.now() - start;
  if (!(age >= 0 && age < KEEP * DAY) || new Date(start).toISOString().slice(0, 10) !== match[1])
    return reply({ error: "NO BOARD" }, 404, origin);
  if (request.method !== "GET" && request.method !== "POST") return reply({ error: "METHOD" }, 405, origin);
  if (match[2] && request.method === "GET") return reply({ error: "METHOD" }, 405, origin);
  const answer = await env.BOARDS.get(env.BOARDS.idFromName(match[1])).fetch(request);
  return reply(await answer.json(), answer.status, origin);
}

export class Board extends DurableObject {
  calls = new Map(); // Addresses stay in memory only and are never stored.
  joined = new Map();

  constructor(ctx, env) {
    super(ctx, env);
    ctx.blockConcurrencyWhile(async () => {
      ctx.storage.sql.exec(
        "CREATE TABLE IF NOT EXISTS runs (key TEXT PRIMARY KEY, name INTEGER, route INTEGER, time INTEGER, kills INTEGER, at INTEGER)",
      );
      this.runs = ctx.storage.sql.exec("SELECT * FROM runs").toArray().sort(order);
      this.secret = await ctx.storage.get("secret");
    });
  }

  async alarm() {
    this.runs = [];
    await this.ctx.storage.deleteAll();
  }

  busy(who) {
    const now = Date.now();
    if (this.calls.size > 5000) this.calls.clear();
    const seen = this.calls.get(who);
    if (!seen || now - seen.since > 60_000) return void this.calls.set(who, { since: now, count: 1 });
    return ++seen.count > RATE;
  }

  async sign(text) {
    const key = await crypto.subtle.importKey(
      "raw", new TextEncoder().encode(this.secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
    );
    return hex(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(text))).slice(0, 40);
  }

  // The start stamp says when, never who.
  async stamp(start) {
    if (!this.secret) {
      const secret = hex(crypto.getRandomValues(new Uint8Array(32)));
      // Another request may have made one while this one was being written.
      this.secret ??= secret;
      await this.ctx.storage.put("secret", this.secret);
      await this.ctx.storage.setAlarm(start + (KEEP + 1) * DAY);
    }
    const now = String(Date.now());
    return `${now}.${await this.sign(now)}`;
  }

  async began(ticket) {
    if (typeof ticket !== "string" || ticket.length > 64 || !this.secret) return 0;
    const [when, mark] = ticket.split(".");
    return mark && mark === (await this.sign(when)) ? Number(when) : 0;
  }

  view(date, open, key, extra = {}) {
    const row = (run, i) => [i + 1, run.name, run.route, run.time, run.kills, run.key === key ? 1 : 0];
    const mine = key ? this.runs.findIndex((run) => run.key === key) : -1;
    return {
      date, open, total: this.runs.length, escaped: this.runs.filter((run) => run.route).length,
      top: this.runs.slice(0, TOP).map(row), mine: mine < 0 ? null : row(this.runs[mine], mine), ...extra,
    };
  }

  async fetch(request) {
    const url = new URL(request.url);
    const [, date, starting] = PATH.exec(url.pathname);
    const start = Date.parse(date + "T00:00:00Z");
    const open = Date.now() < start + DAY + GRACE;
    const say = (error, status) => Response.json({ error }, { status });
    const who = request.headers.get("CF-Connecting-IP") || "local";
    if (this.busy(who)) return say("SLOW DOWN", 429);
    if (request.method === "GET") {
      const me = url.searchParams.get("me") || "";
      return Response.json(this.view(date, open, HEX.test(me) ? me : ""));
    }
    if (!open) return say("CLOSED", 410);
    if (starting) return Response.json({ ticket: await this.stamp(start) });

    let run;
    try {
      const text = await request.text();
      if (text.length > 1000) return say("BAD RESULT", 400);
      run = JSON.parse(text);
    } catch {
      return say("BAD RESULT", 400);
    }
    if (
      !run || !HEX.test(run.key) || !whole(run.name, 0, NAMES - 1) || !whole(run.route, 0, 2) ||
      !whole(run.time, FASTEST[run.route], LONGEST) || !whole(run.kills, 0, 30 + run.time)
    )
      return say("BAD RESULT", 400);
    const began = await this.began(run.ticket);
    if (!began) return say("NO START STAMP", 400);
    if ((Date.now() - began) / 1000 + SLACK < run.time) return say("BAD RESULT", 400);

    // The game keeps the key. Only its digest is stored, so a copy of the board
    // is not enough to change anyone's result.
    const key = await digest(run.key);
    const next = { key, name: run.name, route: run.route, time: run.time, kills: run.kills, at: Date.now() };
    const old = this.runs.find((row) => row.key === key);
    let posted = "new";
    if (old) {
      posted = order(next, { ...old, at: next.at }) < 0 ? "better" : "kept";
      if (posted === "kept") Object.assign(next, old, { name: run.name });
    } else {
      const count = (this.joined.get(who) || 0) + 1;
      if (count > NEWCOMERS) return say("SLOW DOWN", 429);
      this.joined.set(who, count);
    }
    if (!old || posted === "better" || old.name !== next.name) {
      this.runs = this.runs.filter((row) => row !== old).concat(next).sort(order);
      this.ctx.storage.sql.exec(
        "INSERT OR REPLACE INTO runs VALUES (?, ?, ?, ?, ?, ?)",
        next.key, next.name, next.route, next.time, next.kills, next.at,
      );
      for (const gone of this.runs.splice(ROWS)) {
        this.ctx.storage.sql.exec("DELETE FROM runs WHERE key = ?", gone.key);
        if (gone === next) posted = "full";
      }
    }
    return Response.json(this.view(date, open, key, { posted }));
  }
}
