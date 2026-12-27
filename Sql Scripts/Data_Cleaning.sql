/*
PROJECT: The Daily Grind – Pricing & Gross Margin Analysis (2023–2025)
FILE: Data_Cleaning.sql
PLATFORM: Microsoft SQL Server

IMPORTANT:
This script assumes the unified extraction result is saved as dbo.Pricing_Raw
with the columns shown below. Create/populate that staging table from the
extraction query after confirming the real source schema.

Expected staging columns:
OrderID, OrderDate, Week_date, OrderYear, OrderQuarter, CustomerID, Region,
ProductID, ProductName, Category, Quantity, UnitPrice, Discount, GrossRevenue,
NetRevenue, COGSPerUnit, TariffRate, BaseCOGS, COGSIncludingTariff.

The script preserves raw data and creates a cleaned table separately.
*/

USE DailyGrind_Analytics;
GO

-- 1. Profile row count and date range.
SELECT
    COUNT(*) AS TotalRows,
    MIN(OrderDate) AS FirstOrderDate,
    MAX(OrderDate) AS LastOrderDate,
    COUNT(DISTINCT OrderID) AS DistinctOrders,
    COUNT(DISTINCT ProductID) AS DistinctProducts
FROM dbo.Pricing_Raw;
GO

-- 2. Identify duplicate order lines.
-- If the source has OrderLineID, use it as the true line-level key instead.
SELECT
    OrderID,
    ProductID,
    OrderDate,
    COUNT(*) AS DuplicateCount
FROM dbo.Pricing_Raw
GROUP BY OrderID, ProductID, OrderDate
HAVING COUNT(*) > 1
ORDER BY DuplicateCount DESC;
GO

-- 3. Identify missing or invalid values before cleaning.
SELECT
    SUM(CASE WHEN OrderDate IS NULL THEN 1 ELSE 0 END) AS MissingOrderDate,
    SUM(CASE WHEN ProductID IS NULL THEN 1 ELSE 0 END) AS MissingProductID,
    SUM(CASE WHEN ProductName IS NULL OR LTRIM(RTRIM(ProductName)) = ''
             THEN 1 ELSE 0 END) AS MissingProductName,
    SUM(CASE WHEN Category IS NULL OR LTRIM(RTRIM(Category)) = ''
             THEN 1 ELSE 0 END) AS MissingCategory,
    SUM(CASE WHEN Quantity IS NULL OR Quantity <= 0 THEN 1 ELSE 0 END) AS InvalidQuantity,
    SUM(CASE WHEN UnitPrice IS NULL OR UnitPrice < 0 THEN 1 ELSE 0 END) AS InvalidUnitPrice,
    SUM(CASE WHEN Discount IS NULL OR Discount < 0 OR Discount > 1
             THEN 1 ELSE 0 END) AS InvalidDiscount,
    SUM(CASE WHEN COGSIncludingTariff IS NULL OR COGSIncludingTariff < 0
             THEN 1 ELSE 0 END) AS InvalidCOGS
FROM dbo.Pricing_Raw;
GO

-- 4. Create cleaned dataset.
-- This example removes exact duplicate combinations using ROW_NUMBER.
-- Investigate duplicates first; do not remove legitimate repeated order lines.
WITH Deduplicated AS
(
    SELECT
        *,
        ROW_NUMBER() OVER
        (
            PARTITION BY
                OrderID, OrderDate, CustomerID, ProductID, Quantity,
                UnitPrice, Discount
            ORDER BY OrderID
        ) AS RowNum
    FROM dbo.Pricing_Raw
),
Standardized AS
(
    SELECT
        OrderID,
        TRY_CONVERT(date, OrderDate) AS OrderDate,
        CustomerID,
        NULLIF(LTRIM(RTRIM(Region)), '') AS Region,
        ProductID,
        NULLIF(LTRIM(RTRIM(ProductName)), '') AS ProductName,
        NULLIF(LTRIM(RTRIM(Category)), '') AS Category,
        TRY_CONVERT(decimal(18,3), Quantity) AS Quantity,
        TRY_CONVERT(decimal(18,2), UnitPrice) AS UnitPrice,
        TRY_CONVERT(decimal(9,4), Discount) AS Discount,
        TRY_CONVERT(decimal(18,2), COGSIncludingTariff) AS COGS
    FROM Deduplicated
    WHERE RowNum = 1
)
SELECT
    OrderID,
    OrderDate,
    DATEADD(WEEK, DATEDIFF(WEEK, 0, OrderDate), 0) AS Week_date,
    YEAR(OrderDate) AS OrderYear,
    DATEPART(QUARTER, OrderDate) AS OrderQuarter,
    CustomerID,
    COALESCE(Region, 'Unknown') AS Region,
    ProductID,
    COALESCE(ProductName, 'Unknown Product') AS ProductName,
    COALESCE(Category, 'Uncategorized') AS Category,
    Quantity,
    UnitPrice,
    Discount,
    CAST(Quantity * UnitPrice AS decimal(18,2)) AS GrossRevenue,
    CAST(Quantity * UnitPrice * (1 - Discount) AS decimal(18,2)) AS NetRevenue,
    COGS,
    CAST(
        (Quantity * UnitPrice * (1 - Discount)) - COGS
        AS decimal(18,2)
    ) AS GrossProfit,
    CAST(
        (
            (Quantity * UnitPrice * (1 - Discount)) - COGS
        ) / NULLIF(Quantity * UnitPrice * (1 - Discount), 0)
        AS decimal(18,6)
    ) AS GrossMargin
INTO dbo.Pricing_Clean
FROM Standardized
WHERE OrderDate >= '20230101'
  AND OrderDate <  '20260101'
  AND Quantity > 0
  AND UnitPrice >= 0
  AND Discount BETWEEN 0 AND 1
  AND COGS >= 0;
GO

-- 5. Validate cleaned output.
SELECT
    COUNT(*) AS CleanRows,
    MIN(OrderDate) AS FirstOrderDate,
    MAX(OrderDate) AS LastOrderDate,
    SUM(NetRevenue) AS TotalNetRevenue,
    SUM(GrossProfit) AS TotalGrossProfit,
    CAST(SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0) AS decimal(10,4))
        AS OverallGrossMargin
FROM dbo.Pricing_Clean;
GO

-- 6. Check remaining missing business attributes.
SELECT
    SUM(CASE WHEN Region = 'Unknown' THEN 1 ELSE 0 END) AS UnknownRegionRows,
    SUM(CASE WHEN ProductName = 'Unknown Product' THEN 1 ELSE 0 END) AS UnknownProductRows,
    SUM(CASE WHEN Category = 'Uncategorized' THEN 1 ELSE 0 END) AS UncategorizedRows
FROM dbo.Pricing_Clean;
GO

/*
CLEANING NOTES:
- Discount is assumed to be a fraction: 0.10 means 10%.
- COGS is assumed to be total line-level cost including applicable tariffs.
- Gross Margin is stored as a decimal fraction (0.275 = 27.5%).
  Format it as Percentage in Power BI; do not multiply by 100 in DAX.
- The duplicate rule is only a starter. Prefer a real OrderLineID.
- Review rejected records and unknown dimensions instead of silently discarding
  them in a production workflow.
*/
