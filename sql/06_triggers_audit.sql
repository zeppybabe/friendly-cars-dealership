-- ============================================================
-- 06_triggers_audit.sql  —  Phase 8 audit-trail triggers
--
-- AUDIT FIXES APPLIED IN THIS FILE:
--   #3  CustomerAuditTrail now uses CURRENT_USER() (was invalid `CUSTOMER`).
--   #4  SalesPersonAuditTrail no longer contains floating schema text.
--   #9  TradeInAuditTrail now references vehicleCondition (was `condition`).
--   #10 FinancingAuditTrail VALUES list now matches audit table columns.
--   #14 All triggers converted from Oracle (:OLD/:NEW/SYSDATE/USER)
--       to MariaDB (OLD/NEW/NOW()/CURRENT_USER()) dialect.
--
-- The Oracle-style originals are preserved in
--   assets/docs/PHASE8_ORACLE_REFERENCE.md
-- for the academic record.
-- ============================================================

-- ------------------------------------------------------------
-- CustomerAuditTrail — fires on customerEmail updates
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS CustomerAuditTrail;

DELIMITER $$

CREATE TRIGGER CustomerAuditTrail
BEFORE UPDATE ON Customer
FOR EACH ROW
BEGIN
    IF OLD.customerEmail <> NEW.customerEmail OR
       (OLD.customerEmail IS NULL AND NEW.customerEmail IS NOT NULL) OR
       (OLD.customerEmail IS NOT NULL AND NEW.customerEmail IS NULL) THEN
        INSERT INTO CustomerAudit
          (dateandtimeOfUpdate, updatedBy, customerID, oldCustomerName,
           oldCustomerAddress, oldCustomerPhone, oldCustomerEmail, newCustomerEmail)
        VALUES
          (NOW(), CURRENT_USER(), OLD.customerID, OLD.customerName,
           OLD.customerAddress, OLD.customerPhone, OLD.customerEmail, NEW.customerEmail);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- SalesPersonAuditTrail — fires on commissionRate updates
-- AUDIT FIX #4: removed the floating "SalesPerson (salesPersonID, ...)"
-- schema text that Oracle/MariaDB both reject inside BEGIN blocks.
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS SalesPersonAuditTrail;

DELIMITER $$

CREATE TRIGGER SalesPersonAuditTrail
BEFORE UPDATE ON Salesperson
FOR EACH ROW
BEGIN
    IF OLD.commissionRate <> NEW.commissionRate THEN
        INSERT INTO SalesPersonAudit
          (dateandtimeOfUpdate, updatedBy, oldSalespersonID,
           oldSalespersonName, oldCommissionRate, newCommissionRate)
        VALUES
          (NOW(), CURRENT_USER(), OLD.salespersonID,
           OLD.salespersonName, OLD.commissionRate, NEW.commissionRate);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- VehicleAuditTrail — fires on availabilityStatus updates
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS VehicleAuditTrail;

DELIMITER $$

CREATE TRIGGER VehicleAuditTrail
BEFORE UPDATE ON Vehicle
FOR EACH ROW
BEGIN
    IF OLD.availabilityStatus <> NEW.availabilityStatus THEN
        INSERT INTO VehicleAudit
          (dateandtimeOfUpdate, updatedBy, oldVehicleID, oldVIN, oldMake,
           oldModel, oldYear, oldColor, oldMileage,
           oldAvailabilityStatus, newAvailabilityStatus)
        VALUES
          (NOW(), CURRENT_USER(), OLD.vehicleID, OLD.VIN, OLD.make,
           OLD.model, OLD.year, OLD.color, OLD.mileage,
           OLD.availabilityStatus, NEW.availabilityStatus);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- VehiclePriceAuditTrail — fires on listPrice updates
-- (The "example output" trigger from the end of Phase 8.)
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS VehiclePriceAuditTrail;

DELIMITER $$

CREATE TRIGGER VehiclePriceAuditTrail
BEFORE UPDATE ON Vehicle
FOR EACH ROW
BEGIN
    IF OLD.listPrice <> NEW.listPrice THEN
        INSERT INTO VehiclePriceAudit
          (dateOfChange, changeUser, vehicleID, oldPrice, newPrice)
        VALUES
          (NOW(), CURRENT_USER(), OLD.vehicleID, OLD.listPrice, NEW.listPrice);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- SaleAuditTrail — fires on saleStatus updates
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS SaleAuditTrail;

DELIMITER $$

