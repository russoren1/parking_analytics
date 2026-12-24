#!/usr/bin/env bash
# Repeats the whole analysis with a new database dump and a new end date.
#
# Usage: ./update_data.sh <dump file> <last day inclusive, YYYY-MM-DD> [--final]
#   --final   marks the results as final (default: provisional)
#
# Steps: restore the dump into a new local database, read rights, event migration, completeness check,
#        events (Notebook 01d), all analysis notebooks, comparison of the old and new results.
# If a step fails, the files in analysis/ are restored. Existing databases are never changed or deleted.
#
# Needs the local PostgreSQL settings PG_HOST, PG_PORT, PG_USER, PG_PASSWORD (read-only user) and
# PG_ADMIN_USER, PG_ADMIN_PASSWORD (owner), from the environment or from $PARKING_ENV_FILE
# (default ~/.local/share/parking-analytics/local.env).
set -euo pipefail

FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail() { echo "ERROR: $*" >&2; exit 1; }
step() { echo; echo "== $*"; }

# ----------------------------------------------------------------------------
# Arguments
# ----------------------------------------------------------------------------
if [ $# -lt 2 ] || [ $# -gt 3 ]; then
    echo "Usage: ./update_data.sh <dump file> <last day inclusive, YYYY-MM-DD> [--final]" >&2; exit 2
fi
DUMP="$1"; LAST_DAY="$2"; PROVISIONAL=true
if [ $# -eq 3 ]; then
    [ "$3" = "--final" ] || fail "Unknown option $3 (only --final is possible)."
    PROVISIONAL=false
fi
[ -f "$DUMP" ] || fail "Dump file not found: $DUMP"
DUMP="$(cd "$(dirname "$DUMP")" && pwd)/$(basename "$DUMP")"
command -v python3 >/dev/null && command -v jupyter >/dev/null ||
    fail "python3 or jupyter not found. Activate the Python environment first."

WINDOW_FILE="$FOLDER/analysis/analysis_window.json"
DATES="$(python3 - "$WINDOW_FILE" "$LAST_DAY" <<'PY'
import json, re, sys
from datetime import date, timedelta
start = date.fromisoformat(json.load(open(sys.argv[1], encoding="utf-8"))["start_date"])
try:
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", sys.argv[2]):
        raise ValueError
    last = date.fromisoformat(sys.argv[2])
except ValueError:
    sys.exit(f"ERROR: Not a valid date (YYYY-MM-DD): {sys.argv[2]}")
if last < start:
    sys.exit(f"ERROR: The last day {last} is before the start of the analysis {start}.")
print(start, last + timedelta(days=1))
PY
)" || exit 1
START_DATE="${DATES% *}"; END_DATE="${DATES#* }"

# ----------------------------------------------------------------------------
# Connection (local database only)
# ----------------------------------------------------------------------------
if [ -z "${PG_PASSWORD:-}" ] || [ -z "${PG_ADMIN_PASSWORD:-}" ]; then
    ENV_FILE="${PARKING_ENV_FILE:-$HOME/.local/share/parking-analytics/local.env}"
    [ -f "$ENV_FILE" ] || fail "PG_PASSWORD or PG_ADMIN_PASSWORD is not set and $ENV_FILE does not exist."
    . "$ENV_FILE"
fi
[ -n "${PG_PASSWORD:-}" ] && [ -n "${PG_ADMIN_PASSWORD:-}" ] || fail "PG_PASSWORD or PG_ADMIN_PASSWORD is not set."
export PG_HOST="${PG_HOST:-localhost}" PG_PORT="${PG_PORT:-5432}" PG_USER="${PG_USER:-analyst}" PG_PASSWORD
ADMIN_USER="${PG_ADMIN_USER:-parking}"
case "$PG_HOST" in
    localhost|127.0.0.1|::1) ;;
    *) fail "PG_HOST is $PG_HOST. This script only works with a local database." ;;
