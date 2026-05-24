1. Which bank had the highest average NIM over 5 years?
SELECT
		b.Bank_Name,
		AVG(Net_Interest_Margin_NIM) AS Average_NIM
FROM Financials f
JOIN Banks b
ON b.Bank_Id = f.Bank_Id
GROUP BY b.Bank_Name
ORDER BY Average_NIM DESC

2.Which bank improved its Gross NPA the most from FY2020 to FY2024?
SELECT
	b.Bank_Name,
	MAX(CASE WHEN Fiscal_Year = '2021' THEN Gross_NPA END) - 
	MAX(CASE WHEN Fiscal_Year = '2024' THEN Gross_NPA END) 
	AS Gross_NPA_Improved
FROM Financials f
JOIN Banks b
ON f.Bank_Id = b.Bank_Id
GROUP BY b.Bank_Name
ORDER BY Gross_NPA_Improved DESC

3.Rank banks by ROE for each year
SELECT 
	DENSE_RANK() OVER(PARTITION BY f.Fiscal_Year ORDER BY f.Return_on_Equity DESC) AS Rank_Based_on_ROE,
	f.Fiscal_Year,
	b.Bank_Name,
	f.Return_on_Equity
FROM Financials f
JOIN Banks b
ON f.Bank_Id = b.Bank_Id

4.Which bank consistently maintained CASA ratio above 40%?
SELECT
  b.Bank_Name,
  COUNT(*) as Years_CASA_Above_40
FROM financials f
JOIN banks b 
ON f.bank_id = b.bank_id
WHERE f.casa_ratio > 40
GROUP BY b.bank_name
ORDER BY Years_CASA_Above_40 DESC;

5.Year on Year NII growth for each bank
WITH CTE_YOY_Growth AS
	(SELECT
		b.Bank_Name,
		f.Fiscal_Year,
		f.Net_Interest_Income,
		LAG(f.Net_Interest_Income) 
		OVER
			(
			 PARTITION BY b.Bank_Name 
			 ORDER BY f.Fiscal_Year
			) AS Previous_year_NII,
		CAST((
			(
				f.Net_Interest_Income - 
				LAG(f.Net_Interest_Income) 
				OVER
					(
					 PARTITION BY b.Bank_Name 
					 ORDER BY f.Fiscal_Year
					)
			)/
				LAG(f.Net_Interest_Income) 
				OVER
					(
					 PARTITION BY b.Bank_Name 
					 ORDER BY f.Fiscal_Year
					)
		)*100 AS DECIMAL (4,2))
		AS Year_On_Year_Growth
	FROM financials f
	JOIN banks b 
	ON f.bank_id = b.bank_id)
SELECT
	Bank_Name,
	Fiscal_Year,
	Net_Interest_Income,
	CASE
		WHEN Previous_year_NII IS NULL THEN 'No Previous Data' 
		ELSE CAST(Previous_year_NII AS CHAR)
	END 
	AS Previous_Year_NII,
	CASE
		WHEN Year_On_Year_Growth IS NULL THEN 'No Previous Data'
		ELSE CAST(Year_On_Year_Growth AS CHAR)
	END
	AS Year_on_year_growth
FROM CTE_YOY_Growth

6.Banks where loan growth exceeded 15% AND NPA improved simultaneously
SELECT
	b.Bank_Name,
	f.Fiscal_Year,
	f.Loan_Growth,
	f.Gross_NPA,
	(SELECT 
		f2.Gross_NPA
	 FROM Financials f2
	 WHERE f2.Bank_Id = f.Bank_Id
	 AND f2.Fiscal_Year = f.Fiscal_Year - 1) AS Previous_year_Gross_NPA
FROM Financials f
JOIN Banks b 
ON f.Bank_Id = b.Bank_Id
WHERE Loan_Growth > 15
AND ((SELECT 
		f2.Gross_NPA
	 FROM Financials f2
	 WHERE f2.Bank_Id = f.Bank_Id
	 AND f2.Fiscal_Year = f.Fiscal_Year - 1) - Gross_NPA) > 0
ORDER BY b.Bank_Name, f.Fiscal_Year ASC

7.Is each bank's average ROA above or below the sector average?
WITH CTE_ROA_Check AS
(SELECT
	b.Bank_Name,
	CAST(AVG(Return_on_Assets)AS DECIMAL (3,2)) AS Average_ROA
FROM financials f
JOIN banks b 
ON f.bank_id = b.bank_id
GROUP BY b.Bank_Name)

SELECT 
	*,
	CASE WHEN Average_ROA > (SELECT 
						CAST(AVG(Return_on_Assets)AS DECIMAL (3,2))
					 FROM financials f
					 JOIN banks b 
					 ON f.bank_id = b.bank_id) 
		 THEN 'Above Sector Average' 
		 ELSE 'Below Sector Average'
	END AS Bank_ROA_Vs_Sector_ROA
FROM CTE_ROA_Check 

