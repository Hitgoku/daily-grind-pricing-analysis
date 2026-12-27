/*
PROJECT: The Daily Grind – Pricing & Gross Margin Analysis (2023–2025)
FILE: Data_Extraction.sql
PLATFORM: Microsoft SQL Server

IMPORTANT:
This is a starter extraction script based on a proposed relational schema.
The original source files/schema were not available when this file was created.
Replace table/column names to match your actual database before execution.

Expected source tables (assumed):
  dbo.Orders       : OrderID, OrderDate, CustomerID
  dbo.OrderDetails : OrderID, ProductID, Quantity, UnitPrice, Discount
  dbo.Products     : ProductID, ProductName, Category
  dbo.ProductCosts : ProductID, COGSPerUnit, EffectiveDate
  dbo.Customers    : CustomerID, Region
  dbo.Tariffs      : ProductID, TariffRate, EffectiveDate

Cost rule:
  ProductCosts is assumed to hold per-unit product cost.
  Tariffs are assumed to be a percentage applied to that cost.
  Confirm the company's accounting definition before using this calculation.
  Do not add tariffs again if they are already included in COGS.
*/

-- 1. Create and select a project database (run CREATE DATABASE only if needed).
IF DB_ID(N'DailyGrind_Analytics') IS NULL
BEGIN
    CREATE DATABASE DailyGrind_Analytics;
END;
GO

USE DailyGrind_Analytics;
GO

-- 2. Inspect source tables before building joins.
SELECT
    s.name AS SchemaName,
    t.name AS TableName
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
ORDER BY s.name, t.name;
GO

/*
3. Unified extraction query.
This query selects the most recent cost/tariff record effective on or before
the order date. If your source stores costs at order-line level, use that
source instead of the effective-date lookup below.
*/

WITH OrderBase AS
(
    SELECT
        o.OrderID,
        o.OrderDate,
        o.CustomerID,
        od.ProductID,
        od.Quantity,
        od.UnitPrice,
        COALESCE(od.Discount, 0) AS Discount
    FROM dbo.Orders AS o
    INNER JOIN dbo.OrderDetails AS od
        ON o.OrderID = od.OrderID
    WHERE o.OrderDate >= '20230101'
      AND o.OrderDate <  '20260101'
),
CostAtOrderDate AS
(
    SELECT
        ob.OrderID,
        ob.OrderDate,
        ob.CustomerID,
        ob.ProductID,
        ob.Quantity,
        ob.UnitPrice,
        ob.Discount,
        pc.COGSPerUnit,
        ROW_NUMBER() OVER
        (
            PARTITION BY ob.OrderID, ob.ProductID, ob.OrderDate
            ORDER BY pc.EffectiveDate DESC
        ) AS CostRank
    FROM OrderBase AS ob
    LEFT JOIN dbo.ProductCosts AS pc
        ON pc.ProductID = ob.ProductID
       AND pc.EffectiveDate <= ob.OrderDate
),
TariffAtOrderDate AS
(
    SELECT
        c.*,
        t.TariffRate,
        ROW_NUMBER() OVER
        (
            PARTITION BY c.OrderID, c.ProductID, c.OrderDate
            ORDER BY t.EffectiveDate DESC
        ) AS TariffRank
    FROM CostAtOrderDate AS c
    LEFT JOIN dbo.Tariffs AS t
        ON t.ProductID = c.ProductID
       AND t.EffectiveDate <= c.OrderDate
    WHERE c.CostRank = 1
)
SELECT
    t.OrderID,
    t.OrderDate,
    DATEADD(WEEK, DATEDIFF(WEEK, 0, t.OrderDate), 0) AS Week_date,
    YEAR(t.OrderDate) AS OrderYear,
    DATEPART(QUARTER, t.OrderDate) AS OrderQuarter,
    t.CustomerID,
    cu.Region,
    t.ProductID,
    p.ProductName,
    p.Category,
    t.Quantity,
    t.UnitPrice,
    t.Discount,
    CAST(t.Quantity * t.UnitPrice AS DECIMAL(18,2)) AS GrossRevenue,
    CAST(t.Quantity * t.UnitPrice * (1 - t.Discount) AS DECIMAL(18,2)) AS NetRevenue,
    t.COGSPerUnit,
    t.TariffRate,
    CAST(t.Quantity * t.COGSPerUnit AS DECIMAL(18,2)) AS BaseCOGS,
    CAST(
        t.Quantity * t.COGSPerUnit
        * (1 + COALESCE(t.TariffRate, 0))
        AS DECIMAL(18,2)
    ) AS COGSIncludingTariff
FROM TariffAtOrderDate AS t
LEFT JOIN dbo.Products AS p
    ON t.ProductID = p.ProductID
LEFT JOIN dbo.Customers AS cu
    ON t.CustomerID = cu.CustomerID
WHERE t.TariffRank = 1
ORDER BY t.OrderDate, t.OrderID, t.ProductID;
GO

/*
VALIDATION CHECKS:
- Confirm one row per order line (OrderID + ProductID may not be unique if
  the source permits repeated product lines; use the actual OrderLineID).
- Check missing ProductName, Category, Region, COGS and tariff values.
- Confirm Discount is stored as decimal (0.10 = 10%) and not whole percent (10).
- Confirm whether UnitPrice is list price or actual selling price.
- Confirm whether COGSPerUnit includes tariffs, freight and other landed costs.
*/
