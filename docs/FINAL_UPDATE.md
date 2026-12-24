# Final update

How to replace the provisional results with the final ones, and which sentences a person must check afterwards.

State: 24 December 2026, provisional window 27 October to 23 December 2026. The examples below assume that 27 December is the last day. Replace the date if you decide on another one.

## 1. Steps

1. **Review the planned events first.** In `data_collection/events_manual.csv`, 71 of 159 events still have the status `planned`, and 58 of them start on or before 27 December. For each event that took place, set `status` to `held` and add the visitor number (`attendance`, `attendance_basis`, `size_class`) with its source. Without a published number, `attendance` stays empty and `size_class` stays `unknown` (decisions 7 and 8). Known gaps: SC Bern on 19 and 23 December, four home games of the ZSC Lions, the Christmas markets in Bern and Winterthur.
2. **Create the dump on 28 December after 08:15.** The weather of 27 December is complete only after the collector run at about 08:10. The automatic backup runs at 03:30 and is therefore too early. On the server:

   ```bash
   cd /opt/parking_analytics/server
   docker compose exec -T db pg_dump -U parking -Fc parking > backups/parking_final.dump
   ```

   Copy the file into the folder `input/` of the repository. Git ignores this folder.
3. **Update the Python environment of the project** once: `pip install -r requirements.txt`. The slides need `python-pptx`.

4. **Repeat the analysis:**

   ```bash
   ./update_data.sh input/parking_final.dump 2026-12-27 --final
   ```

   The script stops if time slots or weather hours are missing. At the end it compares the old and the new results. Read `TEXT CHANGED` first, because this part shows changed verdicts.
5. **Update the README:** `python analysis/update_readme.py`
6. **Update the slides.** Close the presentation in PowerPoint, then:

   ```bash
   python presentation/update_presentation.py --check   # only shows the differences
   python presentation/update_presentation.py           # changes the deck and keeps a backup next to it
   ```

7. **Read the warnings of the script and go through the tables in section 3.** Rewrite the sentences that no longer fit.
8. **Look at every slide and export the PDF** in PowerPoint (File > Export, format PDF) as `presentation/presentation_group_07.pdf`. The script does not create the PDF.
9. **Practise once with a clock.** The notes have about 1,850 spoken words, which is about 14 minutes at 130 words per minute. The limit is 15 minutes.
10. `python presentation/update_presentation.py --check` must end with «All numbers match.» or «All numbers that were found match. N warnings: check these sentences by hand.» Only wrong numbers, old pictures and missing results are errors. Warnings do not block, but read each one. Then check `git diff` and commit. The deck and the PDF are not in Git. Upload them to Moodle.

The deck exists only on the computers of the group. Copy it to the other members before you edit it, and work on one copy only.

## 2. What the scripts update by themselves

| Script | Updates |
|---|---|
| `update_data.sh` | `analysis_window.json`, all notebooks with their tables, figures and generated texts, all CSV files, the interactive map, `results_summary.json` |
| `analysis/update_readme.py` | The section between the two `RESULTS` markers in `README.md` |
| `presentation/update_presentation.py` | **Numbers and dates** on slides 7, 10 to 17, 20, 22, 23, 26 and 27 and in the notes of slides 2, 7 and 10 to 15 |
| | **Pictures** on slides 10 to 15 and 22 to 27, including the notebook extracts in the appendix |
| | **Label** «Provisional results, data up to …»: new date, and hidden when `meta.provisional` is false |

The script finds slides, shapes and sentences with the list in `presentation/slide_bindings.json`. You can move slides and pictures and edit the texts and notes in PowerPoint. The script changes only the numbers and never rewrites a sentence. Its warnings mean:

- **not found in the deck:** you rewrote the sentence around a number. Update this number by hand.
- **no value in the results:** the key does not exist in `results_summary.json`. Check whether all notebooks ran.
- **statement no longer fits the results:** the sentence must be rewritten by hand (section 3.1).

**After you rewrite a sentence**, adapt its entry in `presentation/slide_bindings.json`, so that the warning disappears and the number is still updated next time:

- *The sentence still has a number:* find the old sentence under `texts` and copy your new sentence into `text`. Keep the placeholders in braces, for example `{04/garages_usable|int} garages have usable data`.
- *The sentence has no number any more:* delete the whole entry from `{` to `}`, with its comma.
- *A statement has changed*, for example a verdict: under `statements`, change `says` and the condition in `if`, or delete the entry.

