// Relay rules, tested against a running Worker. Needs Node 22 or later.
//   npx wrangler dev --port 8787      then      node online/check_relay.mjs [ws://127.0.0.1:8787]
const base = process.argv[2] || "ws://127.0.0.1:8787";
const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ";
const code = () => Array.from({ length: 5 }, () => letters[Math.floor(Math.random() * 24)]).join("");
let failed = 0;
const check = (ok, what) => { if (!ok) { failed++; console.error("FAILED:", what); } };
const pause = (ms) => new Promise((r) => setTimeout(r, ms));
// Shared build machines can stall for a second, so wait for the event itself.
const arrives = async (test, what, ms = 10000) => {
  for (const stop = Date.now() + ms; !test() && Date.now() < stop; ) await pause(10);
  check(test(), what);
};
const closes = async (who, code, what) => {
  await arrives(() => who.closed, `${what} (still open)`);
  check(!who.closed || who.closed[0] === code, `${what} (closed with ${who.closed})`);
};

function join(room, role, v = "2") {
  const ws = new WebSocket(`${base}/api/room/${room}?role=${role}&v=${v}`);
  ws.binaryType = "arraybuffer";
  const me = { ws, notes: [], got: [], closed: null, id: 0 };
  ws.onmessage = ({ data }) => {
    if (typeof data === "string") {
      const note = JSON.parse(data);
      if (note.t === "welcome") me.id = note.id; else me.notes.push(note);
      return;
    }
    const view = new DataView(data);
    for (let at = 0; at < data.byteLength; ) {
      const size = view.getUint32(at + 4, true);
      me.got.push([view.getUint32(at, true), Buffer.from(data, at + 8, size).toString()]);
      at += 8 + size;
    }
  };
  ws.onclose = (e) => (me.closed = [e.code, e.reason]);
  return new Promise((done) => { const wait = setInterval(() => { if (me.id || me.closed) { clearInterval(wait); done(me); } }, 5); });
}
function frame(...records) {
  return Buffer.concat(records.map(([targets, text]) => {
    const body = Buffer.from(text), head = Buffer.alloc(5 + 4 * targets.length);
    head[0] = targets.length;
    targets.forEach((t, i) => head.writeUInt32LE(t, 1 + 4 * i));
    head.writeUInt32LE(body.length, 1 + 4 * targets.length);
    return Buffer.concat([head, body]);
  }));
}
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

const room = code();
check((await join(room, "guest")).closed?.[0] === 4002, "guest entered a room without a host");
check((await join(room, "host", "0")).closed?.[0] === 4004, "old version accepted");
const host = await join(room, "host");
check(host.id === 1, "host id");
check((await join(room, "host")).closed?.[0] === 4001, "second host accepted");
const guests = [];
for (let i = 0; i < 3; i++) guests.push(await join(room, "guest"));
const [a, b, c] = guests;
check(new Set(guests.map((g) => g.id)).size === 3 && guests.every((g) => g.id > 1), "guest ids");
check((await join(room, "guest")).closed?.[0] === 4003, "fifth player accepted");
await arrives(() => same(host.notes, guests.map((g) => ({ t: "join", id: g.id }))), "host was not told who joined");

host.ws.send(frame([[a.id, b.id, c.id], "all"], [[b.id], "only b"], [[a.id, 999], "a"]));
a.ws.send(frame([[1], "from a"], [[b.id], "sneaky"], [[1], "again"]));
await arrives(() => [a, b, host].every((m) => m.got.length >= 2) && c.got.length, "messages lost");
await pause(150); // Time for anything that should not have been sent.
check(same(a.got, [[1, "all"], [1, "a"]]) && same(b.got, [[1, "all"], [1, "only b"]]) && same(c.got, [[1, "all"]]), "delivery or order");
check(same(host.got, [[a.id, "from a"], [a.id, "again"]]), "guest to host");
host.ws.send(new Uint8Array(0));

c.ws.close();
await arrives(() => same(host.notes.at(-1), { t: "leave", id: c.id }), "host was not told who left");
b.ws.send(new Uint8Array([1, 1, 0, 0, 0, 255, 255, 255, 0, 7]));
await closes(b, 4006, "malformed frame tolerated");
const d = await join(room, "guest");
check(d.id > 1, "freed place not reusable");
for (let i = 0; i < 200; i++) d.ws.send(frame([[1], "flood"]));
await closes(d, 4006, "flood tolerated");
host.ws.close();
await closes(a, 4005, "guests were not told the host left");
check((await join(room, "guest")).closed?.[0] === 4002, "room outlived its host");

const site = base.replace(/^ws/, "http");
check((await fetch(`${site}/api/room/abc`)).status === 404, "bad code");
check((await fetch(`${site}/api/room/${room}`)).status === 426, "plain request");
check((await (await fetch(`${site}/api/health`)).json()).ok, "health");
console.log(failed ? `Relay failures ${failed}` : "Relay failures 0");
process.exit(failed ? 1 : 0);
