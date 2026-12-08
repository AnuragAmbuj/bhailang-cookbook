# 06 — Persistent REST todo API

A complete CRUD JSON API with file-backed state.

## Run

```bash
make
../../build/06_rest_todo 8090 todos.db
```

## Endpoints

| Method | Path | Body | Result |
|--------|------|------|--------|
| GET | `/todos` | — | JSON array of todos |
| POST | `/todos` | `{"title":"..."}` | `201` + created todo |
| GET | `/todos/<id>` | — | one todo or 404 |
| PUT | `/todos/<id>` | `{"done":true\|false}` | updated todo |
| PUT | `/todos/<id>/done` | — | mark done |
| DELETE | `/todos/<id>` | — | `204` |
| GET | `/health` | — | status + current list |
| GET | `/` | — | plain-text usage |

## Example

```console
$ ../../build/04_http_client -X POST -d '{"title":"write cookbook"}' \
    http://127.0.0.1:8090/todos
{"id":1,"done":false,"title":"write cookbook"}

$ ../../build/04_http_client -X PUT -d '{"done":true}' \
    http://127.0.0.1:8090/todos/1
{"id":1,"done":true,"title":"write cookbook"}

$ ../../build/04_http_client http://127.0.0.1:8090/todos
[{"id":1,"done":true,"title":"write cookbook"}]
```

## Storage

Each todo is one line:

```
id|done|title
1|1|write cookbook
```

The database is rewritten on every mutation. A sidecar `todos.db.seq` stores
the next ID, so deleting the newest todo does not cause ID reuse.

Titles are stripped of `|`, CR, and LF before storage. This is a line format,
not an escaping format; keep titles simple.

## Why sequential?

The server handles one connection at a time. Every mutation rewrites the whole
database, so a forked server would need file locking or per-worker stores.
Sequential handling is the honest, race-free choice for a text-file store. See
`05_http_server` for the forked model.

## Limits

- Request JSON is parsed with a small field extractor, not the full linter.
- No pagination, filtering, due dates, or user accounts.
- Whole-file rewrites are O(n); fine for hundreds of todos, not millions.
- No authentication; do not expose it to an untrusted network.