esac
if [ -n "${PG_BIN:-}" ]; then PATH="$PG_BIN:$PATH"; fi
command -v pg_restore >/dev/null && command -v psql >/dev/null || fail "pg_restore or psql not found (set PG_BIN)."

# Commands of the owner. The password is only passed through the environment.
as_owner() { local program="$1"; shift; PGPASSWORD="$PG_ADMIN_PASSWORD" "$program" -h "$PG_HOST" -p "$PG_PORT" -U "$ADMIN_USER" "$@"; }
query() { as_owner psql -X -qAt -v ON_ERROR_STOP=1 -v start="$START_DATE" -v end="$END_DATE" -d "$DATABASE"; }

pg_restore --list "$DUMP" >/dev/null 2>&1 || fail "Not a readable PostgreSQL dump (custom format): $DUMP"
DATABASE="parking_$(echo "$LAST_DAY" | tr -d -)_$(date +%Y%m%d_%H%M%S)"

# ----------------------------------------------------------------------------
# Backup of analysis/, restored if any step fails
# ----------------------------------------------------------------------------
WORK="$(mktemp -d)"
CREATED=false; TOUCHED=false
finish() {
    status=$?
    if [ "$status" -ne 0 ]; then
        if $TOUCHED; then
            rm -f "$FOLDER/analysis/results_summary.json"
            cp -p "$WORK/backup/"* "$FOLDER/analysis/"
            echo "The previous notebooks, figures, results and end date in analysis/ were restored." >&2
        fi
        if $CREATED; then
            echo "The new database $DATABASE is still there. If you do not need it: dropdb -h $PG_HOST -p $PG_PORT -U $ADMIN_USER $DATABASE" >&2
        fi
        echo "Update NOT finished." >&2
    fi
    rm -rf "$WORK"
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT TERM

# ----------------------------------------------------------------------------
step "Restore $(basename "$DUMP") into the new database $DATABASE"
as_owner createdb "$DATABASE" || fail "Could not create the database $DATABASE."
CREATED=true
as_owner pg_restore --no-owner --no-privileges --exit-on-error -d "$DATABASE" "$DUMP" || fail "The restore failed."

step "Read rights for $PG_USER"
as_owner psql -X -q -v ON_ERROR_STOP=1 -v db="$DATABASE" -v reader="$PG_USER" -d "$DATABASE" <<'SQL' || fail "Could not set the read rights."
GRANT CONNECT ON DATABASE :"db" TO :"reader";
GRANT USAGE ON SCHEMA public TO :"reader";
GRANT SELECT ON ALL TABLES IN SCHEMA public TO :"reader";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO :"reader";
SQL

step "Event migration (server/sql/03_extend_events.sql)"
PGOPTIONS="-c client_min_messages=warning" as_owner psql -X -q -v ON_ERROR_STOP=1 -d "$DATABASE" \
    -f "$FOLDER/server/sql/03_extend_events.sql" || fail "The event migration failed."

# ----------------------------------------------------------------------------
step "Completeness from $START_DATE to $LAST_DAY"
PROBLEMS="$(query <<'SQL'
WITH days AS (
    SELECT day::date AS day,
           day::timestamp AT TIME ZONE 'Europe/Zurich' AS starts_at,
           (day::timestamp + INTERVAL '1 day') AT TIME ZONE 'Europe/Zurich' AS ends_at
    FROM GENERATE_SERIES(:'start'::timestamp, :'end'::timestamp - INTERVAL '1 day', INTERVAL '1 day') AS day
),
slots AS (
    SELECT d.day, EXTRACT(EPOCH FROM d.ends_at - d.starts_at) / 900 AS expected,
           COUNT(DISTINCT DATE_BIN(INTERVAL '15 minutes', l.run_at, d.starts_at)) AS found
    FROM days AS d
    LEFT JOIN collection_log AS l ON l.notebook = '01a_collect_parking_data'
         AND l.run_at >= d.starts_at AND l.run_at < d.ends_at
    GROUP BY d.day, d.starts_at, d.ends_at
),
cities(city) AS (VALUES ('be'), ('bs'), ('lu'), ('sg'), ('wi'), ('zh')),
-- MeteoSwiss marks an hour with its end, so the last hour of a day ends at the next midnight
weather AS (
    SELECT d.day, c.city, EXTRACT(EPOCH FROM d.ends_at - d.starts_at) / 3600 AS expected, COUNT(w.time_utc) AS found
    FROM days AS d
    CROSS JOIN cities AS c
    LEFT JOIN weather_stations AS s USING (city)
    LEFT JOIN weather_hourly AS w ON w.station_abbr = s.station_abbr
         AND w.time_utc > d.starts_at AND w.time_utc <= d.ends_at
    GROUP BY d.day, c.city, d.starts_at, d.ends_at
)
SELECT FORMAT('%s  parking runs: %s of %s time slots', day, found, expected::integer) FROM slots WHERE found < expected
UNION ALL
SELECT FORMAT('%s  weather %s: %s of %s hours', day, city, found, expected::integer) FROM weather WHERE found < expected
ORDER BY 1;
SQL
)" || fail "The completeness check could not be executed."
if [ -n "$PROBLEMS" ]; then
    echo "$PROBLEMS" >&2
    fail "The data is not complete up to $LAST_DAY. Choose an earlier last day or a newer dump."
