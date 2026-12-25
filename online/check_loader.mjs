// The page must start whether a host sends the packed engine file untouched or
// has already unpacked it, as itch.io does. Run after tools/build_web.sh.
import fs from "node:fs";
import http from "node:http";
import vm from "node:vm";
import zlib from "node:zlib";

const page = fs.readFileSync("build/web/index.html", "utf8");
const script = page.match(/<script>([\s\S]*?index\.wasm[\s\S]*?)<\/script>/)[1];
const packed = fs.readFileSync("build/web/index.wasm.pack");
const engine = zlib.gunzipSync(packed);
let failed = 0;
for (const unpacks of [false, true]) {
  const server = http.createServer((request, reply) => {
    reply.writeHead(200, unpacks ? { "Content-Encoding": "gzip" } : {});
    reply.end(packed);
  });
  await new Promise((done) => server.listen(0, "127.0.0.1", done));
  const base = `http://127.0.0.1:${server.address().port}/`;
  const window = { fetch: (url, init) => fetch(new URL(url, base), init) };
  vm.runInNewContext(script, { window, addEventListener() {}, Response, ReadableStream, DecompressionStream });
  const reply = await window.fetch("index.wasm");
  const same = Buffer.from(await reply.arrayBuffer()).equals(engine);
  if (!same || reply.headers.get("content-type") !== "application/wasm") failed++;
  console.log(unpacks ? "Host unpacks:" : "Host sends packed:", same ? "ok" : "FAILED");
  server.close();
}
console.log(`Loader failures ${failed}`);
process.exit(failed ? 1 : 0);
