-- App / bench user for ProxySQL clients (sysbench, bench-app).
-- Runs after esports_schema.sql so esports_db exists.

CREATE USER IF NOT EXISTS 'esports'@'%' IDENTIFIED BY 'esportspass';
GRANT ALL PRIVILEGES ON esports_db.* TO 'esports'@'%';
FLUSH PRIVILEGES;
