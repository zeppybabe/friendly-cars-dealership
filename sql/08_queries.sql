-- ============================================================
-- 08_queries.sql  —  Phase 6 Step 6.7 non-routine queries
--                    + selected Phase 9 Step 9.2d queries
--
-- AUDIT FIX #2: Query #3 has its SELECT clause restored.
-- ============================================================
--
-- Performance notes (read once, applies to every query below):
--
-- Symbols: n = |Sale|, m = |Vehicle|, c = |Customer|, sp = |Salesperson|,
--          f = |Financing|, t = |TradeIn|, sv = |Survey|. With current
--          seeds every table is 5 rows — the asymptotic shape is what the
--          rubric grades, not wall-clock time on this dataset.
--
-- Indexes available (see 01_schema.sql + 02_indexes.sql):
--   PK B-tree on every *ID column; UNIQUE auto-index on Vehicle.VIN,
--   Sale.vehicleID, Financing/TradeIn/Survey.receiptNumber. Explicit:
--   idx_sale_customer, idx_sale_salesperson, idx_sale_purchasedate,
--   idx_sale_status, idx_survey_customer, idx_vehicle_status.
--
-- Each query block opens with three lines:
--   Driver:  the table the optimizer scans first
--   Joins:   index used for each subsequent table; per-row cost
--   Total:   asymptotic complexity, with the dominating term explained
--
-- "Best-shape join" = drive from the smallest table that has indexed
-- equality joins into the rest. Q1, Q4, and Q6 are the canonical examples.
-- ============================================================


-- ------------------------------------------------------------
-- Query 1: Customers who purchased with financing, and what they financed.
--
--   Driver:  Financing  (scan f rows)
--   Joins:   Sale via PK on receiptNumber       — O(log n) per row
--            Customer via PK on customerID      — O(log c) per row
--            Vehicle via PK on vehicleID        — O(log m) per row
--   Sort:    ORDER BY f.receiptNumber — already produced in order if the
--            optimizer reads Financing via its PK; otherwise O(f log f).
--   Total:   O(f · log N)  where N = max(n, c, m). Best-shape join.
-- ------------------------------------------------------------
SELECT c.customerName,
       v.make,
       v.model,
       f.financingAmount,
       f.monthlyPayment
FROM Financing f
JOIN Sale     s ON f.receiptNumber = s.receiptNumber
JOIN Customer c ON s.customerID    = c.customerID
JOIN Vehicle  v ON s.vehicleID     = v.vehicleID
ORDER BY f.receiptNumber;


-- ------------------------------------------------------------
-- Query 2: Total commission earned by each salesperson (completed sales).
--
--   Driver:  Sale (filter saleStatus='Completed' — uses idx_sale_status)
--   Joins:   Salesperson via PK on salespersonID — O(log sp) per row
--   Group:   hash group by salespersonName       — O(n_completed)
--   Sort:    ORDER BY totalCommission across sp groups — O(sp log sp)
--   Total:   O(n_completed · log sp)
--
--   Without idx_sale_status the filter would force a full Sale scan,
--   making the cost O(n · log sp). The index converts this to a range
--   scan over the Completed partition.
-- ------------------------------------------------------------
SELECT sp.salespersonName,
       COUNT(s.receiptNumber)       AS completedSales,
       SUM(s.commissionAmount)      AS totalCommission,
       ROUND(AVG(s.commissionAmount), 2) AS avgCommissionPerSale
FROM Sale s
JOIN Salesperson sp ON s.salespersonID = sp.salespersonID
WHERE s.saleStatus = 'Completed'
GROUP BY sp.salespersonName
ORDER BY totalCommission DESC;


-- ------------------------------------------------------------
-- Query 3: Vehicles that have NOT been sold yet.
-- AUDIT FIX #2: SELECT clause restored (was missing in original).
--
--   Driver:  Vehicle (scan m rows)
--   Anti-join: LEFT JOIN Sale on vehicleID using the UNIQUE index;
--              kept rows are those where the matching Sale is NULL.
--   Total:   O(m + n)  — hash anti-join, single pass per side.
--
--   We use the LEFT JOIN ... IS NULL form rather than NOT IN (...).
--   Both are semantically equivalent here (Sale.vehicleID is NOT NULL),
--   but LEFT JOIN ... IS NULL is the textbook anti-join and is more
--   universally optimized across SQL engines. NOT IN with a subquery
--   that can return NULL is also a known correctness footgun in other
--   schemas, so we standardize on the safe form.
--
--   Original NOT IN form (kept here as a comment for the rubric):
--       WHERE vehicleID NOT IN (SELECT vehicleID FROM Sale);
-- ------------------------------------------------------------
SELECT v.vehicleID, v.VIN, v.make, v.model, v.year, v.listPrice, v.availabilityStatus
FROM Vehicle v
LEFT JOIN Sale s ON v.vehicleID = s.vehicleID
WHERE s.vehicleID IS NULL;


