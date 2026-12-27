/*
PROJECT: The Daily Grind – Pricing & Gross Margin Analysis (2023–2025)
FILE: Analysis_Queries.sql
PLATFORM: Microsoft SQL Server
SOURCE: dbo.Pricing_Clean created by Data_Cleaning.sql

Business requirements:
1. Identify products with Gross Margin % below 30% in Q3 2025.
2. Analyse Year-over-Year Gross Margin.
3. Revenue by category, product and region.
4. Support price intervention decisions.

Gross Margin % = Gross Profit / Net Revenue.
Use weighted margin (sum of gross profit / sum of net revenue), not a simple
average of row-level percentages.
*/

USE DailyGrind_Analytics;
GO

-- 1. Product-level Gross Margin % below 30% in Q3 2025.
SELECT
    ProductID,
    ProductName,
    Category,
    SUM(Quantity) AS UnitsSold,
    SUM(NetRevenue) AS NetRevenue,
    SUM(COGS) AS TotalCOGS,
    SUM(GrossProfit) AS GrossProfit,
    CAST(
        100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0)
        AS decimal(10,2)
    ) AS GrossMarginPct
FROM dbo.Pricing_Clean
WHERE OrderDate >= '20250701'
  AND OrderDate <  '20251001'
GROUP BY ProductID, ProductName, Category
HAVING SUM(NetRevenue) > 0
   AND 100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0) < 30
ORDER BY GrossMarginPct ASC;
GO

-- 2. Year-over-Year Gross Margin (weighted).
WITH YearlyMargin AS
(
    SELECT
        YEAR(OrderDate) AS SalesYear,
        SUM(NetRevenue) AS NetRevenue,
        SUM(GrossProfit) AS GrossProfit,
        SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0) AS GrossMargin
    FROM dbo.Pricing_Clean
    GROUP BY YEAR(OrderDate)
)
SELECT
    SalesYear,
    NetRevenue,
    GrossProfit,
    CAST(GrossMargin * 100 AS decimal(10,2)) AS GrossMarginPct,
    CAST(
        (GrossMargin - LAG(GrossMargin) OVER (ORDER BY SalesYear)) * 100
        AS decimal(10,2)
    ) AS YoYChange_PercentagePoints
FROM YearlyMargin
ORDER BY SalesYear;
GO

-- 3. Revenue and margin by category.
SELECT
    Category,
    SUM(NetRevenue) AS NetRevenue,
    SUM(GrossProfit) AS GrossProfit,
    CAST(
        100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0)
        AS decimal(10,2)
    ) AS GrossMarginPct
FROM dbo.Pricing_Clean
GROUP BY Category
ORDER BY NetRevenue DESC;
GO

-- 4. Revenue and margin by product.
SELECT
    ProductID,
    ProductName,
    Category,
    SUM(Quantity) AS UnitsSold,
    SUM(NetRevenue) AS NetRevenue,
    SUM(GrossProfit) AS GrossProfit,
    CAST(
        100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0)
        AS decimal(10,2)
    ) AS GrossMarginPct
FROM dbo.Pricing_Clean
GROUP BY ProductID, ProductName, Category
ORDER BY NetRevenue DESC;
GO

-- 5. Revenue and margin by region.
SELECT
    Region,
    SUM(NetRevenue) AS NetRevenue,
    SUM(GrossProfit) AS GrossProfit,
    CAST(
        100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0)
        AS decimal(10,2)
    ) AS GrossMarginPct
FROM dbo.Pricing_Clean
GROUP BY Region
ORDER BY NetRevenue DESC;
GO

-- 6. Pricing intervention: required selling price for a 30% target margin.
-- Assumes COGS is a total line cost and Quantity is units sold.
-- Required unit price = unit cost / (1 - target margin).
WITH ProductEconomics AS
(
    SELECT
        ProductID,
        ProductName,
        Category,
        SUM(Quantity) AS UnitsSold,
        SUM(NetRevenue) AS CurrentNetRevenue,
        SUM(COGS) AS TotalCOGS,
        SUM(COGS) / NULLIF(SUM(Quantity), 0) AS COGSPerUnit,
        SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0) AS CurrentGrossMargin
    FROM dbo.Pricing_Clean
    WHERE OrderDate >= '20250701'
      AND OrderDate <  '20251001'
    GROUP BY ProductID, ProductName, Category
)
SELECT
    ProductID,
    ProductName,
    Category,
    UnitsSold,
    CurrentNetRevenue,
    TotalCOGS,
    CAST(CurrentGrossMargin * 100 AS decimal(10,2)) AS CurrentGMPct,
    CAST(COGSPerUnit / (1 - 0.30) AS decimal(18,2)) AS RequiredNetUnitPrice_30Pct,
    CAST(
        (
            (COGSPerUnit / (1 - 0.30))
            / NULLIF(CurrentNetRevenue / NULLIF(UnitsSold, 0), 0)
            - 1
        ) * 100
        AS decimal(10,2)
    ) AS RequiredPriceIncreasePct
FROM ProductEconomics
WHERE CurrentGrossMargin < 0.30
ORDER BY CurrentGrossMargin ASC;
GO

/*
7. Optional: weekly revenue and gross margin trend.
Week_date follows the SQL expression supplied during the project discussion:
DATEADD(WEEK, DATEDIFF(WEEK, 0, OrderDate), 0)
*/
SELECT
    DATEADD(WEEK, DATEDIFF(WEEK, 0, OrderDate), 0) AS Week_date,
    SUM(NetRevenue) AS NetRevenue,
    SUM(GrossProfit) AS GrossProfit,
    CAST(
        100.0 * SUM(GrossProfit) / NULLIF(SUM(NetRevenue), 0)
        AS decimal(10,2)
    ) AS GrossMarginPct
FROM dbo.Pricing_Clean
GROUP BY DATEADD(WEEK, DATEDIFF(WEEK, 0, OrderDate), 0)
ORDER BY Week_date;
GO

/*
INTERPRETATION:
- YoYChange_PercentagePoints is a change in margin percentage points, not
  a relative percentage growth rate.
- A low margin alone does not prove a product should be discontinued.
  Review sales volume, gross profit contribution, demand, strategic value,
  and customer impact.
- Price simulations assume volume and cost stay constant. Real-world price
  changes can affect demand; use elasticity or scenario analysis if available.
*/
