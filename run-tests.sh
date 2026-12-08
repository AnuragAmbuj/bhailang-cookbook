#!/usr/bin/env bash
# End-to-end cookbook tests. Builds every project, then exercises each one.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

BHAIC="${BHAIC:-$(command -v bhaic || echo ../../HerdrWorkspace/checkrubix/bhailang/bhaic)}"
if [ ! -x "$BHAIC" ]; then
  echo "error: bhaic not found at '$BHAIC'" >&2
  echo "set BHAIC=/path/to/bhaic or put it on PATH" >&2
  exit 2
fi

make -s all BHAIC="$BHAIC"

BIN="$ROOT/build"
TMP="$(mktemp -d)"
PIDS=""
cleanup() {
  for p in $PIDS; do kill "$p" 2>/dev/null || true; done
  rm -rf "$TMP"
}
trap cleanup EXIT

pass=0
fail=0
ok() { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() {
  fail=$((fail + 1))
  printf 'FAIL %s\n' "$1"
  [ $# -gt 1 ] && printf '%s\n' "$2" | sed 's/^/     /'
  return 0
}

expect_eq() { # name expected actual
  if [ "$3" = "$2" ]; then ok "$1"; else bad "$1" "expected: $2"$'\n'"actual:   $3"; fi
}
expect_contains() { # name needle haystack
  case "$3" in *"$2"*) ok "$1" ;; *) bad "$1" "missing: $2"$'\n'"in: $3" ;; esac
}
expect_absent() { # name needle haystack
  case "$3" in *"$2"*) bad "$1" "unexpected: $2" ;; *) ok "$1" ;; esac
}
expect_status() { # name expected actual
  if [ "$3" -eq "$2" ]; then ok "$1"; else bad "$1" "expected exit $2, got $3"; fi
}

wait_http() { # url
  local i
  for i in $(seq 1 50); do
    if "$BIN/04_http_client" "$1" >/dev/null 2>&1; then return 0; fi
    sleep 0.1
  done
  return 1
}

# ---------------------------------------------------------------- 01
echo "== 01_calculator"
out=$("$BIN/01_calculator" "2 + 3 * 4" "(2+3)*4" "2^10" "-3^2" "2^3^2" "10/3" "10%3")
expect_eq "calculator precedence" \
  $'2 + 3 * 4 = 14\n(2+3)*4 = 20\n2^10 = 1024\n-3^2 = -9\n2^3^2 = 512\n10/3 = 3\n10%3 = 1' "$out"
set +e
err=$("$BIN/01_calculator" "1/0" 2>&1); st=$?
set -e
expect_status "calculator division by zero exit" 1 "$st"
expect_contains "calculator division by zero message" "division by zero" "$err"
set +e
"$BIN/01_calculator" "2+" >/dev/null 2>&1; st=$?
set -e
expect_status "calculator syntax error exit" 1 "$st"

# ---------------------------------------------------------------- 02
echo "== 02_log_analyzer"
out=$("$BIN/02_log_analyzer" projects/02_log_analyzer/sample.log --top 3 --out "$TMP/report.txt")
expect_contains "log line count" "lines: 7" "$out"
expect_contains "log level counts" "DEBUG=1 INFO=3 WARN=1 ERROR=2" "$out"
expect_contains "log status classes" "2xx=5 3xx=0 4xx=1 5xx=1" "$out"
expect_contains "log top path" "/api/users  2" "$out"
expect_contains "log report file" "wrote" "$out"
[ -s "$TMP/report.txt" ] && ok "log report exists" || bad "log report exists"

# ---------------------------------------------------------------- 03
echo "== 03_json_lint"
out=$("$BIN/03_json_lint" --text '{"ok": true, "items": [1, 2.5, -3e2, null]}')
expect_contains "json validates" "valid:" "$out"
out=$("$BIN/03_json_lint" --minify --text '{ "a" : [ 1, 2 ], "b" : { "c" : "x y" } }')
expect_eq "json minify" '{"a":[1,2],"b":{"c":"x y"}}' "$out"
set +e
out=$("$BIN/03_json_lint" --text '{"a":1,}' 2>&1); st=$?
set -e
expect_status "json trailing comma exit" 1 "$st"
expect_contains "json trailing comma message" "expected string key" "$out"
set +e
out=$("$BIN/03_json_lint" --text '"\x"' 2>&1); st=$?
set -e
expect_status "json bad escape exit" 1 "$st"
expect_contains "json bad escape message" "invalid escape" "$out"

# ---------------------------------------------------------------- 04 + 05
echo "== 05_http_server / 04_http_client"
PORT=19951
"$BIN/05_http_server" "$PORT" projects/05_http_server/www >"$TMP/server.log" 2>&1 &
SERVER_PID=$!
PIDS="$PIDS $SERVER_PID"
if wait_http "http://127.0.0.1:$PORT/health"; then ok "server readiness"; else bad "server readiness"; fi

out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/health")
expect_contains "server health" '"status":"ok"' "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/")
expect_contains "server index" "Bhailang HTTP Server" "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/echo?msg=namaste%20bhai%21")
expect_eq "server query decode" '{"echo":"namaste bhai!"}' "$out"
out=$("$BIN/04_http_client" -X POST -d 'hello server' "http://127.0.0.1:$PORT/echo")
expect_eq "server post echo" "hello server" "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/static/notes.txt")
expect_contains "server static file" "Bhailang HTTP server notes" "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/redirect")
expect_contains "client follows redirect" '"status":"ok"' "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/../Makefile")
expect_contains "server blocks traversal" "404 Not Found" "$out"

