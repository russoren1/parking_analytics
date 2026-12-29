-- Append to usable_observations.sql. Leaves out the public holidays of the canton
-- unless :include_public_holidays is true (decision 3 in docs/DECISIONS.md).
, city_cantons(city, canton) AS (
    VALUES ('be', 'CH-BE'), ('bs', 'CH-BS'), ('lu', 'CH-LU'),
           ('sg', 'CH-SG'), ('wi', 'CH-ZH'), ('zh', 'CH-ZH')
),
public_holiday_dates AS (
    SELECT DISTINCT c.city, day::date AS date
    FROM holidays AS h
    JOIN city_cantons AS c
      ON h.subdivision_code = 'CH' OR LEFT(h.subdivision_code, 5) = c.canton
    CROSS JOIN LATERAL GENERATE_SERIES(h.start_date, h.end_date, INTERVAL '1 day') AS day
    WHERE h.holiday_type = 'public'
),
ordinary_hours AS (
    SELECT g.*
    FROM garage_hours AS g
    LEFT JOIN public_holiday_dates AS p USING (city, date)
    WHERE p.date IS NULL OR CAST(:include_public_holidays AS boolean)
)
