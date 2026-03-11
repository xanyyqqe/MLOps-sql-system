-- Turning off fk check
SET session_replication_role = 'replica';

-- Truncating tables in the right order
TRUNCATE TABLE comments CASCADE;
TRUNCATE TABLE deploy CASCADE;
TRUNCATE TABLE metrics CASCADE;
TRUNCATE TABLE parameters CASCADE;
TRUNCATE TABLE models CASCADE;
TRUNCATE TABLE runs CASCADE;
TRUNCATE TABLE datasets CASCADE;
TRUNCATE TABLE experiments CASCADE;
TRUNCATE TABLE users CASCADE;
TRUNCATE TABLE roles CASCADE;

-- Turning on fk check
SET session_replication_role = 'origin';