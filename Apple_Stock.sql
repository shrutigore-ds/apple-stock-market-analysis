CREATE DATABASE apple_stock_analysis;


USE apple_stock_analysis;

CREATE TABLE apple_stock_prices (
    Date VARCHAR(20),
    open DECIMAL(12,6),
    high DECIMAL(12,6),
    low DECIMAL(12,6),
    close DECIMAL(12,6),
    adjclose DECIMAL(12,6),
    volume BIGINT,
    ticker VARCHAR(10)
);

SELECT COUNT(*) AS total_records
FROM apple_stock_prices;

SELECT *
FROM apple_stock_prices
LIMIT 10;

SELECT MIN(Date), MAX(Date)
FROM apple_stock_prices;

SELECT COUNT(*) AS total_records
FROM apple_stock_prices;

SELECT 
    MIN(Date) AS first_date,
    MAX(Date) AS last_date
FROM apple_stock_prices;

SELECT *
FROM apple_stock_prices
LIMIT 10;

SELECT MIN(Date), MAX(Date)
FROM apple_stock_prices;

USE apple_stock_analysis;

UPDATE apple_stock_prices
SET trade_date = STR_TO_DATE(Date, '%m/%d/%Y');

SELECT
    MIN(trade_date) AS first_trading_date,
    MAX(trade_date) AS last_trading_date
FROM apple_stock_prices;

SELECT COUNT(*) AS invalid_dates
FROM apple_stock_prices
WHERE trade_date IS NULL;

SELECT
    SUM(open IS NULL) AS missing_open,
    SUM(high IS NULL) AS missing_high,
    SUM(low IS NULL) AS missing_low,
    SUM(close IS NULL) AS missing_close
FROM apple_stock_prices;

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT trade_date) AS unique_trading_dates
FROM apple_stock_prices;

SELECT
    trade_date,
    ticker,
    COUNT(*) AS record_count
FROM apple_stock_prices
GROUP BY trade_date, ticker
HAVING COUNT(*) > 1;

SELECT
    trade_date,
    close,
    LAG(close) OVER (
        ORDER BY trade_date
    ) AS previous_close
FROM apple_stock_prices
ORDER BY trade_date
LIMIT 15;

SELECT
    trade_date,
    close,
    LAG(close) OVER (
        ORDER BY trade_date
    ) AS previous_close,
    ROUND(
        (
            close - LAG(close) OVER (ORDER BY trade_date)
        ) /
        LAG(close) OVER (ORDER BY trade_date) * 100,
        2
    ) AS daily_return_pct
FROM apple_stock_prices
ORDER BY trade_date
LIMIT 15;

WITH daily_returns AS (
    SELECT
        trade_date,
        close,
        (close - LAG(close) OVER (
            ORDER BY trade_date
        )) /
        LAG(close) OVER (
            ORDER BY trade_date
        ) * 100 AS daily_return
    FROM apple_stock_prices
)
SELECT
    ROUND(AVG(daily_return), 4) AS avg_daily_return,
    ROUND(MAX(daily_return), 2) AS highest_daily_return,
    ROUND(MIN(daily_return), 2) AS lowest_daily_return
FROM daily_returns;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
)
SELECT
    trading_year,
    ROUND(MAX(first_close), 2) AS first_close,
    ROUND(MAX(last_close), 2) AS last_close,
    ROUND(
        (MAX(last_close) - MAX(first_close))
        / MAX(first_close) * 100, 2
    ) AS yearly_return_pct
FROM yearly_prices
GROUP BY trading_year
ORDER BY trading_year;

WITH yearly_returns AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT
        trading_year,
        ROUND(
            (MAX(last_close) - MAX(first_close))
            / MAX(first_close) * 100, 2
        ) AS yearly_return_pct
    FROM yearly_returns
    GROUP BY trading_year
)
SELECT *
FROM annual_summary
ORDER BY yearly_return_pct DESC
LIMIT 10;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT
        trading_year,
        ROUND(
            (MAX(last_close) - MAX(first_close))
            / MAX(first_close) * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
    GROUP BY trading_year
)
SELECT *
FROM annual_summary
ORDER BY yearly_return_pct ASC
LIMIT 10;

SELECT
    ROUND(AVG(volume), 0) AS avg_daily_volume,
    MAX(volume) AS highest_volume,
    MIN(volume) AS lowest_volume
FROM apple_stock_prices;

SELECT
    trade_date,
    close,
    volume
FROM apple_stock_prices
ORDER BY volume DESC
LIMIT 10;

SELECT
    trade_date,
    open,
    high,
    low,
    close,
    volume
FROM apple_stock_prices
WHERE volume = 0
ORDER BY trade_date;

SELECT COUNT(*) AS zero_volume_records
FROM apple_stock_prices
WHERE volume = 0;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
)
SELECT
    trading_year,
    trading_month,
    ROUND(
        (MAX(last_close) - MAX(first_close))
        / MAX(first_close) * 100, 2
    ) AS monthly_return_pct
