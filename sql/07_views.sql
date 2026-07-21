-- ============================================================
-- 07_views.sql  —  Phase 8 Views (Steps 8.1, 8.2)
--                   + Phase 6/9 financial reconciliation view
--
-- AUDIT FIX #6: every view carries full Objective / Description /
-- Explanation business documentation as an SQL comment header.
-- AUDIT FIX #7: v_SaleFinancialReconciliation implements the missing
-- reconciliation logic so that downPayment + tradeInValue +
-- financingAmount ≈ purchasePrice, without double-counting revenue.
-- ============================================================


-- ============================================================
-- View 1:  Customer_Public_View           (Phase 8 Step 8.1)
-- ----------------------------------------
-- Objective:
--   Provide a value-independent view that hides private customer
--   information. Reception / marketing staff need access to customer
--   names for list-calling and greeting, but not to financial contact
--   details (address, phone, email).
--
-- Description:
--   Projects only customerID and customerName from the underlying
--   Customer table. All private contact fields are omitted.
--
-- Explanation of logic:
--   This is a classic "horizontal projection" used for data privacy.
--   Staff roles granted SELECT on Customer_Public_View cannot read
--   customer PII through this channel, because the view never exposes
--   those columns. It is value-independent because the filter is on
--   columns, not rows.
-- ============================================================

CREATE OR REPLACE VIEW Customer_Public_View AS
SELECT customerID, customerName
FROM Customer;


-- ============================================================
-- View 2:  Available_Vehicles_View        (Phase 8 Step 8.2)
-- ----------------------------------------
-- Objective:
--   Give the sales floor a real-time, secure list of vehicles currently
--   available for pitch and purchase on the lot.
--
-- Description:
--   Filters the Vehicle table to rows whose availabilityStatus is
--   strictly 'Available', and projects the fields salespeople need in
--   the pitch (vehicleID, make, model, year, listPrice, status).
--
-- Explanation of logic:
--   This is a value-dependent view: the rows that appear are determined
--   by the value of availabilityStatus. As sales complete and the
--   trigger trg_sale_after_insert flips a vehicle's status to 'Sold',
--   the vehicle automatically drops out of this view without any manual
--   update. Salespeople can query this view directly without needing
--   permission on the full Vehicle table, which prevents accidental
--   modification of inventory records.
-- ============================================================

CREATE OR REPLACE VIEW Available_Vehicles_View AS
SELECT vehicleID, make, model, year, listPrice, availabilityStatus
FROM Vehicle
WHERE availabilityStatus = 'Available';


-- ============================================================
-- View 3:  v_SalesSummary                  (Management dashboard)
-- ----------------------------------------
-- Objective:
--   Aggregate multi-table transactional data into a single readable
--   row per sale, for dealership management and payroll processing.
--
-- Description:
--   Joins Sale ↔ Customer ↔ Salesperson ↔ Vehicle and exposes
--   human-readable columns (customer name, salesperson name,
--   vehicle make/model) alongside the transactional financials.
--
-- Explanation of logic:
--   Forcing management to author multi-table JOINs on demand is both
--   inefficient and error-prone. Encapsulating the join logic in a
--   view lets them run a single SELECT * to audit performance, process
--   payroll, or reconcile daily receipts. If the underlying schema
--   evolves, we update this view once and every consumer inherits the
--   fix. This is the canonical "abstraction layer" pattern.
-- ============================================================

CREATE OR REPLACE VIEW v_SalesSummary AS
SELECT
    s.receiptNumber,
    s.purchaseDate,
    c.customerName,
    sp.salespersonName,
    CONCAT(v.make, ' ', v.model, ' (', v.year, ')') AS vehicle,
    s.purchasePrice,
    s.commissionAmount,
    s.saleStatus
FROM Sale s
JOIN Customer    c  ON s.customerID    = c.customerID
JOIN Salesperson sp ON s.salespersonID = sp.salespersonID
JOIN Vehicle     v  ON s.vehicleID     = v.vehicleID;


-- ============================================================
-- View 4:  v_SaleFinancialReconciliation   (NEW — Audit Fix #7)
-- ----------------------------------------
-- Objective:
--   Ensure the three funding components of a sale — cash down payment,
--   trade-in allowance, and financed amount — reconcile to the gross
--   purchasePrice without being double-counted as revenue.
--
-- Description:
--   For every Sale, LEFT JOIN to Financing and TradeIn (both 0..1
--   relationships). COALESCE NULLs to 0 so a cash-only sale with no
--   trade-in still reconciles. Computes:
--     Total_Funded = downPayment + tradeInValue + financingAmount
--     Balance_Discrepancy = purchasePrice - Total_Funded
--   A well-formed deal has Balance_Discrepancy = 0.00. Nonzero values
--   flag either a data-entry error or an unaccounted fee.
--
-- Explanation of logic:
--   In dealership accounting, purchasePrice is the single source of
--   revenue. downPayment, tradeInValue, and financingAmount are how
--   that revenue is *funded*, not three independent revenue streams.
--   A naive sum of all three inflates revenue. This view surfaces the
--   reconciliation explicitly so accounting can audit each deal.
--   LEFT JOIN + COALESCE is required because Financing and TradeIn
--   are optional; an INNER JOIN would silently drop cash sales.
--
-- READING THE OUTPUT (what the demo shows):
--   The five Phase 6 Step 6.6 seed sales (401-405) each come back with
--   Balance_Discrepancy = -tradeInValue: -5000.00, -3500.00, -7000.00,
--   -9000.00, -4000.00. That is not a bug in the view — it is the
--   finding the view was added to produce. Those rows were booked with
--   downPayment + financingAmount already equal to purchasePrice, and
--   then a trade-in was allowed on top, so the trade-in allowance is
--   counted twice: once inside the financed amount and once on its own.
--   In a real dealership that is the classic revenue-inflation error,
--   and before Audit Fix #7 nothing in the schema could detect it.
--
--   Sale 501 (booked through the Phase 7 triggers: 6000 down + 22000
--   financed + no trade-in = 28000) reconciles to exactly 0.00, which
--   is the control case proving the arithmetic is right. Sale 502 is a
--   Pending deal with no financing row yet, so its funding is short by
--   the amount still to be financed.
-- ============================================================

CREATE OR REPLACE VIEW v_SaleFinancialReconciliation AS
SELECT
    s.receiptNumber,
    s.purchaseDate,
    v.VIN,
    s.purchasePrice                                                   AS Gross_Revenue,
    COALESCE(s.downPayment,      0)                                   AS Cash_Collected,
    COALESCE(t.tradeInValue,     0)                                   AS TradeIn_Allowance,
    COALESCE(f.financingAmount,  0)                                   AS Financed_Amount,
    (COALESCE(s.downPayment,0) + COALESCE(t.tradeInValue,0) + COALESCE(f.financingAmount,0))
                                                                      AS Total_Funded,
    s.purchasePrice
      - (COALESCE(s.downPayment,0) + COALESCE(t.tradeInValue,0) + COALESCE(f.financingAmount,0))
                                                                      AS Balance_Discrepancy,
    s.saleStatus
FROM Sale s
JOIN Vehicle v       ON s.vehicleID     = v.vehicleID
LEFT JOIN TradeIn t  ON s.receiptNumber = t.receiptNumber
LEFT JOIN Financing f ON s.receiptNumber = f.receiptNumber;
