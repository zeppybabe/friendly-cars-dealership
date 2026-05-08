# Diagrams — Friendly Cars Dealership

Source files for all project diagrams. Each file is a text source that auto-renders to PNG/SVG, so the diagrams stay in lockstep with `assets/sql/01_schema.sql`.

## Files

| File | Tool | Renders To | Purpose |
|---|---|---|---|
| `erd.plantuml` | PlantUML | `erd.png` / `erd.svg` | Information-engineering ERD with crow's foot notation. **Phase 5.** |
| `uml_class.plantuml` | PlantUML | `uml_class.png` / `uml_class.svg` | UML class diagram with attributes, types, FK markings, and trigger methods. **Phase 4.** |
| `erd.dbml` | dbdiagram.io | (rendered in browser) | Polished ERD for slides and report appendix. |

## Quick Render (Ubuntu)

```bash
sudo apt install -y plantuml graphviz

cd ~/friendly-cars-dealership/assets/diagrams
plantuml -tpng *.plantuml      # PNG output
plantuml -tsvg *.plantuml      # SVG output (better for print)
```

For `erd.dbml`: paste contents into https://dbdiagram.io/d → Export → PNG/PDF.

For auto-generated schema docs (SchemaSpy), see `../docs/DIAGRAM_GUIDE.md`.

## Updating

When the schema changes (e.g. you add a column to `Sale`):
1. Edit `assets/sql/01_schema.sql`
2. Edit the matching entity block in `erd.plantuml`, `uml_class.plantuml`, and `erd.dbml`
3. Re-render: `plantuml -tpng *.plantuml`

Keep the three sources in sync with each other and with the SQL — that's the discipline that makes the audit clean.
