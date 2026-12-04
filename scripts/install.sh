#!/usr/bin/env bash
# Create a virtual environment in .venv with everything the experiments need,
# then run the test suite to check the install.
#
#   scripts/install.sh                 # uses python3
#   PYTHON=python3.12 scripts/install.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PYTHON="${PYTHON:-python3}"
if ! "$PYTHON" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; then
    echo "error: Python 3.10 or newer is required (tried '$PYTHON')." >&2
    echo "Set PYTHON to a suitable interpreter, e.g. PYTHON=python3.12 $0" >&2
    exit 1
fi

echo "Creating .venv with $("$PYTHON" --version)"
"$PYTHON" -m venv .venv
.venv/bin/python -m pip install --quiet --upgrade pip
.venv/bin/python -m pip install --quiet -r requirements.txt

echo "Running the test suite"
.venv/bin/python -m unittest discover -s tests -t . 2>&1 | tail -n 3

echo
echo "Done. Run the experiments with: scripts/run_all_experiments.sh"
echo "(it uses .venv automatically; or run 'source .venv/bin/activate' first)"
