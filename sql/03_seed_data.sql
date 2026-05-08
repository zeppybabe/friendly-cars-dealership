-- ============================================================
-- 03_seed_data.sql  —  Phase 6 Step 6.6 seed records (explicit columns)
--
-- AUDIT FIX #5: every INSERT statement uses an explicit column list,
-- immune to column reordering in future DDL migrations.
--
-- LOAD ORDER (respects FK constraints):
--   Customer → Salesperson → Vehicle → Sale → Financing → TradeIn → Survey
--
-- NOTE ON TRIGGERS: this file must be sourced BEFORE 04_triggers_business.sql.
-- The Phase 7 triggers (a) block sales on non-Available vehicles and
-- (b) auto-compute commissionAmount. For the seed load we want the literal
-- rubric values from Phase 6 Step 6.6 to appear verbatim, so the seed runs
-- against trigger-free tables. Trigger tests live in 04_triggers_business.sql.
-- ============================================================

-- ----- Customers (5) ----------------------------------------
INSERT INTO Customer (customerID, customerName, customerAddress, customerPhone, customerEmail) VALUES
  (101, 'John Carter',    '123 Main St, Los Angeles',      '3105551111', 'john.carter@email.com'),
  (102, 'Emily Nguyen',   '456 Pine Ave, Torrance',        '3105552222', 'emily.nguyen@email.com'),
  (103, 'Michael Smith',  '789 Maple Dr, Long Beach',      '5625553333', 'michael.smith@email.com'),
  (104, 'Sophia Lopez',   '321 Sunset Blvd, Carson',       '3105554444', 'sophia.lopez@email.com'),
  (105, 'Daniel Kim',     '654 Ocean Ave, Redondo Beach',  '3105555555', 'daniel.kim@email.com');

-- ----- Salespersons (5) -------------------------------------
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES
  (201, 'Alex Johnson',   8.50),
  (202, 'Maria Garcia',   7.50),
  (203, 'David Lee',      9.00),
  (204, 'Jessica Brown',  8.00),
  (205, 'Kevin Tran',     7.00);

-- ----- Vehicles (5) -----------------------------------------
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (301, 'VIN10001', 'Toyota',    'Camry',    2022, 'White', 15000, 'Available', '2024-01-10', 'Sedan',    26000.00, '8ABC123'),
  (302, 'VIN10002', 'Honda',     'Civic',    2021, 'Black', 18000, 'Available', '2024-01-12', 'Sedan',    22000.00, '8DEF456'),
  (303, 'VIN10003', 'Ford',      'Explorer', 2020, 'Blue',  30000, 'Available', '2024-01-15', 'SUV',      35000.00, '8GHI789'),
  (304, 'VIN10004', 'Tesla',     'Model 3',  2023, 'Red',    5000, 'Available', '2024-01-18', 'Electric', 42000.00, '8JKL321'),
  (305, 'VIN10005', 'Chevrolet', 'Malibu',   2021, 'Gray',  20000, 'Available', '2024-01-20', 'Sedan',    24000.00, '8MNO654');

-- ----- Sales (5) --------------------------------------------
-- Rubric Phase 6 Step 6.6 seed values (commissionAmount stored as-provided).
-- The Phase 7 trigger trg_sale_before_insert will recompute commission on
-- NEW inserts, using the official commissionRate from Salesperson.
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (401, '2024-02-01', 25000.00, 'Completed', 2125.00, 5000.00, '2024-02-01', 101, 201, 301),
  (402, '2024-02-03', 21000.00, 'Completed', 1575.00, 4000.00, '2024-02-03', 102, 202, 302),
  (403, '2024-02-05', 34000.00, 'Completed', 3060.00, 6000.00, '2024-02-05', 103, 203, 303),
  (404, '2024-02-08', 41000.00, 'Pending',   3280.00, 8000.00, '2024-02-08', 104, 204, 304),
  (405, '2024-02-10', 23000.00, 'Completed', 1610.00, 4500.00, '2024-02-10', 105, 205, 305);

-- After the 4 Completed sales, mark their vehicles as Sold to keep inventory
-- consistent with reality (the AFTER trigger in 04_triggers_business.sql
-- handles this automatically for future sales, but seed runs pre-trigger).
UPDATE Vehicle SET availabilityStatus = 'Sold' WHERE vehicleID IN (301, 302, 303, 305);
-- Vehicle 304 is Pending → leave availabilityStatus = 'Available' until sale completes.
-- (This also lets Trigger Test #2 in 04_triggers_business.sql demonstrate the BLOCK case.)

-- ----- Financing (5) ----------------------------------------
INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (20000.00, 'Approved', 450.00, 60, 3.50, 401),
  (17000.00, 'Approved', 390.00, 60, 3.80, 402),
  (28000.00, 'Approved', 520.00, 72, 4.10, 403),
  (33000.00, 'Pending',  610.00, 72, 4.50, 404),
  (18500.00, 'Approved', 410.00, 60, 3.60, 405);

-- ----- Trade-Ins (5) ----------------------------------------
INSERT INTO TradeIn (tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (5000.00, 60000, 'Nissan',  'Altima',  2015, 'VIN20001', 'Good',      401),
  (3500.00, 75000, 'Hyundai', 'Elantra', 2014, 'VIN20002', 'Fair',      402),
  (7000.00, 50000, 'Toyota',  'RAV4',    2016, 'VIN20003', 'Good',      403),
  (9000.00, 30000, 'BMW',     'X3',      2018, 'VIN20004', 'Excellent', 404),
  (4000.00, 80000, 'Kia',     'Optima',  2013, 'VIN20005', 'Fair',      405);

-- ----- Surveys (5) ------------------------------------------
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (801, 5, 'Excellent service and smooth purchase experience.', '2024-02-05', 101, 401),
  (802, 4, 'Salesperson was very helpful.',                     '2024-02-07', 102, 402),
  (803, 5, 'Great dealership and fast process.',                '2024-02-09', 103, 403),
  (804, 3, 'Still waiting for delivery update.',                '2024-02-12', 104, 404),
  (805, 4, 'Good overall experience.',                          '2024-02-15', 105, 405);
