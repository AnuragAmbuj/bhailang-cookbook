# 07 — UDP metrics collector

A datagram collector with an embedded load generator. Shows UDP sockets,
datagram parsing, aggregation, and sorting.

## Run

Terminal 1:

```bash
make
../../build/07_udp_metrics collector 9999 6
```

Terminal 2:

```bash
../../build/07_udp_metrics sender 127.0.0.1 9999
# or send your own:
../../build/07_udp_metrics sender 127.0.0.1 9999 cpu=40 disk=90 cpu=60
```

## Datagram format

```
metric_name:integer_value
```

Examples: `requests:10`, `errors:2`, `latency_ms:120`.

## Collector output

```
udp collector on 0.0.0.0:9999 waiting for 6 datagrams
received 6 datagram(s), 3 metric(s)
metric           count      sum      avg
latency_ms 1 120 120
requests 3 22 7
errors 2 3 1
```

Metrics are sorted by sum, descending. Average is integer division.

## Modes

```
07_udp_metrics collector [port] [datagrams]   # default port 9999, count 6
07_udp_metrics sender    [host] [port] [name=value ...]
07_udp_metrics help
```

The collector exits after `datagrams` receives, or when a receive error or
socket timeout occurs. A waiting collector therefore stops cleanly instead of
spinning forever if the sender never arrives.

## Implementation notes

- `udp.bind` on the collector, `udp.client` on the sender.
- Aggregation uses the same map-plus-parallel-arrays pattern as the log
  analyzer: unique names, sums, and counts, with a hash map from name to index.
- `paath` is intentionally not imported; a local `Cut` struct and byte copy
  show how little machinery substring extraction needs.

## Limits

- Fire-and-forget: no acknowledgements, retries, or ordering.
- One datagram per metric sample; no batching format.
- Report is printed once at the end, not streamed.
