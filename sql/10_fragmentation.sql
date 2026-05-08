-- ============================================================
-- 10_fragmentation.sql  —  Phase 10.X Fragmentation Scheme
--
-- Implements the distributed-database design described in
-- Phase10_FriendlyCars_Distribution.pdf and made runnable here
-- per Phase10_FriendlyCars_Fragmentation.pdf.
--
-- Six steps (see PDF "Implementation Summary"):
--   1. Branch reference table.
--   2. Add branchID FKs to Vehicle, Sale, Salesperson.
--   3. Backfill seed rows across the 4 selling branches.
--   4. Define horizontal fragments as views (24 total).
--   5. Define reconstruction views (UNION ALL of fragments).
--   6. Six verification queries demonstrating the three rules
--      (Completeness, Reconstruction, Disjointness) plus the
--      operational payoff (branch-local vs HQ-rebuilt access).
--
-- Runs against the relational `friendly_cars` database AFTER
-- 01_schema.sql + 03_seed_data.sql have loaded. Idempotent —
-- re-running drops fragment views and re-applies the backfill.
-- 00_reset.sql drops the Branch table + fragment views so the
-- standard reset cycle stays clean.
-- ============================================================


-- ============================================================
-- Step 1: Branch reference table
--   Replicated everywhere (5 rows; effectively static).
--   branchID 1 = HQ; 2-5 = the four selling branches.
-- ============================================================

DROP TABLE IF EXISTS Branch;

CREATE TABLE Branch (
    branchID    INT          PRIMARY KEY,
    branchName  VARCHAR(100) NOT NULL,
    location    VARCHAR(100),
    isHQ        BOOLEAN      DEFAULT FALSE
);

INSERT INTO Branch (branchID, branchName, location, isHQ) VALUES
    (1, 'HQ',            'Torrance, CA',      TRUE),
    (2, 'LA',            'Los Angeles, CA',   FALSE),
    (3, 'Long Beach',    'Long Beach, CA',    FALSE),
    (4, 'Carson',        'Carson, CA',        FALSE),
    (5, 'Redondo Beach', 'Redondo Beach, CA', FALSE);


-- ============================================================
-- Step 2: Add branchID FKs to fragmentable tables
--   - Vehicle.branchID    (Vehicle is fragmented horizontally)
--   - Sale.branchID       (Sale is fragmented horizontally)
--   - Salesperson.homeBranchID  (hybrid: primary fragment by
--     home + read-only replica everywhere; we model the home
--     assignment with homeBranchID)
--
--   Customer is REPLICATED, not fragmented — no branchID column.
--   Financing/TradeIn/Survey are DERIVED — they inherit a sale's
--   branch via Sale.branchID through receiptNumber, no own column.
--
--   IF NOT EXISTS makes the ALTER idempotent on MariaDB 10.4+.
-- ============================================================

ALTER TABLE Vehicle      ADD COLUMN IF NOT EXISTS branchID     INT;
ALTER TABLE Sale         ADD COLUMN IF NOT EXISTS branchID     INT;
ALTER TABLE Salesperson  ADD COLUMN IF NOT EXISTS homeBranchID INT;

-- FK constraints (drop-then-add for idempotency on re-run).
ALTER TABLE Vehicle      DROP FOREIGN KEY IF EXISTS fk_vehicle_branch;
ALTER TABLE Sale         DROP FOREIGN KEY IF EXISTS fk_sale_branch;
ALTER TABLE Salesperson  DROP FOREIGN KEY IF EXISTS fk_salesperson_branch;

ALTER TABLE Vehicle
    ADD CONSTRAINT fk_vehicle_branch
        FOREIGN KEY (branchID) REFERENCES Branch(branchID);
ALTER TABLE Sale
    ADD CONSTRAINT fk_sale_branch
        FOREIGN KEY (branchID) REFERENCES Branch(branchID);
ALTER TABLE Salesperson
    ADD CONSTRAINT fk_salesperson_branch
        FOREIGN KEY (homeBranchID) REFERENCES Branch(branchID);