CLIENTS=""
for i in $(seq 1 10); do
  "$BIN/04_http_client" "http://127.0.0.1:$PORT/health" >"$TMP/c$i" 2>&1 &
  CLIENTS="$CLIENTS $!"
done
for c in $CLIENTS; do wait "$c"; done
n=$(grep -l '"status":"ok"' "$TMP"/c* 2>/dev/null | wc -l | tr -d ' ')
expect_eq "server concurrent requests" "10" "$n"

kill "$SERVER_PID" 2>/dev/null || true
expect_contains "server access log" "GET /health 200" "$(cat "$TMP/server.log")"

# ---------------------------------------------------------------- 06
echo "== 06_rest_todo"
PORT=19952
DB="$TMP/todos.db"
"$BIN/06_rest_todo" "$PORT" "$DB" >"$TMP/todo.log" 2>&1 &
TODO_PID=$!
PIDS="$PIDS $TODO_PID"
if wait_http "http://127.0.0.1:$PORT/health"; then ok "todo readiness"; else bad "todo readiness"; fi

out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/todos")
expect_eq "todo starts empty" "[]" "$out"
out=$("$BIN/04_http_client" -X POST -d '{"title":"write cookbook"}' "http://127.0.0.1:$PORT/todos")
expect_eq "todo create" '{"id":1,"done":false,"title":"write cookbook"}' "$out"
out=$("$BIN/04_http_client" -X PUT -d '{"done":true}' "http://127.0.0.1:$PORT/todos/1")
expect_contains "todo set done" '"done":true' "$out"
out=$("$BIN/04_http_client" "http://127.0.0.1:$PORT/todos/1")
expect_contains "todo read one" '"title":"write cookbook"' "$out"
out=$("$BIN/04_http_client" -X DELETE "http://127.0.0.1:$PORT/todos/1")
expect_contains "todo delete" "status: 204" "$out"

kill "$TODO_PID" 2>/dev/null || true
sleep 0.3
"$BIN/06_rest_todo" "$PORT" "$DB" >"$TMP/todo2.log" 2>&1 &
TODO_PID=$!
PIDS="$PIDS $TODO_PID"
if wait_http "http://127.0.0.1:$PORT/health"; then ok "todo restart readiness"; else bad "todo restart readiness"; fi
out=$("$BIN/04_http_client" -X POST -d '{"title":"persist me"}' "http://127.0.0.1:$PORT/todos")
expect_contains "todo create after restart" '"id":2' "$out"
expect_contains "todo database file" "2|0|persist me" "$(cat "$DB")"

# ---------------------------------------------------------------- 07
echo "== 07_udp_metrics"
PORT=19953
timeout 6 "$BIN/07_udp_metrics" collector "$PORT" 3 >"$TMP/udp.log" 2>&1 &
UDP_PID=$!
PIDS="$PIDS $UDP_PID"
sleep 0.4
"$BIN/07_udp_metrics" sender 127.0.0.1 "$PORT" cpu=40 disk=90 cpu=60 >"$TMP/udp-send.log" 2>&1
wait "$UDP_PID" 2>/dev/null || true
out=$(cat "$TMP/udp.log")
expect_contains "udp datagram count" "received 3 datagram" "$out"
expect_contains "udp aggregation" "cpu 2 100 50" "$out"
expect_contains "udp sort descending" "disk 1 90 90" "$out"

# ---------------------------------------------------------------- 08
echo "== 08_csv_to_json"
printf 'name,age\nAlice,30\nBob,25\n' > "$TMP/data.csv"
out=$("$BIN/08_csv_to_json" "$TMP/data.csv")
expect_contains "csv header object" '"name":"Alice","age":30' "$out"
out=$("$BIN/08_csv_to_json" --no-header --compact "$TMP/data.csv")
expect_contains "csv no-header arrays" '[["name","age"],["Alice",30],["Bob",25]]' "$out"
printf 'a,b\n1,"has, comma and ""q"""\n' > "$TMP/q.csv"
out=$("$BIN/08_csv_to_json" "$TMP/q.csv")
expect_contains "csv quoted field" '"has, comma and \"q\""' "$out"
out=$("$BIN/08_csv_to_json" --text 'x,y\n')
expect_eq "csv empty data rows" '[]' "$out"

# ---------------------------------------------------------------- 09
echo "== 09_dns_stub"
PORT=19954
"$BIN/09_dns_stub" server "$PORT" 1 >"$TMP/dns.log" 2>&1 &
DNS_PID=$!
PIDS="$PIDS $DNS_PID"
sleep 0.3
out=$("$BIN/09_dns_stub" client 127.0.0.1 "$PORT" example.com)
expect_contains "dns resolves" 'example.com -> 192.0.2.55' "$out"
wait "$DNS_PID" 2>/dev/null || true

# ---------------------------------------------------------------- summary
echo
echo "passed: $pass  failed: $fail"
if [ "$fail" -ne 0 ]; then
  exit 1
fi
