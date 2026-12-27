-- Tables of the parking analytics database
-- Executed automatically when the PostgreSQL container starts for the first time.
-- All timestamps are stored as timestamptz (UTC internally).

-------------------------------------------------------------------------------
-- Parking garages
-------------------------------------------------------------------------------

-- Master data: one row per parking garage
CREATE TABLE IF NOT EXISTS parking_garages (
    city        VARCHAR(2)  NOT NULL,    -- zh, sg, bs, be, lu, wi
    garage_id   VARCHAR(100) NOT NULL,   -- id of the garage in the respective source
    name        VARCHAR(200),
    lat         DOUBLE PRECISION,
    lon         DOUBLE PRECISION,
    first_seen  TIMESTAMPTZ,
    last_seen   TIMESTAMPTZ,
    PRIMARY KEY (city, garage_id)
);

-- Observations: one row per parking garage and data collection run (every 15 minutes)
CREATE TABLE IF NOT EXISTS parking_observations (
    fetched_at   TIMESTAMPTZ NOT NULL,   -- time of our request (same for all cities of a run)
    city         VARCHAR(2)  NOT NULL,
    garage_id    VARCHAR(100) NOT NULL,
    free_spaces  INTEGER,
    capacity     INTEGER,
    status       VARCHAR(50),
    source_time  TIMESTAMPTZ,            -- time stamp of the source (shows outdated values)
    PRIMARY KEY (city, garage_id, fetched_at),
    FOREIGN KEY (city, garage_id) REFERENCES parking_garages (city, garage_id)
);
CREATE INDEX IF NOT EXISTS parking_observations_fetched_at_idx ON parking_observations (fetched_at);

-- Zurich: capacity and coordinates from the geodata of the city (the RSS feed has free spaces only)
CREATE TABLE IF NOT EXISTS zurich_garage_capacity (
    pid         VARCHAR(100) PRIMARY KEY, -- same as pid= in the links of the RSS feed
    name        VARCHAR(200),
    capacity    INTEGER,
    lat         DOUBLE PRECISION,
    lon         DOUBLE PRECISION,
    updated_at  TIMESTAMPTZ
);

-------------------------------------------------------------------------------
-- Weather (MeteoSwiss)
-------------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS weather_stations (
    station_abbr VARCHAR(10) PRIMARY KEY,
    station_name VARCHAR(200),
    city         VARCHAR(2),             -- city the station is used for
    lat          DOUBLE PRECISION,
    lon          DOUBLE PRECISION,
    updated_at   TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS weather_hourly (
    station_abbr  VARCHAR(10) NOT NULL,
    time_utc      TIMESTAMPTZ NOT NULL,
    temperature   DOUBLE PRECISION,      -- air temperature 2 m, hourly mean (°C)
    precipitation DOUBLE PRECISION,      -- precipitation, hourly total (mm)
    sunshine      DOUBLE PRECISION,      -- sunshine duration, hourly total (min)
    humidity      DOUBLE PRECISION,      -- relative humidity 2 m, hourly mean (%)
    wind_speed    DOUBLE PRECISION,      -- wind speed, hourly mean (m/s)
    PRIMARY KEY (station_abbr, time_utc)
);

-------------------------------------------------------------------------------
-- Public holidays and school holidays (OpenHolidays API)
-------------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS holidays (
    holiday_id        VARCHAR(100) NOT NULL,
    subdivision_code  VARCHAR(20)  NOT NULL,  -- canton (e.g. CH-ZH) or CH for nationwide holidays
    group_code        VARCHAR(20)  NOT NULL,  -- school type group (e.g. CH-BE-VS), '' if none
    holiday_type      VARCHAR(10)  NOT NULL,  -- public or school
    name              VARCHAR(200),
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    nationwide        BOOLEAN,
    fetched_at        TIMESTAMPTZ,
    PRIMARY KEY (holiday_id, subdivision_code, group_code)
);

-------------------------------------------------------------------------------
-- Events (web scraping of event venues and manual entries)
-------------------------------------------------------------------------------

-- start_time at 00:00 local time: only the date is known.
-- end_time at 23:59:59 local time: only the last day is known.
-- Existing databases get the columns from category on with 03_extend_events.sql.
CREATE TABLE IF NOT EXISTS events (
    event_id         VARCHAR(32) PRIMARY KEY,  -- md5 hash of city, venue, name and start time
    city             VARCHAR(2),
    venue            VARCHAR(200),
    name             VARCHAR(500),
    start_time       TIMESTAMPTZ,
    end_time         TIMESTAMPTZ,              -- multi-day events: last day with the daily closing time
    source           VARCHAR(500),
    fetched_at       TIMESTAMPTZ,              -- last run that found the event
    category         VARCHAR(20),              -- sport, fair, concert, city_event, seasonal
    attendance       INTEGER,                  -- documented visitors per day, empty if unknown
    attendance_basis TEXT,                     -- reported, expected, reported_total/<days>d:<total>, ...
    size_class       VARCHAR(10),              -- large (5000 or more per day), medium, unknown
    lat              DOUBLE PRECISION,         -- position of the venue (WGS84)
    lon              DOUBLE PRECISION,
    source_url       TEXT,                     -- one or two pages, separated by a space
    status           VARCHAR(10)               -- held or planned
);

-------------------------------------------------------------------------------
-- Log of all data collection runs (success or error per source)
-------------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS collection_log (
    id        SERIAL PRIMARY KEY,
    run_at    TIMESTAMPTZ NOT NULL,
    notebook  VARCHAR(100),
    source    VARCHAR(100),
    ok        BOOLEAN NOT NULL,
    n_rows    INTEGER,
    message   VARCHAR(2000)
);
CREATE INDEX IF NOT EXISTS collection_log_run_at_idx ON collection_log (run_at);

-------------------------------------------------------------------------------
-- View for the analysis: occupancy per observation
-------------------------------------------------------------------------------

CREATE OR REPLACE VIEW v_parking_occupancy AS
SELECT
    o.fetched_at,
    (o.fetched_at AT TIME ZONE 'Europe/Zurich') AS time_local,
    o.city,
    o.garage_id,
    g.name,
    g.lat,
    g.lon,
    o.free_spaces,
    o.capacity,
    o.status,
    CASE
        WHEN o.capacity > 0 AND o.free_spaces IS NOT NULL
        THEN GREATEST(0, LEAST(1, 1 - o.free_spaces::DOUBLE PRECISION / o.capacity))
    END AS occupancy,
    (EXTRACT(EPOCH FROM (o.fetched_at - o.source_time)) / 60)::DOUBLE PRECISION AS data_age_min
FROM parking_observations o
JOIN parking_garages g USING (city, garage_id);
