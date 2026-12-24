"""Check that the current code still reproduces the autumn results (27 October to 27 November 2026).

Run it in a separate copy of the repository, because the notebooks overwrite their outputs:
    PARKING_END_DATE=2026-11-28 ./run_all.sh
    python analysis/check_regression.py
"""
import json
import sys
from pathlib import Path

r = json.loads((Path(__file__).resolve().parent / "results_summary.json").read_text(encoding="utf-8"))
if r["meta"]["last_day"] != "2026-11-27":
    sys.exit(f"ERROR: These results end on {r['meta']['last_day']}. The check needs PARKING_END_DATE=2026-11-28.")

# The autumn models had no calendar and event controls, and the ANOVA included public holidays
h1 = r["07"]["h1"]["sensitivity"]["no_calendar_controls"]
h2 = r["07"]["h2"]["sensitivity"]["no_calendar_controls"]
anova = r["06"]["anova_including_public_holidays"]
checks = [  # name, value, expected, tolerance (half a unit of the last published digit)
    ("Raw measurements", r["02"]["measurements_raw"], 332145, 0),
    ("Usable measurements", r["02"]["measurements_usable"], 292204, 0),
    ("Usable garages", r["02"]["garages_usable"], 98, 0),
    ("Garage-hours", r["02"]["garage_hours"], 73349, 0),
    ("H1 ΔR² time", h1["time_alone"], 0.24196, 5e-6),
    ("H1 ΔR² weather", h1["weather_alone"], 0.00468, 5e-6),
    ("H1 ΔR² time after weather", h1["time_after_weather"], 0.23731, 5e-6),
    ("H1 ΔR² weather after time", h1["weather_after_time"], 0.00002, 5e-6),
    ("H2 centre (pp)", h2["centre_effect_pp"], -1.36, 5e-3),
    ("H2 periphery (pp)", h2["periphery_effect_pp"], 2.57, 5e-3),
    ("H2 p rain × type", h2["p_type_clustered"], 0.00267, 5e-6),
    ("H2 p rain × city", h2["p_city_clustered"], 0.648, 5e-4),
    ("ANOVA p city", anova["p_city"], 0.787, 5e-4),
    ("ANOVA p type", anova["p_type"], 0.0016, 5e-5),
]
failed = 0
for name, value, expected, tolerance in checks:
    passed = abs(value - expected) <= tolerance
    failed += not passed
    print(f"{'ok    ' if passed else 'FAILED'}  {name}: {value:.6g} (expected {expected})")
sys.exit(f"{failed} of {len(checks)} checks failed." if failed else 0)
