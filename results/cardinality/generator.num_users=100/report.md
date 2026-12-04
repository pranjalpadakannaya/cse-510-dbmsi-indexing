# Benchmark: cardinality-generator.num_users=100

- Dataset: 100,000 rows (synthetic, seed 0), 2,509 heap pages
- Workload: 20 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 50 warm runs after 1 warm-up run(s) (at least 5, fewer than 50 once 2 s is spent)
- Index results exclude fetching the matching records from the heap
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-29T04:41:46+00:00 on commit cb7e52d, Python 3.12.10

## Correctness

80 of 80 query results match the sequential scan (and the workload's expected counts).
After 200 inserts, 60 results were checked again: 0 mismatches.

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 2.12 | 2,509 | 2,509 | 9.80 MB |
| bitmap-plain | 0.15 | 551 | 549 | 1.77 MB |
| bitmap-wah | 0.17 | 280 | 278 | 813.58 KB |
| bitmap-roaring | 0.19 | 267 | 265 | 705.70 KB |

## Inserts (200 rows)

The seqscan row is the heap insert alone; every index pays it too.

| method | ms / insert | page reads / insert | page writes / insert |
|---|---|---|---|
| seqscan | 0.020 | 0.005 | 0.03 |
| bitmap-plain | 0.101 | 0.67 | 0.67 |
| bitmap-wah | 0.365 | 0.32 | 0.32 |
| bitmap-roaring | 2.496 | 0.25 | 0.25 |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 56,319 measured, 56,282 estimated (+0.1%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | point:uid | 20 | 50,180 | 50,180.0 | +0.0% | 100% |
| bitmap-plain | point:uid | 20 | 2,074 | 2,061.6 | +0.6% | 90% |
| bitmap-wah | point:uid | 20 | 2,034 | 2,021.6 | +0.6% | 90% |
| bitmap-roaring | point:uid | 20 | 2,031 | 2,018.6 | +0.6% | 90% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `point:uid`

| target sel. | actual sel. | seqscan | bitmap-plain | bitmap-wah | bitmap-roaring |
|---|---|---|---|---|---|
| 0.0001 | 0.0003 | 2,509.0 (246.99 / 258.44) | 33.0 (0.54 / 0.67) | 30.0 (0.17 / 0.21) | 30.0 (0.16 / 0.20) |
| 0.001 | 0.0010 | 2,509.0 (244.80 / 262.71) | 80.2 (0.71 / 1.12) | 77.2 (0.37 / 0.46) | 77.2 (0.34 / 0.51) |
| 0.010 | 0.0094 | 2,509.0 (291.68 / 330.07) | 150.6 (1.44 / 1.82) | 148.6 (1.55 / 2.39) | 147.6 (1.01 / 1.73) |
| 0.100 | 0.1060 | 2,509.0 (297.00 / 330.58) | 151.0 (7.57 / 10.67) | 151.0 (8.72 / 12.48) | 151.4 (7.34 / 26.83) |
