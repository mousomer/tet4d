// Serves an application with node:http. Any other host only needs app.fetch.
import {createServer} from "node:http";

export function serve(app, port, host = "127.0.0.1") {
  async function answer(incoming, outgoing) {
    const chunks = [];
    let size = 0;
    for await (const chunk of incoming) if ((size += chunk.length) <= 2 ** 21) chunks.push(chunk);
    // An oversized body arrives incomplete, so the application refuses it as malformed.
    const body = chunks.length && !["GET", "HEAD"].includes(incoming.method) ? Buffer.concat(chunks) : undefined;
    const headers = Object.entries(incoming.headers).filter(([, value]) => typeof value === "string");
    const response = await app.fetch(new Request("http://" + host + incoming.url, {method: incoming.method, headers, body}));
    outgoing.writeHead(response.status, Object.fromEntries(response.headers));
    outgoing.end(Buffer.from(await response.arrayBuffer()));
  }
  // One request must never end the process. A client that left gets no answer.
  const server = createServer((incoming, outgoing) => answer(incoming, outgoing).catch(error => {
    if (error.code === "ECONNRESET" || outgoing.headersSent) return outgoing.destroy();
    console.error(JSON.stringify({step: "host", fault: error.name}));
    outgoing.writeHead(503, {"Content-Type": "application/json", "Cache-Control": "no-store"});
    outgoing.end('{"error":"unavailable"}');
  }));
  return new Promise(resolve => server.listen(port, host, () => resolve(server)));
}