fi
echo "All time slots and weather hours are there."

WARNINGS="$(query <<'SQL'
WITH period AS (
    SELECT :'start'::timestamp AT TIME ZONE 'Europe/Zurich' AS starts_at,
           :'end'::timestamp AT TIME ZONE 'Europe/Zurich' AS ends_at
)
SELECT FORMAT('%s  %s failed parking runs in %s', (l.run_at AT TIME ZONE 'Europe/Zurich')::date, COUNT(*), l.source)
FROM collection_log AS l CROSS JOIN period AS p
WHERE NOT l.ok AND l.notebook = '01a_collect_parking_data' AND l.run_at >= p.starts_at AND l.run_at < p.ends_at
GROUP BY (l.run_at AT TIME ZONE 'Europe/Zurich')::date, l.source
UNION ALL
SELECT FORMAT('%s  %s hours with a missing weather value in %s',
              ((w.time_utc - INTERVAL '1 hour') AT TIME ZONE 'Europe/Zurich')::date, COUNT(*), s.city)
FROM weather_hourly AS w JOIN weather_stations AS s USING (station_abbr) CROSS JOIN period AS p
WHERE w.time_utc > p.starts_at AND w.time_utc <= p.ends_at
  AND (w.temperature IS NULL OR w.precipitation IS NULL OR w.sunshine IS NULL OR w.humidity IS NULL OR w.wind_speed IS NULL)
GROUP BY ((w.time_utc - INTERVAL '1 hour') AT TIME ZONE 'Europe/Zurich')::date, s.city
ORDER BY 1;
SQL
)" || fail "The completeness check could not be executed."
if [ -n "$WARNINGS" ]; then
    echo "Warnings (these gaps stay gaps, they do not stop the update):"
    echo "$WARNINGS"
fi

# ----------------------------------------------------------------------------
step "Events (Notebook 01d, output in a temporary folder)"
if ! (cd "$FOLDER/data_collection" &&
      PG_USER="$ADMIN_USER" PG_PASSWORD="$PG_ADMIN_PASSWORD" PG_DATABASE="$DATABASE" \
      jupyter nbconvert --to notebook --execute --output-dir "$WORK" --output events.ipynb \
          01d_collect_event_data.ipynb >"$WORK/events.log" 2>&1); then
    tail -n 30 "$WORK/events.log" >&2
    fail "Notebook 01d failed."
fi
MANUAL="$(query <<'SQL'
SELECT CASE WHEN ok THEN 'ok' ELSE COALESCE(message, 'unknown error') END
FROM collection_log WHERE notebook = '01d_collect_event_data' AND source = 'manual'
ORDER BY run_at DESC, id DESC LIMIT 1;
SQL
)" || fail "Could not read the log of Notebook 01d."
[ "$MANUAL" = "ok" ] || fail "events_manual.csv was not imported: $MANUAL"

