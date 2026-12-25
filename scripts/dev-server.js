import http from "node:http";
import worker from "../src/index.js";

const port = Number(process.env.PORT || 8787);

const server = http.createServer(async (req, res) => {
  try {
    const url = `http://127.0.0.1:${port}${req.url || "/"}`;
    const headers = new Headers();
    for (const [key, value] of Object.entries(req.headers)) {
      if (typeof value === "string") headers.set(key, value);
    }
    const request = new Request(url, { method: req.method, headers });
    const response = await worker.fetch(request, {}, { waitUntil() {} });
    res.writeHead(response.status, Object.fromEntries(response.headers));
    if (req.method === "HEAD") {
      res.end();
      return;
    }
    res.end(Buffer.from(await response.arrayBuffer()));
  } catch (error) {
    res.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
    res.end(String(error?.stack || error));
  }
});

server.listen(port, "127.0.0.1", () => {
  console.log(`Roku Ready running at http://127.0.0.1:${port}`);
});
