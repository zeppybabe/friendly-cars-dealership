-- ============================================================
-- 00_reset.sql  —  Teardown in reverse dependency order
-- Friendly Cars Dealership, CIS-373 Group #6
-- MariaDB / MySQL 8+ compatible
-- ============================================================

-- Drop triggers first (they depend on tables)
DROP TRIGGER IF EXISTS trg_sale_before_insert;
DROP TRIGGER IF EXISTS trg_sale_after_insert;
DROP TRIGGER IF EXISTS trg_financing_before_insert;
DROP TRIGGER IF EXISTS trg_survey_before_insert;
DROP TRIGGER IF EXISTS CustomerAuditTrail;
DROP TRIGGER IF EXISTS SalesPersonAuditTrail;
DROP TRIGGER IF EXISTS VehicleAuditTrail;
DROP TRIGGER IF EXISTS VehiclePriceAuditTrail;
DROP TRIGGER IF EXISTS SaleAuditTrail;
DROP TRIGGER IF EXISTS SurveyAuditTrail;
DROP TRIGGER IF EXISTS TradeInAuditTrail;
DROP TRIGGER IF EXISTS FinancingAuditTrail;

-- Drop views
DROP VIEW IF EXISTS Customer_Public_View;
DROP VIEW IF EXISTS Available_Vehicles_View;
DROP VIEW IF EXISTS v_SalesSummary;
DROP VIEW IF EXISTS v_SaleFinancialReconciliation;

-- Drop Phase 10 fragmentation views (24 fragment + 2 reconstruction)
DROP VIEW IF EXISTS Vehicle_Global_Reconstructed;
DROP VIEW IF EXISTS Sale_Global_Reconstructed;
DROP VIEW IF EXISTS Vehicle_LA;
DROP VIEW IF EXISTS Vehicle_LB;
DROP VIEW IF EXISTS Vehicle_CAR;
DROP VIEW IF EXISTS Vehicle_RB;
DROP VIEW IF EXISTS Sale_LA;
DROP VIEW IF EXISTS Sale_LB;
DROP VIEW IF EXISTS Sale_CAR;
DROP VIEW IF EXISTS Sale_RB;
DROP VIEW IF EXISTS Financing_LA;
DROP VIEW IF EXISTS Financing_LB;
DROP VIEW IF EXISTS Financing_CAR;
DROP VIEW IF EXISTS Financing_RB;
DROP VIEW IF EXISTS TradeIn_LA;
DROP VIEW IF EXISTS TradeIn_LB;
DROP VIEW IF EXISTS TradeIn_CAR;
DROP VIEW IF EXISTS TradeIn_RB;
DROP VIEW IF EXISTS Survey_LA;
DROP VIEW IF EXISTS Survey_LB;
DROP VIEW IF EXISTS Survey_CAR;
DROP VIEW IF EXISTS Survey_RB;
DROP VIEW IF EXISTS Salesperson_LA;
DROP VIEW IF EXISTS Salesperson_LB;
DROP VIEW IF EXISTS Salesperson_CAR;
DROP VIEW IF EXISTS Salesperson_RB;

-- Drop audit tables (no FKs into them from business tables)
DROP TABLE IF EXISTS Vehicle_Status_Audit;
DROP TABLE IF EXISTS CustomerAudit;
DROP TABLE IF EXISTS SalesPersonAudit;
DROP TABLE IF EXISTS VehicleAudit;
DROP TABLE IF EXISTS VehiclePriceAudit;
DROP TABLE IF EXISTS SaleAudit;
DROP TABLE IF EXISTS SurveyAudit;
DROP TABLE IF EXISTS TradeInAudit;
DROP TABLE IF EXISTS FinancingAudit;

-- Drop business tables in reverse dependency order
DROP TABLE IF EXISTS Survey;
DROP TABLE IF EXISTS TradeIn;
DROP TABLE IF EXISTS Financing;
DROP TABLE IF EXISTS Sale;
DROP TABLE IF EXISTS Vehicle;
DROP TABLE IF EXISTS Salesperson;
DROP TABLE IF EXISTS Customer;

-- Drop Phase 10 reference table last (FKs into it from Vehicle/Sale/Salesperson
-- are gone now that those tables are dropped).
DROP TABLE IF EXISTS Branch;