# Same rules as Notebook 03 (decisions 6 to 10), for events in the analysis window that took place:
# large events with a documented visitor number and a known start time, and seasonal events of more than 14 days
COUNTING="$(query <<'SQL'
WITH held AS (
    SELECT *, (start_time AT TIME ZONE 'Europe/Zurich') AS starts, (end_time AT TIME ZONE 'Europe/Zurich') AS ends
    FROM events
    WHERE status = 'held'
      AND start_time < :'end'::timestamp AT TIME ZONE 'Europe/Zurich'
      AND COALESCE(end_time, start_time) >= :'start'::timestamp AT TIME ZONE 'Europe/Zurich'
),
marked AS (
    SELECT *, COALESCE(category = 'seasonal' AND ends::date - starts::date + 1 > 14, FALSE) AS long_seasonal FROM held
)
SELECT FORMAT('%s large, %s long seasonal',
              COUNT(*) FILTER (WHERE NOT long_seasonal AND size_class = 'large' AND attendance IS NOT NULL
                                 AND COALESCE(attendance_basis, '') NOT LIKE 'capacity_upper_bound%'
                                 AND starts::time <> '00:00'),
              COUNT(*) FILTER (WHERE long_seasonal))
FROM marked;
SQL
)" || fail "Could not count the events."
[ "$COUNTING" != "0 large, 0 long seasonal" ] ||
    fail "No event counts for the analysis. Check status and attendance in data_collection/events_manual.csv."
echo "Events that count in the window: $COUNTING"

# ----------------------------------------------------------------------------
step "All analysis notebooks"
mkdir "$WORK/backup"
for file in "$FOLDER"/analysis/*.ipynb "$FOLDER"/analysis/*.png "$FOLDER"/analysis/*.csv "$FOLDER"/analysis/*.html "$FOLDER"/analysis/*.json; do
    if [ -f "$file" ]; then cp -p "$file" "$WORK/backup/"; fi
done
TOUCHED=true

# The notebooks show the status (provisional or final) of this file. A failure restores the old version.
python3 - "$WINDOW_FILE" "$END_DATE" "$PROVISIONAL" <<'PY'
import json, sys
path, end_date, provisional = sys.argv[1:]
window = json.load(open(path, encoding="utf-8"))
window["end_date_exclusive"] = end_date
window["provisional"] = provisional == "true"
with open(path, "w", encoding="utf-8") as file:
    file.write(json.dumps(window, indent=2) + "\n")
PY
PARKING_END_DATE="$END_DATE" PG_DATABASE="$DATABASE" bash "$FOLDER/run_all.sh" --with-check

step "Comparison of the old and new results"
OLD_RESULTS="$WORK/backup/results_summary.json"
if [ ! -f "$OLD_RESULTS" ]; then
    echo "There is no previous results_summary.json, so all values are listed as new."
    OLD_RESULTS="$WORK/no_results.json"
    echo "{}" >"$OLD_RESULTS"
fi
python3 "$FOLDER/analysis/compare_results.py" "$OLD_RESULTS" \
    "$FOLDER/analysis/results_summary.json" "$FOLDER/analysis/results_comparison.csv"

if $PROVISIONAL; then STATUS="provisional"; else STATUS="final"; fi
cat <<EOF

== Update finished: $START_DATE to $LAST_DAY, $STATUS
Database: $DATABASE (set PG_DATABASE=$DATABASE to run single notebooks on it)
Next steps:
  1. Read the comparison above, first "TEXT CHANGED" (verdicts). Table: analysis/results_comparison.csv
  2. Work through docs/FINAL_UPDATE.md (texts that depend on the results or on the period).
  3. python analysis/update_readme.py writes the results section of README.md.
  4. Update the numbers and figures of the presentation with the presentation script named in docs/FINAL_UPDATE.md.
  5. Check the changes with git diff, then commit.
EOF
