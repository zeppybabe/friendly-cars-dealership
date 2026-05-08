-- ============================================================
-- 01_schema.sql  —  Core business tables (DDL)
-- Friendly Cars Dealership, CIS-373 Group #6, Phase 6 (Step 6.4)
--
-- AUDIT FIXES APPLIED IN THIS FILE:
--   #1  Financing.receiptNumber    → NOT NULL UNIQUE (enforces 1:1 with Sale)
--   #15 Vehicle.availabilityStatus → CHECK constraint (blocks junk values)
--   #16 Survey.receiptNumber       → NOT NULL UNIQUE (enforces 1:1 with Sale)
--   #9  TradeIn.vehicleCondition   → renamed from legacy "condition" (reserved-word safe)
--   #11 customerPhone              → standardized name (was mixed phoneNumber / phone)
--   Additional: CHECK constraints on enum-like columns, year range, non-negative amounts.
-- ============================================================

-- ------------------------------------------------------------
-- Customer (Phase 3 strong entity, Phase 6 BCNF)
-- ------------------------------------------------------------
CREATE TABLE Customer (
    customerID       INT PRIMARY KEY,
    customerName     VARCHAR(100) NOT NULL,
    customerAddress  VARCHAR(200),
    customerPhone    VARCHAR(20),
    customerEmail    VARCHAR(100)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Salesperson (Phase 3 strong entity, Phase 6 BCNF)
-- ------------------------------------------------------------
CREATE TABLE Salesperson (
    salespersonID    INT PRIMARY KEY,
    salespersonName  VARCHAR(100) NOT NULL,
    commissionRate   DECIMAL(5,2) NOT NULL,
    CONSTRAINT chk_commission_rate CHECK (commissionRate >= 0 AND commissionRate <= 100)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Vehicle (Phase 3 strong entity; VIN is a candidate key)
-- ------------------------------------------------------------
CREATE TABLE Vehicle (
    vehicleID           INT PRIMARY KEY,
    VIN                 VARCHAR(50) UNIQUE NOT NULL,
    make                VARCHAR(50),
    model               VARCHAR(50),
    year                INT,
    color               VARCHAR(30),
    mileage             INT,
    availabilityStatus  VARCHAR(30) NOT NULL DEFAULT 'Available',
    deliveryDate        DATE,
    vehicleType         VARCHAR(50),
    listPrice           DECIMAL(10,2),
    licensePlateNumber  VARCHAR(20),
    CONSTRAINT chk_vehicle_status   CHECK (availabilityStatus IN ('Available','Reserved','Sold','In Transit')),
    CONSTRAINT chk_vehicle_year     CHECK (year BETWEEN 1900 AND 2100),
    CONSTRAINT chk_vehicle_mileage  CHECK (mileage >= 0),
    CONSTRAINT chk_vehicle_price    CHECK (listPrice >= 0)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Sale (central transactional hub; Phase 3 weak-relationship owner)
-- vehicleID UNIQUE → a vehicle can be sold at most once.
-- ------------------------------------------------------------
CREATE TABLE Sale (
    receiptNumber     INT PRIMARY KEY,
    purchaseDate      DATE NOT NULL,
    purchasePrice     DECIMAL(10,2) NOT NULL,
    saleStatus        VARCHAR(30) NOT NULL DEFAULT 'Pending',
    commissionAmount  DECIMAL(10,2) DEFAULT 0,
    downPayment       DECIMAL(10,2) DEFAULT 0,
    transactionDate   DATE,
    customerID        INT NOT NULL,
    salespersonID     INT NOT NULL,
    vehicleID         INT NOT NULL UNIQUE,
    CONSTRAINT Sale_customer_fk    FOREIGN KEY (customerID)    REFERENCES Customer(customerID),
    CONSTRAINT Sale_salesperson_fk FOREIGN KEY (salespersonID) REFERENCES Salesperson(salespersonID),
    CONSTRAINT Sale_vehicle_fk     FOREIGN KEY (vehicleID)     REFERENCES Vehicle(vehicleID),
    CONSTRAINT chk_sale_status     CHECK (saleStatus IN ('Pending','Completed','Cancelled')),
    CONSTRAINT chk_sale_price      CHECK (purchasePrice >= 0),
    CONSTRAINT chk_sale_down       CHECK (downPayment >= 0)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Financing (Phase 3 weak entity; optional 0..1 per Sale)
-- AUDIT FIX #1: receiptNumber is NOT NULL UNIQUE
-- ------------------------------------------------------------
CREATE TABLE Financing (
    financingID       INT PRIMARY KEY AUTO_INCREMENT,
    financingAmount   DECIMAL(10,2) NOT NULL,
    approvalStatus    VARCHAR(30) NOT NULL DEFAULT 'Pending',
    monthlyPayment    DECIMAL(10,2),
    loanTerm          INT,
    interestRate      DECIMAL(5,2),
    receiptNumber     INT NOT NULL UNIQUE,
    CONSTRAINT Financing_receipt_fk FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber),
    CONSTRAINT chk_fin_status       CHECK (approvalStatus IN ('Approved','Pending','Denied')),
    CONSTRAINT chk_fin_amount       CHECK (financingAmount >= 0),
    CONSTRAINT chk_fin_rate         CHECK (interestRate >= 0 AND interestRate <= 25),
    CONSTRAINT chk_fin_term         CHECK (loanTerm > 0)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- TradeIn (Phase 3 weak entity; optional 0..1 per Sale)
-- AUDIT FIX #9: column is vehicleCondition, NOT "condition" (reserved word safe).
-- ------------------------------------------------------------
CREATE TABLE TradeIn (
    tradeInID         INT PRIMARY KEY AUTO_INCREMENT,
    tradeInValue      DECIMAL(10,2),
    mileage           INT,
    make              VARCHAR(50),
    model             VARCHAR(50),
    year              INT,
    VIN               VARCHAR(50),
    vehicleCondition  VARCHAR(50),
    receiptNumber     INT NOT NULL UNIQUE,
    CONSTRAINT TradeIn_receipt_fk FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber),
    CONSTRAINT chk_ti_condition   CHECK (vehicleCondition IN ('Excellent','Good','Fair','Poor')),
    CONSTRAINT chk_ti_value       CHECK (tradeInValue >= 0),
    CONSTRAINT chk_ti_mileage     CHECK (mileage >= 0),
    CONSTRAINT chk_ti_year        CHECK (year BETWEEN 1900 AND 2100)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Survey (Phase 3 weak entity; 1:1 with completed Sale)
-- AUDIT FIX #16: receiptNumber UNIQUE enforces 1:1 cardinality.
-- ------------------------------------------------------------
CREATE TABLE Survey (
    surveyID         INT PRIMARY KEY,
    customerRating   INT NOT NULL,
    comments         TEXT,
    dateSent         DATE,
    customerID       INT,
    receiptNumber    INT NOT NULL UNIQUE,
    CONSTRAINT Survey_customer_fk FOREIGN KEY (customerID)    REFERENCES Customer(customerID),
    CONSTRAINT Survey_receipt_fk  FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber),
    CONSTRAINT chk_survey_rating  CHECK (customerRating BETWEEN 1 AND 5)
) ENGINE=InnoDB;
