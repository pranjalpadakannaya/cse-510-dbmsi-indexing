# Benchmark: cardinality-generator.num_users=10

- Dataset: 100,000 rows (synthetic, seed 0), 2,509 heap pages
- Workload: 20 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 50 warm runs after 1 warm-up run(s) (at least 5, fewer than 50 once 2 s is spent)
- Index results exclude fetching the matching records from the heap
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-29T04:41:48+00:00 on commit cb7e52d, Python 3.12.10

## Correctness

80 of 80 query results match the sequential scan (and the workload's expected counts).
After 200 inserts, 60 results were checked again: 0 mismatches.

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 2.10 | 2,509 | 2,509 | 9.80 MB |
| bitmap-plain | 0.14 | 189 | 189 | 710.11 KB |
| bitmap-wah | 0.15 | 182 | 182 | 698.05 KB |
| bitmap-roaring | 0.18 | 177 | 177 | 678.69 KB |

## Inserts (200 rows)

The seqscan row is the heap insert alone; every index pays it too.

| method | ms / insert | page reads / insert | page writes / insert |
|---|---|---|---|
| seqscan | 0.020 | 0.005 | 0.03 |
| bitmap-plain | 0.053 | 0.20 | 0.20 |
| bitmap-wah | 0.366 | 0.17 | 0.17 |
| bitmap-roaring | 3.542 | 0.14 | 0.14 |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 59,169 measured, 59,169 estimated (+0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | point:uid | 20 | 50,180 | 50,180.0 | +0.0% | 100% |
| bitmap-plain | point:uid | 20 | 3,020 | 3,020.0 | +0.0% | 100% |
| bitmap-wah | point:uid | 20 | 2,994 | 2,994.0 | +0.0% | 100% |
| bitmap-roaring | point:uid | 20 | 2,975 | 2,975.0 | +0.0% | 100% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `point:uid`

| target sel. | actual sel. | seqscan | bitmap-plain | bitmap-wah | bitmap-roaring |
|---|---|---|---|---|---|
| 0.0001 | 0.0163 | 2,509.0 (239.55 / 257.48) | 151.0 (1.80 / 3.07) | 149.2 (1.83 / 2.68) | 148.0 (1.34 / 1.88) |
| 0.001 | 0.0168 | 2,509.0 (294.60 / 324.72) | 151.0 (1.94 / 2.65) | 149.4 (2.19 / 3.40) | 148.0 (1.47 / 2.47) |
| 0.010 | 0.0163 | 2,509.0 (300.56 / 322.49) | 151.0 (1.82 / 3.40) | 149.2 (1.91 / 3.39) | 148.0 (1.35 / 2.48) |
| 0.100 | 0.0978 | 2,509.0 (304.31 / 343.37) | 151.0 (6.95 / 25.11) | 151.0 (9.87 / 40.65) | 151.0 (7.30 / 26.14) |
