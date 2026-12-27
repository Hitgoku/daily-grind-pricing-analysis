# The Daily Grind – Pricing & Gross Margin Analysis (2023–2025)

## Project Overview

This project focuses on analysing three years of sales and profitability data (2023–2025) for The Daily Grind, a coffee products business.

Management observed a significant decline in gross profit margins, primarily due to increasing Cost of Goods Sold (COGS), tariffs and other operational factors.

The objective was to investigate product profitability, identify low-margin products and provide data-driven pricing recommendations to improve overall gross margins.

## Business Problem

The management team wanted to understand why gross margins were declining despite ongoing sales activities.

The analysis focused on identifying:
- Products with Gross Margin Percentage below 30% in Q3 2025.
- Year-over-Year Gross Margin performance.
- Revenue contribution by product, category and region.
- Products requiring price increases or potential discontinuation.

## Business Objectives

1. Identify products with Gross Margin % below 30% in Q3 2025.
2. Analyse Year-over-Year Gross Margin performance from 2023 to 2025.
3. Evaluate revenue by category, product and region.
4. Identify products with weak profitability.
5. Recommend pricing interventions based on financial performance.

## Tools & Technologies

- **SQL Server:** Data extraction, transformation, cleaning and analysis.
- **Power BI:** Interactive dashboard development and business insights.
- **DAX:** KPI calculations and dynamic metric selection.
- **Power Query:** Data preparation and transformation.

## Key KPIs

- Total Revenue
- Total Gross Profit
- Gross Margin Percentage (GMP)
- Product Revenue
- Category Revenue
- Regional Revenue
- Year-over-Year Gross Margin
- Low-Margin Product Identification

## Analysis & Key Findings

The analysis identified the following low-margin products:

| Product | Gross Margin |
|---|---:|
| Chemex Filters (100 pack) | 14.58% |
| Minimalist Keychain | 15.59% |
| Logo Hoodie (Black) | 16.34% |

The Gooseneck Electric Kettle was also identified as requiring a pricing review to bring its gross margin above the 30% target.

## Pricing Recommendations

**1. Low-Margin Products**

Review the pricing strategy for Chemex Filters, Minimalist Keychain and Logo Hoodie (Black).

Evaluate significant price increases or discontinuation based on demand, sales volume and profitability.

**2. Gooseneck Electric Kettle**

Adjust the selling price to achieve a gross margin above the 30% threshold.

**3. Cost Management**

Review increasing COGS, supplier costs, tariffs and discount strategies to identify the major causes of declining profitability.

## Dashboard Pages

1. Executive Profitability Overview
2. Product & Regional Analysis
3. Pricing Intervention

## Business Impact

The analysis provides management with visibility into product-level profitability and supports decisions related to pricing adjustments, cost management and product portfolio optimization.

## Repository Structure

```text
daily-grind-pricing-analysis/
│
├── SQL/
│   ├── Data_Extraction.sql
│   ├── Data_Cleaning.sql
│   └── Analysis_Queries.sql
│
├── PowerBI/
│   ├── Daily_Grind_Dashboard.pbix
│   └── Dashboard_Screenshots/
│
├── Documentation/
│   └── Project_Documentation.pdf
│
└── README.md
```

## Conclusion

This project demonstrates an end-to-end data analytics workflow, from extracting and preparing relational data using SQL Server to developing an interactive Power BI dashboard and translating analytical findings into business-oriented pricing recommendations.
