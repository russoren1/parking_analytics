# Likely questions after the presentation

Short answers with the slide and the notebook cell. State: provisional results up to 23 December 2026. Check the numbers after the final update.

**1. Two garages always send the same value. Why are they still in your data?**
Kreuzbleiche (St. Gallen) sent the same value in the whole period, about 24% occupied. Rebgasse (Basel) has shown 0 free spaces for 54 days, so it looks like the fullest garage. The source marks both as current, so they pass our filters. We fixed the filters in November, before the final analysis, and have not changed them since. We repeated H1 and H2 without the two garages, and both verdicts stay the same. The order of the cities changes, so we do not say which city is the fullest.
*Slides 16 and 18. Notebook 00 [7]; Notebook 07 [8] and [16]; `docs/DECISIONS.md` 20.*

**2. Time has 41 parameters and weather only 2. Is this comparison fair?**
It is true that more parameters always raise R² a little on the same data. So we also tested on 10 later days that the models had not seen. There, extra parameters do not help by themselves. The typical error (RMSE) is 23.3 points with the garage average, 23.2 with weather only and 18.7 with time. So time really helps, and weather almost does not.
*Slides 12 and 26 (Tab. 10). Notebook 07 [5] and [9].*

**3. The p-value is 0.044. Why do you call the result borderline?**
We repeated the test with other definitions, for example another radius for the centre. The p-value is below 0.05 in 9 of 13 checks. With errors clustered only by date, it is 0.100. So we are careful with the difference between centre and periphery. The verdict does not depend on it: H2 expects fuller centre garages on rainy days, but they are 2.6 points emptier. The 95% interval is −3.8 to −1.4.
*Slide 13. Notebook 07 [15] to [17] and [20]; `docs/DECISIONS.md` 12.*

**4. With so many rows, is not everything significant?**
Yes, with 132,328 rows even a tiny effect can look significant. The rows are not independent, because garages in one city share the same day and weather. So we use one value per garage and day for H2 and cluster the errors by city and day. For H1 we do not decide with a p-value. We compare how much R² time and weather add: 23.5 points and 0.2 points. We also test on whole days that the models have not seen.
*Slides 12 and 16. Notebook 07 [5], [9], [11], [12], [19] and [20].*

**5. Why PostgreSQL and not SQLite?**
It does the same job for our SQL queries. But our server writes new data every 15 minutes, day and night, and several people can read them at the same time. PostgreSQL is made for this. We also have a read-only user, so an analysis cannot change the data.
*Slide 24. Notebook 10 [2]; `docs/DECISIONS.md` 15.*
