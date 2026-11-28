/*
APPLE STOCK MARKET ANALYSIS | MySQL 8.0+
CSV columns: Date, open, high, low, close, adjclose, volume, ticker

WORKFLOW:
1) Run database/table setup.
2) Import the CSV into apple_stock_prices with the Table Data Import Wizard.
3) Run the date conversion section once.
4) Run the analysis queries.

Financial returns and risk metrics use adjclose. Calendar-year/month returns
compare period-end adjusted closes with the PREVIOUS period-end adjusted close.
*/

CREATE DATABASE IF NOT EXISTS apple_stock_analysis;
USE apple_stock_analysis;

-- 01. Staging table matching the CSV.
CREATE TABLE IF NOT EXISTS apple_stock_prices (
    Date VARCHAR(20),
    open DECIMAL(18,6),
    high DECIMAL(18,6),
    low DECIMAL(18,6),
    close DECIMAL(18,6),
    adjclose DECIMAL(18,6),
    volume BIGINT,
    ticker VARCHAR(10)
);

-- IMPORT CSV NOW using MySQL Workbench. Map the eight CSV columns above.
-- Run the following date conversion once, after importing the CSV.
ALTER TABLE apple_stock_prices ADD COLUMN trade_date DATE;
UPDATE apple_stock_prices
SET trade_date = STR_TO_DATE(Date, '%m/%d/%Y');

-- 02. Dataset overview.
SELECT COUNT(*) AS total_records FROM apple_stock_prices;

SELECT MIN(trade_date) AS first_trading_date,
       MAX(trade_date) AS last_trading_date,
       COUNT(DISTINCT trade_date) AS unique_trading_dates
FROM apple_stock_prices;

SELECT * FROM apple_stock_prices ORDER BY trade_date LIMIT 10;

-- 03. Data quality.
SELECT COUNT(*) AS invalid_dates
FROM apple_stock_prices WHERE trade_date IS NULL;

SELECT SUM(open IS NULL) AS missing_open,
       SUM(high IS NULL) AS missing_high,
       SUM(low IS NULL) AS missing_low,
       SUM(close IS NULL) AS missing_close,
       SUM(adjclose IS NULL) AS missing_adjclose,
       SUM(volume IS NULL) AS missing_volume
FROM apple_stock_prices;

SELECT trade_date, ticker, COUNT(*) AS record_count
FROM apple_stock_prices
GROUP BY trade_date, ticker
HAVING COUNT(*) > 1;

SELECT COUNT(*) AS zero_volume_records
FROM apple_stock_prices WHERE volume = 0;

SELECT trade_date, open, high, low, close, adjclose, volume
FROM apple_stock_prices
WHERE volume = 0 ORDER BY trade_date;

-- 04. Daily adjusted returns using LAG().
WITH daily_returns AS (
    SELECT trade_date, ticker, adjclose,
           LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date) AS previous_adjclose
    FROM apple_stock_prices
)
SELECT trade_date, ticker, adjclose, previous_adjclose,
       ROUND((adjclose - previous_adjclose) / NULLIF(previous_adjclose, 0) * 100, 4)
           AS daily_return_pct
FROM daily_returns
ORDER BY trade_date
LIMIT 20;

-- 05. Daily-return summary.
WITH daily_returns AS (
    SELECT ticker,
           (adjclose - LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date))
           / NULLIF(LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date), 0)
           AS daily_return
    FROM apple_stock_prices
)
SELECT COUNT(daily_return) AS return_observations,
       ROUND(AVG(daily_return) * 100, 4) AS average_daily_return_pct,
       ROUND(MAX(daily_return) * 100, 2) AS highest_daily_return_pct,
       ROUND(MIN(daily_return) * 100, 2) AS lowest_daily_return_pct
FROM daily_returns;