Run `--check` again. If you have made a mistake in the file, Python reports the line. Restore the file with `git checkout presentation/slide_bindings.json`.

If something goes wrong with the deck, use the backup `presentation/presentation_group_07_backup_<date>_<time>.pptx`.

## 3. Sentences that depend on the result or the period

Keys are paths in `analysis/results_summary.json`. «Centre» and «Periphery» are the rows with this label and the outcome «Mean occupancy» in `07.h2.effects`.

### 3.1 Slides and notes: the script gives a warning

| Slide | Present wording | Key | Change it when |
|---|---|---|---|
| 2 notes | «All results are provisional: they include the data up to 23 December.» | `meta.provisional` | the results are final. New sentence: «Our data run from 27 October to 27 December.» |
| 7, 23 | «No row is lost.» / «every join keeps all rows»; notes: «the joins do not lose a single one» | `02.garage_hours`, `03.garage_hours` | the two numbers differ |
| 10 title, text, notes | «Weekdays fill earlier, Saturdays stay fuller» / «stay fuller in the evening» | `04.saturday_above_weekday_from_hour` | the hour is not between 12 and 17 |
| 11 title, text, notes | «The city averages lie close together» / «about two thirds full» | `04.mean_occupancy_by_city_pct`, `06.anova.p_city`, `06.anova.p_city_hc3` | a city mean is below 58% or above 75%, or p < 0.05 |
| 14, 17 and notes | «no clear difference» between the cities | `06.anova.p_city`, `06.anova.p_city_hc3` | p < 0.05 |
| 12 title, box, notes; 17 title, table, answer, notes | «H1 supported: time explains far more» / «The clock tells us more than the weather» | `07.h1.verdict` | the verdict is not `supported` |
| 12 | «After that, weather adds only …» | `07.h1.delta_r2_weather_after_time` | the value is 0.005 or higher |
| 12 notes, 26 | Lower error with time on the last days: «better, but far from perfect» | `07.h1.time_predicts_well_on_last_days` | the value is false |
| 13 title, box, notes; 17 table, notes | «H2 not supported» | `07.h2.verdict` | the verdict changes |
| 13 title, text, notes; 17 | «rainy days, emptier centre» / «in the opposite direction» / «Our verdict rests on the wrong direction in the centre» | Centre: `ci_high_pp`; `07.h2.type_gap_pp` | one of the two values is 0 or higher. Then the centre result is no longer clearly negative |
| 13 box, notes | «Periphery: no clear change» | Periphery: `ci_low_pp`, `ci_high_pp` | the interval does not include 0 |
| 13 text, notes | «borderline» / «just significant» | `07.h2.p_type_clustered`, `07.h2.difference_checks.borderline` | p is 0.05 or higher, or `borderline` is false |
| 13 text, notes; 17 | «Rain × city: not significant» / «does not differ clearly between the cities» | `07.h2.p_city_clustered` | p < 0.05 |
| 14 title, notes; 17 answer | «Centre garages are fuller» / «this is significant» | `06.anova.type_gap_ci_low_pp`, `06.anova.p_type` | the lower limit is 0 or lower, or p is 0.05 or higher |
| 14 title, text, notes; 17 table, notes; 21 | «two profiles» / «no separate shopping profile» | `09.chosen_k`, `09.clusters` | k is not 2, or a profile has another name |
| 14 | «The separation is weak» / «The groups overlap» | `09.silhouette` | the value is 0.5 or higher |
| 14, 27 | «this depends on the number of clusters» / «the chi-squared result is not stable» | `09.chi_squared.p`, `09.chi_squared.other_k.k_3.p` | both p-values are on the same side of 0.05 |
| 14 notes | «All-day demand … stays higher in the evening and on Saturdays» | `09.clusters`: `evening_share` of `All-day demand` and `Commuter (weekday)` | the first value is below 0.8, or the second is 0.8 or higher |
| 14 notes | «much emptier on Saturdays» (commuter garages) | `09.clusters.Commuter (weekday).saturday_ratio` | the value is above 0.8 |
| 15 title, box, notes; 17 table, notes | «Our models do not beat the simple baseline» / «not better» | `08.verdict` | the verdict is not `not better than the baseline` |
| 17 table, notes | «Partly: good ranking, but only about half of the full hours found on the last 12 days» | `08.last_days.threshold_95.forest`: `auc`, `recall` | AUC is 0.8 or lower, or recall is not between 0.4 and 0.6 |
| 16, 18 | «H1 and H2 have the same verdict without these two garages» / «we checked our hypotheses without them» | `07.h1.sensitivity.without_constant_feed_90.verdict`, the same key in `07.h2` | one of the two verdicts is different from the main verdict |
| 15 notes, 26 | «the random forest only …» / «Its warnings are a bit more precise» / «warns less often» | `08.last_days.threshold_95`: `recall` and `precision` of `baseline` and `forest` | the forest has the higher recall or the lower precision |
| 26 | «Weather does not lower it further.» | `07.h1.holdout.last_days.models`: `rmse_pp` of `ols_t` and `ols_tw` | the model with weather is at least 0.1 pp better |
| 27 | «It got colder over the weeks» | `07.correlation.pairs.week_number__temperature` | r is 0 or higher, or p is 0.05 or higher |
| 17 use, notes | «Operators: could test prices by hour and weekday. A weather feature adds little.» | `07.h1.verdict` | H1 is no longer supported |
| 16 table, notes | «One season only» / «few holidays» | `meta.days` | the window has 100 days or more |

