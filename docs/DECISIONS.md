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

**19. Names and number of the usage profiles.** The names follow from two ratios of the cluster profile: Saturday compared with weekdays (0.8 and 1.1) and evening compared with daytime (0.8). These limits were chosen after looking at the profiles. They only give names and never change the groups.

The number of clusters was changed from two to three on 27 December 2026, after we had seen the results. The earlier code took the highest silhouette, which gave two groups. The autumn text also asked that the inertia curve supports the choice, and it does not support two. The silhouettes for 2, 3 and 4 groups are almost the same (0.29, 0.27, 0.26), so they are no good reason for a choice. Now the elbow decides: the strongest bend is at 3, the largest distance to the straight line at 4, and we take the smaller number. Three groups are also more stable than two when the period is split into halves. Four groups are a little more stable than three, but they mainly split the all-day group. With public holidays the strongest bend is at 2, so the number of groups is not certain. With three groups in both versions, only 2 of 96 garages change their group. H1, H2 and the prediction do not use the groups.

**20. Nearly constant feeds.** Two sensitivity checks leave out garages whose most frequent hourly value covers at least 95% or 90% of their hours. The main analysis keeps them.

Reason, added on 29 December 2026: Kreuzbleiche (St. Gallen) has sent 281 free spaces since our first measurement on 26 October. Rebgasse (Basel) changed normally until 30 October, 15:15, and has sent 0 free spaces since then. Each single measurement looks valid (open, new time stamp, valid capacity), so our filters keep it. We fixed the filters in November. To remove the two garages later by hand would be a choice after seeing the results. We therefore keep them, show the problem and repeat H1, H2 and the prediction without them.

**21. Rendez-vous Bundesplatz (Bern).** The light show lasts 36 days. Like the Basel Autumn Fair (decision 11) it is a city event in one city and counts in `event_day` and `event_hour`. Because the window starts two hours before the show at 19:00, every day until 21 November is an event day in Bern. This explains most of the 34 event days in Bern. The models without calendar and event controls lead to the same verdicts.

## Forecast (Notebook 11)

These rules were written down and committed on 27 December 2026, before the forecast was calculated. The results of Notebooks 07 and 08 were already known, and they cover the same days. The forecast is therefore a new test, but not a pre-registration. We do not change the rules after we have seen the results.

**22. Task.** On Sunday evening we predict the whole next week, for every garage and every hour from 06:00 to 21:00 (16 values per day, the last one covers 21:00 to 22:00).
There are two questions. How full? The target is `occupancy_mean`. Will it be full? The target is `full` (at least one measurement in the hour reaches 95%), and the forecast is a probability.

**23. Models.** We compare three models from the course, from simple to complex, all with the same features: linear regression (only "how full"), a decision tree and a random forest.
The random forest is our main model. We chose it before the test. If a simpler method is as good or better, we say so.
Settings, taken from Notebooks 07 and 08: tree with a depth of at most 4 and at least 40 rows per leaf; forest with at least 10 rows per leaf, 150 trees and a depth of at most 12 for "how full", 200 trees for "will it be full". There is no tuning. Predicted occupancies are cut off at 0% and 100%.

**24. Features.** All features are known on Sunday evening: hour, weekday, day type (Monday to Friday, Saturday, Sunday), usual pattern, occupancy at the same hour 7 days before, city, distance to the centre, capacity, public holiday, school holiday and large event (`event_hour`).
- The usual pattern is the mean of the target per garage, hour and day type. For "will it be full" it is the share of full hours. It uses training days only. For the training rows it is calculated out of fold by date (5 folds), so no row sees its own day. A public holiday keeps the day type of its weekday.
- A missing value 7 days before is replaced by the usual occupancy pattern. A garage without a pattern for an hour gets the mean of all garages for this hour and day type. The capacity is the median of the training days.
- The weather is left out. Nobody knows it for the next week, and H1 shows that it adds little.
- Large events are the events that count in Notebook 03. Their dates are public in advance, but we checked the visitor numbers afterwards. In real use, somebody has to estimate the size.

**25. Test.** Rolling test by week: train on all days up to Sunday, predict the next week, compare with reality, move on by one week. The first test week starts on 23 November, the last one covers 21 to 26 December. This gives four normal weeks and the Christmas week. The Christmas week is always shown separately.
All methods are compared on the same rows. Two garages with constant data (Kreuzbleiche and Rebgasse) stay in, but we also give the main values without them, and we do not show them as examples.
The selection of the garages and eleven corrected capacities come from Notebook 02, which uses the whole period. This is part of the data cleaning and not a feature.

