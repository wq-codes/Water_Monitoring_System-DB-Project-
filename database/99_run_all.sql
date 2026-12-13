-- Run this file from the MySQL command-line client in the project root folder.
-- It creates objects in dependency order. MySQL Workbench users can run the files
-- individually in the same order.
SOURCE database/01_create_database.sql;
SOURCE database/02_tables.sql;
SOURCE database/03_functions.sql;
SOURCE database/04_views.sql;
SOURCE database/05_procedures.sql;
SOURCE database/06_seed_roles.sql;
