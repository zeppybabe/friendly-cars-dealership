-- ============================================================
-- 04_audit_tables.sql  —  Audit tables (Phase 7 + Phase 8)
--
-- Must be sourced BEFORE 05_triggers_business.sql and 06_triggers_audit.sql
-- because the triggers INSERT into these tables.
-- ============================================================

-- ------------------------------------------------------------
-- Vehicle_Status_Audit (Phase 7, referenced by trg_sale_after_insert)
-- ------------------------------------------------------------
CREATE TABLE Vehicle_Status_Audit (
    auditID     INT PRIMARY KEY AUTO_INCREMENT,
    vehicleID   INT NOT NULL,
    oldStatus   VARCHAR(30),
    newStatus   VARCHAR(30),
    changedBy   VARCHAR(100) DEFAULT (CURRENT_USER()),
    changedAt   DATETIME     DEFAULT (NOW())
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CustomerAudit (Phase 8)
-- Tracks changes to customerEmail (example of sensitive-field tracking).
-- ------------------------------------------------------------
CREATE TABLE CustomerAudit (
    auditID              INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate  DATETIME DEFAULT (NOW()),
    updatedBy            VARCHAR(100),
    customerID           INT,
    oldCustomerName      VARCHAR(100),
    oldCustomerAddress   VARCHAR(200),
    oldCustomerPhone     VARCHAR(20),
    oldCustomerEmail     VARCHAR(100),
    newCustomerEmail     VARCHAR(100)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- SalesPersonAudit (Phase 8)
-- Tracks changes to commissionRate (compensation-sensitive).
-- ------------------------------------------------------------
CREATE TABLE SalesPersonAudit (
    auditID              INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate  DATETIME DEFAULT (NOW()),
    updatedBy            VARCHAR(100),
    oldSalespersonID     INT,
    oldSalespersonName   VARCHAR(100),
    oldCommissionRate    DECIMAL(5,2),
    newCommissionRate    DECIMAL(5,2)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- VehicleAudit (Phase 8)
-- Tracks changes to availabilityStatus (full row snapshot).
-- ------------------------------------------------------------
CREATE TABLE VehicleAudit (
    auditID                INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate    DATETIME DEFAULT (NOW()),
    updatedBy              VARCHAR(100),
    oldVehicleID           INT,
    oldVIN                 VARCHAR(50),
    oldMake                VARCHAR(50),
    oldModel               VARCHAR(50),
    oldYear                INT,
    oldColor               VARCHAR(30),
    oldMileage             INT,
    oldAvailabilityStatus  VARCHAR(30),
    newAvailabilityStatus  VARCHAR(30)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- VehiclePriceAudit (Phase 8, the "example output" audit table)
-- Tracks changes to listPrice.
-- ------------------------------------------------------------
CREATE TABLE VehiclePriceAudit (
    auditID      INT PRIMARY KEY AUTO_INCREMENT,
    dateOfChange DATETIME DEFAULT (NOW()),
    changeUser   VARCHAR(100),
    vehicleID    INT,
    oldPrice     DECIMAL(10,2),
    newPrice     DECIMAL(10,2)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- SaleAudit (Phase 8) — tracks saleStatus transitions.
-- ------------------------------------------------------------
CREATE TABLE SaleAudit (
    auditID             INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate DATETIME DEFAULT (NOW()),
    updatedBy           VARCHAR(100),
    oldReceiptNumber    INT,
    oldPurchaseDate     DATE,
    oldPurchasePrice    DECIMAL(10,2),
    oldSaleStatus       VARCHAR(30),
    newSaleStatus       VARCHAR(30)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- SurveyAudit (Phase 8) — tracks comment edits.
-- ------------------------------------------------------------
CREATE TABLE SurveyAudit (
    auditID             INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate DATETIME DEFAULT (NOW()),
    updatedBy           VARCHAR(100),
    oldSurveyID         INT,
    oldCustomerRating   INT,
    oldComments         TEXT,
    newComments         TEXT
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- TradeInAudit (Phase 8) — tracks vehicleCondition changes.
-- AUDIT FIX #9: column is vehicleCondition, not "condition".
-- ------------------------------------------------------------
CREATE TABLE TradeInAudit (
    auditID              INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate  DATETIME DEFAULT (NOW()),
    updatedBy            VARCHAR(100),
    oldVIN               VARCHAR(50),
    oldTradeInValue      DECIMAL(10,2),
    oldMileage           INT,
    oldVehicleCondition  VARCHAR(50),
    newVehicleCondition  VARCHAR(50)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- FinancingAudit (Phase 8) — tracks approvalStatus transitions.
-- AUDIT FIX #10: userId column present in both schema AND trigger VALUES.
-- ------------------------------------------------------------
CREATE TABLE FinancingAudit (
    auditID              INT PRIMARY KEY AUTO_INCREMENT,
    dateandtimeOfUpdate  DATETIME DEFAULT (NOW()),
    updatedBy            VARCHAR(100),
    oldFinancingID       INT,
    oldFinancingAmount   DECIMAL(10,2),
    oldApprovalStatus    VARCHAR(30),
    oldMonthlyPayment    DECIMAL(10,2),
    oldLoanTerm          INT,
    oldInterestRate      DECIMAL(5,2),
    newApprovalStatus    VARCHAR(30)
) ENGINE=InnoDB;
