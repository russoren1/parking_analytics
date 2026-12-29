#!/usr/bin/env bash
# Executes one data collection notebook with papermill.
# Usage (inside the collector container): run_notebook.sh 01a_collect_parking_data
# The executed notebook of the last run is saved in 01_Data_Collection/runs/,
# failed runs are additionally copied to 01_Data_Collection/runs/failed/.
set -uo pipefail

NAME="${1:?notebook name missing, e.g. 01a_collect_parking_data}"
NAME="${NAME%.ipynb}"

cd /workspace/data_collection
mkdir -p runs/failed
OUT="runs/${NAME}_last_run.ipynb"

if papermill "${NAME}.ipynb" "$OUT" -k python3 --no-progress-bar; then
    exit 0
fi

cp "$OUT" "runs/failed/${NAME}_$(date +%Y%m%d_%H%M).ipynb" 2>/dev/null
exit 1
