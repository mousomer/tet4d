// Serves an application with node:http. Any other host only needs app.fetch.
import {createServer} from "node:http";

export function serve(app, port, host = "127.0.0.1") {
  const server = createServer(async (incoming, outgoing) => {
    const chunks = [];
    let size = 0;
    for await (const chunk of incoming) if ((size += chunk.length) <= 2 ** 21) chunks.push(chunk);
    // An oversized body arrives incomplete, so the application refuses it as malformed.
    const body = chunks.length && !["GET", "HEAD"].includes(incoming.method) ? Buffer.concat(chunks) : undefined;
    const headers = Object.entries(incoming.headers).filter(([, value]) => typeof value === "string");
    const response = await app.fetch(new Request("http://" + host + incoming.url, {method: incoming.method, headers, body}));
    outgoing.writeHead(response.status, Object.fromEntries(response.headers));
    outgoing.end(Buffer.from(await response.arrayBuffer()));
  });
  return new Promise(resolve => server.listen(port, host, () => resolve(server)));
}
