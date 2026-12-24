"""Shared settings of Notebooks 00 and 02-10: analysis window, database connection and results file.

The window is defined once in analysis_window.json. The environment variable
PARKING_END_DATE (exclusive, local date in Zurich) overrides the end date.
"""
import json
import os
from datetime import date, timedelta
from pathlib import Path

import numpy as np
from sqlalchemy import URL, create_engine

FOLDER = Path(__file__).resolve().parent
_window = json.loads((FOLDER / "analysis_window.json").read_text(encoding="utf-8"))

START_DATE = date.fromisoformat(_window["start_date"])
END_DATE = date.fromisoformat(os.getenv("PARKING_END_DATE") or _window["end_date_exclusive"])
LAST_DAY = END_DATE - timedelta(days=1)          # last day in the analysis
N_DAYS = (END_DATE - START_DATE).days
PROVISIONAL = bool(_window["provisional"])
if N_DAYS < 1:
    raise ValueError("PARKING_END_DATE must be later than the start date.")


def day_text(day):
    """27 October 2026 (without a leading zero)."""
    return f"{day.day} {day:%B %Y}"


WINDOW_TEXT = f"{day_text(START_DATE)} to {day_text(LAST_DAY)}"
STATUS_TEXT = "Provisional results" if PROVISIONAL else "Final results"

# Parameters of the shared SQL files
QUERY_PARAMS = {"start_date": START_DATE, "end_date": END_DATE}
RESULTS_FILE = FOLDER / "results_summary.json"


def read_only_engine():
    """Connect with the read-only user. The credentials come from PG_* variables (see README)."""
    return create_engine(
        URL.create(
            "postgresql+psycopg2",
            username=os.getenv("PG_USER", "analyst"),
            password=os.getenv("PG_PASSWORD"),
            host=os.getenv("PG_HOST", "localhost"),
            port=int(os.getenv("PG_PORT", "5432")),
            database=os.getenv("PG_DATABASE", "parking"),
        ),
        connect_args={"options": "-c default_transaction_read_only=on"},
    )


def _plain(value):
    """Convert NumPy and pandas values to plain JSON values (missing values become null)."""
    if isinstance(value, dict):
        return {str(key): _plain(item) for key, item in value.items()}
    if isinstance(value, (list, tuple, np.ndarray)):
        return [_plain(item) for item in value]
    if isinstance(value, (bool, np.bool_)):
        return bool(value)
    if isinstance(value, (int, np.integer)):
        return int(value)
    if isinstance(value, (float, np.floating)):
        return float(f"{value:.8g}") if np.isfinite(value) else None
    if value is None or isinstance(value, str):
        return value
    if hasattr(value, "isoformat"):
        return value.isoformat()
    raise TypeError(f"Cannot store {type(value)} in the results file.")


def save_results(section, values):
    """Replace one section (the notebook number) in results_summary.json."""
    results = {}
    if RESULTS_FILE.is_file():
        results = json.loads(RESULTS_FILE.read_text(encoding="utf-8"))
    results["meta"] = {
        "start_date": START_DATE.isoformat(), "last_day": LAST_DAY.isoformat(),
        "days": N_DAYS, "window": WINDOW_TEXT, "provisional": PROVISIONAL,
    }
    results[section] = _plain(values)
    ordered = {key: results[key] for key in ["meta", *sorted(k for k in results if k != "meta")]}
    RESULTS_FILE.write_text(json.dumps(ordered, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Saved section {section} to {RESULTS_FILE.name}")
