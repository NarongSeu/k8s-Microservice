-- Only runs on a FRESH postgres volume. Existing volume: run via scripts/create-dbs.sh
SELECT 'CREATE DATABASE "iam-service"' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname='iam-service')\gexec
SELECT 'CREATE DATABASE product_db' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname='product_db')\gexec
SELECT 'CREATE DATABASE media' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname='media')\gexec
SELECT 'CREATE DATABASE payment_db' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname='payment_db')\gexec
SELECT 'CREATE DATABASE analytics_db' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname='analytics_db')\gexec