**26. Comparison.** The simple method is the usual pattern of the garage without a model. The mean of the garage and the value 7 days before are shown in the notebook and in the appendix only.

**27. Measures.** How full: mean absolute error (MAE) in percentage points, RMSE, R² and the share of forecasts that are off by at most 10 points. Will it be full: precision, recall, F1 and AUC.
The threshold for "full" is chosen in the same way for all methods: the best F1 on the training days, with out-of-fold forecasts by date (5 folds), in steps of 0.01. Each test week has its own threshold.
Reliability: we group the forecast risks in steps of 10 points and compare them with the share of hours that were really full.

**28. When is a model better?** How full: the MAE over the four normal weeks is at least 0.5 points lower, and it is lower in at least three of the four weeks. Will it be full: F1 and AUC over the four normal weeks are both at least 0.01 higher. Otherwise we say that the model is not better.

**29. Alternative garage.** If the forest says "full", we suggest the nearest garage within 500 m with a forecast below 85% (straight line in LV95, nearest neighbour as in week 5). We count how often there is an alternative and how often it really had room (maximum below 95% in this hour). Garages with constant data are never suggested. Two entries at the same address (City West in Bern) are the same place and not an alternative to each other. For comparison we show how often the nearest garage had room without a forecast.

**30. Maps.** Both maps show a normal week without public holidays and events. The forest is trained on all days up to 26 December. The occupancy 7 days before is replaced by the usual pattern without public holidays, because Christmas was not a normal week. "Weekday" is the mean of the forecasts for Monday to Friday.

### Notes added after the calculation

The rules above are unchanged. A second calculation with separate code confirmed the results and showed four points that the rules did not mention:

- **Capacity (decisions 24 and 25).** The corrected capacity is also part of the feature `capacity` and of the occupancy itself. For four garages it uses measurements from after the first training Sunday. With the data as known on each Sunday, the error of the forest changes by about 0.03 points, and no comparison with the usual pattern changes.
- **Selection of the garages (decision 25).** With the data as known on each Sunday, one more garage (Messe in Zurich) would have been in the normal weeks. Its source stopped updating later.
- **Forest and decision tree (decision 28).** For "will it be full" the difference lies close to our limit. With another random seed the forest sometimes counts as better. We keep the result of the notebook and do not call either of them the winner.
- **Events (decision 24).** An announced event without a report afterwards counts as no event. Without the event feature the error is practically the same.
- **Value of last week (decision 26).** The value 7 days before has a smaller error (8.8) than the usual pattern (9.0). It is therefore also shown on the slide with the errors, and not only in the appendix. The comparison of decision 28 stays the same.
- **Usual pattern in the maps (decision 30).** Only the value of last week leaves out the public holidays. The feature "usual pattern" still contains them, for example Saturday 26 December.

## Differences between cities and garage types (Notebook 07)

**31. Addition of 29 December 2026.** The research question also asks whether the influence of the factors differs between the cities and between centre and periphery. Until now we had compared this only for rain, and only with the same centre-periphery difference in every city. This rule was written after the results of H1 and H2 were known, but before the new models were calculated. It does not change H1, H2 or their verdicts.

- **Rain.** The daily model of H2 gets the term rain × city × type. A joint Wald test (clustered by city and date) shows whether the difference between centre and periphery varies between the cities. The gap of each city is shown with its 95% interval. A second version leaves out the garages with constant data. St. Gallen then has no periphery garage and drops out.
- **Time and temperature.** The full hourly model of H1 (time and weather) gets the interactions of three factors with city and with garage type, all in one model: core hours (10:00 to 18:00), Saturday and temperature. This gives six joint Wald tests, clustered by date. The p-values are corrected with the Holm method.
- **Sizes.** Core hours: 10:00 to 18:00 against the other hours from 07:00 to 22:00, Monday to Friday. Saturday: against the mean of Monday to Friday, 10:00 to 18:00. Temperature: 10 °C warmer. City values give both garage types the same weight, type values give all six cities the same weight, as in H2.
- **Time against weather.** ΔR² of time and weather is calculated again for each city and for each garage type, with the rule of decision 16.
- **Reading.** We say that an influence differs if the (corrected) p-value is below 0.05. Otherwise we say that we cannot show a difference, which does not mean that there is none. Some cities have only one to four periphery garages, so their values are uncertain.

**Checks added after the calculation.** The rule above is unchanged. We added three checks of the six tests for time and temperature: own week effects for centre and periphery, without the garages with constant data, and without public and school holidays. The first one matters because December was colder and is also the time of Christmas shopping in the centre. If a check leads to another answer than the main model, we call the result not stable.
