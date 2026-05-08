# Phase 4 — Relational Schema with Explicit PK/FK Markings

AUDIT FIX #8. Both formats are provided; use whichever Professor Eyadat prefers.

---

## Format A — Relational Notation (standard academic shorthand)

Primary keys are <u>underlined</u>. Foreign keys are *italicized*.

- **Customer** (<u>customerID</u>, customerName, customerAddress, customerPhone, customerEmail)

- **Salesperson** (<u>salespersonID</u>, salespersonName, commissionRate)

- **Vehicle** (<u>vehicleID</u>, VIN<sup>†</sup>, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber)
  <sup>†</sup> VIN is a candidate key (UNIQUE constraint), not a foreign key.

- **Sale** (<u>receiptNumber</u>, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, *customerID*, *salespersonID*, *vehicleID*)

- **Financing** (<u>financingID</u>, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, *receiptNumber*<sup>‡</sup>)
  <sup>‡</sup> `receiptNumber` is both a foreign key AND UNIQUE, enforcing the 1:1 cardinality from Phase 3.

- **TradeIn** (<u>tradeInID</u>, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, *receiptNumber*<sup>‡</sup>)

- **Survey** (<u>surveyID</u>, customerRating, comments, dateSent, *customerID*, *receiptNumber*<sup>‡</sup>)

---

## Format B — Explicit List (descriptive per-relation breakdown)

### Customer
- **Attributes**: customerID, customerName, customerAddress, customerPhone, customerEmail
- **Primary Key**: customerID
- **Foreign Keys**: none

### Salesperson
- **Attributes**: salespersonID, salespersonName, commissionRate
- **Primary Key**: salespersonID
- **Foreign Keys**: none

### Vehicle
- **Attributes**: vehicleID, VIN, make, model, year, color, mileage, availabilityStatus, deliveryDate, vehicleType, listPrice, licensePlateNumber
- **Primary Key**: vehicleID (surrogate)
- **Candidate Key**: VIN (UNIQUE)
- **Foreign Keys**: none

### Sale
- **Attributes**: receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID
- **Primary Key**: receiptNumber
- **Foreign Keys**:
  - `customerID`     → `Customer(customerID)`
  - `salespersonID`  → `Salesperson(salespersonID)`
  - `vehicleID`      → `Vehicle(vehicleID)` ***UNIQUE*** (enforces a vehicle is sold at most once)

### Financing
- **Attributes**: financingID, financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber
- **Primary Key**: financingID (surrogate, auto-increment)
- **Foreign Keys**:
  - `receiptNumber` → `Sale(receiptNumber)` ***UNIQUE*** (1:1 per Phase 3)

### TradeIn
- **Attributes**: tradeInID, tradeInValue, mileage, make, model, year, VIN, vehicleCondition, receiptNumber
- **Primary Key**: tradeInID (surrogate, auto-increment)
- **Foreign Keys**:
  - `receiptNumber` → `Sale(receiptNumber)` ***UNIQUE*** (1:1 per Phase 3)

### Survey
- **Attributes**: surveyID, customerRating, comments, dateSent, customerID, receiptNumber
- **Primary Key**: surveyID
- **Foreign Keys**:
  - `customerID`    → `Customer(customerID)`
  - `receiptNumber` → `Sale(receiptNumber)` ***UNIQUE*** (1:1 per Phase 3)

---

## Cardinality enforcement summary

| Relationship | Cardinality (Phase 3) | Enforced by |
|---|---|---|
| Customer → Sale | 1:M | Sale.customerID FK, no UNIQUE |
| Salesperson → Sale | 1:M | Sale.salespersonID FK, no UNIQUE |
| Vehicle → Sale | 1:1 | Sale.vehicleID FK + UNIQUE |
| Sale → Financing | 1:0..1 | Financing.receiptNumber FK + UNIQUE (nullable not used because Financing table presence already encodes "has financing") |
| Sale → TradeIn | 1:0..1 | TradeIn.receiptNumber FK + UNIQUE |
| Sale → Survey | 1:0..1 | Survey.receiptNumber FK + UNIQUE |
| Customer → Survey | 1:M | Survey.customerID FK, no UNIQUE |
