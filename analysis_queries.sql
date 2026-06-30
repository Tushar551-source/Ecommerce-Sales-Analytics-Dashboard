-- ══════════════════════════════════════════════════════════════════════════════
-- E-COMMERCE PROFIT DECLINE ANALYSIS  ·  SQL Queries
-- Compatible with: PostgreSQL / MySQL / SQLite
-- ══════════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────────
-- 0. CREATE TABLE
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE ecommerce_orders (
    Order_ID        VARCHAR(20),
    Order_Date      DATE,
    Ship_Date       DATE,
    Ship_Mode       VARCHAR(30),
    Customer_ID     VARCHAR(20),
    Customer_Name   VARCHAR(100),
    Segment         VARCHAR(30),
    Region          VARCHAR(20),
    State           VARCHAR(50),
    City            VARCHAR(50),
    Product_ID      VARCHAR(20),
    Product_Name    VARCHAR(100),
    Category        VARCHAR(50),
    Sub_Category    VARCHAR(50),
    Sales           DECIMAL(12,2),
    Quantity        INT,
    Discount        DECIMAL(5,2),
    Profit          DECIMAL(12,2),
    Shipping_Cost   DECIMAL(10,2),
    Returned        INT,               -- 1 = returned, 0 = not returned
    Ship_Delay_Days INT
);


-- ─────────────────────────────────────────────────────────────────────────────
-- 1. KPI SUMMARY
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    COUNT(DISTINCT Order_ID)                          AS Total_Orders,
    COUNT(DISTINCT Customer_ID)                       AS Unique_Customers,
    ROUND(SUM(Sales), 2)                              AS Total_Revenue,
    ROUND(SUM(Profit), 2)                             AS Total_Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2) AS Profit_Margin_Pct,
    ROUND(AVG(Sales), 2)                              AS Avg_Order_Value,
    ROUND(AVG(Returned) * 100, 2)                     AS Return_Rate_Pct,
    ROUND(AVG(Ship_Delay_Days), 2)                    AS Avg_Ship_Delay_Days
FROM ecommerce_orders;


-- ─────────────────────────────────────────────────────────────────────────────
-- 2. YEAR-OVER-YEAR PERFORMANCE
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    YEAR(Order_Date)                                        AS Year,
    ROUND(SUM(Sales), 2)                                    AS Revenue,
    ROUND(SUM(Profit), 2)                                   AS Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2)    AS Margin_Pct,
    COUNT(DISTINCT Order_ID)                                AS Orders,
    COUNT(DISTINCT Customer_ID)                             AS Customers
FROM ecommerce_orders
GROUP BY YEAR(Order_Date)
ORDER BY Year;


-- ─────────────────────────────────────────────────────────────────────────────
-- 3. PROFIT BY CATEGORY & SUB-CATEGORY
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Category,
    Sub_Category,
    COUNT(Order_ID)                                         AS Orders,
    ROUND(SUM(Sales), 2)                                    AS Revenue,
    ROUND(SUM(Profit), 2)                                   AS Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2)    AS Margin_Pct,
    ROUND(AVG(Discount) * 100, 2)                          AS Avg_Discount_Pct
FROM ecommerce_orders
GROUP BY Category, Sub_Category
ORDER BY Profit ASC;      -- worst performers first


-- ─────────────────────────────────────────────────────────────────────────────
-- 4. LOSS-MAKING PRODUCTS (detect problem SKUs)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Product_ID,
    Product_Name,
    Category,
    Sub_Category,
    COUNT(Order_ID)                                         AS Orders,
    ROUND(SUM(Sales), 2)                                    AS Revenue,
    ROUND(SUM(Profit), 2)                                   AS Total_Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2)    AS Margin_Pct,
    ROUND(AVG(Discount) * 100, 1)                          AS Avg_Discount_Pct,
    SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)           AS Loss_Transactions,
    ROUND(SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)
          / COUNT(*) * 100, 1)                             AS Loss_Rate_Pct
FROM ecommerce_orders
GROUP BY Product_ID, Product_Name, Category, Sub_Category
HAVING SUM(Profit) < 0
ORDER BY Total_Profit ASC
LIMIT 20;


-- ─────────────────────────────────────────────────────────────────────────────
-- 5. TOP 10 PRODUCTS BY REVENUE
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Product_Name,
    Category,
    ROUND(SUM(Sales), 2)   AS Revenue,
    ROUND(SUM(Profit), 2)  AS Profit,
    COUNT(Order_ID)        AS Orders
FROM ecommerce_orders
GROUP BY Product_Name, Category
ORDER BY Revenue DESC
LIMIT 10;


-- ─────────────────────────────────────────────────────────────────────────────
-- 6. DISCOUNT IMPACT ON PROFITABILITY
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    CASE
        WHEN Discount = 0          THEN 'No Discount'
        WHEN Discount <= 0.10      THEN '1–10%'
        WHEN Discount <= 0.20      THEN '11–20%'
        WHEN Discount <= 0.30      THEN '21–30%'
        ELSE '>30%'
    END                                                       AS Discount_Band,
    COUNT(Order_ID)                                           AS Orders,
    ROUND(SUM(Sales), 2)                                      AS Revenue,
    ROUND(SUM(Profit), 2)                                     AS Profit,
    ROUND(AVG(Profit / NULLIF(Sales,0)) * 100, 2)            AS Avg_Margin_Pct,
    SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)              AS Loss_Orders
FROM ecommerce_orders
GROUP BY Discount_Band
ORDER BY MIN(Discount);


