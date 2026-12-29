-- Query fragments appended to ../shared/sql/usable_observations.sql by Notebook 04.
-- query: metrics
, measurement_stats AS (
    SELECT COUNT(DISTINCT city) AS cities,
           COUNT(DISTINCT (city, garage_id)) AS garage_ids_seen,
           COUNT(*) AS measurements_raw,
           MIN(time_local) AS first_analysis_measurement_local,
           MAX(time_local) AS last_analysis_measurement_local
    FROM raw_observations
),
usable_stats AS (
    SELECT COUNT(DISTINCT (city, garage_id)) AS garages_usable,
           COUNT(*) AS measurements_usable
    FROM usable_observations
),
logged_runs AS (
    -- A slot counts once if the parking collector logged at least one source.
    SELECT COUNT(DISTINCT DATE_BIN(INTERVAL '15 minutes', l.run_at, p.starts_at)) AS logged_slots
    FROM collection_log AS l
    CROSS JOIN period AS p
    WHERE l.notebook = '01a_collect_parking_data'
      AND l.run_at >= p.starts_at AND l.run_at < p.ends_at
)
SELECT m.*, u.*, l.logged_slots,
       (EXTRACT(EPOCH FROM p.ends_at - p.starts_at) / 900)::bigint AS scheduled_slots,
       ROUND(100.0 * u.measurements_usable / NULLIF(m.measurements_raw, 0), 1) AS usable_pct,
       ROUND(90000.0 * l.logged_slots / NULLIF(EXTRACT(EPOCH FROM p.ends_at - p.starts_at), 0), 1)
           AS run_coverage_pct,
       (SELECT MIN(fetched_at) AT TIME ZONE 'Europe/Zurich' FROM parking_observations)
           AS collection_started_local,
       (SELECT COUNT(*) FROM garage_hours) AS hourly_rows
FROM measurement_stats AS m
CROSS JOIN usable_stats AS u
CROSS JOIN logged_runs AS l
CROSS JOIN period AS p;

-- query: profile
-- Needs ../shared/sql/ordinary_days.sql between the shared cohort and this query.
, daytime_hours AS (
    SELECT *
    FROM ordinary_hours
    WHERE weekday <= 5 AND hour BETWEEN 6 AND 21
),
garage_profiles AS (
    SELECT city, garage_id, hour,
           AVG(occupancy_mean) FILTER (WHERE weekday < 5) AS mon_fri_mean,
           AVG(occupancy_mean) FILTER (WHERE weekday = 5) AS saturday_mean
    FROM daytime_hours
    GROUP BY city, garage_id, hour
),
balanced_garages AS (
    SELECT city, garage_id
    FROM garage_profiles
    WHERE mon_fri_mean IS NOT NULL AND saturday_mean IS NOT NULL
    GROUP BY city, garage_id
    HAVING COUNT(*) = 16
),
panel_profile AS (
    SELECT hour, AVG(mon_fri_mean) * 100 AS mon_fri_pct,
           AVG(saturday_mean) * 100 AS saturday_pct, COUNT(*) AS panel_garages
    FROM garage_profiles
    JOIN balanced_garages USING (city, garage_id)
    GROUP BY hour
),
saturday_coverage AS (
    SELECT COUNT(DISTINCT date) AS saturdays_used
    FROM daytime_hours
    JOIN balanced_garages USING (city, garage_id)
    WHERE weekday = 5
)
SELECT h.hour, p.mon_fri_pct, p.saturday_pct,
       COALESCE(p.panel_garages, 0) AS panel_garages, s.saturdays_used,
       (period.starts_at AT TIME ZONE 'Europe/Zurich')::date AS starts_on,
       (period.ends_at AT TIME ZONE 'Europe/Zurich')::date - 1 AS ends_on
FROM generate_series(6, 21) AS h(hour)
LEFT JOIN panel_profile AS p USING (hour)
CROSS JOIN saturday_coverage AS s
CROSS JOIN period
ORDER BY h.hour;
