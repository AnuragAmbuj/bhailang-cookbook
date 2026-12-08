# Bhailang Cookbook

Nine complete, compilable projects written in **Serious Bhailang**, built with
the pure-assembly `bhaic` compiler. The goal is not to show toy syntax: it is to
find out what this language is actually good for by shipping programs that read
files, parse input, serve HTTP, persist state, and exchange UDP datagrams.

Every project is a normal `.bhai` program that compiles to a standalone static
Linux x86-64 executable. There is no interpreter, VM, libc, or runtime.

```bhai
hi bhai
    bol bhai "Bhai, server chal raha hai.";
bye bhai
```

## Quick start

Requirements: Linux x86-64, GNU binutils (`as`, `ld`), and the `bhaic`
compiler. This checkout was developed against the compiler at
`../../HerdrWorkspace/checkrubix/bhailang/bhaic`; that sibling path is the
default when `bhaic` is not on `PATH`.

```bash
make                    # build every project into build/
make test               # build + run 38 end-to-end checks
BHAIC=/path/to/bhaic make
```

Run a few:

```bash
./build/01_calculator "2 + 3 * 4" "2^10" "-3^2"
./build/03_json_lint --minify --text '{ "ok" : [ 1, 2 ] }'
./build/05_http_server 8080 projects/05_http_server/www
./build/04_http_client http://127.0.0.1:8080/health
```

`bhaic` uses fixed temporary file names, so the Makefile builds serially
(`.NOTPARALLEL`). Do not compile two programs in the same directory at once.

## The projects

| # | Project | What it demonstrates | Run it |
|---|---------|----------------------|--------|
| 01 | [`01_calculator`](projects/01_calculator) | Recursive descent, structs as parser state, methods, CLI args, error positions | `./build/01_calculator "(2+3)*4"` |
| 02 | [`02_log_analyzer`](projects/02_log_analyzer) | File I/O, line scanning, hash maps, parallel arrays, sorting, report writing | `./build/02_log_analyzer projects/02_log_analyzer/sample.log --top 3` |
| 03 | [`03_json_lint`](projects/03_json_lint) | Strict JSON validation, escapes/unicode, depth limits, minification | `./build/03_json_lint --minify doc.json` |
| 04 | [`04_http_client`](projects/04_http_client) | Raw TCP, HTTP/1.1 requests, response parsing, chunked bodies, redirects | `./build/04_http_client -i http://127.0.0.1:8080/health` |
| 05 | [`05_http_server`](projects/05_http_server) | Concurrent server, routing, static files, query decoding, fork + reap | `./build/05_http_server 8080 projects/05_http_server/www` |
| 06 | [`06_rest_todo`](projects/06_rest_todo) | REST CRUD, JSON in/out, file-backed persistence, monotonic IDs | `./build/06_rest_todo 8090 todos.db` |
| 07 | [`07_udp_metrics`](projects/07_udp_metrics) | UDP datagrams, metric aggregation, sorting, sender/collector modes | `./build/07_udp_metrics help` |
| 08 | [`08_csv_to_json`](projects/08_csv_to_json) | Quote-aware CSV tokenizer, JSON output, header handling, escaping | `./build/08_csv_to_json data.csv` |
| 09 | [`09_dns_stub`](projects/09_dns_stub) | Hand-built DNS packets, UDP query/response, name compression | `./build/09_dns_stub help` |

Projects 04 and 05 are designed to test each other: the client is the server's
first consumer, and the server is the client's first target. Project 06 shows
the opposite concurrency choice: a sequential accept loop, because every
request rewrites a shared file.

## What this language is actually good for

The cookbook is organized around use cases that fit Bhailang's real shape:
native, single-file, syscall-level tools with modest data structures.

### 1. Static single-binary system utilities

A `.bhai` program becomes one static ELF with no runtime install. That makes
Bhailang a good fit for:

- log triage and report generation (`02_log_analyzer`)
- config and document validation (`03_json_lint`)
- small migration, rename, or inspection tools
- init containers, health probes, and one-shot job images

This is the strongest use case: the deployment artifact is the program.

### 2. Network services and protocol tooling

The embedded `tcp`, `udp`, and `jaal` modules expose sockets directly, so the
language can implement:

- HTTP services and admin APIs (`05_http_server`, `06_rest_todo`)
- HTTP clients, probes, and smoke tests (`04_http_client`)
- UDP metrics sinks and datagram workers (`07_udp_metrics`)
- custom line protocols, echo servers, and load generators
- small proxies or gateways, as long as plain TCP is enough

It is a credible language for internal services where "one static binary that
starts instantly" matters more than framework ergonomics.

### 3. Data pipelines without a runtime

`io`, `paath`, `soochi`, `naksha`, `samuh`, and `katara` cover the common
shape of host-side data plumbing: read a file, split records, aggregate into
maps and arrays, sort, write a report. That covers cron jobs, build steps,
artifact checks, and log summarizers.

### 4. Teaching compilers and systems programming

Bhailang is unusually good for a course or workshop:

- the compiler is itself pure x86-64 assembly
- generated programs use Linux syscalls directly
- the value model, arenas, and inline structs are visible and explicit
- Hinglish keywords lower the lexical barrier for new programmers
- a recursive-descent parser fits comfortably in one file (`01`, `03`)

### 5. Deterministic, auditable services

A static executable with no package manager and no dynamic dependencies is
easy to ship, hash, and audit. For a regulated or minimal host, that property
can matter more than ecosystem size.

### 6. Where it is not the right tool

Be honest about the edges:

- no TLS or DNS resolver in the standard library, so public HTTPS clients and
  hostname-based services need external help
- no threads; concurrency is `fork`, and shared state needs files or IPC
- no closures, globals visible inside functions, or mutual recursion
- no general-purpose arrays; dynamic data goes through the collection modules
- structs are value types with a 256-byte limit, and JSON trees cannot be
  recursive structs (the linter walks without building a tree)
- strings are immutable; builders use buffers
- the compiler caps source at 1 MiB, 65,536 tokens, 256 functions, and 4 MiB of
  generated assembly

That rules out large web apps, heavy JSON transformations, and
high-connection-count concurrent services. It does not rule out focused tools.

## Language constraints we worked within

Serious Bhailang is a small language, and these constraints shaped every
project in this cookbook:

- **No mutual recursion.** A function must be declared before its first call,
  so grammars use one self-recursive method (see `01`, `03`).
- **No closures and no function-visible globals.** State is passed explicitly,
  usually through a value struct (`khud`).
- **Structs are value types with a 256-byte limit** and cannot hold buffers or
  protocols; JSON is validated by walking, not by building a tree.
- **Hash maps cannot be iterated.** Aggregation uses a map plus parallel
  `ShabdSoochi` / `IntSoochi` arrays.
- **Strings are immutable;** builders use `buf_*`.
- **No TLS or DNS** in the standard library; HTTP is plain TCP over IPv4.
- **No threads;** concurrency is `fork`, with children reaped via
  `wait4(WNOHANG)`.
- **Compiler caps:** source ≤ 1 MiB, ≤ 65,536 tokens, ≤ 256 functions, ≤ 4 MiB
  generated assembly.
- **`bhaic` uses fixed temp filenames**, so builds must be serial.

## Patterns worth stealing

These recur across the projects and are the practical "cookbook" part.

### Parser state as a value struct

```bhai
dhancha bhai Parser {
    src: shabd;
    pos: i64;
    err: shabd;
}
```

Methods mutate `khud.pos` through direct receiver calls. One self-recursive
method handles the whole grammar, which avoids Bhailang's rule that a function
must be declared before its first call (mutual recursion is not available).

### Buffers as string builders

`buf_new(0)` plus `buf_push` and `buf_to_str` is the idiomatic append path.
Passing a buffer to a helper works because the underlying storage is shared,
even though the value is copied.

### Hash map + parallel arrays

Hash maps cannot be iterated. The pattern in `02` and `07` is:

- `ShabdSoochi` for unique names,
- `IntSoochi` for counts/sums,
- `naksha.shabd_int_naksha` mapping a name to its array index.

That gives O(1) updates and a sortable list without map iteration.

### File-backed state and monotonic IDs

`06_rest_todo` stores `id|done|title` lines and rewrites the file on mutation.
A `.seq` sidecar records the next ID so deleting the newest todo does not cause
ID reuse. The server is sequential on purpose: no write races.

### Sequential vs forked servers

- Fork per connection (`05`) when requests are independent and mostly I/O.
- Stay sequential (`06`) when every request mutates shared durable state.

The server reaps children with `wait4(WNOHANG)` on each accept iteration.

## Testing

`make test` builds all seven projects and runs 38 checks covering:

- arithmetic precedence, right-associative `^`, and runtime guards
- log aggregation and report files
- JSON validity, exact minification, and error exits
- HTTP health, static files, query decoding, POST echo, redirects, traversal
  rejection, and 10 concurrent clients
- todo create/read/update/delete and persistence across a server restart
- UDP aggregation and descending output

The suite starts real servers on loopback ports `19951`-`19953` and cleans up
its processes and temporary database on exit.

## Repository layout

```
.
├── Makefile                 # serial build of every project
├── run-tests.sh             # end-to-end suite
├── projects/
│   ├── 01_calculator/
│   ├── 02_log_analyzer/
│   ├── 03_json_lint/
│   ├── 04_http_client/
│   ├── 05_http_server/      # main.bhai + www/ document root
│   ├── 06_rest_todo/
│   └── 07_udp_metrics/
└── build/                   # generated binaries (not committed)
```

## Ideas for the next cookbook pass

- a DNS stub client over UDP (build the packet by hand)
- a Unix-domain-socket supervisor using raw `syscall`
- a CSV-to-JSON converter with a quote-aware tokenizer
- a small key-value store with a text protocol and fsync
- a static site generator using `03_json_lint` conventions
- an arena-based arena benchmark to measure allocation tradeoffs

## License

This cookbook follows the license of the Bhailang compiler checkout it targets;
none is declared in the compiler repository at the time of writing.