-- ─────────────────────────────────────────────────────────────────────────────
-- 7. REGIONAL PERFORMANCE
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Region,
    State,
    COUNT(DISTINCT Customer_ID)                             AS Customers,
    COUNT(DISTINCT Order_ID)                                AS Orders,
    ROUND(SUM(Sales), 2)                                    AS Revenue,
    ROUND(SUM(Profit), 2)                                   AS Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2)    AS Margin_Pct,
    ROUND(AVG(Discount) * 100, 2)                          AS Avg_Discount_Pct
FROM ecommerce_orders
GROUP BY Region, State
ORDER BY Region, Profit DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- 8. CUSTOMER SEGMENTATION ANALYSIS
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Segment,
    COUNT(DISTINCT Customer_ID)                             AS Customers,
    COUNT(DISTINCT Order_ID)                                AS Orders,
    ROUND(SUM(Sales), 2)                                    AS Revenue,
    ROUND(SUM(Profit), 2)                                   AS Profit,
    ROUND(SUM(Profit) / NULLIF(SUM(Sales),0) * 100, 2)    AS Margin_Pct,
    ROUND(SUM(Sales) / COUNT(DISTINCT Customer_ID), 2)     AS Avg_CLV,
    ROUND(AVG(Returned) * 100, 2)                          AS Return_Rate_Pct
FROM ecommerce_orders
GROUP BY Segment
ORDER BY Revenue DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- 9. CUSTOMER RETENTION  (repeat-buyer identification)
-- ─────────────────────────────────────────────────────────────────────────────
WITH customer_orders AS (
    SELECT
        Customer_ID,
        MIN(Order_Date)      AS First_Order,
        MAX(Order_Date)      AS Last_Order,
        COUNT(Order_ID)      AS Total_Orders,
        ROUND(SUM(Sales), 2) AS Lifetime_Value
    FROM ecommerce_orders
    GROUP BY Customer_ID
)
SELECT
    Customer_ID,
    First_Order,
    Last_Order,
    Total_Orders,
    Lifetime_Value,
    DATEDIFF(Last_Order, First_Order)                       AS Days_Active,
    CASE WHEN Total_Orders > 1 THEN 'Repeat' ELSE 'One-Time' END AS Customer_Type
FROM customer_orders
ORDER BY Lifetime_Value DESC
LIMIT 50;


-- ─────────────────────────────────────────────────────────────────────────────
-- 10. SHIPPING DELAY ANALYSIS
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Ship_Mode,
    COUNT(Order_ID)                                         AS Orders,
    ROUND(AVG(Ship_Delay_Days), 2)                         AS Avg_Delay_Days,
    MAX(Ship_Delay_Days)                                    AS Max_Delay_Days,
    SUM(CASE WHEN Ship_Delay_Days > 5 THEN 1 ELSE 0 END)  AS Late_Orders,
    ROUND(SUM(CASE WHEN Ship_Delay_Days > 5 THEN 1 ELSE 0 END)
          / COUNT(*) * 100, 2)                             AS Late_Rate_Pct,
    ROUND(AVG(Profit), 2)                                  AS Avg_Profit_Per_Order,
    ROUND(AVG(Shipping_Cost), 2)                           AS Avg_Shipping_Cost
FROM ecommerce_orders
GROUP BY Ship_Mode
ORDER BY Avg_Delay_Days DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- 11. MONTHLY SALES TREND  (for Power BI time-series / forecast visual)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    YEAR(Order_Date)                       AS Year,
    MONTH(Order_Date)                      AS Month,
    DATE_FORMAT(Order_Date, '%Y-%m')       AS YearMonth,
    COUNT(DISTINCT Order_ID)               AS Orders,
    ROUND(SUM(Sales), 2)                   AS Revenue,
    ROUND(SUM(Profit), 2)                  AS Profit,
    ROUND(SUM(Profit)/SUM(Sales)*100, 2)  AS Margin_Pct
FROM ecommerce_orders
GROUP BY Year, Month, YearMonth
ORDER BY Year, Month;


-- ─────────────────────────────────────────────────────────────────────────────
-- 12. RETURN ANALYSIS
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Category,
    Sub_Category,
    COUNT(Order_ID)                                         AS Total_Orders,
    SUM(Returned)                                           AS Returned_Orders,
    ROUND(AVG(Returned) * 100, 2)                          AS Return_Rate_Pct,
    ROUND(SUM(CASE WHEN Returned=1 THEN Sales ELSE 0 END), 2) AS Returned_Revenue,
    ROUND(SUM(CASE WHEN Returned=1 THEN Profit ELSE 0 END), 2) AS Returned_Profit
FROM ecommerce_orders
GROUP BY Category, Sub_Category
ORDER BY Return_Rate_Pct DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- 13. HIGH-VALUE CUSTOMERS (top 20 by revenue)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    Customer_ID,
    Customer_Name,
    Segment,
    Region,
    COUNT(DISTINCT Order_ID)                 AS Orders,
    ROUND(SUM(Sales), 2)                     AS Lifetime_Revenue,
    ROUND(SUM(Profit), 2)                    AS Lifetime_Profit,
    ROUND(AVG(Discount) * 100, 1)           AS Avg_Discount_Pct,
    ROUND(AVG(Returned) * 100, 1)           AS Return_Rate_Pct
FROM ecommerce_orders
GROUP BY Customer_ID, Customer_Name, Segment, Region
ORDER BY Lifetime_Revenue DESC
LIMIT 20;
