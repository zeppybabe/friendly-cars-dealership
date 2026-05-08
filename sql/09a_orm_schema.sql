-- ============================================================
-- 09_orm_schema.sql  —  Phase 9 Step 9.2b
--                       Object-Relational schema (MySQL/MariaDB
--                       adaptation of the 9.2a Oracle UDT design)
--
-- The 9.2a Oracle pseudocode uses CREATE TYPE + REF (Address_Type,
-- Customer_Type, etc.). MariaDB does not support those constructs
-- natively, so the rubric directs us to encode the embedded
-- Address_Type as a JSON column on Customer, and represent every
-- other REF as a foreign key. Output is the same conceptual schema,
-- runnable on the demo machine.
--
-- IMPORTANT: This file targets the *parallel* database
-- `phase9_friendly_cars`, NOT the relational `friendly_cars` from
-- 01_schema.sql. The two are mutually exclusive at the Customer
-- table because that table's address shape differs (VARCHAR vs JSON).
-- Run via assets/scripts/run_phase9_demo.sh.
-- ============================================================

-- Drop in reverse dependency order (mirrors 9.2b PDF).
DROP TABLE IF EXISTS Survey;
DROP TABLE IF EXISTS TradeIn;
DROP TABLE IF EXISTS Financing;
DROP TABLE IF EXISTS Sale;
DROP TABLE IF EXISTS Vehicle;
DROP TABLE IF EXISTS Salesperson;
DROP TABLE IF EXISTS Customer;


-- CUSTOMER (Customer_Type) — `address` is a JSON column that encodes
-- the Address_Type UDT (street, city, state, zipCode).
CREATE TABLE Customer (
    customerID    INT          PRIMARY KEY,
    customerName  VARCHAR(100) NOT NULL,
    address       JSON,
    customerPhone VARCHAR(20),
    customerEmail VARCHAR(100)
);


-- SALESPERSON (Salesperson_Type)
CREATE TABLE Salesperson (
    salespersonID    INT          PRIMARY KEY,
    salespersonName  VARCHAR(100) NOT NULL,
    commissionRate   DECIMAL(5,2)
);


-- VEHICLE (Vehicle_Type)
CREATE TABLE Vehicle (
    vehicleID          INT          PRIMARY KEY,
    VIN                VARCHAR(50)  UNIQUE NOT NULL,
    make               VARCHAR(50),
    model              VARCHAR(50),
    year               INT,
    color              VARCHAR(30),
    mileage            INT,
    availabilityStatus VARCHAR(30),
    deliveryDate       DATE,
    vehicleType        VARCHAR(50),
    listPrice          DECIMAL(10,2),
    licensePlateNumber VARCHAR(20)
);


-- SALE (Sale_Type)
-- Oracle 9.2a uses REF Customer_Type / REF Salesperson_Type / REF Vehicle_Type.
-- Here those become FKs.
CREATE TABLE Sale (
    receiptNumber    INT            PRIMARY KEY,
    purchaseDate     DATE,
    purchasePrice    DECIMAL(10,2),
    saleStatus       VARCHAR(30),
    commissionAmount DECIMAL(10,2),
    downPayment      DECIMAL(10,2),
    transactionDate  DATE,
    customerID       INT            NOT NULL,
    salespersonID    INT            NOT NULL,
    vehicleID        INT            NOT NULL UNIQUE,
    CONSTRAINT fk_sale_customer
        FOREIGN KEY (customerID)    REFERENCES Customer(customerID),
    CONSTRAINT fk_sale_salesperson
        FOREIGN KEY (salespersonID) REFERENCES Salesperson(salespersonID),
    CONSTRAINT fk_sale_vehicle
        FOREIGN KEY (vehicleID)     REFERENCES Vehicle(vehicleID)
);


-- FINANCING (Financing_Type) — REF Sale_Type → receiptNumber FK.
CREATE TABLE Financing (
    financingID     INT            PRIMARY KEY AUTO_INCREMENT,
    financingAmount DECIMAL(10,2),
    approvalStatus  VARCHAR(30),
    monthlyPayment  DECIMAL(10,2),
    loanTerm        INT,
    interestRate    DECIMAL(5,2),
    receiptNumber   INT,
    CONSTRAINT fk_financing_sale
        FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber)
);


-- TRADEIN (TradeIn_Type) — REF Sale_Type → receiptNumber FK.
CREATE TABLE TradeIn (
    tradeInID        INT            PRIMARY KEY AUTO_INCREMENT,
    tradeInValue     DECIMAL(10,2),
    mileage          INT,
    make             VARCHAR(50),
    model            VARCHAR(50),
    year             INT,
    VIN              VARCHAR(50),
    vehicleCondition VARCHAR(50),
    receiptNumber    INT UNIQUE,
    CONSTRAINT fk_tradein_sale
        FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber)
);


-- SURVEY (Survey_Type) — REF Customer_Type + REF Sale_Type.
CREATE TABLE Survey (
    surveyID       INT  PRIMARY KEY,
    customerRating INT,
    comments       TEXT,
    dateSent       DATE,
    customerID     INT,
    receiptNumber  INT,
    CONSTRAINT fk_survey_customer
        FOREIGN KEY (customerID)    REFERENCES Customer(customerID),
    CONSTRAINT fk_survey_sale
        FOREIGN KEY (receiptNumber) REFERENCES Sale(receiptNumber)
);
