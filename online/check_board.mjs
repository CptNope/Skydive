// Daily leaderboard rules, tested against a running Worker. Needs Node 22 or later.
//   npx wrangler dev --port 8787      then      node online/check_board.mjs [http://127.0.0.1:8787]
import { createHash, randomBytes } from "node:crypto";

const base = process.argv[2] || "http://127.0.0.1:8787";
const PORTAL = "https://html-classic.itch.zone";
let failed = 0;
const check = (ok, what) => { if (!ok) { failed++; console.error("FAILED:", what); } };
const day = (ago) => new Date(Date.now() - ago * 86_400_000).toISOString().slice(0, 10);
const today = day(0);
const secret = () => randomBytes(32).toString("hex");
const shown = (key) => createHash("sha256").update(key).digest("hex");
async function ask(path, body, headers = {}) {
  const reply = await fetch(`${base}/api/daily/${path}`, body === undefined ? { headers } : {
    method: "POST", headers: { "Content-Type": "text/plain", ...headers }, body: typeof body === "string" ? body : JSON.stringify(body),
  });
  return { status: reply.status, cors: reply.headers.get("Access-Control-Allow-Origin"), ...(await reply.json().catch(() => ({}))) };
}

// Escapes need a real wait, so take the stamp for them first.
const early = (await ask(`${today}/start`, "")).ticket;
const began = Date.now();
check(/^\d+\.[0-9a-f]{40}$/.test(early || ""), `start stamp: ${early}`);
const before = await ask(today);
check(before.status === 200 && before.open === true && before.mine === null && Array.isArray(before.top), "empty board");

const good = { ticket: early, name: 5, route: 0, time: 12, kills: 3 };
for (const [change, what] of [
  [{ ticket: undefined }, "no stamp"], [{ ticket: early.slice(0, -1) + (early.endsWith("0") ? "1" : "0") }, "forged stamp"],
  [{ ticket: `${Date.now() - 3_600_000}.${early.split(".")[1]}` }, "older stamp with a copied signature"],
  [{ name: 576 }, "name out of range"], [{ name: -1 }, "negative name"], [{ name: "RUDE" }, "typed name"],
  [{ route: 3 }, "unknown route"], [{ time: 0 }, "no time"], [{ time: 12.5 }, "part of a second"], [{ time: 600 }, "longer than it has been"],
  [{ route: 1, time: 59 }, "impossible radio escape"], [{ route: 2, time: 44 }, "impossible truck escape"],
  [{ kills: 43 }, "too many kills"], [{ key: "me" }, "bad key"],
]) {
  const said = await ask(today, { ...good, key: secret(), ...change });
  check(said.status === 400 && said.error, `accepted: ${what} (${said.status})`);
}
for (const body of ["", "{", "null", "[]", "x".repeat(2000)]) check((await ask(today, body)).status === 400, `accepted body ${body.slice(0, 5)}`);
check((await ask(today)).total === before.total, "a refused result was kept");

for (const date of [day(-1), day(8), "2026-02-30", "2026-13-01"]) check((await ask(date)).status === 404, `board for ${date}`);
check((await ask(day(3), { ...good, key: secret() })).status === 410, "posted to a finished day");
check((await ask(`${day(3)}/start`, "")).status === 410, "started a finished day");
check((await ask(`${today}/start`)).status === 405, "start by reading");

// Losses: longest first. Names can change, and a worse result never replaces a better one.
const me = secret();
let said = await ask(today, { ...good, key: me });
check(said.posted === "new" && said.mine?.[1] === 5 && said.mine[3] === 12 && said.mine[5] === 1, `first post: ${JSON.stringify(said.mine)}`);
check(!JSON.stringify(said).includes(me) && !JSON.stringify(said).includes(shown(me)), "the board gave away a key");
const other = secret();
said = await ask(today, { ...good, key: other, time: 9, name: 7 });
check(said.mine[0] > (await ask(`${today}?me=${shown(me)}`)).mine[0], "a shorter loss came first");
said = await ask(today, { ...good, key: me, time: 5, name: 9 });
check(said.posted === "kept" && said.mine[3] === 12 && said.mine[1] === 9, "a worse try replaced a better one");
said = await ask(today, { ...good, key: me, time: 14 });
check(said.posted === "better" && said.mine[3] === 14 && said.total === before.total + 2, "a better try was not kept");
check((await ask(today)).mine === null && (await ask(`${today}?me=${me}`)).mine === null, "found without the right ID");

// More than ten players: ten are listed, everyone still has a rank.
for (let i = 0; i < 12; i++) await ask(today, { ...good, key: secret(), time: 10, name: i });
said = await ask(`${today}?me=${shown(other)}`);
check(said.top.length === 10 && said.mine[0] > 10 && said.total >= 14, `ranks: ${said.top.length} listed, mine ${said.mine[0]}`);

check((await ask(today, undefined, { Origin: PORTAL })).cors === PORTAL, "itch.io cannot read the board");
const stranger = await ask(today, { ...good, key: secret() }, { Origin: "https://example.com" });
check(stranger.status === 403 && !stranger.cors, "another site can post");

// Escapes come before every loss, the fastest first.
await new Promise((r) => setTimeout(r, Math.max(0, 47_000 - (Date.now() - began))));
const radio = await ask(today, { ...good, key: secret(), route: 1, time: 61 });
const truck = await ask(today, { ...good, key: other, route: 2, time: 60 });
check(radio.posted === "new" && truck.posted === "better", `escapes: ${radio.error} ${truck.error}`);
said = await ask(`${today}?me=${shown(other)}`);
const routes = said.top.map((row) => row[2] > 0);
check(routes[0] && routes[1] && said.escaped >= 2 && routes.every((on, i) => !i || routes[i - 1] || !on), "a loss is above an escape");
const times = said.top.filter((row) => row[2]).map((row) => row[3]);
check(times.every((t, i) => !i || times[i - 1] <= t), `escape order ${times}`);

// A flood is refused. This uses another day, so it cannot spoil the checks above.
let slow = 0;
for (let i = 0; i < 70; i++) if ((await ask(day(2))).status === 429) slow++;
check(slow > 0 && slow <= 12, `flood: ${slow} refused`);

console.log("Board failures", failed);
process.exit(failed ? 1 : 0);