-- 06. Calendar-year returns: year-end adjusted close versus prior year-end.
WITH ranked_year_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date) ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
year_ends AS (
    SELECT ticker, trading_year, trade_date AS year_end_date, adjclose AS year_end_adjclose
    FROM ranked_year_ends WHERE rn = 1
),
annual_returns AS (
    SELECT ticker, trading_year, year_end_date, year_end_adjclose,
           LAG(year_end_adjclose) OVER (PARTITION BY ticker ORDER BY trading_year)
               AS previous_year_end_adjclose
    FROM year_ends
)
SELECT trading_year, year_end_date, ROUND(year_end_adjclose, 4) AS year_end_adjclose,
       ROUND((year_end_adjclose - previous_year_end_adjclose)
             / NULLIF(previous_year_end_adjclose, 0) * 100, 2) AS calendar_year_return_pct
FROM annual_returns
ORDER BY trading_year;

-- 07. Top 10 calendar-year returns.
WITH ranked_year_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date) ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
year_ends AS (
    SELECT ticker, trading_year, adjclose AS year_end_adjclose
    FROM ranked_year_ends WHERE rn = 1
),
annual_returns AS (
    SELECT trading_year,
           (year_end_adjclose - LAG(year_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year
           )) / NULLIF(LAG(year_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year
           ), 0) * 100 AS return_pct
    FROM year_ends
)
SELECT trading_year, ROUND(return_pct, 2) AS calendar_year_return_pct
FROM annual_returns WHERE return_pct IS NOT NULL
ORDER BY return_pct DESC LIMIT 10;

-- 08. Bottom 10 calendar-year returns.
WITH ranked_year_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date) ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
year_ends AS (
    SELECT ticker, trading_year, adjclose AS year_end_adjclose
    FROM ranked_year_ends WHERE rn = 1
),
annual_returns AS (
    SELECT trading_year,
           (year_end_adjclose - LAG(year_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year
           )) / NULLIF(LAG(year_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year
           ), 0) * 100 AS return_pct
    FROM year_ends
)
SELECT trading_year, ROUND(return_pct, 2) AS calendar_year_return_pct
FROM annual_returns WHERE return_pct IS NOT NULL
ORDER BY return_pct ASC LIMIT 10;

-- 09. Monthly returns: month-end adjusted close versus previous month-end.
WITH ranked_month_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year,
           MONTH(trade_date) AS trading_month, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date), MONTH(trade_date)
               ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
month_ends AS (
    SELECT ticker, trading_year, trading_month, trade_date AS month_end_date,
           adjclose AS month_end_adjclose
    FROM ranked_month_ends WHERE rn = 1
),
monthly_returns AS (
    SELECT trading_year, trading_month, month_end_date, month_end_adjclose,
           LAG(month_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year, trading_month
           ) AS previous_month_end_adjclose
    FROM month_ends
)
SELECT trading_year, trading_month, month_end_date,
       ROUND((month_end_adjclose - previous_month_end_adjclose)
             / NULLIF(previous_month_end_adjclose, 0) * 100, 2) AS monthly_return_pct
FROM monthly_returns
ORDER BY trading_year, trading_month;

-- 10. Top 5 monthly returns.
WITH ranked_month_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year,
           MONTH(trade_date) AS trading_month, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date), MONTH(trade_date)
               ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
month_ends AS (
    SELECT ticker, trading_year, trading_month, adjclose AS month_end_adjclose
    FROM ranked_month_ends WHERE rn = 1
),
monthly_returns AS (
    SELECT trading_year, trading_month,
           (month_end_adjclose - LAG(month_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year, trading_month
           )) / NULLIF(LAG(month_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year, trading_month
           ), 0) * 100 AS return_pct
    FROM month_ends
)
SELECT trading_year, trading_month, ROUND(return_pct, 2) AS monthly_return_pct
FROM monthly_returns WHERE return_pct IS NOT NULL
ORDER BY return_pct DESC LIMIT 5;

