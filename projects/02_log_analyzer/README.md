# 02 — Log analyzer

Reads an access log, aggregates levels and status classes, ranks paths, and
optionally writes the report to a file.

## Run

```bash
make
../../build/02_log_analyzer projects/02_log_analyzer/sample.log --top 3
../../build/02_log_analyzer sample.log --top 10 --out report.txt
```

## Input format

Records are single-space delimited:

```
LEVEL CLIENT METHOD PATH STATUS
INFO 10.0.0.1 GET /api/users 200
```

Blank lines are ignored. Malformed records still count toward the line total;
missing fields become empty or zero.

## Output

```
bhailang log analyzer
file:  projects/02_log_analyzer/sample.log
lines: 7  bytes: 236
levels: DEBUG=1 INFO=3 WARN=1 ERROR=2 OTHER=0
status: 2xx=5 3xx=0 4xx=1 5xx=1 other=0
top paths:
  /api/users  2
  /api/orders  2
  /health  2
```

## Implementation notes

- Lines are found by scanning bytes for `\n`, then sliced with `paath.kaato`.
- `field()` splits a line without allocating an array.
- Unique paths live in a `ShabdSoochi`; counts live in a parallel `IntSoochi`;
  `naksha.shabd_int_naksha` maps path to index. This is the map-plus-list pattern
  needed because Bhailang hash maps cannot be iterated.
- Top paths are selection-sorted in place, then the report is built in a buffer.

## Options

```
--top N        number of paths to print (default 5; 0 or negative means all)
--out FILE     also write the report to FILE
```
