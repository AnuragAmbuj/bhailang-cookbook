# 05 — Concurrent HTTP server

A static-file and JSON-route HTTP/1.1 server. Each connection is handled in a
forked child. The parent reaps finished children with `wait4(WNOHANG)`.

## Run

```bash
make
../../build/05_http_server 8080 projects/05_http_server/www
# or, from this directory:
../../build/05_http_server 8080 www
```

## Routes

| Method | Path | Response |
|--------|------|----------|
| GET | `/` | `www/index.html` |
| GET | `/health` | `{"status":"ok","service":"bhailang-http-server","pid":...}` |
| GET | `/echo?msg=...` | `{"echo":"..."}` with percent and `+` decoding |
| POST | `/echo` | request body as `text/plain` |
| GET | `/request` | method, path, query, and body length as JSON |
| GET | `/redirect` | `302 Found`, `Location: /health` |
| GET | `/static/<path>` | file from the document root |
| GET | `/<path>` | file from the document root |

Unknown files return HTML 404. Paths containing `..` are rejected before
touching the filesystem.

## Architecture

- `read_request` loops over `conn.lo` until `\r\n\r\n`, then reads
  `Content-Length` bytes of body. Requests are capped at 1 MiB.
- `handle` logs `[pid] METHOD target status` after responding.
- `serve_file` returns the status it sent, so access logs do not claim 200 for
  a 404.
- `fork` per connection; the child closes the listener, handles one request,
  closes the client socket, and exits. The parent closes its copy of the client
  socket immediately.
- The accept loop calls `wait4(-1, 0, WNOHANG, 0)` before each accept to prevent
  zombies. `EINTR` is retried.

## Test it

```bash
../../build/04_http_client http://127.0.0.1:8080/health
for i in $(seq 1 20); do
  ../../build/04_http_client http://127.0.0.1:8080/health &
done
wait
```

## Limits

- One request per TCP connection; no keep-alive.
- No TLS, no compression, no range requests.
- Fork per connection is simple but expensive at very high connection rates.
- No configurable MIME table beyond the common suffixes in `content_type`.