-- 11. Bottom 5 monthly returns.
WITH ranked_month_ends AS (
    SELECT ticker, YEAR(trade_date) AS trading_year,
           MONTH(trade_date) AS trading_month, trade_date, adjclose,
           ROW_NUMBER() OVER (
               PARTITION BY ticker, YEAR(trade_date), MONTH(trade_date)
               ORDER BY trade_date DESC
           ) AS rn
    FROM apple_stock_prices
),
month_ends AS (
    SELECT ticker, trading_year, trading_month, adjclose AS month_end_adjclose
    FROM ranked_month_ends WHERE rn = 1
),
monthly_returns AS (
    SELECT trading_year, trading_month,
           (month_end_adjclose - LAG(month_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year, trading_month
           )) / NULLIF(LAG(month_end_adjclose) OVER (
               PARTITION BY ticker ORDER BY trading_year, trading_month
           ), 0) * 100 AS return_pct
    FROM month_ends
)
SELECT trading_year, trading_month, ROUND(return_pct, 2) AS monthly_return_pct
FROM monthly_returns WHERE return_pct IS NOT NULL
ORDER BY return_pct ASC LIMIT 5;

-- 12. Trading-volume analysis.
SELECT ROUND(AVG(volume), 0) AS average_daily_volume,
       MAX(volume) AS highest_daily_volume,
       MIN(volume) AS lowest_daily_volume
FROM apple_stock_prices;

SELECT trade_date, close, volume
FROM apple_stock_prices ORDER BY volume DESC LIMIT 10;

-- 13. 7-day and 30-day moving averages of adjusted close.
SELECT trade_date, adjclose,
       ROUND(AVG(adjclose) OVER (
           PARTITION BY ticker ORDER BY trade_date
           ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
       ), 4) AS moving_average_7_trading_days,
       ROUND(AVG(adjclose) OVER (
           PARTITION BY ticker ORDER BY trade_date
           ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
       ), 4) AS moving_average_30_trading_days
FROM apple_stock_prices
ORDER BY trade_date
LIMIT 50;

-- 14. Annualized return estimate, annualized volatility, and Sharpe ratio.
-- Assumptions: 252 trading days/year; risk-free rate = 0%.
WITH daily_returns AS (
    SELECT ticker,
           (adjclose - LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date))
           / NULLIF(LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date), 0)
               AS daily_return
    FROM apple_stock_prices
),
metrics AS (
    SELECT AVG(daily_return) AS avg_daily_return,
           STDDEV_SAMP(daily_return) AS daily_volatility
    FROM daily_returns WHERE daily_return IS NOT NULL
)
SELECT ROUND(avg_daily_return * 252 * 100, 2) AS annualized_arithmetic_return_pct,
       ROUND(daily_volatility * SQRT(252) * 100, 2) AS annualized_volatility_pct,
       ROUND(avg_daily_return / NULLIF(daily_volatility, 0) * SQRT(252), 2)
           AS sharpe_ratio_zero_risk_free_rate
FROM metrics;

-- 15. Maximum drawdown using adjusted closing prices.
WITH running_prices AS (
    SELECT ticker, trade_date, adjclose,
           MAX(adjclose) OVER (
               PARTITION BY ticker ORDER BY trade_date
               ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
           ) AS running_peak
    FROM apple_stock_prices
),
drawdowns AS (
    SELECT trade_date, adjclose, running_peak,
           (adjclose - running_peak) / NULLIF(running_peak, 0) * 100 AS drawdown_pct
    FROM running_prices
)
SELECT trade_date AS maximum_drawdown_trough_date,
       ROUND(adjclose, 4) AS adjusted_close_at_trough,
       ROUND(running_peak, 4) AS prior_running_peak,
       ROUND(drawdown_pct, 2) AS maximum_drawdown_pct
FROM drawdowns
ORDER BY drawdown_pct ASC
LIMIT 1;

-- 16. Annualized volatility by year.
WITH daily_returns AS (
    SELECT ticker, YEAR(trade_date) AS trading_year,
           (adjclose - LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date))
           / NULLIF(LAG(adjclose) OVER (PARTITION BY ticker ORDER BY trade_date), 0)
               AS daily_return
    FROM apple_stock_prices
),
yearly_volatility AS (
    SELECT trading_year,
           STDDEV_SAMP(daily_return) * SQRT(252) * 100 AS volatility_pct
    FROM daily_returns
    WHERE daily_return IS NOT NULL
    GROUP BY trading_year
)
SELECT trading_year, ROUND(volatility_pct, 2) AS annualized_volatility_pct
FROM yearly_volatility
ORDER BY trading_year;

-- END
