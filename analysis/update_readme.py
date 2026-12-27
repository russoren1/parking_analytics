"""Write the results section of README.md from results_summary.json.

Usage (from any folder): python analysis/update_readme.py [--check]
  --check   changes nothing and returns an error if the section is out of date

Only the text between the two RESULTS markers is replaced.
"""
import json
import sys
from pathlib import Path

FOLDER = Path(__file__).resolve().parent
README = FOLDER.parent / "README.md"
START, END = "<!-- RESULTS:START (written by analysis/update_readme.py) -->", "<!-- RESULTS:END -->"
CITIES = {"be": "Bern", "bs": "Basel", "lu": "Lucerne", "sg": "St. Gallen", "wi": "Winterthur", "zh": "Zurich"}


def p_text(value):
    if value is None:
        return "not available"
    return "p < 0.001" if value < 0.001 else f"p = {value:.3f}"


def results_section(r):
    meta, h1, h2, anova = r["meta"], r["07"]["h1"], r["07"]["h2"], r["06"]["anova"]
    effect = {row["label"]: row for row in h2["effects"]
              if row["outcome"].lower().startswith("mean occupancy")}
    centre, periphery = effect["Centre"], effect["Periphery"]
    gap = next(row for label, row in effect.items() if label.startswith("Centre −"))
    events, calendar = r["03"]["events_counted_by_city"], r["03"]["mon_sat_city_days"]
    holdout = h1["holdout"]["last_days"]["models"]
    chi = r["09"]["chi_squared"]
    k_matters = len({value < 0.05 for value in [chi["p"], *(other["p"] for other in chi["other_k"].values())]}) > 1
    status = "Provisional results" if meta["provisional"] else "Final results"

    def interval(row):
        return f"{row['effect_pp']:+.2f} pp | {row['ci_low_pp']:+.2f} to {row['ci_high_pp']:+.2f} | {p_text(row['p_clustered'])}"

    lines = [
        f"### {status}: {meta['window']}",
        "",
        f"**{r['02']['measurements_usable']:,} of {r['02']['measurements_raw']:,} raw measurements are usable "
        f"({r['02']['usable_pct']:.1f}%)**. They cover **{r['02']['garages_usable']} garages** "
        f"({r['02']['garages_by_type']['centre']} centre, {r['02']['garages_by_type']['periphery']} periphery) and give "
        f"{r['02']['garage_hours']:,} garage-hours. The collector ran in {r['00']['slots_collected']:,} of "
        f"{r['00']['slots_expected']:,} time slots.",
        "",
        f"**H1 · Time beats weather: {h1['verdict']}.** Increase in R² ({h1['garage_hours']:,} garage-hours):",
        "",
        "| Block | ΔR² alone | ΔR² after the other block |",
        "|---|---:|---:|",
        f"| Time | {h1['delta_r2_time_alone']:.5f} | {h1['delta_r2_time_after_weather']:.5f} |",
        f"| Weather | {h1['delta_r2_weather_alone']:.5f} | {h1['delta_r2_weather_after_time']:.5f} |",
        "",
        f"On the last {h1['holdout']['last_days']['test_days']} days, which the models have not seen, time lowers the RMSE from "
        f"{holdout['ols_0']['rmse_pp']:.1f} pp (garage average and controls) to {holdout['ols_t']['rmse_pp']:.1f} pp.",
        "",
        f"**H2 · Rain hits the centre harder: {h2['verdict']}.** Adjusted difference between rainy and dry days "
        f"({h2['garage_days']:,} garage-days, errors clustered by city and date):",
        "",
        "| | Effect | 95% CI | p |",
        "|---|---:|---:|---:|",
        f"| Centre | {interval(centre)} |",
        f"| Periphery | {interval(periphery)} |",
        f"| Centre minus periphery | {interval(gap)} |",
        "",
        f"Joint tests: rain × type {p_text(h2['p_type_clustered'])}, rain × city {p_text(h2['p_city_clustered'])}. "
        + ("The difference between centre and periphery is borderline: it depends on the definition and the clustering "
           f"(p < 0.05 in {h2['difference_checks']['below_0_05']} of {h2['difference_checks']['checks']} overlapping checks of the mean "
           f"occupancy, {p_text(h2['clustered_by_date']['difference']['p'])} with errors clustered by date). "
           if h2["difference_checks"]["borderline"] else
           f"The difference between centre and periphery is not significant in the main model. Without public and school holidays it is "
           f"{h2['sensitivity']['without_public_and_school_holidays']['type_gap_pp']:+.2f} pp "
           f"({p_text(h2['sensitivity']['without_public_and_school_holidays']['p_type_clustered'])}), which is also the wrong direction for H2. "
           f"In total, {h2['difference_checks']['below_0_05']} of {h2['difference_checks']['checks']} overlapping checks are below 0.05. "
           if h2["p_type_clustered"] >= 0.05 else "") +
        f"Rainy days per city: {', '.join(f'{CITIES[c]} {n:.0f}' for c, n in h2['rainy_days_by_city'].items())}.",
        "",
        "**Other results**",
        "",
        f"- **Cities and types (ANOVA):** centre garages are {anova['type_gap_pp']:.1f} pp fuller than periphery garages "
        f"({p_text(anova['p_type'])}). The city means do not differ clearly ({p_text(anova['p_city'])})."
        if anova["p_type"] < 0.05 <= anova["p_city"] else
        f"- **Cities and types (ANOVA):** garage type {p_text(anova['p_type'])}, city {p_text(anova['p_city'])}, "
        f"centre minus periphery {anova['type_gap_pp']:+.1f} pp.",
        f"- **Full garages (classification):** {r['08']['verdict']}.",
        f"- **Usage profiles (k-means):** k = {r['09']['chosen_k']}: "
        + ", ".join(f"{name} ({values['garages']} garages)" for name, values in r["09"]["clusters"].items())
        + f". Link with the garage type: {p_text(r['09']['chi_squared']['p'])} "
        "(chi-squared)" + (", but this depends on the number of clusters and on whether public holidays are included" if k_matters else "") + ". The names describe the shape of the profile, not the purpose of a trip.",
        f"- **Events:** {r['03']['events_counted']} large events count "
        f"({', '.join(f'{CITIES[c]} {n}' for c, n in events.items())}). From Monday to Saturday, "
        f"{calendar['event_day']['all']} of {calendar['mon_sat_days']['all']} city-days have a large event, "
        f"{calendar['school_holiday']['all']} are school holidays and {calendar['public_holiday']['all']} is a public holiday."
        if calendar["public_holiday"]["all"] == 1 else
        f"- **Events:** {r['03']['events_counted']} large events count "
        f"({', '.join(f'{CITIES[c]} {n}' for c, n in events.items())}). From Monday to Saturday, "
        f"{calendar['event_day']['all']} of {calendar['mon_sat_days']['all']} city-days have a large event, "
        f"{calendar['school_holiday']['all']} are school holidays and {calendar['public_holiday']['all']} are public holidays.",
        "",
        "All numbers come from [results_summary.json](analysis/results_summary.json), which the notebooks write.",
    ]
    return "\n".join(lines)


if __name__ == "__main__":
    results = json.loads((FOLDER / "results_summary.json").read_text(encoding="utf-8"))
    old = README.read_text(encoding="utf-8")
    if old.count(START) != 1 or old.count(END) != 1:
        sys.exit("ERROR: README.md needs exactly one pair of RESULTS markers.")
    before, rest = old.split(START)
    after = rest.split(END)[1]
    new = f"{before}{START}\n\n{results_section(results)}\n\n{END}{after}"
    if "--check" in sys.argv[1:]:
        sys.exit(0 if new == old else "ERROR: The results in README.md are out of date.")
    README.write_text(new, encoding="utf-8")
    print("README.md: results section " + ("unchanged" if new == old else "updated"))