FROM monthly_prices
GROUP BY trading_year, trading_month
ORDER BY trading_year, trading_month;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT
        trading_year,
        trading_month,
        ROUND(
            (MAX(last_close) - MAX(first_close))
            / MAX(first_close) * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
    GROUP BY trading_year, trading_month
)
SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct ASC
LIMIT 10;


SELECT
    trade_date,
    close,

    ROUND(AVG(close) OVER (
        ORDER BY trade_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 4) AS ma_7,

    ROUND(AVG(close) OVER (
        ORDER BY trade_date
        ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
    ), 4) AS ma_30

FROM apple_stock_prices
ORDER BY trade_date
LIMIT 50;

USE apple_stock_analysis;

WITH daily_returns AS (
    SELECT
        trade_date,
        close,
        (
            close - LAG(close) OVER (
                ORDER BY trade_date
            )
        ) /
        LAG(close) OVER (
            ORDER BY trade_date
        ) * 100 AS daily_return_pct
    FROM apple_stock_prices
)
SELECT
    ROUND(AVG(daily_return_pct), 4) AS avg_daily_return,
    ROUND(STDDEV_SAMP(daily_return_pct), 4) AS daily_volatility
FROM daily_returns;

WITH daily_returns AS (
    SELECT
        trade_date,
        (close - LAG(close) OVER (ORDER BY trade_date))
        / LAG(close) OVER (ORDER BY trade_date) AS daily_return
    FROM apple_stock_prices
)
SELECT
    ROUND(
        STDDEV_SAMP(daily_return) * SQRT(252) * 100,
        2
    ) AS annualized_volatility_pct
FROM daily_returns;

WITH running_prices AS (
    SELECT
        trade_date,
        close,
        MAX(close) OVER (
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS highest_price
    FROM apple_stock_prices
),
drawdowns AS (
    SELECT
        trade_date,
        close,
        highest_price,
        (close - highest_price) / highest_price * 100
            AS drawdown_pct
    FROM running_prices
)
SELECT
    ROUND(MIN(drawdown_pct), 2) AS maximum_drawdown_pct
FROM drawdowns;

WITH daily_returns AS (
    SELECT
        (close - LAG(close) OVER (ORDER BY trade_date))
        / LAG(close) OVER (ORDER BY trade_date) AS daily_return
    FROM apple_stock_prices
)
SELECT
    ROUND(
        AVG(daily_return) / STDDEV_SAMP(daily_return)
        * SQRT(252),
        2
    ) AS sharpe_ratio
FROM daily_returns
WHERE daily_return IS NOT NULL;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND((last_close - first_close) / first_close * 100, 2)
            AS monthly_return_pct
    FROM monthly_prices
)
SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct DESC
LIMIT 10;

SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct ASC
LIMIT 10;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)
SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct ASC
LIMIT 10;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT DISTINCT
        trading_year,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
)
SELECT *
FROM annual_summary
ORDER BY yearly_return_pct DESC;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT DISTINCT
        trading_year,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
)
SELECT
    MIN(yearly_return_pct) AS worst_yearly_return,
    MAX(yearly_return_pct) AS best_yearly_return,
    ROUND(AVG(yearly_return_pct), 2) AS average_yearly_return
FROM annual_summary;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT DISTINCT
        trading_year,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
)
SELECT
    MIN(yearly_return_pct) AS worst_yearly_return,
    MAX(yearly_return_pct) AS best_yearly_return,
    ROUND(AVG(yearly_return_pct), 2) AS average_yearly_return
FROM annual_summary;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT DISTINCT
        trading_year,
        ROUND((last_close - first_close) / first_close * 100, 2)
            AS yearly_return_pct
    FROM yearly_prices
)
SELECT *
FROM annual_summary
WHERE yearly_return_pct = (
    SELECT MAX(yearly_return_pct) FROM annual_summary
)
OR yearly_return_pct = (
    SELECT MIN(yearly_return_pct) FROM annual_summary
);

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,
        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
annual_summary AS (
    SELECT DISTINCT
        trading_year,
        ROUND((last_close - first_close) / first_close * 100, 2)
            AS yearly_return_pct
    FROM yearly_prices
)
SELECT
    COUNT(*) AS total_years,
    SUM(CASE WHEN yearly_return_pct > 0 THEN 1 ELSE 0 END) AS positive_years,
    SUM(CASE WHEN yearly_return_pct < 0 THEN 1 ELSE 0 END) AS negative_years,
    SUM(CASE WHEN yearly_return_pct = 0 THEN 1 ELSE 0 END) AS zero_return_years
FROM annual_summary;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close

    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)
SELECT
    COUNT(*) AS total_months,
    SUM(CASE WHEN monthly_return_pct > 0 THEN 1 ELSE 0 END)
        AS positive_months,
    SUM(CASE WHEN monthly_return_pct < 0 THEN 1 ELSE 0 END)
        AS negative_months,
    SUM(CASE WHEN monthly_return_pct = 0 THEN 1 ELSE 0 END)
        AS zero_return_months
