# Decisions

Methodological and practical decisions for the final analysis, with the reason for each.
Decisions 1–12 were written down on 24 December 2026, before any model with calendar or event variables was run.

## Analysis window

**1. Provisional end date.** The current results run from 27 October to 23 December 2026 inclusive (`PARKING_END_DATE=2026-12-24`, exclusive).
23 December is the last day with all 96 quarter-hour runs in `collection_log` and weather for all six stations from 00:00 to 24:00.
The final end date is still open (probably 27 December 2026). All results and the presentation are marked as provisional until then.

**2. Gaps stay gaps.** Missing runs and weather hours are documented in Notebook 00 and are never filled in.

## Public holidays

**3. Descriptive analyses exclude public holidays.** The daily profiles, the map, the ANOVA and the k-means clustering (Notebooks 04, 05, 06, 09) describe ordinary days.
Their main version leaves out public holidays of the canton. Each notebook also shows the comparison including public holidays.
Reason: on a public holiday most shops and offices are closed. A single such day can distort a weekday or Saturday profile, above all when only a few Saturdays are available.

**4. Regression and classification keep public holidays.** Notebooks 07 and 08 keep these days and add a control variable (`public_holiday`).
Sensitivity checks repeat the models without public and school holidays.

**5. Holiday coefficients are controls, not findings.** Up to 23 December only one Monday–Saturday city-day is a public holiday (Lucerne, 8 December).
All Saints' Day falls on a Sunday. School holidays start between 19 and 21 December, and Bern has none in the window.

## Events

**6. Inclusion rule, fixed before looking at occupancy.** An event is listed if at least 1,000 visitors per day were reported or expected.
It counts as `large` from 5,000 visitors per day. The people or agents who research the events do not see any occupancy data.

**7. Attendance is per day.** A reported total of a multi-day event is divided by its number of days and marked as such in `attendance_basis`.
If no visitor number is documented, `attendance` stays empty, `size_class` is `unknown` and the event does not enter the model variables.
The capacity of a venue is only given as a marked upper bound and never makes an event `large`.

**8. Planned events.** Events are researched up to 10 January 2027. Events that have not taken place yet have the status `planned`.
They count only once it is documented that they took place and how many people came. Until then they are ignored by Notebook 03.

**9. Time window of an event.** `event_hour` is 1 from two hours before the start until the end of a large event. Without a known end time, 3 hours are assumed.
`event_day` is 1 if this window overlaps with 10:00–18:00 on that day. For multi-day events the start and end times of the row are the daily opening hours, and the event counts on each day.

**10. Long seasonal events.** Seasonal events that last more than 14 days, such as Christmas markets, are kept separately as `seasonal_event`.
They run almost in parallel with the calendar weeks and can hardly be separated from the week effect.
`seasonal_event` only appears in descriptions and in one sensitivity check, never in the main models. It therefore needs a documented event (`held`) but no visitor number: hardly any Christmas market publishes one.

**11. Basel Autumn Fair (Herbstmesse).** The fair lasts more than 14 days, but it is a city event and not a seasonal event in the sense of decision 10. It therefore counts in `event_day` and `event_hour`.
Reason: it takes place in one city only, so the week effect that all cities share does not absorb it.
A sensitivity check moves it to `seasonal_event`. This decision was committed before any model with events was run.

## Hypotheses

**12. The decision rules stay as announced.**

- H1 is decided by the increase in R² of the time block compared with the weather block. The Wald test clustered by date is additional information at most.
- H2 counts as supported only if the direction is as expected (centre rises more than periphery) and both joint F-tests (`rain × type`, `rain × city`, clustered by city and date) have p < 0.05. If only a part holds, the verdict is "partly supported" and names that part. If the direction is wrong, H2 is not supported.

## Data and code

**13. Record without a garage ID in Basel.** Since 19 November 2026 the Basel feed contains a record without an ID, stored as `bs / None`. It is treated as an artefact of the feed and not as a new garage. It is not added to `garage_info.csv`.

**14. Split by time.** The split that trains on the earlier 80% of the days and tests on the last 20% runs without the calendar week, because a model cannot know the effect of a week it has never seen. Columns without variation in the training days are dropped and printed.

**15. PostgreSQL.** The project uses PostgreSQL instead of SQLite: it serves the same purpose, and it allows the collection around the clock on the server and shared access for the group.
