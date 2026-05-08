-- ============================================================
-- 05_triggers_business.sql  —  Phase 7 business-rule triggers
--
-- These triggers enforce business integrity at the database layer:
--   trg_sale_before_insert      — blocks unavailable-vehicle sales,
--                                 blocks $0 sales, auto-computes commission
--   trg_sale_after_insert       — marks vehicle Sold, writes status audit
--   trg_financing_before_insert — validates Sale exists, cap financing at
--                                 purchasePrice, validate interest rate 0-25
--   trg_survey_before_insert    — requires saleStatus='Completed',
--                                 validates rating 1-5
-- ============================================================

-- ------------------------------------------------------------
-- Trigger 1: trg_sale_before_insert
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_sale_before_insert;

DELIMITER $$

CREATE TRIGGER trg_sale_before_insert
BEFORE INSERT ON Sale
FOR EACH ROW
BEGIN
    DECLARE v_status     VARCHAR(30);
    DECLARE v_rate       DECIMAL(5,2);
    DECLARE v_commission DECIMAL(10,2);

    -- (a) Vehicle must be Available
    SELECT availabilityStatus INTO v_status
    FROM Vehicle WHERE vehicleID = NEW.vehicleID;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SALE BLOCKED: vehicleID does not exist.';
    END IF;

    IF v_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SALE BLOCKED: This vehicle is not available for sale.';
    END IF;

    -- (b) purchasePrice must be > 0
    IF NEW.purchasePrice <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SALE BLOCKED: purchasePrice must be greater than zero.';
    END IF;

    -- (c) auto-compute commission from the official rate
    SELECT commissionRate INTO v_rate
    FROM Salesperson WHERE salespersonID = NEW.salespersonID;

    IF v_rate IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SALE BLOCKED: salespersonID does not exist.';
    END IF;

    SET v_commission = NEW.purchasePrice * (v_rate / 100);
    SET NEW.commissionAmount = v_commission;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- Trigger 2: trg_sale_after_insert
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_sale_after_insert;

DELIMITER $$

CREATE TRIGGER trg_sale_after_insert
AFTER INSERT ON Sale
FOR EACH ROW
BEGIN
    UPDATE Vehicle
       SET availabilityStatus = 'Sold'
     WHERE vehicleID = NEW.vehicleID;

    INSERT INTO Vehicle_Status_Audit (vehicleID, oldStatus, newStatus)
    VALUES (NEW.vehicleID, 'Available', 'Sold');
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- Trigger 3: trg_financing_before_insert
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_financing_before_insert;

DELIMITER $$

CREATE TRIGGER trg_financing_before_insert
BEFORE INSERT ON Financing
FOR EACH ROW
BEGIN
    DECLARE v_purchasePrice DECIMAL(10,2);
    DECLARE v_saleCount     INT;

    -- (a) Linked Sale must exist
    SELECT COUNT(*) INTO v_saleCount
    FROM Sale WHERE receiptNumber = NEW.receiptNumber;

    IF v_saleCount = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'FINANCING BLOCKED: receiptNumber does not match any Sale.';
    END IF;

    -- (b) financingAmount cannot exceed purchasePrice
    SELECT purchasePrice INTO v_purchasePrice
    FROM Sale WHERE receiptNumber = NEW.receiptNumber;

    IF NEW.financingAmount > v_purchasePrice THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'FINANCING BLOCKED: financingAmount cannot exceed purchasePrice.';
    END IF;

    -- (c) interestRate must be 0-25 (also enforced by CHECK in schema; belt + suspenders)
    IF NEW.interestRate < 0 OR NEW.interestRate > 25 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'FINANCING BLOCKED: interestRate must be between 0.00 and 25.00.';
    END IF;
END$$

DELIMITER ;

-- ------------------------------------------------------------
-- Trigger 4: trg_survey_before_insert
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_survey_before_insert;

DELIMITER $$

CREATE TRIGGER trg_survey_before_insert
BEFORE INSERT ON Survey
FOR EACH ROW
BEGIN
    DECLARE v_saleStatus VARCHAR(30);

    -- (a) Linked Sale must be Completed
    SELECT saleStatus INTO v_saleStatus
    FROM Sale WHERE receiptNumber = NEW.receiptNumber;

    IF v_saleStatus IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SURVEY BLOCKED: receiptNumber does not match any Sale.';
    END IF;

    IF v_saleStatus <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SURVEY BLOCKED: Survey requires saleStatus = Completed.';
    END IF;

    -- (b) customerRating 1-5 (also CHECK in schema; belt + suspenders)
    IF NEW.customerRating < 1 OR NEW.customerRating > 5 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SURVEY BLOCKED: customerRating must be between 1 and 5.';
    END IF;