### 3.2 Slides and notes: check by hand, no warning

| Slide | Present wording | Key or source | Change it when |
|---|---|---|---|
| 13 text, notes; 17 use | «perhaps people postpone shopping when it rains» (our conjecture, not tested) | Centre: `effect_pp` | the centre is no longer emptier on rainy days. Then delete it |
| 14 text, notes | «In the concept we saw three profiles. More data changed this.» | `09.chosen_k` | k is 3 again |
| 15 box | «0.92 vs. 0.92» | `08.last_days.threshold_95.baseline.auc`, `…forest.auc` | never by hand. But if one number is clearly higher, explain the difference in the notes |
| 16 table, notes | «few holidays», «We do not interpret the results for holidays and events» | `03.mon_sat_city_days.public_holiday.all` | the wording can stay with a window up to 27 December: 25 and 26 December add only a few city-days |
| 3 notes; 8 | St. Gallen example; example row Parkhaus Manor, 21 November, 14:00 | `analysis/parking_data_enriched.csv` | only if the cleaning rules change. A longer window does not change the row |
| 18 | «Listed 159 events with a source» | rows in `events_manual.csv` | you add or delete events |
| 16, 18, notes | «Two garages sent almost the same value for weeks» / «two garages almost all the time» | `07.h2.constant_feed_garages.limit_90` | the list does not have exactly two garages any more |
| 18, notes | «One looked like the fullest garage of all» (Rebgasse) | `10.highest_full_hours_garage` | never. It describes what happened during the work |
| 22 | «Four of ten event pages failed in every run. We researched events for these venues separately, with AI. Some may be missing.» | log table in Notebook 00, cell [12] | one of these pages works, or another one fails in every run |
| 21 | «Open: Gemini entry in AI_USAGE.md» | no key | the group has completed the entry |
| 10, 13, 15, 25, 27 | Alternative texts of the pictures (right click > View Alt Text), for example «The baseline has the highest recall» | same keys as the slide | the picture shows another pattern |
| 21 to 27 | Cell numbers such as «Notebook 07, cell [9]» | execution numbers in the notebooks | you add or delete code cells |
| 21 | «Material on Moodle: Open: upload by the group» | no key | after the upload |

### 3.3 README.md, AI_USAGE.md and docs/

