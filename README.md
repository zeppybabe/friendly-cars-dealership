# Friendly Cars Dealership

A MariaDB demo database for a small car dealership. Pure-SQL deliverable
covering schema design, indexing, business + audit triggers, views,
seven analytical queries, an object-relational variant, and a
fragmentation pass.

There is no application code. The whole project runs from `mariadb` CLI
plus a few bash runners.

Here is the YouTube video Link

[Friendly Cars Script Demo](https://www.youtube.com/watch?v=JSCCIT335tA)

## Prerequisites

Either one of:

- **System MariaDB** — 10.4 or newer, reachable as `sudo mariadb`
  (Ubuntu lab box, socket auth). This is *system mode*.
- **Nothing but [nix](https://nixos.org/download)** — the runners will
  fetch MariaDB and start a project-private server under `.localdb/`,
  no root and no package install. This is *local mode*, and it is what
  makes the demo portable to a laptop that has no MariaDB and no
  passwordless sudo.

Optional: `plantuml`, `graphviz` for diagram rendering.

The mode is auto-detected: an existing `.localdb/data` wins, otherwise a
reachable system MariaDB, otherwise local. Force it with `FCD_MODE=local`
or `FCD_MODE=system`.

## Quickstart

```bash
# 1. One-time setup: bring up a server + create both databases
bash scripts/setup_mariadb.sh

# 2. Prove the whole demo works before recording (29 assertions)
bash scripts/verify_demo.sh

# 3. Full demo run (00 → 08b + 10, then the trigger BLOCK tests)
bash scripts/run_demo.sh            # add --pause to step through it on camera

# 4. Drop everything between dry-runs
bash scripts/reset_demo.sh
```

For the object-relational track (Phase 9), use the separate runner:

```bash
bash scripts/run_phase9_demo.sh
bash scripts/reset_phase9.sh
```

The relational database is named `friendly_cars`; the ORM track uses a
separate `phase9_friendly_cars` database.

### Local-mode server control

```bash
bash scripts/localdb.sh start | stop | status | cli [db] | destroy
```

The datadir, socket and logs all live in `.localdb/` (git-ignored). The
server listens on a unix socket inside the repo only — no TCP port. A
`destroy` wipes it; `setup_mariadb.sh` rebuilds it from scratch.

## Demo-day script

1. `bash scripts/verify_demo.sh` — every check must pass.
2. `bash scripts/run_demo.sh --pause` — narrate each phase as it runs.
3. Highlights worth pausing on:
   - **Phase 7 triggers** — commission auto-computed (28000 × 8.50% =
     2380.00), vehicle flipped to `Sold` by the AFTER trigger.
   - **Phase 8 views** — `v_SaleFinancialReconciliation`, where the seed
     sales show a `Balance_Discrepancy` equal to their trade-in value.
     That is the double-counted trade-in the view exists to catch; sale
     501 reconciles to `0.00` as the control. The view header in
     `sql/07_views.sql` has the full talk track.
   - **Phase 8 audit trail** — `sql/08b_audit_trail_tests.sql` fires all
     eight audit triggers and ends with a one-screen summary of how many
     changes each audit table captured.
   - **Trigger BLOCK tests** — `scripts/test_triggers.sh` shows ten
     rejected operations, each with its `ERROR 1644 (45000)` message.
     A raised error is the passing result here.

## Running a single SQL file

```bash
# system mode
sudo mariadb -v -t -D friendly_cars < sql/05_triggers_business.sql

# local mode
bash scripts/localdb.sh cli friendly_cars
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
| 08b | `08b_audit_trail_tests.sql` | Fires all 8 audit triggers + audit-trail summary            |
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
│   ├── lib_db.sh           # shared mode/connection resolution
│   ├── localdb.sh          # project-local server: start/stop/cli/destroy
│   ├── setup_mariadb.sh
│   ├── run_demo.sh
│   ├── reset_demo.sh
│   ├── run_phase9_demo.sh
│   ├── reset_phase9.sh
│   ├── test_triggers.sh    # BLOCK cases — a raised error is a pass
│   └── verify_demo.sh      # end-to-end pre-recording check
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