END$$

DELIMITER ;


-- ============================================================
-- TRIGGER TESTS (Phase 7 Step 7.2)
--
-- Design note: tests use a fresh numbering range (500+ for sales and
-- vehicles) so they don't collide with the seed data in 03_seed_data.sql.
-- Each test is labeled PASS (should succeed) or BLOCK (should raise).
--
-- To observe BLOCK cases in the mariadb CLI, the error is returned as:
--   ERROR 1644 (45000): <MESSAGE_TEXT>
-- This is the expected output for a passing test.
-- ============================================================

-- Add test vehicles (Available) and test salesperson/customers already exist.
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (501, 'VIN50001', 'Mazda',  'CX-5',   2023, 'Silver', 10000, 'Available', '2024-03-01', 'SUV',   30000.00, '9ABC001'),
  (502, 'VIN50002', 'Subaru', 'Legacy', 2022, 'Blue',   12000, 'Available', '2024-03-02', 'Sedan', 27000.00, '9ABC002'),
  (503, 'VIN50003', 'Kia',    'Telluride', 2023, 'Black', 8000, 'Available', '2024-03-03', 'SUV', 39000.00, '9ABC003');

-- ------------------------------------------------------------
-- Test 1 (PASS): Valid Sale, commission auto-computed.
-- salesperson 201 = 8.50%, price 28000 → commission = 2380.00
-- ------------------------------------------------------------
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
VALUES (501, '2024-03-05', 28000, 'Completed', 0, 6000, '2024-03-05', 101, 201, 501);

-- Verify commission auto-computed:
SELECT receiptNumber, purchasePrice, commissionAmount AS auto_commission
FROM Sale WHERE receiptNumber = 501;
-- Expected: auto_commission = 2380.00

-- Verify vehicle marked Sold by AFTER trigger:
SELECT vehicleID, availabilityStatus FROM Vehicle WHERE vehicleID = 501;
-- Expected: Sold

-- Verify audit entry:
SELECT vehicleID, oldStatus, newStatus FROM Vehicle_Status_Audit WHERE vehicleID = 501;
-- Expected: one row Available → Sold

-- ------------------------------------------------------------
-- Test 2 (BLOCK): Duplicate sale of vehicle 501 (now Sold).
-- ------------------------------------------------------------
-- Uncomment to run interactively (will raise SQLSTATE 45000):
--   INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
--   VALUES (599, '2024-03-10', 25000, 'Completed', 0, 5000, '2024-03-10', 102, 202, 501);
-- Expected: ERROR 1644 (45000): SALE BLOCKED: This vehicle is not available for sale.

-- ------------------------------------------------------------
-- Test 3 (BLOCK): $0 sale.
-- ------------------------------------------------------------
-- Uncomment to run interactively:
--   INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
--   VALUES (598, '2024-03-10', 0, 'Completed', 0, 0, '2024-03-10', 103, 203, 502);
-- Expected: ERROR 1644 (45000): SALE BLOCKED: purchasePrice must be greater than zero.

-- ------------------------------------------------------------
-- Test 4 (PASS): Valid financing against Sale 501.
-- ------------------------------------------------------------
INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber)
VALUES (22000, 'Approved', 495, 60, 3.75, 501);

-- ------------------------------------------------------------
-- Test 5 (BLOCK): Financing > purchasePrice.
-- ------------------------------------------------------------
-- Uncomment to run:
--   INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber)
--   VALUES (40000, 'Approved', 700, 60, 4.00, 501);
-- Expected: ERROR 1644 (45000): FINANCING BLOCKED: financingAmount cannot exceed purchasePrice.
-- Note: also blocked by UNIQUE constraint on receiptNumber since 501 already has financing.

-- ------------------------------------------------------------
-- Test 6 (PASS): Valid survey for Sale 501 (Completed).
-- ------------------------------------------------------------
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber)
VALUES (901, 5, 'Trigger-validated purchase, smooth experience.', '2024-03-06', 101, 501);

-- ------------------------------------------------------------
-- Test 7 (BLOCK): Survey on a Pending sale.
-- ------------------------------------------------------------
-- First insert a Pending sale (note: this will mark vehicle 502 as Sold
-- via the AFTER trigger, which is a known business-logic edge case —
-- the trigger fires regardless of saleStatus):
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
VALUES (502, '2024-03-07', 27000, 'Pending', 0, 5000, '2024-03-07', 104, 204, 502);

-- Now the BLOCK attempt (uncomment to run):
--   INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber)
--   VALUES (902, 4, 'Too early to survey.', '2024-03-08', 104, 502);
-- Expected: ERROR 1644 (45000): SURVEY BLOCKED: Survey requires saleStatus = Completed.
