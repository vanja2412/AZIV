USE Chinook;

--Prvih 10 najprodavanijih pesama (TOP N)
SELECT TOP 10 t.TrackId, t.Name AS Track, ar.Name AS Artist, SUM(il.Quantity)  AS UnitsSold, SUM(il.UnitPrice * il.Quantity) AS Revenue
FROM InvoiceLine il
JOIN Track  t  ON t.TrackId  = il.TrackId
JOIN Album  al ON al.AlbumId = t.AlbumId
JOIN Artist ar ON ar.ArtistId = al.ArtistId
GROUP BY t.TrackId, t.Name, ar.Name
ORDER BY Revenue DESC, UnitsSold DESC, t.Name;

--Prihod po zanru (INNER JOIN)
SELECT g.Name AS Genre, COUNT(DISTINCT t.TrackId) AS TracksSold, SUM(il.Quantity) AS UnitsSold, SUM(il.UnitPrice * il.Quantity) AS Revenue
FROM Genre g
INNER JOIN Track t ON t.GenreId = g.GenreId
INNER JOIN InvoiceLine il ON il.TrackId = t.TrackId
GROUP BY g.Name
ORDER BY Revenue DESC;
--Pesme koje nikada nisu prodate (LEFT JOIN)
SELECT t.TrackId, t.Name AS Track, ar.Name AS Artist
FROM Track t
LEFT JOIN InvoiceLine il ON il.TrackId = t.TrackId
LEFT JOIN Album al ON al.AlbumId = t.AlbumId
LEFT JOIN Artist ar ON ar.ArtistId = al.ArtistId
WHERE il.InvoiceLineId IS NULL
ORDER BY ar.Name, t.Name;

--Racuni iz 2024 za kupce iz USA ili Kanade
SELECT i.InvoiceId, CAST(i.InvoiceDate AS date) AS InvoiceDate, c.FirstName + ' ' + c.LastName AS Customer, i.BillingCountry, i.Total
FROM Invoice i JOIN Customer c ON c.CustomerId = i.CustomerId
WHERE YEAR(i.InvoiceDate) = 2024 AND i.BillingCountry IN ('USA', 'Canada')

--Ukupan iznos racuna i prosecna vrednost po drzavama
SELECT BillingCountry, SUM(Total) AS SumTotal, CAST(AVG(Total) AS DECIMAL(6,2)) AS Avarage
FROM Invoice
GROUP BY BillingCountry
ORDER BY SumTotal DESC;

--Medijana vrednosti racuna po drzavama
SELECT DISTINCT BillingCountry, CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Total) OVER (PARTITION BY BillingCountry) AS DECIMAL(6,2)) AS MedianInvoice
FROM Invoice
ORDER BY MedianInvoice DESC;
--Najveca vrednost racuna u bazi (Modus)
SELECT TOP 1 WITH TIES Total, COUNT(*) AS Frequency
FROM Invoice
GROUP BY Total
ORDER BY COUNT(*) DESC;

--Hijerarhija po vremenu: Godina, Kvartal i Mesec
SELECT YEAR(InvoiceDate) AS Y, DATEPART(QUARTER, InvoiceDate) AS Q, DATEPART(MONTH, InvoiceDate) AS M, SUM(Total) AS Revenue
FROM Invoice
GROUP BY ROLLUP (YEAR(InvoiceDate), DATEPART(QUARTER, InvoiceDate), DATEPART(MONTH, InvoiceDate))
ORDER BY GROUPING(YEAR(InvoiceDate)), Y, GROUPING(DATEPART(QUARTER, InvoiceDate)), Q,  GROUPING(DATEPART(MONTH, InvoiceDate)), M;

--Rang i udeo svake drzave u ukupnom prihodu
SELECT BillingCountry, SUM(Total) AS Revenue, 
    CAST(100.0 * SUM(Total) / SUM(SUM(Total)) OVER () AS DECIMAL(5,2)) AS PctOfTotal,
    DENSE_RANK() OVER (ORDER BY SUM(Total) DESC) AS RevenueRank
FROM Invoice
GROUP BY BillingCountry
ORDER BY Revenue DESC;

--Prosecan i ukupan prihod za mesec i dva koja mu prethode
WITH Monthly AS (
    SELECT YEAR(InvoiceDate) as Y, MONTH(InvoiceDate) AS M, SUM(Total) AS Revenue
    FROM Invoice
    GROUP BY YEAR(InvoiceDate), MONTH(InvoiceDate)
)
SELECT Y, M, Revenue,
    CAST(AVG(Revenue) OVER (ORDER BY Y, M ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS DECIMAL(8,2)) AS MovingAvg3M,
    CAST(SUM(Revenue) OVER (ORDER BY Y, M ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS DECIMAL(8,2)) AS Sum3M
FROM Monthly
ORDER BY Y, M;

--Prihod po drzavama i godini
--Pre PIVOT-a:
SELECT BillingCountry, YEAR(InvoiceDate) AS Y, SUM(Total) AS Revenue
FROM Invoice
GROUP BY BillingCountry, YEAR(InvoiceDate)
ORDER BY BillingCountry, Y;
--Posle PIVOT-a:
SELECT BillingCountry, ISNULL([2021], 0) AS [2021], ISNULL([2022], 0) AS [2022], ISNULL([2023], 0) AS [2023], ISNULL([2024], 0) AS [2024], ISNULL([2025], 0) AS [2025]
FROM (
    SELECT BillingCountry, YEAR(InvoiceDate) AS Y, Total

    FROM Invoice
) AS src
PIVOT (
    SUM(Total)
    FOR Y IN ([2021], [2022], [2023], [2024], [2025])
) AS pvt
ORDER BY BillingCountry;

--VIEW (Rang i udeo svake drzave u ukupnom prihodu)
DROP VIEW IF EXISTS vw_UdeoUPrihoduPoDrzavi;
GO
CREATE VIEW vw_UdeoUPrihoduPoDrzavi AS
SELECT BillingCountry, SUM(Total) AS Revenue, COUNT(*) AS CountInvoices,
       CAST(100.0 * SUM(Total) / SUM(SUM(Total)) OVER () AS DECIMAL(5,2)) AS PctOfTotal,
       RANK() OVER (ORDER BY SUM(Total) DESC) AS RevenueRank
FROM Invoice
GROUP BY BillingCountry;
GO

SELECT * FROM vw_UdeoUPrihoduPoDrzavi ORDER BY RevenueRank;

DROP TABLE IF EXISTS tbl_UdeoUPrihoduPoDrzavi;
SELECT * INTO tbl_UdeoUPrihoduPoDrzavi FROM vw_UdeoUPrihoduPoDrzavi;

SELECT * FROM tbl_UdeoUPrihoduPoDrzavi ORDER BY RevenueRank;