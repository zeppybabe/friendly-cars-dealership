# Phase 8 — Oracle PL/SQL Reference (preserved for academic record)

The original Phase 8 deliverable was written in Oracle PL/SQL syntax (`:OLD`, `:NEW`, `SYSDATE`, `USER`, `CREATE OR REPLACE TRIGGER`). The live demo runs MariaDB, so `sql/06_triggers_audit.sql` contains the MariaDB-compatible port. This file preserves the corrected Oracle originals so Professor Eyadat can see both dialects side-by-side if asked.

**What changed between the audited original and these corrected versions:**

| Trigger | Original bug | Fix applied here |
|---|---|---|
| `CustomerAuditTrail` | Used `CUSTOMER` instead of `USER` built-in | Changed to `USER` |
| `SalesPersonAuditTrail` | Floating `SalesPerson (salesPersonID, ...)` schema text inside `BEGIN` | Removed the floating line |
| `TradeInAuditTrail` | Referenced `:OLD.condition` but Phase 6 column is `vehicleCondition` | Changed to `:OLD.vehicleCondition` |
| `FinancingAuditTrail` | `VALUES` list missing `USER` | Added `USER` as second positional value |

---

## CustomerAuditTrail — fixed Oracle version

```sql
CREATE OR REPLACE TRIGGER CustomerAuditTrail
BEFORE UPDATE OF customerEmail ON Customer
FOR EACH ROW
BEGIN
    INSERT INTO CustomerAudit
    VALUES (SYSDATE, USER, :OLD.customerID,
            :OLD.customerName, :OLD.customerAddress,
            :OLD.customerPhone, :OLD.customerEmail, :NEW.customerEmail);
END;
/
```

## SalesPersonAuditTrail — fixed Oracle version

```sql
CREATE OR REPLACE TRIGGER SalesPersonAuditTrail
BEFORE UPDATE OF commissionRate ON Salesperson
FOR EACH ROW
BEGIN
    INSERT INTO SalesPersonAudit
    VALUES (SYSDATE, USER, :OLD.salespersonID,
            :OLD.salespersonName, :OLD.commissionRate, :NEW.commissionRate);
END;
/
```

## VehicleAuditTrail — Oracle version

```sql
CREATE OR REPLACE TRIGGER VehicleAuditTrail
BEFORE UPDATE OF availabilityStatus ON Vehicle
FOR EACH ROW
BEGIN
    INSERT INTO VehicleAudit
    VALUES (SYSDATE, USER, :OLD.vehicleID, :OLD.VIN, :OLD.make,
            :OLD.model, :OLD.year, :OLD.color, :OLD.mileage,
            :OLD.availabilityStatus, :NEW.availabilityStatus);
END;
/
```

## SaleAuditTrail — Oracle version

```sql
CREATE OR REPLACE TRIGGER SaleAuditTrail
BEFORE UPDATE OF saleStatus ON Sale
FOR EACH ROW
BEGIN
    INSERT INTO SaleAudit
    VALUES (SYSDATE, USER, :OLD.receiptNumber, :OLD.purchaseDate,
            :OLD.purchasePrice, :OLD.saleStatus, :NEW.saleStatus);
END;
/
```

## SurveyAuditTrail — Oracle version

```sql
CREATE OR REPLACE TRIGGER SurveyAuditTrail
BEFORE UPDATE OF comments ON Survey
FOR EACH ROW
BEGIN
    INSERT INTO SurveyAudit
    VALUES (SYSDATE, USER, :OLD.surveyID,
            :OLD.customerRating, :OLD.comments, :NEW.comments);
END;
/
```

## TradeInAuditTrail — fixed Oracle version (column name corrected)

```sql
CREATE OR REPLACE TRIGGER TradeInAuditTrail
BEFORE UPDATE OF vehicleCondition ON TradeIn
FOR EACH ROW
BEGIN
    INSERT INTO TradeInAudit
    VALUES (SYSDATE, USER, :OLD.VIN, :OLD.tradeInValue,
            :OLD.mileage, :OLD.vehicleCondition, :NEW.vehicleCondition);
END;
/
```

## FinancingAuditTrail — fixed Oracle version (USER added)

```sql
CREATE OR REPLACE TRIGGER FinancingAuditTrail
BEFORE UPDATE OF approvalStatus ON Financing
FOR EACH ROW
BEGIN
    INSERT INTO FinancingAudit
    VALUES (SYSDATE, USER, :OLD.financingID, :OLD.financingAmount,
            :OLD.approvalStatus, :OLD.monthlyPayment,
            :OLD.loanTerm, :OLD.interestRate, :NEW.approvalStatus);
END;
/
```

## VehiclePriceAuditTrail (Phase 8 example trigger) — Oracle version

```sql
CREATE OR REPLACE TRIGGER VehiclePriceAuditTrail
BEFORE UPDATE OF listPrice ON Vehicle
FOR EACH ROW
BEGIN
    IF :OLD.listPrice <> :NEW.listPrice THEN
        INSERT INTO VehiclePriceAudit
        VALUES (SYSDATE, USER, :OLD.vehicleID, :OLD.listPrice, :NEW.listPrice);
    END IF;
END;
/
```
