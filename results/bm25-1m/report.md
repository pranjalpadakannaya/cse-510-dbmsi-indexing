# Benchmark: bm25-1m

- Dataset: 1,000,000 rows (synthetic, seed 0), 25,109 heap pages
- Workload: 75 queries (query seed 0)
- Buffer pool: 256 pages. Page I/O is counted on one run per query from a cold cache; latency is the median and 95th percentile of up to 50 warm runs after 1 warm-up run(s) (at least 5, fewer than 50 once 2 s is spent)
- Index results include fetching the matching records from the heap (in RID order)
- I/O cost = sequential reads + k x random reads, for k in 3.08 (measured: a random read takes 90 us and a sequential read 29 us on macOS-26.6.2-arm64-arm-64bit-Mach-O)
- Run at 2026-11-28T17:48:01+00:00 on commit efe7d48, Python 3.15.2

## Correctness

225 of 225 query results match the sequential scan (and the workload's expected counts).
After 200 inserts, 150 results were checked again: 0 mismatches.

## Build and storage

| method | build time (s) | pages written | size (pages) | size |
|---|---|---|---|---|
| seqscan | 16.44 | 25,109 | 25,109 | 98.08 MB |
| inverted | 7.67 | 2,022 | 2,022 | 7.90 MB |
| inverted-raw | 17.99 | 6,225 | 6,225 | 24.31 MB |

## Inserts (200 rows)

The seqscan row is the heap insert alone; every index pays it too.

| method | ms / insert | page reads / insert | page writes / insert |
|---|---|---|---|
| seqscan | 0.0099 | 0.005 | 0.03 |
| inverted | 131.375 | 45.48 | 48.73 |
| inverted-raw | 109.415 | 238.81 | 240.46 |

## Measured versus estimated page I/O

Each method's analytical model of its cold-cache page reads (see `dbmsi/bench/methods.py`) against the measured count. *error* compares the totals over all queries of a spec; *within 5%* is the share of single queries within 5% of their estimate. Over all queries: 3,437,050 measured, 3,437,240 estimated (-0.0%).

| method | spec | queries | measured | estimated | error | within 5% |
|---|---|---|---|---|---|---|
| seqscan | and | 25 | 627,725 | 627,725.0 | +0.0% | 100% |
| seqscan | or | 25 | 627,725 | 627,725.0 | +0.0% | 100% |
| seqscan | term | 25 | 627,725 | 627,725.0 | +0.0% | 100% |
| inverted | and | 25 | 177,702 | 177,703.6 | -0.0% | 100% |
| inverted | or | 25 | 296,936 | 296,922.9 | +0.0% | 100% |
| inverted | term | 25 | 295,462 | 295,664.3 | -0.1% | 100% |
| inverted-raw | and | 25 | 185,609 | 185,481.4 | +0.1% | 100% |
| inverted-raw | or | 25 | 300,246 | 300,171.8 | +0.0% | 100% |
| inverted-raw | term | 25 | 297,920 | 298,121.0 | -0.1% | 100% |

## Concurrent searches and inserts (B+ tree)

20,000 operations (4,005 inserts) on a `size` tree, split across the threads, from a cold pool of 256 frames. `global` takes one tree-wide latch per operation; `crabbing` latches one root-to-leaf path. *read latency* is the modeled wait per physical page read; *speedup* is against the fewest threads of the same scheme and latency.

| latching | read latency (ms) | threads | ops / s | speedup | page reads | lost inserts |
|---|---|---|---|---|---|---|
| global | 0 | 1 | 4,256 | 1.00x | 23,864 | 0 |
| global | 0 | 2 | 4,003 | 0.94x | 23,686 | 0 |
| global | 0 | 4 | 3,984 | 0.94x | 23,737 | 0 |
| global | 0 | 8 | 3,876 | 0.91x | 23,588 | 0 |
| global | 0 | 16 | 3,402 | 0.80x | 23,547 | 0 |
| crabbing | 0 | 1 | 3,967 | 1.00x | 23,864 | 0 |
| crabbing | 0 | 2 | 3,752 | 0.95x | 24,124 | 0 |
| crabbing | 0 | 4 | 3,745 | 0.94x | 23,931 | 0 |
| crabbing | 0 | 8 | 3,732 | 0.94x | 23,760 | 0 |
| crabbing | 0 | 16 | 3,527 | 0.89x | 24,054 | 0 |
| global | 0.09 | 1 | 2,484 | 1.00x | 23,864 | 0 |
| global | 0.09 | 2 | 2,382 | 0.96x | 23,646 | 0 |
| global | 0.09 | 4 | 2,378 | 0.96x | 23,427 | 0 |
| global | 0.09 | 8 | 2,228 | 0.90x | 24,045 | 0 |
| global | 0.09 | 16 | 2,196 | 0.88x | 23,683 | 0 |
| crabbing | 0.09 | 1 | 2,390 | 1.00x | 23,864 | 0 |
| crabbing | 0.09 | 2 | 3,350 | 1.40x | 23,664 | 0 |
| crabbing | 0.09 | 4 | 3,740 | 1.57x | 23,532 | 0 |
| crabbing | 0.09 | 8 | 3,509 | 1.47x | 23,582 | 0 |
| crabbing | 0.09 | 16 | 3,274 | 1.37x | 23,147 | 0 |

Crabbing against the global latch at the same latency and thread count:

| read latency (ms) | threads | global ops / s | crabbing ops / s | crabbing / global |
|---|---|---|---|---|
| 0 | 1 | 4,256 | 3,967 | 0.93x |
| 0 | 2 | 4,003 | 3,752 | 0.94x |
| 0 | 4 | 3,984 | 3,745 | 0.94x |
| 0 | 8 | 3,876 | 3,732 | 0.96x |
| 0 | 16 | 3,402 | 3,527 | 1.04x |
| 0.09 | 1 | 2,484 | 2,390 | 0.96x |
| 0.09 | 2 | 2,382 | 3,350 | 1.41x |
| 0.09 | 4 | 2,378 | 3,740 | 1.57x |
| 0.09 | 8 | 2,228 | 3,509 | 1.58x |
| 0.09 | 16 | 2,196 | 3,274 | 1.49x |

## Posting list decoding

Median time spent decoding posting lists per query (warm runs), against the whole query.

| spec | target sel. | method | decode (ms) | query (ms) | decode share |
|---|---|---|---|---|---|
| and | 0.0001 | inverted | 24.253 | 26.379 | 92% |
| and | 0.0001 | inverted-raw | 20.605 | 22.771 | 90% |
| and | 0.001 | inverted | 29.911 | 37.522 | 80% |
| and | 0.001 | inverted-raw | 24.746 | 32.748 | 76% |
| and | 0.0100 | inverted | 109.788 | 179.709 | 61% |
| and | 0.0100 | inverted-raw | 97.571 | 168.695 | 58% |
| and | 0.1000 | inverted | 131.531 | 268.267 | 49% |
| and | 0.1000 | inverted-raw | 116.933 | 256.291 | 46% |
| and | 0.5000 | inverted | 125.686 | 252.217 | 50% |
| and | 0.5000 | inverted-raw | 112.351 | 241.187 | 47% |
| or | 0.0001 | inverted | 0.043 | 0.330 | 13% |
| or | 0.0001 | inverted-raw | 0.033 | 0.319 | 10% |
| or | 0.001 | inverted | 0.408 | 5.084 | 8% |
| or | 0.001 | inverted-raw | 0.318 | 4.948 | 6% |
| or | 0.0100 | inverted | 4.314 | 60.836 | 7% |
| or | 0.0100 | inverted-raw | 3.486 | 59.665 | 6% |
| or | 0.1000 | inverted | 42.768 | 511.136 | 8% |
| or | 0.1000 | inverted-raw | 35.777 | 505.062 | 7% |
| or | 0.5000 | inverted | 126.192 | 1,864.197 | 7% |
| or | 0.5000 | inverted-raw | 110.368 | 1,889.520 | 6% |
| term | 0.0001 | inverted | 0.135 | 0.914 | 15% |
| term | 0.0001 | inverted-raw | 0.101 | 0.879 | 12% |
| term | 0.001 | inverted | 1.747 | 23.470 | 7% |
| term | 0.001 | inverted-raw | 1.183 | 22.885 | 5% |
| term | 0.0100 | inverted | 10.500 | 149.660 | 7% |
| term | 0.0100 | inverted-raw | 8.028 | 141.827 | 6% |
| term | 0.1000 | inverted | 37.986 | 466.387 | 8% |
| term | 0.1000 | inverted-raw | 35.246 | 473.207 | 7% |
| term | 0.5000 | inverted | 84.657 | 1,179.665 | 7% |
| term | 0.5000 | inverted-raw | 73.146 | 1,083.524 | 7% |

## BM25 ranking

Median time spent ranking retrieved candidates with BM25 per query (warm runs), compared with the whole query.

| spec | target sel. | method | ranking (ms) | query (ms) | ranking share |
|---|---|---|---|---|---|
| and | 0.0001 | inverted | 0.203 | 26.379 | 1% |
| and | 0.0001 | inverted-raw | 0.152 | 22.771 | 1% |
| and | 0.001 | inverted | 2.024 | 37.522 | 5% |
| and | 0.001 | inverted-raw | 1.951 | 32.748 | 6% |
| and | 0.0100 | inverted | 22.423 | 179.709 | 12% |
| and | 0.0100 | inverted-raw | 22.666 | 168.695 | 13% |
| and | 0.1000 | inverted | 50.029 | 268.267 | 19% |
| and | 0.1000 | inverted-raw | 50.825 | 256.291 | 20% |
| and | 0.5000 | inverted | 46.182 | 252.217 | 18% |
| and | 0.5000 | inverted-raw | 46.650 | 241.187 | 19% |
| or | 0.0001 | inverted | 0.101 | 0.330 | 31% |
| or | 0.0001 | inverted-raw | 0.100 | 0.319 | 31% |
| or | 0.001 | inverted | 1.180 | 5.084 | 23% |
| or | 0.001 | inverted-raw | 1.159 | 4.948 | 23% |
| or | 0.0100 | inverted | 21.671 | 60.836 | 36% |
| or | 0.0100 | inverted-raw | 21.578 | 59.665 | 36% |
| or | 0.1000 | inverted | 235.448 | 511.136 | 46% |
| or | 0.1000 | inverted-raw | 234.875 | 505.062 | 47% |
| or | 0.5000 | inverted | 787.398 | 1,864.197 | 42% |
| or | 0.5000 | inverted-raw | 786.081 | 1,889.520 | 42% |
| term | 0.0001 | inverted | 0.259 | 0.914 | 28% |
| term | 0.0001 | inverted-raw | 0.253 | 0.879 | 29% |
| term | 0.001 | inverted | 5.939 | 23.470 | 25% |
| term | 0.001 | inverted-raw | 5.745 | 22.885 | 25% |
| term | 0.0100 | inverted | 53.603 | 149.660 | 36% |
| term | 0.0100 | inverted-raw | 53.207 | 141.827 | 38% |
| term | 0.1000 | inverted | 210.762 | 466.387 | 45% |
| term | 0.1000 | inverted-raw | 227.173 | 473.207 | 48% |
| term | 0.5000 | inverted | 543.266 | 1,179.665 | 46% |
| term | 0.5000 | inverted-raw | 530.485 | 1,083.524 | 49% |

## Queries

Mean physical page reads per query, cold cache (median and 95th percentile warm latency in ms in parentheses). A dash means the method does not support the query. Full I/O costs for each k are in `summary.csv`.

### `and`

| target sel. | actual sel. | seqscan | inverted | inverted-raw |
|---|---|---|---|---|
| 0.0001 | 0.0001 | 25,109.0 (1,823.75 / 1,845.12) | 131.4 (26.38 / 39.62) | 217.4 (22.77 / 23.81) |
| 0.001 | 0.0010 | 25,109.0 (1,852.66 / 2,009.54) | 1,026.8 (37.52 / 82.67) | 1,176.6 (32.75 / 33.61) |
| 0.010 | 0.0097 | 25,109.0 (1,833.76 / 1,836.76) | 8,148.8 (179.71 / 487.65) | 8,539.6 (168.69 / 471.50) |
| 0.100 | 0.0192 | 25,109.0 (1,837.02 / 1,840.39) | 13,617.2 (268.27 / 566.76) | 14,106.4 (256.29 / 558.32) |
| 0.500 | 0.0174 | 25,109.0 (1,833.63 / 1,837.26) | 12,616.2 (252.22 / 557.47) | 13,081.8 (241.19 / 555.06) |

### `or`

| target sel. | actual sel. | seqscan | inverted | inverted-raw |
|---|---|---|---|---|
| 0.0001 | 0.0001 | 25,109.0 (1,875.03 / 1,880.40) | 104.6 (0.33 / 0.34) | 104.8 (0.32 / 0.32) |
| 0.001 | 0.0010 | 25,109.0 (1,883.50 / 1,889.59) | 1,000.8 (5.08 / 5.26) | 1,002.0 (4.95 / 5.00) |
| 0.010 | 0.0100 | 25,109.0 (1,879.86 / 1,887.58) | 8,306.2 (60.84 / 61.86) | 8,319.0 (59.67 / 60.85) |
| 0.100 | 0.1008 | 25,109.0 (1,900.09 / 1,916.13) | 24,766.0 (511.14 / 751.80) | 24,918.8 (505.06 / 760.52) |
| 0.500 | 0.2860 | 25,109.0 (1,935.47 / 2,176.62) | 25,209.6 (1,864.20 / 1,906.48) | 25,704.6 (1,889.52 / 1,932.64) |

### `term`

| target sel. | actual sel. | seqscan | inverted | inverted-raw |
|---|---|---|---|---|
| 0.0001 | 0.0001 | 25,109.0 (6,681.73 / 7,314.21) | 101.2 (0.91 / 1.13) | 101.4 (0.88 / 0.96) |
| 0.001 | 0.0010 | 25,109.0 (7,350.70 / 8,894.75) | 958.6 (23.47 / 26.11) | 959.4 (22.89 / 25.00) |
| 0.010 | 0.0100 | 25,109.0 (7,553.95 / 8,793.67) | 8,290.2 (149.66 / 236.58) | 8,304.0 (141.83 / 231.79) |
| 0.100 | 0.0924 | 25,109.0 (1,885.28 / 1,890.51) | 24,575.4 (466.39 / 762.81) | 24,721.2 (473.21 / 770.42) |
| 0.500 | 0.2009 | 25,109.0 (1,962.79 / 2,150.94) | 25,167.0 (1,179.67 / 1,533.77) | 25,498.0 (1,083.52 / 1,509.66) |