FROM monthly_returns;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)
SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct DESC
LIMIT 5;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close
    FROM apple_stock_prices
),
monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)
SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct DESC
LIMIT 5;

SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct ASC
LIMIT 5;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close

    FROM apple_stock_prices
),

monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)

SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct ASC
LIMIT 5;

WITH monthly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        MONTH(trade_date) AS trading_month,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date), MONTH(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close

    FROM apple_stock_prices
),

monthly_returns AS (
    SELECT DISTINCT
        trading_year,
        trading_month,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS monthly_return_pct
    FROM monthly_prices
)

SELECT *
FROM monthly_returns
ORDER BY monthly_return_pct DESC
LIMIT 5;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close

    FROM apple_stock_prices
),

annual_returns AS (
    SELECT DISTINCT
        trading_year,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
)

SELECT *
FROM annual_returns
ORDER BY trading_year;

WITH yearly_prices AS (
    SELECT
        YEAR(trade_date) AS trading_year,

        FIRST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
        ) AS first_close,

        LAST_VALUE(close) OVER (
            PARTITION BY YEAR(trade_date)
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
        ) AS last_close

    FROM apple_stock_prices
),

annual_returns AS (
    SELECT DISTINCT
        trading_year,
        ROUND(
            (last_close - first_close) / first_close * 100, 2
        ) AS yearly_return_pct
    FROM yearly_prices
)

SELECT *
FROM annual_returns
WHERE yearly_return_pct = (
    SELECT MAX(yearly_return_pct) FROM annual_returns
)
OR yearly_return_pct = (
    SELECT MIN(yearly_return_pct) FROM annual_returns
);

WITH daily_returns AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        (close - LAG(close) OVER (
            ORDER BY trade_date
        )) /
        LAG(close) OVER (
            ORDER BY trade_date
        ) AS daily_return
    FROM apple_stock_prices
)

SELECT
    trading_year,
    ROUND(
        STDDEV_SAMP(daily_return) * SQRT(252) * 100,
        2
    ) AS annualized_volatility_pct
FROM daily_returns
WHERE daily_return IS NOT NULL
GROUP BY trading_year
ORDER BY trading_year;

WITH daily_returns AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        (close - LAG(close) OVER (ORDER BY trade_date))
        / LAG(close) OVER (ORDER BY trade_date) AS daily_return
    FROM apple_stock_prices
),

yearly_volatility AS (
    SELECT
        trading_year,
        ROUND(STDDEV_SAMP(daily_return) * SQRT(252) * 100, 2)
            AS annualized_volatility_pct
    FROM daily_returns
    WHERE daily_return IS NOT NULL
    GROUP BY trading_year
)

SELECT *
FROM yearly_volatility
WHERE annualized_volatility_pct = (
    SELECT MAX(annualized_volatility_pct) FROM yearly_volatility
)
OR annualized_volatility_pct = (
    SELECT MIN(annualized_volatility_pct) FROM yearly_volatility
);

WITH daily_returns AS (
    SELECT
        (close - LAG(close) OVER (ORDER BY trade_date))
        / LAG(close) OVER (ORDER BY trade_date) AS daily_return
    FROM apple_stock_prices
),
return_metrics AS (
    SELECT
        AVG(daily_return) AS avg_daily_return,
        STDDEV_SAMP(daily_return) AS daily_volatility
    FROM daily_returns
    WHERE daily_return IS NOT NULL
)
SELECT
    ROUND(avg_daily_return * 252 * 100, 2)
        AS annualized_return_pct,
    ROUND(daily_volatility * SQRT(252) * 100, 2)
        AS annualized_volatility_pct,
    ROUND(
        (avg_daily_return / daily_volatility) * SQRT(252), 2
    ) AS sharpe_ratio
FROM return_metrics;

WITH running_prices AS (
    SELECT
        trade_date,
        close,
        MAX(close) OVER (
            ORDER BY trade_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_peak
    FROM apple_stock_prices
),
drawdowns AS (
    SELECT
        trade_date,
        ROUND(
            (close - running_peak) / running_peak * 100, 2
        ) AS drawdown_pct
    FROM running_prices
)
SELECT
    trade_date,
    drawdown_pct
FROM drawdowns
ORDER BY drawdown_pct ASC
LIMIT 1;

WITH daily_returns AS (
    SELECT
        YEAR(trade_date) AS trading_year,
        (close - LAG(close) OVER (ORDER BY trade_date))
        / LAG(close) OVER (ORDER BY trade_date) AS daily_return
    FROM apple_stock_prices
),
yearly_metrics AS (
    SELECT
        trading_year,
        ROUND(AVG(daily_return) * 252 * 100, 2)
            AS annualized_return_pct,
        ROUND(STDDEV_SAMP(daily_return) * SQRT(252) * 100, 2)
            AS annualized_volatility_pct
    FROM daily_returns
    WHERE daily_return IS NOT NULL
    GROUP BY trading_year
)
SELECT *
FROM yearly_metrics
ORDER BY trading_year;