-- ============================================================
-- Step 3: Backfill seed rows
--   Distribution rationale (per Phase10_Fragmentation.pdf):
--     Vehicle 304 (Tesla Model 3, EV)        → Redondo Beach (boutique/EV)
--     Vehicle 303 (Ford Explorer, SUV)       → Carson (volume/fleet)
--     Vehicle 302 (Honda Civic, Sedan)       → Long Beach (mid)
--     Vehicles 301, 305 (Camry, Malibu)      → LA (flagship, highest volume)
--   Sales follow their vehicle's branch (assumption #15: a sale
--   is finalized at the branch that owns the vehicle).
--   Salespeople are assigned to a home branch consistent with
--   the sale they handled in seed data.
-- ============================================================

UPDATE Vehicle SET branchID = 2 WHERE vehicleID = 301;  -- Camry      → LA
UPDATE Vehicle SET branchID = 3 WHERE vehicleID = 302;  -- Civic      → Long Beach
UPDATE Vehicle SET branchID = 4 WHERE vehicleID = 303;  -- Explorer   → Carson
UPDATE Vehicle SET branchID = 5 WHERE vehicleID = 304;  -- Tesla EV   → Redondo Beach
UPDATE Vehicle SET branchID = 2 WHERE vehicleID = 305;  -- Malibu     → LA

UPDATE Sale SET branchID = 2 WHERE receiptNumber = 401; -- vehicle 301
UPDATE Sale SET branchID = 3 WHERE receiptNumber = 402; -- vehicle 302
UPDATE Sale SET branchID = 4 WHERE receiptNumber = 403; -- vehicle 303
UPDATE Sale SET branchID = 5 WHERE receiptNumber = 404; -- vehicle 304 (Pending — Jessica@RB)
UPDATE Sale SET branchID = 2 WHERE receiptNumber = 405; -- vehicle 305

UPDATE Salesperson SET homeBranchID = 2 WHERE salespersonID = 201; -- Alex Johnson  → LA
UPDATE Salesperson SET homeBranchID = 3 WHERE salespersonID = 202; -- Maria Garcia  → Long Beach
UPDATE Salesperson SET homeBranchID = 4 WHERE salespersonID = 203; -- David Lee     → Carson
UPDATE Salesperson SET homeBranchID = 5 WHERE salespersonID = 204; -- Jessica Brown → Redondo Beach
UPDATE Salesperson SET homeBranchID = 2 WHERE salespersonID = 205; -- Kevin Tran    → LA


-- ============================================================
-- Step 4: Horizontal fragments as views
--   24 views total = 4 branches × 6 fragmentable tables.
--   In production each view would be a physical table on its
--   branch node; here we use views so the demo runs on a single
--   MariaDB instance while preserving the fragmentation contract.
--
--   Vehicle / Sale / Salesperson use direct branch predicates;
--   Financing / TradeIn / Survey are DERIVED through Sale (the
--   per-PDF "derived horizontal fragmentation" pattern).
-- ============================================================

-- Vehicle fragments (predicate: branchID = N)
DROP VIEW IF EXISTS Vehicle_LA;
DROP VIEW IF EXISTS Vehicle_LB;
DROP VIEW IF EXISTS Vehicle_CAR;
DROP VIEW IF EXISTS Vehicle_RB;
CREATE VIEW Vehicle_LA  AS SELECT * FROM Vehicle WHERE branchID = 2;
CREATE VIEW Vehicle_LB  AS SELECT * FROM Vehicle WHERE branchID = 3;
CREATE VIEW Vehicle_CAR AS SELECT * FROM Vehicle WHERE branchID = 4;
CREATE VIEW Vehicle_RB  AS SELECT * FROM Vehicle WHERE branchID = 5;

-- Sale fragments (predicate: branchID = N)
DROP VIEW IF EXISTS Sale_LA;
DROP VIEW IF EXISTS Sale_LB;
DROP VIEW IF EXISTS Sale_CAR;
DROP VIEW IF EXISTS Sale_RB;
CREATE VIEW Sale_LA  AS SELECT * FROM Sale WHERE branchID = 2;
CREATE VIEW Sale_LB  AS SELECT * FROM Sale WHERE branchID = 3;
CREATE VIEW Sale_CAR AS SELECT * FROM Sale WHERE branchID = 4;
CREATE VIEW Sale_RB  AS SELECT * FROM Sale WHERE branchID = 5;