| File | Present wording | Key or source | Change it when |
|---|---|---|---|
| `README.md`, below the results | «A possible explanation for the H2 result: some shopping trips to the centre are postponed or cancelled when it rains.» | `07.h2.centre_effect_pp`, `07.h2.verdict` | the centre is no longer emptier on rainy days, or H2 is supported. Then delete or rewrite it |
| `README.md`, below the results | «Their coefficients are not interpreted, because the window has very few holidays.» | `03.mon_sat_city_days` | it can stay for 27 December. Check it for a longer window |
| `README.md`, results section | «The difference between centre and periphery is borderline …» | written by `update_readme.py` | never by hand |
| `AI_USAGE.md` | «The number of clusters changed from three to two with more data» | `09.chosen_k` | k changes again. Add a new row and keep the old one |
| `AI_USAGE.md` | «H1 and H2 have the same verdict in all variants.» | `07.h1.sensitivity`, `07.h2.sensitivity`: `verdict` | one variant has another verdict. Add a new row |
| `AI_USAGE.md` | «159 events with a source URL» | rows in `events_manual.csv` | you use AI to add events. Add a new row |
| `AI_USAGE.md` | Gemini row «to be completed» | no key | always, before the submission |
| `docs/DECISIONS.md` 1 | «Provisional end date …» «The final end date is still open» | `meta.last_day`, `meta.provisional` | always: name the final end date and the reason |
| `docs/DECISIONS.md` 5 | «only one Monday–Saturday city-day is a public holiday (Lucerne, 8 December)»; «School holidays start between 19 and 21 December, and Bern has none in the window» | `03.mon_sat_city_days` | always: 25 and 26 December are new public holidays. Check the school holidays of Bern |
| `docs/DECISIONS.md` 8 | «Zibelemärit is the only counting event with an expected number» | `attendance_basis` in `events_manual.csv` | you find a counted number, or another event counts with an expected number |
| `docs/DECISIONS.md` 16 | «about 100 alone and more than 1,000 after the other block» | `07.h1.factor_alone`, `07.h1.factor_after_other_block` | the factors are clearly different |
| `docs/DECISIONS.md` 18, 19 | limits of 0.01 (baseline) and of 0.8 and 1.1 (names of the profiles) | `08`, `09.clusters` | never. But if a value lies close to a limit, say so in the text |
| `docs/DECISIONS.md` 21 | «32 event days in Bern»; «The models without calendar and event controls lead to the same verdicts» | `03.mon_sat_city_days.event_day.be`; `07.h2.sensitivity.no_calendar_controls.verdict` | the number or the verdict changes |
| `docs/OPEN_POINTS.md`, State | «24 December 2026, provisional window up to 23 December 2026» and the section «Final data» | `meta` | always |
| `docs/OPEN_POINTS.md`, events | ice hockey numbers, Christmas markets in Bern and Winterthur, status `planned` | `events_manual.csv` | after step 1 |
| `docs/OPEN_POINTS.md`, constant feeds | «54 days»; «Basel falls from 70.4% to 68.3% and St. Gallen rises from 69.9% to 73.7%» | `00.frozen_free_spaces_longest_days_in_analysis`, `04.mean_occupancy_by_city_pct`, `04.mean_occupancy_by_city_without_constant_feeds_pct` | the numbers change (very likely) |
| `docs/OPEN_POINTS.md` | «Only 45.5% of its measurements are usable» (Parkhaus Messe Zürich) | not in the results: count it with SQL, or delete the number. `analysis/garage_clusters.csv` lists the garages that are used | the number changes (likely), or the garage is used again |
| `docs/OPEN_POINTS.md` | «29 city-days, mostly ice hockey» | not in the results: count it from the events that count, or delete the number | new ice hockey events count (likely) |
| `docs/OPEN_POINTS.md` | «only one city-day … is a public holiday (Lucerne, 8 December), and 17 are school holidays» | `03.mon_sat_city_days` | always |
| `docs/OPEN_POINTS.md` | «Holiday collector: the last log entry … is from 27 October 2026» | log table in Notebook 00 | the timer on the server is repaired |

### 3.4 Fixed texts in the notebooks

The conclusions in the notebooks are written by code and follow the new results. These texts are fixed:

| Notebook, cell | Present wording | Key | Change it when |
|---|---|---|---|
| 04, «Event days and school holidays» | «School holidays lie shortly before Christmas, so they cannot be separated from that season.» | `03.mon_sat_city_days.school_holiday` | the window goes beyond 27 December: «lie around Christmas» |
| 05 [11] and 10 [15], [19] | The code names the city or garage with the highest value, without the note about the constant feeds | `04.city_order_depends_on_constant_feeds`, `10.highest_full_hours_garage` | do not use these sentences on slides as long as the first key is true |
| 07 [16] | `AUTUMN_WINDOW_LAST_DAY = 2026-11-27` | no key | never. It is a fixed comparison with the concept |
| 07 [20] | «some shopping trips to the centre are postponed or cancelled when it rains» | `07.h2.centre_effect_pp` | the code adds the sentence only if the direction fits. Nothing to do |
| 08, text before the comparison | «The comparison is therefore exploratory. The test days are few …» | `08.splits` | it can stay |
| 07, 08, 09 | «autumn presentation», «concept presentation» | no key | never. They mean the presentation of 1 December |

After you change a text in a notebook, save it without deleting the outputs. The slides in the appendix show these outputs.