8.Which year saw the worst NPA across all banks?
SELECT
	f.Fiscal_Year,
	AVG(Gross_NPA) AS Sectoral_Avg_Gross_NPA,
	MAX(Gross_NPA) AS Sectoral_Max_Gross_NPA,
	MIN(Gross_NPA) AS Sectoral_Min_Gross_NPA
FROM Financials f
JOIN Banks b 
ON f.Bank_Id = b.Bank_Id
GROUP BY f.Fiscal_Year
ORDER BY Sectoral_Avg_Gross_NPA DESC

9.CASA and NIM relationship
SELECT
	b.Bank_Name,
	AVG(CASA_Ratio) AS Average_CASA_Ratio,
	CASE WHEN AVG(CASA_Ratio) > 45 THEN 'High'
		 ELSE 'Low'
	END CASA_Ratio_Classification,
	AVG(Net_Interest_Margin_NIM) AS Average_NIM,
	CASE WHEN AVG(Net_Interest_Margin_NIM) > 4 THEN 'High'
		 WHEN AVG(Net_Interest_Margin_NIM) BETWEEN 2.5 AND 4 THEN 'Medium'
		 ELSE 'Low'
	END AS NIM_Classification
FROM Financials f
JOIN Banks b 
ON f.Bank_Id = b.Bank_Id
GROUP BY b.Bank_Name
ORDER BY Average_CASA_Ratio DESC

10.Composite Bank Health Score
SELECT
	b.Bank_Name,

	AVG(CASA_Ratio) AS Average_CASA_Ratio,
	CASE WHEN AVG(CASA_Ratio) > 45 THEN 'High'
		 ELSE 'Low'
	END CASA_Ratio_Classification,

	AVG(Net_NPA) AS Average_Net_NPA,
	CASE WHEN AVG(Net_NPA) > 1 THEN 'High'
		 WHEN AVG(Net_NPA) BETWEEN 0.5 AND 1 THEN 'Medium'
		 ELSE 'Low'
	END Net_NPA_Classification,

	AVG(Net_Interest_Margin_NIM) AS Average_NIM,
	CASE WHEN AVG(Net_Interest_Margin_NIM) > 4 THEN 'High'
		 WHEN AVG(Net_Interest_Margin_NIM) BETWEEN 2.5 AND 4 THEN 'Medium'
		 ELSE 'Low'
	END AS NIM_Classification,

	AVG(Return_on_Assets) AS Average_Return_on_Assets,
	CASE WHEN AVG(Return_on_Assets) > 1.5 THEN 'Strong'
		 WHEN AVG(Return_on_Assets) BETWEEN 1 AND 1.5 THEN 'Medium'
		 ELSE 'Low'
	END Return_on_Assets_Classification,

	AVG(Capital_Adequacy_Ratio) AS Average_Capital_Adequacy_Ratio,
	CASE WHEN AVG(Capital_Adequacy_Ratio) >= 18 THEN 'Safe'
		 WHEN AVG(Capital_Adequacy_Ratio) BETWEEN 14 AND 18 THEN 'Probable Risk'
		 ELSE 'Risky'
	END AS Capital_Adequacy_Ratio_Classification
FROM Financials f
JOIN Banks b 
ON f.Bank_Id = b.Bank_Id
GROUP BY b.Bank_Name

-----Alternate Query
SELECT
  b.Bank_Name,
  ROUND(
    CASE WHEN AVG(CASA_Ratio) > 45 THEN 2 ELSE 1 END +
    CASE WHEN AVG(Net_NPA) <= 0.5 THEN 3
         WHEN AVG(Net_NPA) <= 1 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Net_Interest_Margin_NIM) > 4 THEN 3
         WHEN AVG(Net_Interest_Margin_NIM) >= 2.5 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Return_on_Assets) > 1.5 THEN 3
         WHEN AVG(Return_on_Assets) >= 1 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Capital_Adequacy_Ratio) >= 18 THEN 3
         WHEN AVG(Capital_Adequacy_Ratio) >= 14 THEN 2
         ELSE 1 END
  , 0) as camels_score,
  RANK() OVER (ORDER BY (
    CASE WHEN AVG(CASA_Ratio) > 45 THEN 2 ELSE 1 END +
    CASE WHEN AVG(Net_NPA) <= 0.5 THEN 3
         WHEN AVG(Net_NPA) <= 1 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Net_Interest_Margin_NIM) > 4 THEN 3
         WHEN AVG(Net_Interest_Margin_NIM) >= 2.5 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Return_on_Assets) > 1.5 THEN 3
         WHEN AVG(Return_on_Assets) >= 1 THEN 2
         ELSE 1 END +
    CASE WHEN AVG(Capital_Adequacy_Ratio) >= 18 THEN 3
         WHEN AVG(Capital_Adequacy_Ratio) >= 14 THEN 2
         ELSE 1 END
  ) DESC) as camels_rank
FROM Financials f
JOIN Banks b ON f.Bank_Id = b.Bank_Id
GROUP BY b.Bank_Name
ORDER BY camels_score DESC;