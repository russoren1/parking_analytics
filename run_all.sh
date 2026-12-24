#!/usr/bin/env bash
# Runs all analysis notebooks in the right order and saves the outputs in the notebooks.
#
# Usage: ./run_all.sh [--with-check]
#   --with-check   also runs Notebook 00 (check of the data collection) first
#
# End date:     PARKING_END_DATE (exclusive) if set, otherwise analysis/analysis_window.json
# Database:     PG_HOST, PG_PORT, PG_DATABASE, PG_USER, PG_PASSWORD. If PG_PASSWORD is not set, the
#               optional file $PARKING_ENV_FILE (default ~/.local/share/parking-analytics/local.env) is read.
# Results:      analysis/results_summary.json is written from scratch. The old file comes back if a notebook fails.
set -euo pipefail

FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NOTEBOOKS="02_data_preparation 03_data_enrichment 04_exploratory_data_analysis 06_t_tests_and_anova
           07_regression 08_classification 09_kmeans_clustering 05_map_parking_garages 10_sql_queries_postgres"

case "${1:-}" in
    "") ;;
    --with-check) NOTEBOOKS="00_check_data_collection $NOTEBOOKS" ;;
    *) echo "Usage: ./run_all.sh [--with-check]" >&2; exit 2 ;;
esac

# Credentials: values that are already set win over the file
if [ -z "${PG_PASSWORD:-}" ]; then
    ENV_FILE="${PARKING_ENV_FILE:-$HOME/.local/share/parking-analytics/local.env}"
    if [ -f "$ENV_FILE" ]; then
        set_host="${PG_HOST:-}"; set_port="${PG_PORT:-}"; set_database="${PG_DATABASE:-}"; set_user="${PG_USER:-}"
        . "$ENV_FILE"
        export PG_HOST="${set_host:-${PG_HOST:-localhost}}" PG_PORT="${set_port:-${PG_PORT:-5432}}"
        export PG_DATABASE="${set_database:-${PG_DATABASE:-parking}}" PG_USER="${set_user:-${PG_USER:-analyst}}" PG_PASSWORD
    fi
fi
if [ -z "${PG_PASSWORD:-}" ]; then
    echo "ERROR: PG_PASSWORD is not set (see README)." >&2; exit 1
fi
if ! command -v jupyter >/dev/null; then
    echo "ERROR: jupyter not found. Activate the Python environment first." >&2; exit 1
fi

# Two threads per numerical library: more threads make the many small models slower, not faster
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-2}" OPENBLAS_NUM_THREADS="${OPENBLAS_NUM_THREADS:-2}" VECLIB_MAXIMUM_THREADS="${VECLIB_MAXIMUM_THREADS:-2}"

cd "$FOLDER/analysis"

# Start with an empty results file, but keep the old one until all notebooks have finished
RESULTS="results_summary.json"
WORK="$(mktemp -d)"
finish() {
    status=$?
    if [ "$status" -ne 0 ]; then
        rm -f "$RESULTS"
        if [ -f "$WORK/old_results.json" ]; then mv "$WORK/old_results.json" "$RESULTS"; fi
        echo "Not finished. The previous results file (if any) was restored. Notebooks that already ran keep their new outputs." >&2
    fi
    rm -rf "$WORK"
    exit "$status"
}
if [ -f "$RESULTS" ]; then cp -p "$RESULTS" "$WORK/old_results.json"; fi
trap finish EXIT
trap 'exit 130' INT TERM
rm -f "$RESULTS"

echo "End date (exclusive): ${PARKING_END_DATE:-from analysis_window.json}, database: ${PG_DATABASE:-parking}"
for name in $NOTEBOOKS; do
    started=$SECONDS
    printf '%-34s' "$name"
    if ! jupyter nbconvert --to notebook --execute --inplace "$name.ipynb" >"$WORK/log.txt" 2>&1; then
        echo "FAILED after $((SECONDS - started)) s"
        tail -n 30 "$WORK/log.txt" >&2
        echo "ERROR: Notebook $name failed, see the message above." >&2
        exit 1
    fi
    echo "$((SECONDS - started)) s"
done
[ -f "$RESULTS" ] || { echo "ERROR: No notebook wrote $RESULTS." >&2; exit 1; }
echo "All notebooks finished in $SECONDS s. Results: analysis/$RESULTS"
