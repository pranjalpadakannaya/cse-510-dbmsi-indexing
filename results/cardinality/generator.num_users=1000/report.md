# Benchmark: cardinality-generator.num_users=1000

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
| seqscan | 2.11 | 2,509 | 2,509 | 9.80 MB |
| bitmap-plain | 0.20 | 3,831 | 3,829 | 11.53 MB |
| bitmap-wah | 0.19 | 1,101 | 1,099 | 854.04 KB |
| bitmap-roaring | 0.19 | 1,090 | 1,088 | 725.04 KB |

## Inserts (200 rows)

The seqscan row is the heap insert alone; every index pays it too.

| method | ms / insert | page reads / insert | page writes / insert |
|---|---|---|---|
| seqscan | 0.020 | 0.005 | 0.03 |
| bitmap-plain | 0.074 | 0.89 | 0.89 |
| bitmap-wah | 0.291 | 0.36 | 0.36 |
| bitmap-roaring | 2.141 | 0.30 | 0.30 |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 56,044 measured, 56,047 estimated (-0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | point:uid | 20 | 50,180 | 50,180.0 | +0.0% | 100% |
| bitmap-plain | point:uid | 20 | 1,983 | 1,984.0 | -0.0% | 90% |
| bitmap-wah | point:uid | 20 | 1,943 | 1,944.0 | -0.1% | 90% |
| bitmap-roaring | point:uid | 20 | 1,938 | 1,939.0 | -0.1% | 90% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `point:uid`

| target sel. | actual sel. | seqscan | bitmap-plain | bitmap-wah | bitmap-roaring |
|---|---|---|---|---|---|
| 0.0001 | 0.0001 | 2,509.0 (240.59 / 252.16) | 13.4 (0.50 / 0.72) | 10.4 (0.10 / 0.11) | 10.4 (0.10 / 0.11) |
| 0.001 | 0.0011 | 2,509.0 (244.36 / 276.41) | 81.4 (0.76 / 1.33) | 78.4 (0.41 / 0.61) | 78.4 (0.34 / 0.38) |
| 0.010 | 0.0097 | 2,509.0 (290.51 / 337.75) | 150.8 (1.69 / 2.75) | 148.8 (1.51 / 2.48) | 147.8 (1.00 / 1.68) |
| 0.100 | 0.0746 | 2,509.0 (292.79 / 316.75) | 151.0 (7.44 / 9.83) | 151.0 (6.12 / 10.81) | 151.0 (5.78 / 10.16) |
