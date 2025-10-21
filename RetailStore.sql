/* =====================================================
   🧹 DATA CLEANING – SUPERSTORE RETAIL DATA
   Tujuan:
   - Mengecek kualitas data mentah (null, duplikat, format)
   - Menormalkan nilai profit & discount (karena skalanya 10x)
   - Menangani duplikasi tanpa menghapus multi-line order
   ===================================================== */

SELECT *
FROM dbo.Superstore_sql

-- 1️⃣ Cek struktur & tipe data
SELECT 
    COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Superstore_sql'


-- 2️⃣ Cek jumlah baris & duplikat
SELECT 
    COUNT(*) AS Total_Rows,
    COUNT(DISTINCT Order_ID) AS Unique_Orders,
    COUNT(*) - COUNT(DISTINCT Order_ID) AS Duplicate_OrderIDs
FROM dbo.Superstore_sql

-- Cek apakah ada baris identik persis (bukan cuma Order_ID sama)
SELECT 
    Order_ID, Product_ID, Sales, Profit, Quantity, Discount,
    COUNT(*) AS Count_Dup
FROM dbo.Superstore_sql
GROUP BY Order_ID, Product_ID, Sales, Profit, Quantity, Discount
HAVING COUNT(*) > 1
ORDER BY Count_Dup DESC

-- Alternatif menggunakan subquery dengan Row_ID sebagai primary key
DELETE FROM dbo.Superstore_sql
WHERE EXISTS (
    SELECT 1 FROM dbo.Superstore_sql s2
    WHERE s2.Order_ID = dbo.Superstore_sql.Order_ID
        AND s2.Product_ID = dbo.Superstore_sql.Product_ID
        AND s2.Sales = dbo.Superstore_sql.Sales
        AND s2.Profit = dbo.Superstore_sql.Profit
        AND s2.Quantity = dbo.Superstore_sql.Quantity
        AND s2.Discount = dbo.Superstore_sql.Discount
        AND s2.Row_ID > dbo.Superstore_sql.Row_ID  
)

-- 3️⃣ Cek missing values di setiap kolom penting
SELECT 
    SUM(CASE WHEN Order_ID IS NULL THEN 1 ELSE 0 END) AS Missing_OrderID,
    SUM(CASE WHEN Order_Date IS NULL THEN 1 ELSE 0 END) AS Missing_OrderDate,
    SUM(CASE WHEN Ship_Date IS NULL THEN 1 ELSE 0 END) AS Missing_ShipDate,
    SUM(CASE WHEN Customer_ID IS NULL THEN 1 ELSE 0 END) AS Missing_CustomerID,
    SUM(CASE WHEN Product_ID IS NULL THEN 1 ELSE 0 END) AS Missing_ProductID,
    SUM(CASE WHEN Sales IS NULL THEN 1 ELSE 0 END) AS Missing_Sales,
    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END) AS Missing_Profit
FROM dbo.Superstore_sql


-- 4️⃣ Cek range tanggal order & ship date
SELECT 
    MIN(Order_Date) AS First_Order_Date,
    MAX(Order_Date) AS Last_Order_Date,
    MIN(DATEDIFF(DAY, Order_Date, Ship_Date)) AS Min_ShipGap,
    MAX(DATEDIFF(DAY, Order_Date, Ship_Date)) AS Max_ShipGap
FROM dbo.Superstore_sql



/* SQL Project: Superstore Retail Analysis
   ===================== WHAT ===================== */

/*  Tren SALES & PROFIT per TAHUN */
SELECT
  YEAR(Order_Date) AS Year,
  COUNT(DISTINCT Order_ID) AS Total_Orders,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Total_Profit,
  FORMAT(SUM(Profit / 10.0) / NULLIF(SUM(Sales), 0), 'p2') AS Profit_Margin
FROM dbo.Superstore_sql
GROUP BY YEAR(Order_Date)
ORDER BY Year

/*  Tren SALES & PROFIT per BULAN (across years) */
SELECT
  YEAR(Order_Date)  AS Year,
  MONTH(Order_Date) AS Month,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Total_Profit,
  FORMAT(SUM(Profit / 10.0) / NULLIF(SUM(Sales), 0), 'P2')  AS Profit_Margin
FROM dbo.Superstore_sql
GROUP BY YEAR(Order_Date), MONTH(Order_Date)
ORDER BY Year, Month


/* Profit margin per REGION */
SELECT
  Region,
  FORMAT(SUM(Profit / 10.0) / NULLIF(SUM(Sales), 0), 'P2') AS Margin_Region
FROM dbo.Superstore_sql
GROUP BY Region
ORDER BY Margin_Region DESC


/*  Distribusi sales per KATEGORI */
SELECT
  Category,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales
FROM dbo.Superstore_sql
GROUP BY Category
ORDER BY Total_Sales DESC

/*  Distribusi sales per SUB-KATEGORI */
SELECT
  Sub_Category,
  FORMAT(SUM(Sales), 'C0', 'en-US')  AS Total_Sales
FROM dbo.Superstore_sql
GROUP BY Sub_Category
ORDER BY Total_Sales DESC


/* ===================== WHY ===================== */

