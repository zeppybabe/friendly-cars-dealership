# Friendly Cars Dealership

A MariaDB demo database for a small car dealership. Pure-SQL deliverable
covering schema design, indexing, business + audit triggers, views,
seven analytical queries, an object-relational variant, and a
fragmentation pass.

There is no application code. The whole project runs from `mariadb` CLI
plus a few bash runners.

## Prerequisites

- MariaDB 10.4 or newer
- Ubuntu (or any Linux with `sudo mariadb` access via socket auth)
- Optional: `plantuml`, `graphviz` for diagram rendering

## Quickstart

```bash
# 1. One-time install + DB creation
bash scripts/setup_mariadb.sh

# 2. Full demo run (executes 00 → 08 + 10 in order)
bash scripts/run_demo.sh

# 3. Drop everything between dry-runs
bash scripts/reset_demo.sh
```

For the object-relational track (Phase 9), use the separate runner:

```bash
bash scripts/run_phase9_demo.sh
bash scripts/reset_phase9.sh
```

The runners use `sudo mariadb` and connect as root via socket auth. The
relational database is named `friendly_cars`; the ORM track uses a
separate `phase9_friendly_cars` database.

## Running a single SQL file

```bash
sudo mariadb -v -t -D friendly_cars < sql/05_triggers_business.sql
```

Or from inside the `mariadb` shell:

```sql
SOURCE sql/99_run_all.sql;
```

## SQL execution order

Files in `sql/` are numbered to encode dependencies. Don't run them out
of order.

| #   | File                        | What it does                                                |
| --- | --------------------------- | ----------------------------------------------------------- |
| 00  | `00_reset.sql`              | Drops triggers → views → audit tables → business tables     |
| 01  | `01_schema.sql`             | 7 business tables + `CHECK` and `UNIQUE` constraints        |
| 02  | `02_indexes.sql`            | FK-supporting + secondary indexes (incl. `idx_sale_status`) |
| 03  | `03_seed_data.sql`          | 5 records per table, explicit column lists                  |
| 04  | `04_audit_tables.sql`       | 9 audit tables (must precede triggers)                      |
| 05  | `05_triggers_business.sql`  | 4 business-rule triggers with inline PASS/BLOCK tests       |
| 06  | `06_triggers_audit.sql`     | 8 audit triggers (MariaDB dialect)                          |
| 07  | `07_views.sql`              | 4 views, including `v_SaleFinancialReconciliation`          |
| 08  | `08_queries.sql`            | 7 analytical queries with inline O(n) annotations           |
| 09a | `09a_orm_schema.sql`        | Object-relational schema (separate database)                |
| 09b | `09b_orm_seed.sql`          | ORM seed data with JSON addresses                           |
| 09c | `09c_orm_queries.sql`       | 5 queries against the ORM schema                            |
| 10  | `10_fragmentation.sql`      | Branch table + 24 fragment views + reconstruction views     |
| 99  | `99_run_all.sql`            | Master script — sources 00 → 08 + 10                        |

## Project layout

```
.
├── README.md
├── docs/
│   ├── PHASE4_SCHEMA_KEYS.md            # Key/identifier reference
│   ├── PHASE6_DATA_DICTIONARY_REVISED.md
│   └── PHASE8_ORACLE_REFERENCE.md       # Original Oracle PL/SQL
├── diagrams/
│   ├── erd.dbml
│   ├── erd.plantuml
│   └── uml_class.plantuml
├── scripts/
│   ├── setup_mariadb.sh
│   ├── run_demo.sh
│   ├── reset_demo.sh
│   ├── run_phase9_demo.sh
│   └── reset_phase9.sh
└── sql/
    ├── 00_reset.sql ... 99_run_all.sql
```

## Diagrams

After installing `plantuml` and `graphviz`:

```bash
plantuml -tpng diagrams/*.plantuml
```

The `.dbml` source can be rendered at <https://dbdiagram.io>.

## License

MIT.