CREATE TRIGGER SaleAuditTrail
BEFORE UPDATE ON Sale
FOR EACH ROW
BEGIN
    IF OLD.saleStatus <> NEW.saleStatus THEN
        INSERT INTO SaleAudit
          (dateandtimeOfUpdate, updatedBy, oldReceiptNumber,
           oldPurchaseDate, oldPurchasePrice, oldSaleStatus, newSaleStatus)
        VALUES
          (NOW(), CURRENT_USER(), OLD.receiptNumber,
           OLD.purchaseDate, OLD.purchasePrice, OLD.saleStatus, NEW.saleStatus);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- SurveyAuditTrail — fires on comments updates
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS SurveyAuditTrail;

DELIMITER $$

CREATE TRIGGER SurveyAuditTrail
BEFORE UPDATE ON Survey
FOR EACH ROW
BEGIN
    IF (OLD.comments IS NULL AND NEW.comments IS NOT NULL) OR
       (OLD.comments IS NOT NULL AND NEW.comments IS NULL) OR
       (OLD.comments <> NEW.comments) THEN
        INSERT INTO SurveyAudit
          (dateandtimeOfUpdate, updatedBy, oldSurveyID,
           oldCustomerRating, oldComments, newComments)
        VALUES
          (NOW(), CURRENT_USER(), OLD.surveyID,
           OLD.customerRating, OLD.comments, NEW.comments);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- TradeInAuditTrail — fires on vehicleCondition updates
-- AUDIT FIX #9: references vehicleCondition (was broken :OLD.condition).
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS TradeInAuditTrail;

DELIMITER $$

CREATE TRIGGER TradeInAuditTrail
BEFORE UPDATE ON TradeIn
FOR EACH ROW
BEGIN
    IF OLD.vehicleCondition <> NEW.vehicleCondition THEN
        INSERT INTO TradeInAudit
          (dateandtimeOfUpdate, updatedBy, oldVIN, oldTradeInValue,
           oldMileage, oldVehicleCondition, newVehicleCondition)
        VALUES
          (NOW(), CURRENT_USER(), OLD.VIN, OLD.tradeInValue,
           OLD.mileage, OLD.vehicleCondition, NEW.vehicleCondition);
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- FinancingAuditTrail — fires on approvalStatus updates
-- AUDIT FIX #10: VALUES list matches table columns 1:1.
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS FinancingAuditTrail;

DELIMITER $$

CREATE TRIGGER FinancingAuditTrail
BEFORE UPDATE ON Financing
FOR EACH ROW
BEGIN
    IF OLD.approvalStatus <> NEW.approvalStatus THEN
        INSERT INTO FinancingAudit
          (dateandtimeOfUpdate, updatedBy, oldFinancingID, oldFinancingAmount,
           oldApprovalStatus, oldMonthlyPayment, oldLoanTerm, oldInterestRate,
           newApprovalStatus)
        VALUES
          (NOW(), CURRENT_USER(), OLD.financingID, OLD.financingAmount,
           OLD.approvalStatus, OLD.monthlyPayment, OLD.loanTerm, OLD.interestRate,
           NEW.approvalStatus);
    END IF;
END$$

DELIMITER ;


-- ============================================================
-- AUDIT TRIGGER TESTS
-- Each test fires an UPDATE; verify the matching *Audit table
-- received a new row.
-- ============================================================

-- Test CustomerAuditTrail: change an email and verify the audit row.
UPDATE Customer SET customerEmail = 'john.new.address@email.com' WHERE customerID = 101;
SELECT auditID, dateandtimeOfUpdate, updatedBy, customerID, oldCustomerEmail, newCustomerEmail
FROM CustomerAudit;
-- Expected: one row showing the email change with dateandtimeOfUpdate = now.

-- Test SalesPersonAuditTrail: change a commission rate.
UPDATE Salesperson SET commissionRate = 9.00 WHERE salespersonID = 201;
SELECT auditID, dateandtimeOfUpdate, oldSalespersonID, oldCommissionRate, newCommissionRate
FROM SalesPersonAudit;
-- Expected: one row Alex Johnson 8.50 → 9.00.

-- Test VehiclePriceAuditTrail: change a list price.
UPDATE Vehicle SET listPrice = 27500 WHERE vehicleID = 301;
SELECT auditID, dateOfChange, vehicleID, oldPrice, newPrice FROM VehiclePriceAudit;
-- Expected: one row Vehicle 301 26000.00 → 27500.00.
