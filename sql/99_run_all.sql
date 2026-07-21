-- ============================================================
-- 99_run_all.sql  —  Master runner
--
-- Sources every SQL file in execution order. Run against the
-- friendly_cars database:
--
--   mariadb friendly_cars < 99_run_all.sql
--
-- or inside the mariadb shell:
--
--   USE friendly_cars;
--   SOURCE 99_run_all.sql;
-- ============================================================

SOURCE 00_reset.sql;
SOURCE 01_schema.sql;
SOURCE 02_indexes.sql;
SOURCE 03_seed_data.sql;
SOURCE 04_audit_tables.sql;
SOURCE 05_triggers_business.sql;
SOURCE 06_triggers_audit.sql;
SOURCE 07_views.sql;
SOURCE 08_queries.sql;
SOURCE 08b_audit_trail_tests.sql;
SOURCE 10_fragmentation.sql;
-- Note: 09a/09b/09c are the Phase 9 ORM track and run against a
-- separate database (phase9_friendly_cars). Use run_phase9_demo.sh.
