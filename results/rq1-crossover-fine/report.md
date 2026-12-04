# Benchmark: rq1-crossover-fine

- Dataset: 1,000,000 rows (synthetic, seed 0), 25,109 heap pages
- Workload: 30 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 1 warm runs after 0 warm-up run(s) (at least 1, fewer than 1 once 2 s is spent)
- Index results include fetching the matching records from the heap (in RID order)
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-29T18:37:27+00:00 on commit 43b3730, Python 3.15.2

## Correctness

60 of 60 query results match the sequential scan (and the workload's expected counts).

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 23.89 | 25,109 | 25,109 | 98.08 MB |
| btree | 6.91 | 6,888 | 6,886 | 26.90 MB |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 1,094,402 measured, 1,094,355 estimated (+0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | range:mtime | 15 | 376,635 | 376,635.0 | +0.0% | 100% |
| seqscan | range:size | 15 | 376,635 | 376,635.0 | +0.0% | 100% |
| btree | range:mtime | 15 | 170,732 | 170,460.1 | +0.2% | 100% |
| btree | range:size | 15 | 170,400 | 170,624.6 | -0.1% | 100% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `range:mtime`

| target sel. | actual sel. | seqscan | btree |
|---|---|---|---|
| 0.013 | 0.0125 | 25,109.0 (1,853.61 / 1,853.61) | 9,948.2 (91.87 / 91.87) |
| 0.015 | 0.0150 | 25,109.0 (5,414.77 / 5,414.77) | 11,452.4 (291.90 / 291.90) |
| 0.018 | 0.0175 | 25,109.0 (5,450.14 / 5,450.14) | 12,745.8 (346.08 / 346.08) |

### `range:size`

| target sel. | actual sel. | seqscan | btree |
|---|---|---|---|
| 0.013 | 0.0125 | 25,109.0 (4,629.16 / 4,629.16) | 9,921.4 (225.90 / 225.90) |
| 0.015 | 0.0150 | 25,109.0 (1,730.48 / 1,730.48) | 11,436.6 (78.00 / 78.00) |
| 0.018 | 0.0175 | 25,109.0 (1,136.89 / 1,136.89) | 12,722.0 (72.49 / 72.49) |