-- Financing fragments (derived through Sale.branchID)
DROP VIEW IF EXISTS Financing_LA;
DROP VIEW IF EXISTS Financing_LB;
DROP VIEW IF EXISTS Financing_CAR;
DROP VIEW IF EXISTS Financing_RB;
CREATE VIEW Financing_LA  AS SELECT f.* FROM Financing f JOIN Sale s ON f.receiptNumber = s.receiptNumber WHERE s.branchID = 2;
CREATE VIEW Financing_LB  AS SELECT f.* FROM Financing f JOIN Sale s ON f.receiptNumber = s.receiptNumber WHERE s.branchID = 3;
CREATE VIEW Financing_CAR AS SELECT f.* FROM Financing f JOIN Sale s ON f.receiptNumber = s.receiptNumber WHERE s.branchID = 4;
CREATE VIEW Financing_RB  AS SELECT f.* FROM Financing f JOIN Sale s ON f.receiptNumber = s.receiptNumber WHERE s.branchID = 5;

-- TradeIn fragments (derived through Sale.branchID)
DROP VIEW IF EXISTS TradeIn_LA;
DROP VIEW IF EXISTS TradeIn_LB;
DROP VIEW IF EXISTS TradeIn_CAR;
DROP VIEW IF EXISTS TradeIn_RB;
CREATE VIEW TradeIn_LA  AS SELECT t.* FROM TradeIn t JOIN Sale s ON t.receiptNumber = s.receiptNumber WHERE s.branchID = 2;
CREATE VIEW TradeIn_LB  AS SELECT t.* FROM TradeIn t JOIN Sale s ON t.receiptNumber = s.receiptNumber WHERE s.branchID = 3;
CREATE VIEW TradeIn_CAR AS SELECT t.* FROM TradeIn t JOIN Sale s ON t.receiptNumber = s.receiptNumber WHERE s.branchID = 4;
CREATE VIEW TradeIn_RB  AS SELECT t.* FROM TradeIn t JOIN Sale s ON t.receiptNumber = s.receiptNumber WHERE s.branchID = 5;

-- Survey fragments (derived through Sale.branchID)
DROP VIEW IF EXISTS Survey_LA;
DROP VIEW IF EXISTS Survey_LB;
DROP VIEW IF EXISTS Survey_CAR;
DROP VIEW IF EXISTS Survey_RB;
CREATE VIEW Survey_LA  AS SELECT sv.* FROM Survey sv JOIN Sale s ON sv.receiptNumber = s.receiptNumber WHERE s.branchID = 2;
CREATE VIEW Survey_LB  AS SELECT sv.* FROM Survey sv JOIN Sale s ON sv.receiptNumber = s.receiptNumber WHERE s.branchID = 3;
CREATE VIEW Survey_CAR AS SELECT sv.* FROM Survey sv JOIN Sale s ON sv.receiptNumber = s.receiptNumber WHERE s.branchID = 4;
CREATE VIEW Survey_RB  AS SELECT sv.* FROM Survey sv JOIN Sale s ON sv.receiptNumber = s.receiptNumber WHERE s.branchID = 5;

-- Salesperson fragments (predicate: homeBranchID = N)
-- Hybrid model — branches own writes for their home reps, but a
-- read-only replica also lives at every other branch for cross-
-- branch reads (A1, A5). The fragment views model the primary
-- fragment side; replication is operational, not schema-level.
DROP VIEW IF EXISTS Salesperson_LA;
DROP VIEW IF EXISTS Salesperson_LB;
DROP VIEW IF EXISTS Salesperson_CAR;
DROP VIEW IF EXISTS Salesperson_RB;
CREATE VIEW Salesperson_LA  AS SELECT * FROM Salesperson WHERE homeBranchID = 2;
CREATE VIEW Salesperson_LB  AS SELECT * FROM Salesperson WHERE homeBranchID = 3;
CREATE VIEW Salesperson_CAR AS SELECT * FROM Salesperson WHERE homeBranchID = 4;
CREATE VIEW Salesperson_RB  AS SELECT * FROM Salesperson WHERE homeBranchID = 5;


