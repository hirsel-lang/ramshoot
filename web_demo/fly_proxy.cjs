// Local stand-in for Fly Proxy in front of server_app and the site app, for browser_test.cjs and
// arena_test.cjs. Each request goes to server_app first and is replayed to the site when the
// reply carries fly-replay, as on ramshoot.hirsel.ai. WebSocket upgrades go to server_app.
// node web_demo/fly_proxy.cjs PORT SERVER_URL SITE_URL [TLS_CERT TLS_KEY]
const fs = require('node:fs');
const http = require('node:http');
const https = require('node:https');
const net = require('node:net');

const [port, game, site, cert, key] = process.argv.slice(2);
if (!port || !game || !site) throw Error('supply PORT SERVER_URL SITE_URL [TLS_CERT TLS_KEY]');

function forward(req, res, body, target, replayable) {
  const out = http.request(
    new URL(req.url, target),
    { method: req.method, headers: req.headers },
    (reply) => {
      if (replayable && reply.headers['fly-replay']) {
        reply.resume();
        return forward(req, res, body, site, false);
      }
      res.writeHead(reply.statusCode, reply.headers);
      reply.pipe(res);
    },
  );
  out.on('error', (error) => {
    res.writeHead(502);
    res.end(String(error));
  });
  out.end(body);
}

function handle(req, res) {
  const chunks = [];
  req.on('data', (chunk) => chunks.push(chunk));
  req.on('end', () => forward(req, res, Buffer.concat(chunks), game, true));
}

const server = cert ? https.createServer({ cert: fs.readFileSync(cert), key: fs.readFileSync(key) }, handle) : http.createServer(handle);
server.on('upgrade', (req, socket, head) => {
  const target = new URL(game);
  const upstream = net.connect(+target.port, target.hostname, () => {
    const lines = [`${req.method} ${req.url} HTTP/1.1`];
    for (let i = 0; i < req.rawHeaders.length; i += 2)
      lines.push(`${req.rawHeaders[i]}: ${req.rawHeaders[i + 1]}`);
    upstream.write(lines.join('\r\n') + '\r\n\r\n');
    upstream.write(head);
    socket.pipe(upstream).pipe(socket);
  });
  upstream.on('error', () => socket.destroy());
  socket.on('error', () => upstream.destroy());
});
server.listen(+port, '127.0.0.1');
