# Benchmark: cardinality-generator.num_users=5000

- Dataset: 100,000 rows (synthetic, seed 0), 2,509 heap pages
- Workload: 20 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 50 warm runs after 1 warm-up run(s) (at least 5, fewer than 50 once 2 s is spent)
- Index results exclude fetching the matching records from the heap
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-29T04:41:44+00:00 on commit cb7e52d, Python 3.12.10

## Correctness

80 of 80 query results match the sequential scan (and the workload's expected counts).
After 200 inserts, 60 results were checked again: 0 mismatches.

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 2.07 | 2,509 | 2,509 | 9.80 MB |
| bitmap-plain | 0.24 | 8,184 | 8,182 | 24.50 MB |
| bitmap-wah | 0.21 | 2,193 | 2,191 | 870.98 KB |
| bitmap-roaring | 0.21 | 2,182 | 2,180 | 740.84 KB |

## Inserts (200 rows)

The seqscan row is the heap insert alone; every index pays it too.

| method | ms / insert | page reads / insert | page writes / insert |
|---|---|---|---|
| seqscan | 0.020 | 0.005 | 0.03 |
| bitmap-plain | 0.087 | 0.98 | 0.98 |
| bitmap-wah | 0.337 | 0.39 | 0.39 |
| bitmap-roaring | 2.297 | 0.33 | 0.33 |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 55,934 measured, 55,929 estimated (+0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | point:uid | 20 | 50,180 | 50,180.0 | +0.0% | 100% |
| bitmap-plain | point:uid | 20 | 1,946 | 1,944.2 | +0.1% | 85% |
| bitmap-wah | point:uid | 20 | 1,906 | 1,904.2 | +0.1% | 85% |
| bitmap-roaring | point:uid | 20 | 1,902 | 1,900.2 | +0.1% | 85% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `point:uid`

| target sel. | actual sel. | seqscan | bitmap-plain | bitmap-wah | bitmap-roaring |
|---|---|---|---|---|---|
| 0.0001 | 0.0001 | 2,509.0 (243.74 / 254.68) | 14.4 (0.49 / 0.57) | 11.4 (0.10 / 0.12) | 11.4 (0.10 / 0.11) |
| 0.001 | 0.0009 | 2,509.0 (248.88 / 258.37) | 72.8 (0.71 / 1.28) | 69.8 (0.35 / 0.61) | 69.8 (0.30 / 0.39) |
| 0.010 | 0.0095 | 2,509.0 (297.72 / 325.57) | 151.0 (1.47 / 2.68) | 149.0 (1.39 / 2.43) | 148.0 (1.49 / 1.88) |
| 0.100 | 0.0865 | 2,509.0 (295.88 / 336.11) | 151.0 (6.71 / 9.92) | 151.0 (7.97 / 10.96) | 151.2 (7.40 / 10.02) |
