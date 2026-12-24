"""Compare two versions of results_summary.json, value by value.

Usage: python compare_results.py <old.json> <new.json> [<output.csv>]
Changed texts (for example a verdict) and new or missing values are listed first, then all numbers.
"""
import csv
import json
import sys
from pathlib import Path

COLUMNS = ["key", "old", "new", "difference", "relative_change_pct", "note"]
ORDER = ["TEXT CHANGED", "MISSING NOW", "NEW", "changed", "same"]


def leaves(value, key=""):
    """All single values of nested dictionaries and lists as {"07.h1.verdict": value}."""
    if isinstance(value, dict):
        items = value.items()
    elif isinstance(value, list):
        items = enumerate(value)
    else:
        return {key: value}
    result = {}
    for name, child in items:
        result.update(leaves(child, f"{key}.{name}" if key else str(name)))
    return result


def is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def compare(old, new):
    """One row per value that exists in at least one of the two versions."""
    old, new = leaves(old), leaves(new)
    rows = []
    for key in [*new, *(k for k in old if k not in new)]:
        a, b = old.get(key), new.get(key)
        difference = relative = ""
        if key not in old:
            note = "NEW"
        elif key not in new:
            note = "MISSING NOW"
        elif is_number(a) and is_number(b):
            note = "same" if a == b else "changed"
            difference = b - a
            relative = round(100 * difference / abs(a), 2) if a != 0 else ""
        else:
            note = "same" if a == b else "TEXT CHANGED"
        rows.append(dict(zip(COLUMNS, [key, a, b, difference, relative, note])))
    return sorted(rows, key=lambda row: ORDER.index(row["note"]))


def show(value):
    if value is None:
        return "-"
    return f"{value:.6g}" if isinstance(value, float) else str(value)


def main(old_file, new_file, output=None):
    old, new = (json.loads(Path(name).read_text(encoding="utf-8")) for name in (old_file, new_file))
    rows = compare(old, new)
    width = max([len(row["key"]) for row in rows] + [3])
    for note in ORDER:
        group = [row for row in rows if row["note"] == note]
        print(f"\n{note}: {len(group)}")
        if not group:
            continue
        print(f"  {'key':<{width}}  old -> new (difference, relative change)")
        for row in group:
            change = ""
            if note == "changed":
                relative = f", {row['relative_change_pct']:+}%" if row["relative_change_pct"] != "" else ""
                change = f"  ({row['difference']:+.6g}{relative})"
            print(f"  {row['key']:<{width}}  {show(row['old'])} -> {show(row['new'])}{change}")
    if output:
        with open(output, "w", newline="", encoding="utf-8") as file:
            writer = csv.DictWriter(file, fieldnames=COLUMNS)
            writer.writeheader()
            writer.writerows(rows)
        print(f"\nSaved {len(rows)} rows to {output}")


if __name__ == "__main__":
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    main(*sys.argv[1:])
