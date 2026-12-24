-- Append to usable_observations.sql and ordinary_days.sql. Keep one row per usable garage.
, garage_geodata AS (
    SELECT city,
           garage_id,
           MAX(capacity) FILTER (WHERE weekday < 6 AND hour BETWEEN 10 AND 17) AS capacity_eff,
           100 * AVG(occupancy_mean) FILTER (WHERE weekday < 6 AND hour BETWEEN 10 AND 17)
               AS mean_occupancy_pct,
           100 * AVG((occupancy_max >= 0.95)::integer)
               FILTER (WHERE weekday < 6 AND hour BETWEEN 10 AND 17) AS full_hours_pct
    FROM ordinary_hours
    GROUP BY city, garage_id
)
SELECT g.*,
       (p.starts_at AT TIME ZONE 'Europe/Zurich')::date AS starts_on,
       (p.ends_at AT TIME ZONE 'Europe/Zurich')::date - 1 AS ends_on
FROM garage_geodata AS g
CROSS JOIN period AS p
ORDER BY g.city, g.garage_id;
