#!/usr/bin/env bash
# Run the experiments of the technical report, one after another.
#
#   scripts/run_all_experiments.sh                 # every report experiment
#   scripts/run_all_experiments.sh rq1 rq4         # only some of them
#   OUT=my-results scripts/run_all_experiments.sh  # keep results/ untouched
#
# Experiments (the report set is the default: rq1 rq2 rq3 w6 rq4):
#   smoke      3,000-file check of every method                       ~5 s
#   rq1        B+ tree vs. scan crossover, 1M files (both runs)       ~25 min
#   rq2        bitmap encodings vs. cardinality, 100K files           ~5 min
#   rq3        every method at 1M files (posting compression)         ~50 min
#   w6         BM25 ranking, 1M files                                 ~35 min
#   rq4        B+ tree latching throughput, 1M files                  ~5 min
#   default    every method at 100K files                             ~25 min
#   scale      10K/100K/1M sweep (uses the old assumed k = 1, 4, 10)
#   calibrate  re-measure k on this machine; writes $OUT/calibration.json
#              and does not change benchmarks/calibration.json
# Times are from the Apple M4 the report used; they vary between machines.
#
# Every run checks each index result against the sequential scan and the
# script stops at the first run with a mismatch. A log goes to $OUT/run_all.log.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -z "${PYTHON:-}" ]]; then
    if [[ -x .venv/bin/python ]]; then PYTHON=.venv/bin/python; else PYTHON=python3; fi
fi
OUT="${OUT:-results}"
mkdir -p "$OUT"
LOG="$OUT/run_all.log"

bench() {
    echo "==> python -m dbmsi.bench $*" | tee -a "$LOG"
    local start=$SECONDS
    "$PYTHON" -m dbmsi.bench "$@" 2>&1 | tee -a "$LOG"
    echo "    finished in $((SECONDS - start)) s" | tee -a "$LOG"
}

run_experiment() {
    case "$1" in
        smoke)     bench run benchmarks/smoke.json -o "$OUT/smoke" ;;
        rq1)       bench run benchmarks/rq1-crossover.json -o "$OUT/rq1-crossover"
                   bench run benchmarks/rq1-crossover-fine.json -o "$OUT/rq1-crossover-fine" ;;
        rq2)       bench sweep benchmarks/cardinality.json --param generator.num_users \
                       --values 10 100 1000 5000 --jobs 4 -o "$OUT/cardinality" ;;
        rq3)       bench run benchmarks/default.json --set num_files=1000000 --set name=1m \
                       -o "$OUT/1m" ;;
        w6)        bench run benchmarks/bm25-1m.json -o "$OUT/bm25-1m" ;;
        rq4)       bench run benchmarks/concurrency.json -o "$OUT/concurrency" ;;
        default)   bench run benchmarks/default.json -o "$OUT/default" ;;
        scale)     bench sweep benchmarks/scale.json --param num_files \
                       --values 10000 100000 1000000 --jobs 3 -o "$OUT/scale" ;;
        calibrate) bench calibrate -o "$OUT/calibration.json" ;;
        *)         echo "unknown experiment '$1'; see the top of $0" >&2; exit 2 ;;
    esac
}

experiments=("$@")
if [[ ${#experiments[@]} -eq 0 ]]; then experiments=(rq1 rq2 rq3 w6 rq4); fi
for e in "${experiments[@]}"; do   # check every name before running anything
    case "$e" in smoke|rq1|rq2|rq3|w6|rq4|default|scale|calibrate) ;;
        *) echo "unknown experiment '$e'; see the top of $0" >&2; exit 2 ;;
    esac
done

echo "Python: $("$PYTHON" --version 2>&1) ($PYTHON); output: $OUT/" | tee -a "$LOG"
for e in "${experiments[@]}"; do run_experiment "$e"; done
echo "All requested experiments finished; every result matched the scan." | tee -a "$LOG"
