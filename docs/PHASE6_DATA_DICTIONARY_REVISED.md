# Phase 6 Step 6.3 — Data Dictionary (revised)

AUDIT FIX #11, #12, #13. Corrects name drift and undersized types from the original Phase 6 data dictionary. The actual DDL in `sql/01_schema.sql` is the single source of truth; this document reconciles the dictionary to match.

## Changes from the original dictionary

| Column | Original | Corrected | Why |
|---|---|---|---|
| `Customer.customerPhone` | `customerPhoneNumber` (Phase 3) / `customerPhone` (Phase 6 DDL) | `customerPhone` | Name drift. Linux MariaDB identifiers are case-sensitive; pick one. |
| `Sale.commissionAmount` | `NUMBER 6,2` (max $9,999.99) | `DECIMAL(10,2)` | Max $99,999,999.99. $2,125 commission fits 6,2, but a $100k sale at 9% is $9,000 and a $200k sale at 6% is $12,000 — 6,2 overflows. |
| `Financing.monthlyPayment` | `NUMBER 4,2` (max $99.99) | `DECIMAL(10,2)` | Seed values are $390-$610 per month; `4,2` truncates immediately. |
| `Financing.interestRate` | `NUMBER 2,1` (max 9.9%) | `DECIMAL(5,2)` | Seed has 4.50%. More importantly, business rule in Phase 7 allows 0-25%, which `2,1` cannot hold. |
| `Survey.customerRating` | `VARCHAR2 3` | `INT` | Phase 7 trigger uses `customerRating < 1 OR > 5` (numeric comparison). `INT` matches. |
| `Salesperson.commissionRate` | `VARCHAR2 3` | `DECIMAL(5,2)` | Phase 7 trigger does `NEW.purchasePrice * (v_rate / 100)` (numeric arithmetic). |
| `Vehicle.mileage` | `NUMBER 6,2` | `INT` | Mileage is a whole number of miles. `6,2` would imply decimal fractions of a mile. |
| `Customer.customerName` | no `NOT NULL` | `NOT NULL` | A sale/customer record without a name is meaningless; enforce. |

## Reconciled data dictionary

### TABLE Customer
| Column | Type | Constraints |
|---|---|---|
| `customerID` | INT | PRIMARY KEY |
| `customerName` | VARCHAR(100) | NOT NULL |
| `customerAddress` | VARCHAR(200) | |
| `customerPhone` | VARCHAR(20) | |
| `customerEmail` | VARCHAR(100) | |

### TABLE Salesperson
| Column | Type | Constraints |
|---|---|---|
| `salespersonID` | INT | PRIMARY KEY |
| `salespersonName` | VARCHAR(100) | NOT NULL |
| `commissionRate` | DECIMAL(5,2) | NOT NULL, CHECK (0-100) |

### TABLE Vehicle
| Column | Type | Constraints |
|---|---|---|
| `vehicleID` | INT | PRIMARY KEY |
| `VIN` | VARCHAR(50) | UNIQUE NOT NULL |
| `make` | VARCHAR(50) | |
| `model` | VARCHAR(50) | |
| `year` | INT | CHECK (1900-2100) |
| `color` | VARCHAR(30) | |
| `mileage` | INT | CHECK (>= 0) |
| `availabilityStatus` | VARCHAR(30) | NOT NULL DEFAULT 'Available', CHECK IN ('Available','Reserved','Sold','In Transit') |
| `deliveryDate` | DATE | |
| `vehicleType` | VARCHAR(50) | |
| `listPrice` | DECIMAL(10,2) | CHECK (>= 0) |
| `licensePlateNumber` | VARCHAR(20) | |

### TABLE Sale
| Column | Type | Constraints |
|---|---|---|
| `receiptNumber` | INT | PRIMARY KEY |
| `purchaseDate` | DATE | NOT NULL |
| `purchasePrice` | DECIMAL(10,2) | NOT NULL, CHECK (>= 0) |
| `saleStatus` | VARCHAR(30) | NOT NULL DEFAULT 'Pending', CHECK IN ('Pending','Completed','Cancelled') |
| `commissionAmount` | DECIMAL(10,2) | DEFAULT 0 |
| `downPayment` | DECIMAL(10,2) | DEFAULT 0, CHECK (>= 0) |
| `transactionDate` | DATE | |
| `customerID` | INT | NOT NULL, FK → Customer(customerID) |
| `salespersonID` | INT | NOT NULL, FK → Salesperson(salespersonID) |
| `vehicleID` | INT | NOT NULL, UNIQUE, FK → Vehicle(vehicleID) |

### TABLE Financing
| Column | Type | Constraints |
|---|---|---|
| `financingID` | INT | PRIMARY KEY AUTO_INCREMENT |
| `financingAmount` | DECIMAL(10,2) | NOT NULL, CHECK (>= 0) |
| `approvalStatus` | VARCHAR(30) | NOT NULL DEFAULT 'Pending', CHECK IN ('Approved','Pending','Denied') |
| `monthlyPayment` | DECIMAL(10,2) | |
| `loanTerm` | INT | CHECK (> 0) |
| `interestRate` | DECIMAL(5,2) | CHECK (0-25) |
| `receiptNumber` | INT | NOT NULL, UNIQUE, FK → Sale(receiptNumber) |

### TABLE TradeIn
| Column | Type | Constraints |
|---|---|---|
| `tradeInID` | INT | PRIMARY KEY AUTO_INCREMENT |
| `tradeInValue` | DECIMAL(10,2) | CHECK (>= 0) |
| `mileage` | INT | CHECK (>= 0) |
| `make` | VARCHAR(50) | |
| `model` | VARCHAR(50) | |
| `year` | INT | CHECK (1900-2100) |
| `VIN` | VARCHAR(50) | |
| `vehicleCondition` | VARCHAR(50) | CHECK IN ('Excellent','Good','Fair','Poor') |
| `receiptNumber` | INT | NOT NULL, UNIQUE, FK → Sale(receiptNumber) |

### TABLE Survey
| Column | Type | Constraints |
|---|---|---|
| `surveyID` | INT | PRIMARY KEY |
| `customerRating` | INT | NOT NULL, CHECK (1-5) |
| `comments` | TEXT | |
| `dateSent` | DATE | |
| `customerID` | INT | FK → Customer(customerID) |
| `receiptNumber` | INT | NOT NULL, UNIQUE, FK → Sale(receiptNumber) |
