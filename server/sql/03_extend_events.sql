-- Migration: additional columns of the table events (category, attendance, position, status).
-- Can be executed several times. Notebook 01d runs the same statements at its start.
-- Existing read rights of the user "analyst" also apply to the new columns.

ALTER TABLE events ADD COLUMN IF NOT EXISTS category         VARCHAR(20);       -- sport, fair, concert, city_event, seasonal
ALTER TABLE events ADD COLUMN IF NOT EXISTS attendance       INTEGER;           -- documented visitors per day, empty if unknown
ALTER TABLE events ADD COLUMN IF NOT EXISTS attendance_basis TEXT;              -- reported, expected, reported_total/<days>d:<total>, ...
ALTER TABLE events ADD COLUMN IF NOT EXISTS size_class       VARCHAR(10);       -- large (5000 or more per day), medium, unknown
ALTER TABLE events ADD COLUMN IF NOT EXISTS lat              DOUBLE PRECISION;  -- position of the venue (WGS84)
ALTER TABLE events ADD COLUMN IF NOT EXISTS lon              DOUBLE PRECISION;
ALTER TABLE events ADD COLUMN IF NOT EXISTS source_url       TEXT;              -- one or two pages, separated by a space
ALTER TABLE events ADD COLUMN IF NOT EXISTS status           VARCHAR(10);       -- held or planned
