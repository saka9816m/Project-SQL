CREATE DATABASE Customer_transaction;

UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE Customers MODIFY AGE INT NULL;

SELECT * FROM Customers;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_info.xlsx.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


#1 Список клиентов с непрерывной историей за год

SELECT 
    t.ID_client,
    AVG(t.Sum_payment) AS avg_check_total,
    SUM(t.Sum_payment) / 12 AS avg_monthly_spend,
    COUNT(*) AS total_operations
FROM customer_transaction.transactions t
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(t.date_new, '%Y-%m')) = 12;


#2 Анализ в разрезе месяцев

WITH MonthlyStats AS (
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        SUM(t.Sum_payment) AS monthly_sum,
        COUNT(*) AS monthly_ops,
        COUNT(DISTINCT t.ID_client) AS active_clients
    FROM customer_transaction.transactions t
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY 1
),
Yearly AS (
    SELECT SUM(monthly_sum) as yr_sum, SUM(monthly_ops) as yr_ops FROM MonthlyStats
)
SELECT 
    m.month,
    m.monthly_sum / m.monthly_ops AS avg_check,
    m.monthly_ops / m.active_clients AS avg_ops_qty,
    m.active_clients,
    m.monthly_ops / y.yr_ops AS ops_share,
    m.monthly_sum / y.yr_sum AS sum_share
FROM MonthlyStats m, Yearly y;

#Соотношение по полу и долям затрат:
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    COALESCE(c.Gender, 'NA') AS Gender,
    COUNT(*) / SUM(COUNT(*)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) * 100 AS gender_percent,
    SUM(t.Sum_payment) / SUM(SUM(t.Sum_payment)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) * 100 AS spend_share_percent
FROM customer_transaction.transactions t
LEFT JOIN customer_transaction.customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY 1, 2;


#3 Возрастные группы (шаг 10 лет)

SELECT 
    CASE 
        WHEN c.Age IS NULL THEN 'Unknown'
        ELSE CONCAT(FLOOR(c.Age/10)*10, '-', FLOOR(c.Age/10)*10 + 9)
    END AS age_group,
    SUM(t.Sum_payment) AS total_sum,
    COUNT(*) AS total_ops,
    SUM(t.Sum_payment) / 4 AS avg_quarter_sum,
    SUM(t.Sum_payment) / (SELECT SUM(Sum_payment) FROM customer_transaction.transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01') * 100 AS sum_share_pct
FROM customer_transaction.transactions t
LEFT JOIN customer_transaction.customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY age_group;
