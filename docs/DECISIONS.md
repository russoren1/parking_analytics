# Decisions

Methodological and practical decisions for the final analysis, with the reason for each.
Decisions 1–12 were written down on 24 December 2026, before any model with calendar or event variables was run. The end date (decision 1) was fixed on 27 December 2026, before the final run. The numbers in decisions 5, 16 and 21 were updated after it.

## Analysis window

**1. End date.** The analysis covers 27 October to 26 December 2026 inclusive (`PARKING_END_DATE=2026-12-27`, exclusive).
26 December was the last complete day when we exported the database on 27 December: all 96 quarter-hour runs are in `collection_log`, and the weather for all six stations runs from 00:00 to 24:00. The window also contains both Christmas days (25 and 26 December).

**2. Gaps stay gaps.** Missing runs and weather hours are documented in Notebook 00 and are never filled in.

## Public holidays

**3. Descriptive analyses exclude public holidays.** The daily profiles, the map, the ANOVA and the k-means clustering (Notebooks 04, 05, 06, 09) describe ordinary days.
Their main version leaves out public holidays of the canton. Each notebook also shows the comparison including public holidays.
Reason: on a public holiday most shops and offices are closed. A single such day can distort a weekday or Saturday profile, above all when only a few Saturdays are available.

**4. Regression and classification keep public holidays.** Notebooks 07 and 08 keep these days and add a control variable (`public_holiday`).
Sensitivity checks repeat the models without public and school holidays.

**5. Holiday coefficients are controls, not findings.** Only 13 of 318 Monday–Saturday city-days are public holidays: 25 and 26 December in all six cities and 8 December in Lucerne.
All Saints' Day falls on a Sunday. School holidays cover 34 city-days. They start between 19 and 21 December, in Bern on 25 December.

## Events

**6. Inclusion rule, fixed before looking at occupancy.** An event is listed if at least 1,000 visitors per day were reported or expected.
It counts as `large` from 5,000 visitors per day. The people or agents who research the events do not see any occupancy data.

**7. Attendance is per day.** A reported total of a multi-day event is divided by its number of days and marked as such in `attendance_basis`.
If no visitor number is documented, `attendance` stays empty, `size_class` is `unknown` and the event does not enter the model variables.
The capacity of a venue is only given as a marked upper bound and never makes an event `large`.

**8. Planned events.** Events are researched up to 10 January 2027. Events that have not taken place yet have the status `planned`. Past events also keep this status if we found no report from after the event.
They count only once it is documented that they took place and a visitor number is published. Until then they are ignored by Notebook 03. Zibelemärit is the only counting event with an expected number (80,000) instead of a reported one.

**9. Time window of an event.** `event_hour` is 1 from two hours before the start until the end of a large event. Without a known end time, 3 hours are assumed.
`event_day` is 1 if this window overlaps with 10:00–18:00 on that day. For multi-day events the start and end times of the row are the daily opening hours, and the event counts on each day.

**10. Long seasonal events.** Seasonal events that last more than 14 days, such as Christmas markets, are kept separately as `seasonal_event`.
They run almost in parallel with the calendar weeks and can hardly be separated from the week effect.
`seasonal_event` only appears in descriptions and in one sensitivity check, never in the main models. It therefore needs a documented event (`held`) but no visitor number: hardly any Christmas market publishes one.

**11. Basel Autumn Fair (Herbstmesse).** The fair lasts more than 14 days, but it is a city event and not a seasonal event in the sense of decision 10. It therefore counts in `event_day` and `event_hour`.
Reason: it takes place in one city only, so the week effect that all cities share does not absorb it.
A sensitivity check moves it to `seasonal_event`. This decision was committed before any model with events was run.

## Hypotheses

**12. Decision rules.** The two criteria come from the concept presentation of 1 December 2026 (slide "Expected results and how we test them"): the ΔR² of time clearly larger than that of weather, and both joint F-tests with p < 0.05. The case "partly supported" and the wording for a wrong direction were written down on 24 December 2026, before the models ran on the new data.

- H1 is decided by the increase in R² of the time block compared with the weather block. The Wald test clustered by date is additional information at most.
- H2 counts as supported only if the direction is as expected (centre rises more than periphery) and both joint F-tests (`rain × type`, `rain × city`, clustered by city and date) have p < 0.05. If only a part holds, the verdict is "partly supported" and names that part. If the direction is wrong, H2 is not supported.

## Data and code

**13. Record without a garage ID in Basel.** Since 19 November 2026 the Basel feed contains a record without an ID, stored as `bs / None`. It is treated as an artefact of the feed and not as a new garage. It is not added to `garage_info.csv`.

**14. Split by time.** The split that trains on the earlier 80% of the days and tests on the last 20% runs without the calendar week, because a model cannot know the effect of a week it has never seen. Columns without variation in the training days are dropped and printed.

**15. PostgreSQL.** The project uses PostgreSQL instead of SQLite: it serves the same purpose, and it allows the collection around the clock on the server and shared access for the group.

## Limits used in the notebooks

These limits put the rules into code. They were written when the notebooks were rebuilt on 24 December 2026. The November results were already known then, so they are not a pre-registration. We checked that no verdict lies close to a limit.

**16. H1, "far better".** Time counts as far better than weather if its ΔR² is at least 5 times as large in both comparisons (alone and after the other block). The measured factor is about 170 alone and about 510 after the other block, so the exact limit does not matter.

**17. Prediction of later days.** Time predicts well if it removes at least 10% of the squared error of the garage mean on the last days. This statement is additional and does not decide H1.

**18. Classification.** A model beats the baseline only if recall, F1 and AUC at the 95% limit are each at least 0.01 higher in both splits. The concept presentation named "AUC clearly above 0.5, good recall". The comparison with the baseline is stricter.

**19. Names of the usage profiles.** The names follow from two ratios of the cluster profile: Saturday compared with weekdays (0.8 and 1.1) and evening compared with daytime (0.8). These limits were chosen after looking at the profiles. They only give names and never change the groups. The number of clusters follows the existing silhouette rule.

**20. Nearly constant feeds.** Two sensitivity checks leave out garages whose most frequent hourly value covers at least 95% or 90% of their hours. The main analysis keeps them.

**21. Rendez-vous Bundesplatz (Bern).** The light show lasts 36 days. Like the Basel Autumn Fair (decision 11) it is a city event in one city and counts in `event_day` and `event_hour`. Because the window starts two hours before the show at 19:00, every day until 21 November is an event day in Bern. This explains most of the 34 event days in Bern. The models without calendar and event controls lead to the same verdicts.
