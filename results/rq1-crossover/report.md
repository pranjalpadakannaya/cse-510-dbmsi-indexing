# Benchmark: rq1-crossover

- Dataset: 1,000,000 rows (synthetic, seed 0), 25,109 heap pages
- Workload: 110 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 1 warm runs after 0 warm-up run(s) (at least 1, fewer than 1 once 2 s is spent)
- Index results include fetching the matching records from the heap (in RID order)
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-29T18:32:45+00:00 on commit 43b3730, Python 3.15.2

## Correctness

220 of 220 query results match the sequential scan (and the workload's expected counts).

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 46.56 | 25,109 | 25,109 | 98.08 MB |
| btree | 1.70 | 6,888 | 6,886 | 26.90 MB |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 4,592,303 measured, 4,592,573 estimated (-0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | range:mtime | 55 | 1,380,995 | 1,380,995.0 | +0.0% | 100% |
| seqscan | range:size | 55 | 1,380,995 | 1,380,995.0 | +0.0% | 100% |
| btree | range:mtime | 55 | 915,199 | 915,040.6 | +0.0% | 100% |
| btree | range:size | 55 | 915,114 | 915,542.4 | -0.0% | 100% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `range:mtime`

| target sel. | actual sel. | seqscan | btree |
|---|---|---|---|
| 0.0001 | 0.0001 | 25,109.0 (1,171.38 / 1,171.38) | 103.6 (0.38 / 0.38) |
| 0.001 | 0.0010 | 25,109.0 (1,207.28 / 1,207.28) | 987.0 (4.63 / 4.63) |
| 0.010 | 0.0100 | 25,109.0 (1,244.49 / 1,244.49) | 8,318.6 (44.24 / 44.24) |
| 0.020 | 0.0200 | 25,109.0 (1,396.88 / 1,396.88) | 13,943.4 (97.02 / 97.02) |
| 0.030 | 0.0300 | 25,109.0 (5,128.48 / 5,128.48) | 17,746.0 (510.43 / 510.43) |
| 0.040 | 0.0400 | 25,109.0 (5,372.14 / 5,372.14) | 20,303.2 (693.52 / 693.52) |
| 0.050 | 0.0500 | 25,109.0 (4,428.45 / 4,428.45) | 22,061.8 (711.56 / 711.56) |
| 0.060 | 0.0600 | 25,109.0 (4,796.51 / 4,796.51) | 23,197.8 (816.32 / 816.32) |
| 0.080 | 0.0800 | 25,109.0 (4,943.54 / 4,943.54) | 24,475.6 (1,090.75 / 1,090.75) |
| 0.100 | 0.1000 | 25,109.0 (3,556.32 / 3,556.32) | 25,078.4 (1,257.02 / 1,257.02) |
| 0.500 | 0.5000 | 25,109.0 (5,500.11 / 5,500.11) | 26,824.4 (7,282.49 / 7,282.49) |

### `range:size`

| target sel. | actual sel. | seqscan | btree |
|---|---|---|---|
| 0.0001 | 0.0001 | 25,109.0 (4,851.52 / 4,851.52) | 120.8 (1.07 / 1.07) |
| 0.001 | 0.0010 | 25,109.0 (3,479.60 / 3,479.60) | 1,025.8 (13.31 / 13.31) |
| 0.010 | 0.0100 | 25,109.0 (4,031.15 / 4,031.15) | 8,329.2 (114.05 / 114.05) |
| 0.020 | 0.0200 | 25,109.0 (3,418.90 / 3,418.90) | 13,924.0 (361.53 / 361.53) |
| 0.030 | 0.0300 | 25,109.0 (3,254.32 / 3,254.32) | 17,770.8 (304.56 / 304.56) |
| 0.040 | 0.0400 | 25,109.0 (2,003.83 / 2,003.83) | 20,278.0 (234.99 / 234.99) |
| 0.050 | 0.0500 | 25,109.0 (3,258.55 / 3,258.55) | 22,047.0 (626.09 / 626.09) |
| 0.060 | 0.0600 | 25,109.0 (3,868.74 / 3,868.74) | 23,175.2 (767.85 / 767.85) |
| 0.080 | 0.0800 | 25,109.0 (3,971.17 / 3,971.17) | 24,458.0 (730.46 / 730.46) |
| 0.100 | 0.1000 | 25,109.0 (4,009.40 / 4,009.40) | 25,069.6 (1,417.68 / 1,417.68) |
| 0.500 | 0.5000 | 25,109.0 (5,015.77 / 5,015.77) | 26,824.4 (5,992.80 / 5,992.80) |
