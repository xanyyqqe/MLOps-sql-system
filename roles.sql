CREATE ROLE data_scientist;
CREATE ROLE ml_engineer;
CREATE ROLE dba;
CREATE ROLE auditor;

-- DATA SCIENTIST
GRANT SELECT, INSERT, UPDATE ON experiments TO data_scientist;
GRANT SELECT, INSERT, UPDATE ON runs TO data_scientist;
GRANT SELECT, INSERT, UPDATE ON datasets TO data_scientist;
GRANT SELECT, INSERT ON metrics TO data_scientist;
GRANT SELECT, INSERT ON parameters TO data_scientist;
GRANT SELECT, INSERT ON models TO data_scientist; 
GRANT SELECT, INSERT ON comments TO data_scientist; 
GRANT SELECT ON deploy TO data_scientist;


-- ML ENGINEER
GRANT SELECT, UPDATE ON models TO ml_engineer;   
GRANT SELECT, INSERT, UPDATE ON deploy TO ml_engineer; 
GRANT SELECT, INSERT ON comments TO ml_engineer;
GRANT SELECT ON metrics TO ml_engineer; 
GRANT SELECT ON parameters TO ml_engineer;
GRANT SELECT ON experiments TO ml_engineer;
GRANT SELECT ON runs TO ml_engineer;


-- DBA (full access)
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO dba;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO dba;
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public TO dba;

ALTER ROLE dba WITH CREATEROLE;

-- AUDITOR
GRANT SELECT ON comments TO auditor;
GRANT SELECT ON experiments TO auditor;
GRANT SELECT ON runs TO auditor;
GRANT SELECT ON metrics TO auditor;
GRANT SELECT ON parameters TO auditor;
GRANT SELECT ON models TO auditor;
GRANT SELECT ON deploy TO auditor;
GRANT SELECT ON datasets TO auditor;

CREATE VIEW auditor_users AS
SELECT user_id, role_id, full_name
FROM users;
GRANT SELECT ON auditor_users TO auditor;


