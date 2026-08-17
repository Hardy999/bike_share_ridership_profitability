# Bike Share Ridership & Profitability Analysis

**Which hours need staff, and which hours and seasons actually carry the profit?**

![Power BI operations view: hourly ridership against a 500-rider staffing threshold, with an hour-by-month demand heatmap](images/operations_view.jpg)

## Problem

A bike-share operator's ridership sits in two yearly tables with costs held separately. Nothing in that shape answers an operational question: when do you need people on shift, and where does margin actually come from?

## What I did

Unioned both yearly tables, joined a cost table on year to derive revenue, profit and margin, computed a 3-hour moving average of ridership with a window function, and split riders into registered vs casual using `CASE` aggregation. Built two Power BI pages â€” an operations view (hourly demand against a 500-rider staffing threshold, hour Ã— month heatmap) and a financial overview.

## What it showed

Verified by re-running the SQL against the source CSVs:

| Metric | Value |
|---|---|
| Total riders, both years | **3,292,679** |
| Registered / casual mix | **81.17% / 18.83%** |
| Hours above the 500-rider staffing threshold | 70 |
| Gross margin from the cost table | **68.8%** |

Ridership grew 65% between the two years, and the registered share rose with it (80.1% â†’ 81.8%) â€” growth came from repeat riders, not one-off casual use.

## Tools

SQL Server (T-SQL: CTEs, `UNION ALL`, `LEFT JOIN`, window functions, `CASE` aggregation) Â· Power BI

## Honest caveats

- **Self-directed practice project. No client.** Built by following a guided walkthrough on a public bike-share dataset, to push my SQL past basic queries.
- **Price and COGS are synthetic** values attached to the ridership data. Every revenue, profit and margin figure describes the dataset, not a real business.
- **Known issue:** the Power BI financial page shows a 0.45 margin. The SQL gives 68.8%, which the cost table forces arithmetically â€” (3.99âˆ’1.24)/3.99. The two don't reconcile and the visual is under review; trust the SQL.
- **Known issue:** a visual labelled "Average of Total_Revenue" displays a yearly total, not an average.
- **Fixed before publishing:** the original script selected from an undefined CTE (`cte_moving_average_calc`) and errored; a stray `SELECT` preceded a `WITH` clause; profit margin was rounded before scaling. All three fixes are commented in [`bike_share_analysis.sql`](bike_share_analysis.sql).

---
**Haadi Yakubu** â€” Data Analyst Â· [LinkedIn](https://www.linkedin.com/in/haadi-yakubu)