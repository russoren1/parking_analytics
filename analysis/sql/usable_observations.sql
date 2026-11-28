-- Shared observation cohort. Local-date bounds are inclusive/exclusive.
WITH period AS (
    SELECT
        CAST(DATE '2026-10-27' AS timestamp) AT TIME ZONE 'Europe/Zurich' AS starts_at,
        CAST(COALESCE(CAST(:end_date AS date), DATE '2026-11-28') AS timestamp)
            AT TIME ZONE 'Europe/Zurich' AS ends_at
),
raw_observations AS (
    SELECT v.fetched_at, v.time_local, v.city, v.garage_id, v.name,
           v.free_spaces, v.capacity, v.status, v.data_age_min
    FROM v_parking_occupancy AS v
    CROSS JOIN period AS p
    WHERE v.fetched_at >= p.starts_at AND v.fetched_at < p.ends_at
),
operational AS (
    SELECT *
    FROM raw_observations
    WHERE COALESCE(LOWER(BTRIM(status)), '') NOT IN (
        'closed', 'geschlossen', 'zu', 'maintenance', 'unknown', 'stoerung'
    )
),
current_readings AS (
    SELECT *
    FROM operational
    WHERE data_age_min IS NULL
       OR data_age_min <= CASE WHEN city IN ('zh', 'wi') THEN 1440 ELSE 60 END
),
valid_capacities AS (
    SELECT *
    FROM current_readings
    WHERE capacity > 0
),
valid_counts AS (
    SELECT *
    FROM valid_capacities
    WHERE free_spaces >= 0
),
garage_capacities AS (
    SELECT city, garage_id, MAX(capacity) AS reported_capacity, MAX(free_spaces) AS max_free
    FROM valid_counts
    GROUP BY city, garage_id
),
capacity_limits AS (
    SELECT city, garage_id,
           CASE WHEN max_free > reported_capacity AND max_free <= 1.2 * reported_capacity
                THEN max_free
           END AS capacity_floor
    FROM garage_capacities
),
plausible_observations AS (
    SELECT v.*, GREATEST(v.capacity, c.capacity_floor) AS capacity_eff,
           1.0 - v.free_spaces::double precision / GREATEST(v.capacity, c.capacity_floor) AS occupancy
    FROM valid_counts AS v
    JOIN capacity_limits AS c USING (city, garage_id)
    WHERE v.free_spaces <= GREATEST(v.capacity, c.capacity_floor)
),
garage_quality AS (
    SELECT raw.city, raw.garage_id, raw.name, raw.n_raw,
           COALESCE(clean.n_usable, 0) AS n_usable
    FROM (
        SELECT city, garage_id, MAX(name) AS name, COUNT(*) AS n_raw
        FROM raw_observations
        GROUP BY city, garage_id
    ) AS raw
    LEFT JOIN (
        SELECT city, garage_id, COUNT(*) AS n_usable
        FROM plausible_observations
        GROUP BY city, garage_id
    ) AS clean USING (city, garage_id)
),
usable_observations AS (
    SELECT p.*
    FROM plausible_observations AS p
    JOIN garage_quality AS g USING (city, garage_id)
    WHERE 2 * g.n_usable >= g.n_raw
),
garage_hours AS (
    SELECT city, garage_id, time_local::date AS date,
           EXTRACT(HOUR FROM time_local)::integer AS hour,
           EXTRACT(ISODOW FROM time_local)::integer - 1 AS weekday,
           MAX(name) AS name, AVG(occupancy) AS occupancy_mean,
           MAX(occupancy) AS occupancy_max, AVG(free_spaces)::double precision AS free_spaces_mean,
           MAX(capacity_eff) AS capacity, COUNT(*) AS n_obs
    FROM usable_observations
    GROUP BY city, garage_id, time_local::date,
             EXTRACT(HOUR FROM time_local), EXTRACT(ISODOW FROM time_local)
)