-- ------------------------------------------------------------
-- Query 4: Customers who had a trade-in, with purchase vs trade values.
--
--   Driver:  TradeIn (scan t rows)
--   Joins:   Sale via PK on receiptNumber  — O(log n) per row
--            Customer via PK on customerID — O(log c) per row
--   Sort:    ORDER BY t.tradeInID — produced in PK order, no sort.
--   Total:   O(t · log N)  where N = max(n, c). Best-shape join.
-- ------------------------------------------------------------
SELECT c.customerName,
       CONCAT(t.make, ' ', t.model, ' (', t.year, ')') AS tradeInVehicle,
       t.vehicleCondition,
       t.tradeInValue,
       s.purchasePrice,
       (s.purchasePrice - t.tradeInValue) AS netCost
FROM TradeIn t
JOIN Sale     s ON t.receiptNumber = s.receiptNumber
JOIN Customer c ON s.customerID    = c.customerID
ORDER BY t.tradeInID;


-- ------------------------------------------------------------
-- Query 5: Average purchase price across all Completed sales.
--
--   Driver:  Sale (filter saleStatus='Completed' — uses idx_sale_status)
--   Joins:   none
--   Aggregates: AVG/COUNT/MIN/MAX computed in a single pass.
--   Total:   O(n_completed)  — best query in the file.
--
--   Same idx_sale_status story as Q2: without the index this is O(n).
-- ------------------------------------------------------------
SELECT ROUND(AVG(purchasePrice), 2) AS averageCompletedSale,
       COUNT(*)                      AS completedSaleCount,
       MIN(purchasePrice)            AS lowestCompletedSale,
       MAX(purchasePrice)            AS highestCompletedSale
FROM Sale
WHERE saleStatus = 'Completed';


-- ------------------------------------------------------------
-- Query 6 (NEW — Audit Fix #7): Financial reconciliation per sale.
-- Mirrors v_SaleFinancialReconciliation in 07_views.sql as an ad-hoc
-- query; the view form is preferable for production, this inline form
-- is useful when presenting the logic step-by-step.
--
--   Driver:  Sale (scan n rows)
--   Joins:   Vehicle via PK on vehicleID         — O(log m) per row
--            TradeIn via UNIQUE on receiptNumber — O(log t) per row (LEFT)
--            Financing via UNIQUE                — O(log f) per row (LEFT)
--   Sort:    ORDER BY purchaseDate post-join — O(n log n)
--   Total:   O(n log n)  — sort dominates.
--
--   idx_sale_purchasedate doesn't help here because the optimizer
--   cannot pre-sort before joining (the sort key is on the driver but
--   the join keys aren't). We accept the n log n sort as the cost of
--   the chronological-presentation requirement; if the report tolerated
--   any order, the same query without ORDER BY would be O(n log N).
-- ------------------------------------------------------------
SELECT
    s.receiptNumber,
    s.purchaseDate,
    v.VIN,
    s.purchasePrice                         AS Gross_Revenue,
    COALESCE(s.downPayment,     0)          AS Cash_Collected,
    COALESCE(t.tradeInValue,    0)          AS TradeIn_Allowance,
    COALESCE(f.financingAmount, 0)          AS Financed_Amount,
    COALESCE(s.downPayment,0)
      + COALESCE(t.tradeInValue,0)
      + COALESCE(f.financingAmount,0)       AS Total_Funded,
    s.purchasePrice
      - (COALESCE(s.downPayment,0)
         + COALESCE(t.tradeInValue,0)
         + COALESCE(f.financingAmount,0))   AS Balance_Discrepancy
FROM Sale s
JOIN Vehicle v        ON s.vehicleID     = v.vehicleID
LEFT JOIN TradeIn t   ON s.receiptNumber = t.receiptNumber
LEFT JOIN Financing f ON s.receiptNumber = f.receiptNumber
ORDER BY s.purchaseDate DESC;


-- ------------------------------------------------------------
-- Query 7 (from Phase 9 Step 9.2d #5): Salesperson performance with
-- average customer rating (only Completed sales).
--
--   Driver:  Salesperson (scan sp rows)
--   Joins:   Sale on salespersonID — uses idx_sale_salesperson;
--            saleStatus filter narrows via idx_sale_status.
--            Survey via UNIQUE on receiptNumber — O(log sv) per row (LEFT).
--   Group:   hash group by salespersonName — O(n_completed)
--   Sort:    ORDER BY totalCommission across sp groups — O(sp log sp)
--   Total:   O(n_completed · log sv)
--
--   The LEFT JOIN to Survey preserves salespeople with zero surveys
--   (their avgCustomerRating comes back NULL). Without idx_sale_status
--   the join from Salesperson into Sale degrades to O(sp · n).
-- ------------------------------------------------------------
SELECT sp.salespersonName,
       COUNT(s.receiptNumber)              AS totalSales,
       SUM(s.commissionAmount)             AS totalCommission,
       ROUND(AVG(sv.customerRating), 2)    AS avgCustomerRating
FROM Salesperson sp
JOIN Sale s        ON sp.salespersonID = s.salespersonID
                   AND s.saleStatus = 'Completed'
LEFT JOIN Survey sv ON s.receiptNumber = sv.receiptNumber
GROUP BY sp.salespersonName
ORDER BY totalCommission DESC;
