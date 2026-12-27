# Likely questions after the presentation

Short answers with the slide and the notebook cell. State: final results, 27 October to 26 December 2026.

**1. Two garages always send the same value. Why are they still in your data?**
Kreuzbleiche (St. Gallen) sent the same value in the whole period, about 24% occupied. Rebgasse (Basel) has shown 0 free spaces for 57 days, so it looks like the fullest garage. The source marks both as current, so they pass our filters. We fixed the filters in November, before the final analysis, and have not changed them since. We repeated H1 and H2 without the two garages, and both verdicts stay the same. The order of the cities changes, so we do not say which city is the fullest.
*Slides 16 and 18. Notebook 00 [7]; Notebook 07 [8] and [16]; `docs/DECISIONS.md` 20.*

**2. Time has 41 parameters and weather only 2. Is this comparison fair?**
It is true that more parameters always raise R² a little on the same data. So we also tested on 11 later days that the models had not seen. There, extra parameters do not help by themselves. The typical error (RMSE) is 24.6 points with the garage average and the controls, 24.7 with weather and 22.3 with time. With both it is 21.7. So time really helps, and weather helps only a little.
*Slides 12 and 26 (Tab. 10). Notebook 07 [5] and [9].*

**3. The difference between centre and periphery is not significant. How sure are you about H2?**
The verdict does not depend on this test. H2 expects fuller centre garages on rainy days, but they are 1.9 points emptier. The 95% interval is −3.3 to −0.6. The test for the difference gives p = 0.192. Without public and school holidays the difference is −3.8 points with p = 0.006, but this is also the wrong direction. All variants lead to the same verdict: not supported.
*Slide 13. Notebook 07 [15] to [17] and [20]; `docs/DECISIONS.md` 12.*

**4. With so many rows, is not everything significant?**
Yes, with 139,135 rows even a tiny effect can look significant. The rows are not independent, because garages in one city share the same day and weather. So we use one value per garage and day for H2 and cluster the errors by city and day. For H1 we do not decide with a p-value. We compare how much R² time and weather add: 21.2 points and 0.1 points. We also test on whole days that the models have not seen.
*Slides 12 and 16. Notebook 07 [5], [9], [11], [12], [19] and [20].*

**5. Why PostgreSQL and not SQLite?**
It does the same job for our SQL queries. But our server writes new data every 15 minutes, day and night, and several people can read them at the same time. PostgreSQL is made for this. We also have a read-only user, so an analysis cannot change the data.
*Slide 24. Notebook 10 [2]; `docs/DECISIONS.md` 15.*