-- ============================================================
-- Step 5: Reconstruction views
--   Prove the fragmentation is REVERSIBLE: the global table is
--   the UNION ALL of its fragments. This is the Reconstruction
--   correctness rule made executable.
-- ============================================================

DROP VIEW IF EXISTS Vehicle_Global_Reconstructed;
CREATE VIEW Vehicle_Global_Reconstructed AS
    SELECT * FROM Vehicle_LA
    UNION ALL SELECT * FROM Vehicle_LB
    UNION ALL SELECT * FROM Vehicle_CAR
    UNION ALL SELECT * FROM Vehicle_RB;

DROP VIEW IF EXISTS Sale_Global_Reconstructed;
CREATE VIEW Sale_Global_Reconstructed AS
    SELECT * FROM Sale_LA
    UNION ALL SELECT * FROM Sale_LB
    UNION ALL SELECT * FROM Sale_CAR
    UNION ALL SELECT * FROM Sale_RB;


-- ============================================================
-- Step 6: Six verification queries
--   Demonstrates the three correctness rules + the operational
--   payoff (branch-local A8 vs HQ-rebuilt A2 access patterns).
-- ============================================================

-- 6a. Per-branch fragment counts (sanity)
SELECT 'Vehicle'     AS tbl, b.branchName, COUNT(v.vehicleID)     AS row_count
FROM Branch b LEFT JOIN Vehicle v ON v.branchID = b.branchID
WHERE b.isHQ = FALSE GROUP BY b.branchID, b.branchName
UNION ALL
SELECT 'Sale',        b.branchName, COUNT(s.receiptNumber)
FROM Branch b LEFT JOIN Sale s ON s.branchID = b.branchID
WHERE b.isHQ = FALSE GROUP BY b.branchID, b.branchName
UNION ALL
SELECT 'Salesperson', b.branchName, COUNT(sp.salespersonID)
FROM Branch b LEFT JOIN Salesperson sp ON sp.homeBranchID = b.branchID
WHERE b.isHQ = FALSE GROUP BY b.branchID, b.branchName
ORDER BY tbl, branchName;

-- 6b. COMPLETENESS: every Vehicle row appears in exactly one fragment.
--     Counts must match: |Vehicle| == |Vehicle_Global_Reconstructed|.
--     If they don't, either Completeness or Disjointness has failed.
SELECT
    (SELECT COUNT(*) FROM Vehicle)                       AS global_count,
    (SELECT COUNT(*) FROM Vehicle_Global_Reconstructed)  AS reconstructed_count,
    (SELECT COUNT(*) FROM Vehicle)
      - (SELECT COUNT(*) FROM Vehicle_Global_Reconstructed) AS difference_should_be_zero;

-- 6c. DISJOINTNESS: no Vehicle should appear in 2+ fragments.
--     Should return zero rows.
SELECT vehicleID, COUNT(*) AS appearances_should_be_one
FROM Vehicle_Global_Reconstructed
GROUP BY vehicleID
HAVING COUNT(*) > 1;

-- 6d. Per-branch revenue (Completed sales only) — operational read.
SELECT b.branchName,
       COUNT(s.receiptNumber)   AS completedSales,
       SUM(s.purchasePrice)     AS revenue,
       SUM(s.commissionAmount)  AS commissionPaidOut
FROM Branch b
LEFT JOIN Sale s
       ON s.branchID = b.branchID
      AND s.saleStatus = 'Completed'
WHERE b.isHQ = FALSE
GROUP BY b.branchID, b.branchName
ORDER BY revenue DESC;

-- 6e. Branch-local query example (A8): Carson inventory available now.
--     This is the per-PDF "single-fragment read" demonstration.
SELECT vehicleID, VIN, make, model, year, listPrice, availabilityStatus
FROM Vehicle_CAR
WHERE availabilityStatus = 'Available';

-- 6f. Enterprise query example (A2): HQ rebuilds the global available
--     inventory by UNION ALL across all four fragment views.
SELECT vehicleID, VIN, make, model, year, listPrice, branchID
FROM Vehicle_Global_Reconstructed
WHERE availabilityStatus = 'Available'
ORDER BY branchID, vehicleID;
