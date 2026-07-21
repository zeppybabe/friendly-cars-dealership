-- ============================================================
-- 08b_audit_trail_tests.sql  —  Phase 8 Step 8.3 audit-trail
--                               verification (all 8 triggers)
--
-- 06_triggers_audit.sql creates the triggers and exercises three of
-- them inline. This file completes the set: every audit trigger fires
-- at least once, each firing is shown with the matching audit row, and
-- the file closes with a one-screen audit-trail summary — the table to
-- put on camera when demonstrating "the audit trail works".
--
-- ORDERING: runs AFTER 07_views.sql and 08_queries.sql on purpose.
-- The updates below change a sale status and a vehicle status, which
-- would otherwise shift the numbers the Phase 6 queries and Phase 8
-- views print. Rows in the 5xx range are trigger-test records created
-- by 05_triggers_business.sql, never Phase 6 Step 6.6 seed data.
--
-- Designed for one run per load (run_demo.sh resets first). Running it
-- twice is harmless, but the second pass fires nothing: the values are
-- already set, and OLD = NEW means no audit row.
-- ============================================================


-- ------------------------------------------------------------
-- 1. CustomerAuditTrail — sensitive-field (email) change
-- ------------------------------------------------------------
UPDATE Customer
   SET customerEmail = 'emily.nguyen@friendlycars.com'
 WHERE customerID = 102;

SELECT auditID, dateandtimeOfUpdate, updatedBy, customerID,
       oldCustomerEmail, newCustomerEmail
FROM CustomerAudit
ORDER BY auditID;
-- Expected: 2 rows — customer 101 (from 06) and customer 102 (here).


-- ------------------------------------------------------------
-- 2. SalesPersonAuditTrail — compensation change
-- ------------------------------------------------------------
UPDATE Salesperson
   SET commissionRate = 8.25
 WHERE salespersonID = 202;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldSalespersonID,
       oldSalespersonName, oldCommissionRate, newCommissionRate
FROM SalesPersonAudit
ORDER BY auditID;
-- Expected: 2 rows — Alex Johnson 8.50→9.00, Maria Garcia 7.50→8.25.


-- ------------------------------------------------------------
-- 3. VehicleAuditTrail — inventory status change (full row snapshot)
--    Vehicle 503 is a 05_triggers_business.sql test vehicle.
-- ------------------------------------------------------------
UPDATE Vehicle
   SET availabilityStatus = 'Reserved'
 WHERE vehicleID = 503;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldVehicleID, oldVIN,
       oldMake, oldModel, oldAvailabilityStatus, newAvailabilityStatus
FROM VehicleAudit
ORDER BY auditID;
-- Expected: 1 row — Kia Telluride Available → Reserved.
-- Note: trg_sale_after_insert also flips vehicles to 'Sold' when a Sale
-- is inserted, and those flips are audited here too — which is why this
-- table can hold more rows than the manual updates in this file.


-- ------------------------------------------------------------
-- 4. VehiclePriceAuditTrail — list-price change
--    Second BEFORE UPDATE trigger on Vehicle: MariaDB fires both, each
--    gated on its own column, so a price-only update touches
--    VehiclePriceAudit and leaves VehicleAudit alone.
-- ------------------------------------------------------------
UPDATE Vehicle
   SET listPrice = 38500.00
 WHERE vehicleID = 503;

SELECT auditID, dateOfChange, changeUser, vehicleID, oldPrice, newPrice
FROM VehiclePriceAudit
ORDER BY auditID;
-- Expected: 2 rows — vehicle 301 (from 06) and vehicle 503 39000→38500.


-- ------------------------------------------------------------
-- 5. SaleAuditTrail — sale status transition
--    Sale 502 is the Pending trigger-test sale from 05.
-- ------------------------------------------------------------
UPDATE Sale
   SET saleStatus = 'Cancelled'
 WHERE receiptNumber = 502;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldReceiptNumber,
       oldPurchaseDate, oldPurchasePrice, oldSaleStatus, newSaleStatus
FROM SaleAudit
ORDER BY auditID;
-- Expected: 1 row — receipt 502 Pending → Cancelled.


-- ------------------------------------------------------------
-- 6. SurveyAuditTrail — customer-comment edit
-- ------------------------------------------------------------
UPDATE Survey
   SET comments = 'Updated after follow-up call: delivery confirmed.'
 WHERE surveyID = 805;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldSurveyID,
       oldCustomerRating, oldComments, newComments
FROM SurveyAudit
ORDER BY auditID;
-- Expected: 1 row — survey 805, old comment preserved verbatim.


-- ------------------------------------------------------------
-- 7. TradeInAuditTrail — appraisal (condition) change
--    AUDIT FIX #9: the audited column is vehicleCondition.
-- ------------------------------------------------------------
UPDATE TradeIn
   SET vehicleCondition = 'Excellent'
 WHERE receiptNumber = 403;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldVIN, oldTradeInValue,
       oldMileage, oldVehicleCondition, newVehicleCondition
FROM TradeInAudit
ORDER BY auditID;
-- Expected: 1 row — VIN20003 Good → Excellent.


-- ------------------------------------------------------------
-- 8. FinancingAuditTrail — loan approval transition
-- ------------------------------------------------------------
UPDATE Financing
   SET approvalStatus = 'Approved'
 WHERE receiptNumber = 404;

SELECT auditID, dateandtimeOfUpdate, updatedBy, oldFinancingID,
       oldFinancingAmount, oldApprovalStatus, oldLoanTerm,
       oldInterestRate, newApprovalStatus
FROM FinancingAudit
ORDER BY auditID;
-- Expected: 1 row — receipt 404 financing Pending → Approved.


-- ============================================================
-- AUDIT-TRAIL SUMMARY
-- One row per audit table: how many change records it captured.
-- Every row count must be >= 1 for the Phase 8 audit trail to be
-- considered demonstrated. scripts/verify_demo.sh asserts exactly this.
-- ============================================================
SELECT 'CustomerAudit'       AS auditTable, COUNT(*) AS rowsCaptured FROM CustomerAudit
UNION ALL SELECT 'SalesPersonAudit',   COUNT(*) FROM SalesPersonAudit
UNION ALL SELECT 'VehicleAudit',       COUNT(*) FROM VehicleAudit
UNION ALL SELECT 'VehiclePriceAudit',  COUNT(*) FROM VehiclePriceAudit
UNION ALL SELECT 'SaleAudit',          COUNT(*) FROM SaleAudit
UNION ALL SELECT 'SurveyAudit',        COUNT(*) FROM SurveyAudit
UNION ALL SELECT 'TradeInAudit',       COUNT(*) FROM TradeInAudit
UNION ALL SELECT 'FinancingAudit',     COUNT(*) FROM FinancingAudit
UNION ALL SELECT 'Vehicle_Status_Audit', COUNT(*) FROM Vehicle_Status_Audit;
