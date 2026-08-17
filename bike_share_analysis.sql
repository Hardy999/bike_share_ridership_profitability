/* ============================================================================
   Bike Share Ridership & Profitability Analysis
   SQL Server (T-SQL)

   Source data : bike_share_yr_0.csv, bike_share_yr_1.csv, cost_table.csv
   Note        : price and COGS in cost_table are synthetic values attached to
                 the public ridership dataset. They are not real business
                 figures, so every revenue/profit number below describes the
                 dataset, not a trading result.

   Fixed 2026-08-16:
     [1] Query 6 selected from `cte_moving_average_calc`, which was never
         defined - the script errored at that point. The moving-average query
         is now itself the named CTE, so the >500 filter runs.
     [2] A stray `SELECT * FROM bike_share_yr_0` sat directly in front of a
         `WITH` clause, which is a syntax error in T-SQL (a CTE must be the
         first statement in a batch, or follow a semicolon). Terminator added.
     [3] Profit margin rounded to 3 dp *before* multiplying by 100, which threw
         away two significant figures. Multiply first, then round.
   ========================================================================= */

USE BikeStore_data;
GO

/* ---------------------------------------------------------------------------
   1. Inspect the source tables
   ------------------------------------------------------------------------ */
SELECT * FROM bike_share_yr_0;
SELECT * FROM bike_share_yr_1;
SELECT * FROM cost_table;
GO


/* ---------------------------------------------------------------------------
   2. Union both years and join costs to derive revenue and profit per row
   ------------------------------------------------------------------------ */
WITH cte_bike_share AS (
    SELECT * FROM bike_share_yr_0
    UNION ALL
    SELECT * FROM bike_share_yr_1
)
SELECT
    a.dteday,
    a.season     AS Season,
    a.yr         AS Year,
    a.weekday    AS Weekday,
    a.hr         AS Hour,
    a.rider_type AS Rider_type,
    a.riders     AS Riders,
    b.price      AS Price,
    b.COGS       AS Cost_of_Goods,

    -- Revenue: riders * price
    CAST(a.riders AS int) * b.price                  AS Revenue,

    -- Profit: riders * (price - cost)
    CAST(a.riders AS int) * (b.price - b.COGS)       AS Profit
FROM cte_bike_share a
LEFT JOIN cost_table b
       ON a.yr = b.yr;
GO


/* ---------------------------------------------------------------------------
   3. Annual totals: riders, revenue, profit
   FIX [2]: this batch previously began with a loose SELECT before the WITH.
   ------------------------------------------------------------------------ */
WITH cte_bike_share AS (
    SELECT * FROM bike_share_yr_0
    UNION ALL
    SELECT * FROM bike_share_yr_1
)
SELECT
    a.yr AS Year,
    SUM(CAST(a.riders AS int))                                    AS Total_riders,
    ROUND(SUM(CAST(a.riders AS int) * b.price), 2)                AS Total_revenue,
    ROUND(SUM(CAST(a.riders AS int) * (b.price - b.COGS)), 2)     AS Total_profit
FROM cte_bike_share a
LEFT JOIN cost_table b
       ON a.yr = b.yr
GROUP BY a.yr
ORDER BY a.yr;
GO


/* ---------------------------------------------------------------------------
   4. Financial summary with profit margin
   FIX [3]: margin is now computed to full precision, then rounded once.
   ------------------------------------------------------------------------ */
WITH cte_bike_share AS (
    SELECT * FROM bike_share_yr_0
    UNION ALL
    SELECT * FROM bike_share_yr_1
)
SELECT
    a.yr AS Year,
    SUM(CAST(a.riders AS int))                                 AS Total_riders,
    ROUND(SUM(CAST(a.riders AS int) * b.price), 2)             AS Total_revenue,
    ROUND(SUM(CAST(a.riders AS int) * (b.price - b.COGS)), 2)  AS Total_profit,

    -- Profit margin %: divide in float, scale, then round once
    ROUND(
        SUM(CAST(a.riders AS float) * (b.price - b.COGS))
      / NULLIF(SUM(CAST(a.riders AS float) * b.price), 0) * 100.0
    , 2) AS Profit_margin_pct
FROM cte_bike_share a
LEFT JOIN cost_table b
       ON a.yr = b.yr
GROUP BY a.yr
ORDER BY a.yr;
GO


/* ---------------------------------------------------------------------------
   5 + 6. Operational efficiency: 3-hour moving average of ridership,
          then the hours that run above the 500-rider staffing threshold.

   FIX [1]: the moving-average result is now a named CTE
            (`cte_moving_average_calc`), so the threshold filter below
            resolves instead of erroring on an undefined object.
   ------------------------------------------------------------------------ */
WITH cte_bike_share AS (
    SELECT * FROM bike_share_yr_0
    UNION ALL
    SELECT * FROM bike_share_yr_1
),
cte_moving_average_calc AS (
    SELECT
        dteday AS Day,
        hr     AS Hour,
        CAST(riders AS int) AS Riders,

        -- 3-hour moving average (current hour + 2 preceding)
        AVG(CAST(riders AS float)) OVER (
            ORDER BY dteday, hr
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS Moving_avg_riders
    FROM cte_bike_share
)
SELECT
    Day,
    Hour,
    Riders,
    ROUND(Moving_avg_riders, 2) AS Moving_avg_riders
FROM cte_moving_average_calc
WHERE Moving_avg_riders > 500      -- staffing threshold
ORDER BY Day, Hour;
GO


/* ---------------------------------------------------------------------------
   7. Sustainability: registered vs casual rider mix
   ------------------------------------------------------------------------ */
WITH cte_bike_share AS (
    SELECT * FROM bike_share_yr_0
    UNION ALL
    SELECT * FROM bike_share_yr_1
)
SELECT
    yr AS Year,

    SUM(CASE WHEN rider_type = 'registered'
             THEN CAST(riders AS int) ELSE 0 END)  AS Total_Registered,

    SUM(CASE WHEN rider_type = 'casual'
             THEN CAST(riders AS int) ELSE 0 END)  AS Total_Casual,

    SUM(CAST(riders AS int))                       AS Total_riders,

    ROUND(
        SUM(CASE WHEN rider_type = 'registered'
                 THEN CAST(riders AS float) ELSE 0 END)
      / NULLIF(SUM(CAST(riders AS float)), 0) * 100.0
    , 2) AS Registered_pct
FROM cte_bike_share
GROUP BY yr
ORDER BY yr;
GO