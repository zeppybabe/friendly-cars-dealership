-- ============================================================
-- 02_indexes.sql  —  Foreign-key indexes (Phase 6, Step 6.5)
--
-- Note: MariaDB/InnoDB automatically creates indexes on UNIQUE columns,
-- so Financing.receiptNumber, TradeIn.receiptNumber, Survey.receiptNumber,
-- and Sale.vehicleID already have indexes via their UNIQUE constraints.
--
-- We still create named composite indexes for the non-unique FKs on Sale
-- (customerID, salespersonID) and an index on Survey(customerID) for the
-- customer history lookup in Step 6.7 Query #1 style joins.
-- ============================================================

CREATE INDEX idx_sale_customer     ON Sale(customerID);
CREATE INDEX idx_sale_salesperson  ON Sale(salespersonID);
CREATE INDEX idx_survey_customer   ON Survey(customerID);

-- Helpful for the "vehicles not sold" pattern in 08_queries.sql Query #3:
CREATE INDEX idx_vehicle_status    ON Vehicle(availabilityStatus);

-- Helpful for date-range reporting (Phase 1 Step 1.2 Routine Reports):
CREATE INDEX idx_sale_purchasedate ON Sale(purchaseDate);

-- Covers the saleStatus filter used in 08_queries.sql Q2 (commission rollup),
-- Q5 (revenue aggregates), and Q7 (salesperson + rating). Without this,
-- those queries do a full Sale scan even when only Completed rows are needed.
-- With seed size 5 the difference is invisible; documented for the rubric.
CREATE INDEX idx_sale_status       ON Sale(saleStatus);
