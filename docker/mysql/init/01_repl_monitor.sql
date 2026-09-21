-- Runs on primary first boot only (empty data volume).
-- Passwords must match docker/.env.example and proxysql/proxysql.cnf.

CREATE USER IF NOT EXISTS 'repl'@'%' IDENTIFIED BY 'replpass';
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';

CREATE USER IF NOT EXISTS 'monitor'@'%' IDENTIFIED BY 'monitorpass';
GRANT REPLICATION CLIENT, PROCESS ON *.* TO 'monitor'@'%';

FLUSH PRIVILEGES;
