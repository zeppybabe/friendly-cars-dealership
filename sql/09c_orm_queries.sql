-- ============================================================
-- 11_orm_queries.sql  —  Phase 9 Step 9.2d
--                        Five queries against the ORM-flavored
--                        schema, demonstrating REF-style joins
--                        plus JSON nested-attribute access.
--
-- Same complexity-annotation convention as 08_queries.sql.
-- Symbols: c = |Customer|, sp = |Salesperson|, v = |Vehicle|,
--          n = |Sale|, f = |Financing|, t = |TradeIn|, sv = |Survey|.
-- Seeds are 5 per table — asymptotic shape is what's graded.
-- ============================================================


-- ------------------------------------------------------------
-- Query 1: Retrieve customer name and city from the embedded
--          address object for all customers.
--
--   Driver:  Customer (scan c rows)
--   Joins:   none — single-table; JSON_UNQUOTE/JSON_EXTRACT does
--            an in-row decode of the JSON cell on every row.
--   Total:   O(c)
--
--   This is the "navigate into the nested object" demonstration:
--   the JSON column encodes the Address_Type UDT and we use the
--   MariaDB JSON path operators to pull street/city/state/zip out
--   of the Customer row without normalizing into a separate table.
-- ------------------------------------------------------------
SELECT
    customerName,
    JSON_UNQUOTE(JSON_EXTRACT(address, '$.city'))    AS city,
    JSON_UNQUOTE(JSON_EXTRACT(address, '$.state'))   AS state,
    JSON_UNQUOTE(JSON_EXTRACT(address, '$.zipCode')) AS zipCode
FROM Customer;


-- ------------------------------------------------------------
-- Query 2: Show each sale with the customer name, salesperson
--          name, vehicle make/model, and the purchase price.
--
--   Driver:  Sale (scan n rows)
--   Joins:   Customer via PK on customerID       — O(log c) per row
--            Salesperson via PK on salespersonID — O(log sp) per row
--            Vehicle via PK on vehicleID         — O(log v) per row
--   Sort:    ORDER BY s.receiptNumber — driver scanned in PK order, no sort.
--   Total:   O(n · log N)  where N = max(c, sp, v).
--
--   The three REF relationships from 9.2a become three indexed PK
--   joins. This is the canonical "traverse REFs in a query" demo.
-- ------------------------------------------------------------
SELECT
    s.receiptNumber,
    c.customerName,
    sp.salespersonName,
    CONCAT(v.make, ' ', v.model)  AS vehicle,
    s.purchasePrice
FROM Sale s
JOIN Customer    c  ON s.customerID    = c.customerID
JOIN Salesperson sp ON s.salespersonID = sp.salespersonID
JOIN Vehicle     v  ON s.vehicleID     = v.vehicleID
ORDER BY s.receiptNumber;


-- ------------------------------------------------------------
-- Query 3: Find all sales that included financing, showing the
--          loan amount, monthly payment, and interest rate.
--
--   Driver:  Financing (scan f rows)
--   Joins:   Sale via PK on receiptNumber  — O(log n) per row
--            Customer via PK on customerID — O(log c) per row
--            Vehicle via PK on vehicleID   — O(log v) per row
--   Sort:    ORDER BY f.financingID — driver in PK order, no sort.
--   Total:   O(f · log N)  where N = max(n, c, v). Best-shape join.
--
--   Same shape as 08_queries.sql Q1 (drive from smallest table,
--   indexed PK lookups in). Phase 9.2d phrases it differently —
--   "follow the REF from Financing back to Sale" — but the plan
--   is identical.
-- ------------------------------------------------------------
SELECT
    c.customerName,
    CONCAT(v.make, ' ', v.model)  AS vehicle,
    f.financingAmount,
    f.monthlyPayment,
    f.loanTerm,
    f.interestRate,
    f.approvalStatus
FROM Financing f
JOIN Sale     s ON f.receiptNumber = s.receiptNumber
JOIN Customer c ON s.customerID    = c.customerID
JOIN Vehicle  v ON s.vehicleID     = v.vehicleID
ORDER BY f.financingID;


-- ------------------------------------------------------------
-- Query 4: Retrieve trade-in information for customers who
--          included a trade-in, with trade-in value vs purchase.
--
--   Driver:  TradeIn (scan t rows)
--   Joins:   Sale via PK on receiptNumber  — O(log n) per row
--            Customer via PK on customerID — O(log c) per row
--   Sort:    ORDER BY t.tradeInID — driver in PK order, no sort.
--   Total:   O(t · log N)  where N = max(n, c). Best-shape join.
--
--   Net cost = purchasePrice - tradeInValue is computed inline
--   (the 9.2a UDT has appraise() and getTradeInSummary() methods;
--   we project the equivalent in plain SQL).
-- ------------------------------------------------------------
SELECT
    c.customerName,
    CONCAT(t.make, ' ', t.model, ' (', t.year, ')')  AS tradeInVehicle,
    t.vehicleCondition,
    t.tradeInValue,
    s.purchasePrice,
    (s.purchasePrice - t.tradeInValue)               AS netCost
FROM TradeIn t
JOIN Sale     s ON t.receiptNumber = s.receiptNumber
JOIN Customer c ON s.customerID    = c.customerID
ORDER BY t.tradeInID;


-- ------------------------------------------------------------
-- Query 5: Total commission earned by each salesperson from
--          completed sales only, plus their average customer rating.
--
--   Driver:  Salesperson (scan sp rows)
--   Joins:   Sale on salespersonID, filtered AND s.saleStatus='Completed'
--            (relational track has idx_sale_status; this ORM track
--            does not, so the filter is applied during the join scan).
--            Survey via UNIQUE on receiptNumber — O(log sv) per row (LEFT).
--   Group:   hash group by salespersonName — O(n_completed)
--   Sort:    ORDER BY totalCommission across sp groups — O(sp log sp)
--   Total:   O(sp · n_completed + n_completed · log sv)
--            ≈ O(n_completed · log sv)  for sp ≪ n.
--
--   LEFT JOIN preserves salespeople with zero surveys (NULL avg).
--   Sale 404 is Pending → Jessica Brown's 3280 commission is excluded
--   (matches the Phase 9.2d PDF result table footnote).
-- ------------------------------------------------------------
SELECT
    sp.salespersonName,
    COUNT(s.receiptNumber)            AS totalSales,
    SUM(s.commissionAmount)           AS totalCommission,
    ROUND(AVG(sv.customerRating), 2)  AS avgCustomerRating
FROM Salesperson sp
JOIN Sale       s  ON sp.salespersonID = s.salespersonID
                   AND s.saleStatus = 'Completed'
LEFT JOIN Survey sv ON s.receiptNumber = sv.receiptNumber
GROUP BY sp.salespersonName
ORDER BY totalCommission DESC;