/* Diskon per bulan & hubungannya dgn penjualan */
SELECT
  YEAR(Order_Date) AS Year,
  MONTH(Order_Date) AS Month,
  FORMAT(AVG(Discount / 10.0), 'P2') AS Avg_Discount,
  FORMAT(SUM(Sales),'C0', 'en-US')  AS Total_Sales
FROM dbo.Superstore_sql
GROUP BY YEAR(Order_Date), MONTH(Order_Date)
ORDER BY Year, Month

/*  Komposisi kategori per tahun (share) */
-- Sales per kategori per tahun
SELECT
  YEAR(Order_Date) AS Year,
  Category,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Sales_Cat
FROM dbo.Superstore_sql
GROUP BY YEAR(Order_Date), Category
ORDER BY Year, Sales_Cat DESC



/*  State rugi (loss) meski sales tinggi */
SELECT TOP 10
  State,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales,
  FORMAT(SUM(Profit / 10.0),'C0', 'en-US') AS Total_Profit,
  FORMAT(SUM(Profit / 10.0) / NULLIF(SUM(Sales), 0), 'P2') AS Profit_Margin
FROM dbo.Superstore_sql
GROUP BY State
HAVING SUM(Profit / 10.0) < 0
ORDER BY Total_Sales DESC


/* ===================== WHO ===================== */

/* Segmen pelanggan penyumbang sales/profit */
SELECT
  Segment,
  COUNT(DISTINCT Order_ID) AS Orders,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Total_Profit,
  FORMAT(SUM(Profit / 10.0) / NULLIF(SUM(Sales), 0), 'P2')  AS Profit_Margin
FROM dbo.Superstore_sql
GROUP BY Segment
ORDER BY Total_Sales DESC

/* Top customers (by SALES; ganti ORDER BY kalau by Orders) */
SELECT TOP 20
  Customer_ID,
  Customer_Name,
  COUNT(DISTINCT Order_ID) AS Orders,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Total_Sales,
  FORMAT((SUM(Profit) / 10.0),'C0', 'en-US') AS Total_Profit
FROM dbo.Superstore_sql
GROUP BY Customer_ID, Customer_Name
ORDER BY SUM(Sales) DESC


/* ===================== WHERE ===================== */

/*  Region tertinggi & terendah (berdasarkan PROFIT) */
SELECT TOP 5
  Region,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Profit
FROM dbo.Superstore_sql
GROUP BY Region
ORDER BY Profit DESC   

SELECT TOP 5
  Region,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Profit
FROM dbo.Superstore_sql
GROUP BY Region
ORDER BY Profit ASC   

/* State tertinggi & terendah (berdasarkan PROFIT) */
SELECT TOP 5
  State,
 FORMAT(SUM(Sales), 'C0', 'en-US') AS Sales,
 FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Profit
FROM dbo.Superstore_sql
GROUP BY State
ORDER BY Profit DESC

SELECT TOP 5
  State,
  FORMAT(SUM(Sales), 'C0', 'en-US') AS Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Profit
FROM dbo.Superstore_sql
GROUP BY State
ORDER BY Profit ASC

/* ===================== WHEN ===================== */

/* Peak SALES/PROFIT per BULAN (lintas tahun) */
SELECT
  MONTH(Order_Date) AS Month,
  FORMAT(SUM(Sales), 'C0', 'en-US')  AS Total_Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Total_Profit
FROM dbo.Superstore_sql
GROUP BY MONTH(Order_Date)
ORDER BY Total_Sales DESC

/*  Peak per KUARTAL */
SELECT
  DATEPART(QUARTER, Order_Date) AS Quarter,
  FORMAT(SUM(Sales), 'C0', 'en-US') Total_Sales,
  FORMAT(SUM(Profit / 10.0), 'C0', 'en-US') AS Total_Profit
FROM dbo.Superstore_sql
GROUP BY DATEPART(QUARTER, Order_Date)
ORDER BY Total_Sales DESC

/*  Order terbanyak menurut day-of-week */
SET DATEFIRST 1;  -- Senin = 1
SELECT
  DATEPART(WEEKDAY, Order_Date) AS DOW,
  DATENAME(WEEKDAY, Order_Date) AS Day_Name,
  COUNT(DISTINCT Order_ID) AS Total_Orders
FROM dbo.Superstore_sql
GROUP BY DATEPART(WEEKDAY, Order_Date), DATENAME(WEEKDAY, Order_Date)
ORDER BY DOW


/* ===================== HOW ===================== */

/* Ship mode → kecepatan kirim (delivery_days) */
SELECT
  Ship_Mode,
  COUNT(*) AS Rows,
  AVG(CAST(DATEDIFF(DAY, Order_Date, Ship_Date) AS float)) AS Avg_Delivery_Days,
  MIN(DATEDIFF(DAY, Order_Date, Ship_Date)) AS Min_Days,
  MAX(DATEDIFF(DAY, Order_Date, Ship_Date)) AS Max_Days
FROM dbo.Superstore_sql
WHERE Ship_Date IS NOT NULL
GROUP BY Ship_Mode
ORDER BY Avg_Delivery_Days







