# Benchmark results and findings

Measured results for the four research questions. Every run in this folder
checks every index result against the sequential scan: **all results match,
in every run, before and after inserts.** Page I/O is counted by the storage
layer on a cold 256-page (1 MB) buffer pool; I/O cost is
`sequential reads + k × random reads`.

**`k` is measured, not assumed.** `default/`, `1m/`, `concurrency/`,
`cardinality/`, `bm25-1m/` and the two `rq1-crossover` runs use the `k`
measured on the test machine by
`python3 -m dbmsi.bench calibrate`
(`benchmarks/calibration.json`): a random 4 KB read takes 90 µs and a
sequential one 29 µs, so **k = 3.08**. The concurrency runs use the measured
90 µs as the modeled read latency. The earlier results assumed k = 1, 4, 10
and read latencies of 0.1–2 ms; see "Measured I/O cost" in the main README.
`scale/` and `smoke/` were not re-run and still report the assumed
k = 1, 4, 10 (their page read counts do not depend on `k`).

| folder | what it is | config |
|---|---|---|
| `1m/` | every method and query type, 1,000,000 files | `benchmarks/default.json --set num_files=1000000 --set name=1m` |
| `default/` | the same at 100,000 files | `benchmarks/default.json` |
| `rq1-crossover/` | RQ1: scan vs. B+ tree on `range:mtime` and `range:size`, 1M files, 11 selectivities from 0.01% to 50% | see [RQ1](#rq1-when-does-an-index-beat-the-scan-rq1-crossover-1m-scale) |
| `rq1-crossover-fine/` | the same at 1.25%, 1.5% and 1.75%, around the crossover | see [RQ1](#rq1-when-does-an-index-beat-the-scan-rq1-crossover-1m-scale) |
| `bm25-1m/` | W6: inverted indexes with BM25 ranking, `term`/`and`/`or`, 1M files | `benchmarks/default.json --set num_files=1000000 --set name=bm25-1m --set 'specs=["term","and","or"]' --set 'methods=["seqscan","inverted","inverted-raw"]'` |
| `scale/` | 10K → 100K → 1M files (`sweep.md`) | `sweep benchmarks/scale.json --param num_files` |
| `cardinality/` | bitmap encodings vs. number of distinct uids (`sweep.md`) | `sweep benchmarks/cardinality.json --param generator.num_users` |
| `concurrency/` | B+ tree latching, 1M files, 0 and 0.09 ms (measured) read latency, 1–32 threads | `benchmarks/concurrency.json` |
| `smoke/` | 3,000-file sanity run | `benchmarks/smoke.json` |

Each run folder has `report.md` (all tables), CSVs, `results.json` (config,
environment, git commit) and figures (the `rq1-crossover` and `bm25-1m`
runs have no figures). Runs used Python 3.15.2 on an Apple silicon Mac
(MacBook Air M4, 16 GB, macOS 26.6.2), the machine `k` was measured on,
except: `scale/` (Python 3.13.9 on the same Mac, commit `e08b05d`),
`cardinality/` (re-run on Windows 11 with Python 3.12.10, using the k
measured on the Mac) and `smoke/` (re-run on Windows 11 with Python 3.14.2,
commit `a2ca9b5`, assumed k = 1, 4, 10 and 0/0.2 ms read latency). Page I/O
is deterministic for a given config; latencies vary between machines and
runs.

`1m/` and `default/` were run before BM25 ranking was added, so their
inverted-index latencies do not include ranking; `bm25-1m/` does.

## Correctness and the cost model (success criteria)

- `1m/`: 625 of 625 query results match the scan; after 200 inserts, 425
  results re-checked, 0 mismatches. Same in `default/`, `scale/`,
  `cardinality/`.
- **Analytical page-read estimates:** at 1M rows the total is 10,735,311
  measured vs 10,733,545 estimated (+0.0%). Every method/spec total is within
  0.2%, and **100% of single queries are within 5%** of their estimate. In
  the scale sweep every method is within 1.1% at every size
  (`scale/sweep.md`, `1m/estimates.png`).

## RQ1: when does an index beat the scan? (`rq1-crossover*/`, `1m/`, `scale/`)

At 1M rows the scan always reads 25,109 heap pages (cost 25,111). B+ tree
range queries on `mtime`, fetching the matching records (means of 5
queries per selectivity; `range:size` crosses over in the same interval):

| selectivity | B+ tree page reads | of which random | B+ tree cost (k = 3.08) | cost / scan cost |
|---|---|---|---|---|
| 0.01% | 104 | 103 | 317 | 0.01 |
| 0.1% | 987 | 947 | 2,956 | 0.12 |
| 1% | 8,319 | 5,550 | 19,863 | 0.79 |
| 1.5% | 11,452 | 6,203 | 24,355 | 0.97 |
| 1.75% | 12,746 | 6,304 | 25,857 | 1.03 |
| 3% | 17,746 | 5,271 | 28,711 | 1.14 |
| 10% | 25,078 | 376 | 25,860 | 1.03 |
| 50% | 26,824 | 4 | 26,833 | 1.07 |

- **Crossover:** with the measured k = 3.08 the index stops beating the
  scan at about **1.6%** selectivity (between 1.5% and 1.75%; the second
  calibration, k = 3.16, puts it in the same interval). By raw page reads,
  ignoring `k`, the index reads fewer pages up to about 10%.
- An earlier version of this file said "just under 10%", interpolated
  between the 1% and 10% points of `1m/`. The cost does not grow linearly:
  random reads peak around 1.75–2%, and beyond that matching records share heap
  pages, so reads become sequential and the cost falls back towards the
  scan's. Between 1.75% and 50% the index never wins, peaking at 1.14× the
  scan's cost at 3%.
- With the earlier assumed weights the crossover was at about 1% (k = 4)
  and 0.4% (k = 10). A random read on this SSD costs about 3× a sequential
  one, less than the assumed 4–10×, so the index pays off up to a somewhat
  higher selectivity; on a spinning disk (larger k) it would be lower.
- Reproduce (`rq1-crossover-fine/`: `name` and `selectivities=[0.0125,0.015,0.0175]`):
  ```sh
  python3 -m dbmsi.bench run benchmarks/default.json -o results/rq1-crossover \
      --set num_files=1000000 --set name=rq1-crossover \
      --set 'specs=["range:mtime","range:size"]' --set 'methods=["seqscan","btree"]' \
      --set 'selectivities=[0.0001,0.001,0.01,0.02,0.03,0.04,0.05,0.06,0.08,0.1,0.5]' \
      --set repeat=1 --set warmup=0 --set min_repeat=1 --set num_updates=0 \
      --set 'throughput_threads=[]'
  ```
  All 280 results match the scan. These runs time one warm run per query,
  so use `1m/` for latencies.
- Point lookups are cheap: a `size` point query reads about 90 pages at 1M
  rows, vs 12 at 100K and 3 at 10K (`scale/sweep.md`): the cost grows with
  the matches, not the table.
- Bitmaps on `extension`/`category` read ~15% more pages than the B+ tree at
  1% selectivity (bitmap pages plus the RID directory), and both pass the
  scan's raw page count at ~10% selectivity.
- Wall-clock latency is lower for indexes even near the crossover (e.g. 290
  ms vs 1,096 ms at 10%) because the scan decodes and tests every record in
  Python; compare on page I/O first.

## RQ2: bitmap encodings vs. cardinality (`cardinality/`, 100K rows)

`point:uid` queries at four target selectivities, with the uid generator set
to 10, 100, 1,000 and 5,000 users. Uids are Zipf-distributed (skew 1.5), so
not every user occurs in 100,000 rows: the indexes see **10, 100, 919 and
2,006** distinct values. Index size includes the 147-page RID directory
shared by every encoding (`sweep_storage.png`).

| users (distinct uids) | 10 (10) | 100 (100) | 1,000 (919) | 5,000 (2,006) |
|---|---|---|---|---|
| uncompressed | 710 KB | 1.77 MB | 11.53 MB | 24.50 MB |
| WAH | 698 KB | 814 KB | 854 KB | 871 KB |
| Roaring | 679 KB | 706 KB | 725 KB | 741 KB |
| heap (for scale) | 9.80 MB | 9.80 MB | 9.80 MB | 9.80 MB |

- Uncompressed size grows linearly with cardinality (one 12,504-byte bitmap
  per value) and passes the size of the heap itself between 100 and 919
  values. **WAH and Roaring stay almost flat** (29× and 34× smaller than
  uncompressed at 2,006 values): every row sets exactly one bit, so more
  values only make each bitmap sparser. Roaring is the smallest at every
  cardinality (about 2 bytes per set bit in its array containers, against
  about 8 for an isolated bit in WAH).
- Page reads per query are nearly identical across encodings (they are
  dominated by RID-directory pages, at most about 151 against 2,509 for the
  scan); at 0.01% selectivity and 919+ distinct values, WAH and Roaring read
  about 22% fewer pages than uncompressed (10.4 vs 13.4, 11.4 vs 14.4).
- Every result matches the scan at every cardinality (80 of 80 rows; 60
  re-checked after 200 inserts, 0 mismatches). Sizes, page reads and
  estimates are identical to the earlier assumed-k run; only the I/O cost
  (now k = 3.08) and the latencies changed. Latencies mostly measure Python
  decoding and their ordering differs between machines, so the encodings are
  compared on size and page reads.
- At 1M rows (`1m/`) on `extension`/`category`: uncompressed 10.4 MB, WAH
  9.6 MB, Roaring 8.3 MB.
- Inserts: Roaring touches the fewest pages per insert at 1M (24 vs 37
  uncompressed, 33 WAH).

## RQ3: posting-list compression (`1m/`, `default/`)

| at 1M rows | delta + variable-byte | uncompressed |
|---|---|---|
| postings size | 7.90 MB | 24.31 MB (**−67%**) |
| index pages read, `term` at 1% / 10% | 7.4 / 37.4 | 20.6 / 193.8 |
| index pages read, `and` at 1% | 85 | 480 |
| decode time, `term` at 10% | 44 ms | 37 ms (+18%) |

- Compression saves two thirds of the storage and reads **3–6× fewer index
  pages**, for about 20% more decode CPU.
- Once matching records are fetched, heap reads dominate (e.g. 8,240 total
  reads at 1% for both), so the end-to-end difference is small; compression
  matters most for index-only (count / AND) queries.
- Delta + Gamma coding is not implemented, so it is not compared.

### W6: BM25 ranking (`bm25-1m/`)

Both inverted methods rank each query's matches with BM25 and keep the top
10. 225 of 225 results match the scan (150 re-checked after 200 inserts, 0
mismatches). Ranking reads no pages, so page reads and the compression
results above are unchanged; it adds CPU time that grows with the number of
matches, from under 1 ms per query at 0.01% to 0.5–0.8 s at 50% (`term`,
`or`), about 40–50% of `term` and `or` query time at 10% and above (about
20% for `and`, whose query time is mostly reading and intersecting postings). Ranking time is the
same for compressed and uncompressed postings. In this run the first 13
queries (`term` at 0.01–1%) ran up to 4× slower per match than the rest
(queries 10 and 14 both have 11,298 matches and took 9.6 vs 2.2 µs per
match to rank), so treat the `term` latencies at 1% and below as rough;
from 10% on, ranking costs a steady 2.2–3.3 µs per match.

## RQ4: B+ tree concurrency, global latch vs. latch crabbing (`concurrency/`)

20,000 operations (20% inserts) on a 1M-entry `size` tree, cold 256-page
pool, 1–32 threads. The modeled read latency is the **measured** random read
time, 0.09 ms, next to 0 ms (pages in memory). **0 lost inserts in every
configuration.**

| read latency | threads | global latch (ops/s) | latch crabbing (ops/s) | crabbing / global |
|---|---|---|---|---|
| 0 ms | 1 | 4,183 | 3,975 | 0.95× |
| 0 ms | 32 | 3,260 | 3,783 | 1.16× |
| 0.09 ms | 1 | 2,643 | 2,523 | 0.95× |
| 0.09 ms | 2 | 2,614 | 3,473 | 1.33× |
| 0.09 ms | 8 | 2,379 | 3,556 | **1.49×** |
| 0.09 ms | 32 | 2,274 | 3,157 | 1.39× |

![throughput](concurrency/throughput.png)

- **Global latch: adding threads never helps.** Throughput is flat or drops
  slightly with more threads, because a thread waiting on a page read holds
  the whole tree.
- **Latch crabbing helps once reads cost something**, but much less than
  the earlier assumed latencies suggested. At the measured 0.09 ms it is
  1.3–1.5× faster than the global latch from 2 threads up, peaking at 1.49×
  with 8 threads. The earlier runs assumed 0.5–2 ms per read (a slower
  disk) and reported up to 12× at 2 ms; **the speedup grows with read
  latency**, and a real SSD read is short.
- **It stops at the CPU ceiling:** about 3,500–3,700 ops/s. Python's GIL
  runs one thread's CPU work at a time, so once reads overlap, CPU is the
  limit; throughput peaks at 4 threads and then slowly falls. With no read
  latency (pages in memory) the two schemes are within 5% up to 8 threads,
  and crabbing is about 15% ahead at 16–32 threads.
- **Tradeoffs:** crabbing takes a latch on every node of the path, so with
  one thread it is about 5% slower than the global latch, and it is more
  complex (optimistic and pessimistic insert paths, latch ordering). It pays
  off only when several threads can overlap waits on page reads; for a
  single thread, or a tree that is fully in memory, the global latch is
  about as fast and much simpler.
- The same pattern holds in `default/` (100K rows: 1.9× at 0.09 ms, 4–16
  threads) and `1m/` (1.5–1.6×).
- *Read latency is modeled*: `DiskManager(read_latency=...)` waits that long
  per physical read, outside every lock, as a disk would. Page I/O counts
  are unchanged by it.
- Throughput runs are timing-based. They were repeated on an otherwise idle
  machine; an earlier run made while other processes were busy was
  discarded because its numbers were far lower.

## Not covered

- **W4** (`extension AND semester`): the data has no `semester`/`course`
  fields.
- **Delta + Gamma** posting coding: not implemented. (W6, BM25 ranking, is
  now covered; see RQ3.)
- **10M rows** (issue #11): results stop at 1M. The whole dataset is held in
  Python objects, which would not fit in memory on the 16 GB test machine.
- Latency numbers measure this Python implementation on in-memory pages;
  conclusions are drawn from page I/O, and for RQ4 from relative throughput.
