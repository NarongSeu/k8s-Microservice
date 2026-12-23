-- The original 01-init-databases.sql only creates order_db and customer_db.
-- oauth2-server needs "oauth2" and product-service needs "product_db".
-- Init scripts only run when the data volume is empty (first start).
CREATE DATABASE oauth2;
CREATE DATABASE product_db;

GRANT ALL PRIVILEGES ON DATABASE oauth2 TO iteuser;
GRANT ALL PRIVILEGES ON DATABASE product_db TO iteuser;
