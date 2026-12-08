# 04 — HTTP/1.1 client

A raw-socket HTTP client written entirely in Bhailang.

## Run

```bash
make
../../build/04_http_client http://127.0.0.1:8080/health
../../build/04_http_client -i http://127.0.0.1:8080/
../../build/04_http_client -X POST -d '{"title":"ship it"}' http://127.0.0.1:8090/todos
../../build/04_http_client -o body.bin http://127.0.0.1:8080/static/notes.txt
```

## Options

```
-X, --method METHOD     request method (default GET)
-d, --data DATA         body; adds Content-Type: application/json and Content-Length
-H, --header LINE       extra raw header line
-o, --output FILE       write the response body to FILE
-i, --include           print response headers first
    --timeout MS        socket timeout (default 5000)
    --max-redirects N   default 5
```

## Behavior

1. Parses `http://host[:port][/path]`.
2. Connects with `tcp.connect`, sets a timeout, and sends `Connection: close`.
3. Reads until the peer closes, up to 4 MiB.
4. Parses the status line and headers, decodes `Transfer-Encoding: chunked`,
   and follows `3xx` redirects (up to the limit). `303`, and `301`/`302` after
   a POST, switch the request to GET and drop the body.
5. Prints the body, or writes it to `-o`.

## Example

```console
$ ../../build/04_http_client -i http://127.0.0.1:8080/health
HTTP/1.1 200 OK
Server: bhailang-http/1.0
Content-Type: application/json
Content-Length: 61
Connection: close

{"status":"ok","service":"bhailang-http-server","pid":1234}
```

(Real output keeps the CRLF bytes from the wire; terminals usually hide them.)

## Limits

- Plain HTTP and IPv4 literals only; there is no DNS resolver and no TLS.
- Request bodies are in-memory strings; no file upload streaming.
- Not a general-purpose `curl`: no auth helpers, cookies, proxies, or HTTP/2.
