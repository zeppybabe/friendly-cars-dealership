-- ============================================================
-- 10_orm_seed.sql  —  Phase 9 Step 9.2c
--                     Five records per table, with the embedded
--                     Address_Type UDT stored as JSON in Customer.
--
-- Values match the Phase 9 PDF examples (customers 101-105,
-- salespeople 201-205, vehicles 301-305, sales 401-405,
-- financing 601-605, trade-ins 701-705, surveys 801-805).
-- Sale 404 is intentionally Pending so the Q5 commission rollup
-- excludes Jessica Brown's row (matches PDF result table).
-- ============================================================

-- CUSTOMER — address column is JSON-encoded Address_Type.
INSERT INTO Customer (customerID, customerName, address, customerPhone, customerEmail) VALUES
  (101, 'John Carter',
   '{"street": "123 Main St", "city": "Los Angeles", "state": "CA", "zipCode": "90001"}',
   '3105551111', 'john.carter@email.com');
INSERT INTO Customer (customerID, customerName, address, customerPhone, customerEmail) VALUES
  (102, 'Emily Nguyen',
   '{"street": "456 Pine Ave", "city": "Torrance", "state": "CA", "zipCode": "90501"}',
   '3105552222', 'emily.nguyen@email.com');
INSERT INTO Customer (customerID, customerName, address, customerPhone, customerEmail) VALUES
  (103, 'Michael Smith',
   '{"street": "789 Maple Dr", "city": "Long Beach", "state": "CA", "zipCode": "90802"}',
   '5625553333', 'michael.smith@email.com');
INSERT INTO Customer (customerID, customerName, address, customerPhone, customerEmail) VALUES
  (104, 'Sophia Lopez',
   '{"street": "321 Sunset Blvd", "city": "Carson", "state": "CA", "zipCode": "90745"}',
   '3105554444', 'sophia.lopez@email.com');
INSERT INTO Customer (customerID, customerName, address, customerPhone, customerEmail) VALUES
  (105, 'Daniel Kim',
   '{"street": "654 Ocean Ave", "city": "Redondo Beach", "state": "CA", "zipCode": "90277"}',
   '3105555555', 'daniel.kim@email.com');


-- SALESPERSON
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES (201, 'Alex Johnson',   8.50);
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES (202, 'Maria Garcia',   7.50);
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES (203, 'David Lee',      9.00);
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES (204, 'Jessica Brown',  8.00);
INSERT INTO Salesperson (salespersonID, salespersonName, commissionRate) VALUES (205, 'Kevin Tran',     7.00);


-- VEHICLE
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (301, 'VIN10001', 'Toyota',    'Camry',    2022, 'White', 15000, 'Available', '2024-01-10', 'Sedan',    26000.00, '8ABC123');
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (302, 'VIN10002', 'Honda',     'Civic',    2021, 'Black', 18000, 'Available', '2024-01-12', 'Sedan',    22000.00, '8DEF456');
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (303, 'VIN10003', 'Ford',      'Explorer', 2020, 'Blue',  30000, 'Available', '2024-01-15', 'SUV',      35000.00, '8GHI789');
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (304, 'VIN10004', 'Tesla',     'Model 3',  2023, 'Red',    5000, 'Available', '2024-01-18', 'Electric', 42000.00, '8JKL321');
INSERT INTO Vehicle (vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber) VALUES
  (305, 'VIN10005', 'Chevrolet', 'Malibu',   2021, 'Gray',  20000, 'Available', '2024-01-20', 'Sedan',    24000.00, '8MNO654');


-- SALE
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (401, '2024-02-01', 25000.00, 'Completed', 2125.00, 5000.00, '2024-02-01', 101, 201, 301);
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (402, '2024-02-03', 21000.00, 'Completed', 1575.00, 4000.00, '2024-02-03', 102, 202, 302);
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (403, '2024-02-05', 34000.00, 'Completed', 3060.00, 6000.00, '2024-02-05', 103, 203, 303);
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (404, '2024-02-08', 41000.00, 'Pending',   3280.00, 8000.00, '2024-02-08', 104, 204, 304);
INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID) VALUES
  (405, '2024-02-10', 23000.00, 'Completed', 1610.00, 4500.00, '2024-02-10', 105, 205, 305);


-- FINANCING
INSERT INTO Financing (financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (601, 20000.00, 'Approved', 450.00, 60, 3.50, 401);
INSERT INTO Financing (financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (602, 17000.00, 'Approved', 390.00, 60, 3.80, 402);
INSERT INTO Financing (financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (603, 28000.00, 'Approved', 520.00, 72, 4.10, 403);
INSERT INTO Financing (financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (604, 33000.00, 'Pending',  610.00, 72, 4.50, 404);
INSERT INTO Financing (financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber) VALUES
  (605, 18500.00, 'Approved', 410.00, 60, 3.60, 405);


-- TRADEIN
INSERT INTO TradeIn (tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (701, 5000.00, 60000, 'Nissan',  'Altima',  2015, 'VIN20001', 'Good',      401);
INSERT INTO TradeIn (tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (702, 3500.00, 75000, 'Hyundai', 'Elantra', 2014, 'VIN20002', 'Fair',      402);
INSERT INTO TradeIn (tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (703, 7000.00, 50000, 'Toyota',  'RAV4',    2016, 'VIN20003', 'Good',      403);
INSERT INTO TradeIn (tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (704, 9000.00, 30000, 'BMW',     'X3',      2018, 'VIN20004', 'Excellent', 404);
INSERT INTO TradeIn (tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber) VALUES
  (705, 4000.00, 80000, 'Kia',     'Optima',  2013, 'VIN20005', 'Fair',      405);


-- SURVEY
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (801, 5, 'Excellent service and smooth purchase experience.', '2024-02-05', 101, 401);
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (802, 4, 'Salesperson was very helpful.',                     '2024-02-07', 102, 402);
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (803, 5, 'Great dealership and fast process.',                '2024-02-09', 103, 403);
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (804, 3, 'Still waiting for delivery update.',                '2024-02-12', 104, 404);
INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber) VALUES
  (805, 4, 'Good overall experience.',                          '2024-02-15', 105, 405);
