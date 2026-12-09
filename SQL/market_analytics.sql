-- MARKET ANALYTICS
USE nifty_project;

CREATE OR REPLACE VIEW market_analytics AS
WITH prices_with_previous AS (
    SELECT
        `date`,
        `close`,
        LAG(`close`) OVER (ORDER BY `date`) AS previous_close
    FROM nifty50
),
daily_metrics AS (
    SELECT
        `date`,
        `close`,
        CASE
            WHEN previous_close IS NULL OR previous_close = 0 THEN NULL
            ELSE ((`close` / previous_close) - 1) * 100
        END AS daily_returns_pct,
        AVG(`close`) OVER (
            ORDER BY `date`
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) AS moving_average_7_session,
        AVG(`close`) OVER (
            ORDER BY `date`
            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
        ) AS moving_average_30_session
    FROM prices_with_previous
)
SELECT
    `date`,
    `close` AS nifty50_close,
    daily_returns_pct,
    moving_average_7_session,
    moving_average_30_session,
    CASE
        WHEN daily_returns_pct IS NULL THEN NULL
        ELSE RANK() OVER (ORDER BY daily_returns_pct ASC)
    END AS decline_rank
FROM daily_metrics;

SELECT *
FROM market_analytics
ORDER BY `date`
LIMIT 10;

SELECT
    `date`,
    nifty50_close,
    daily_returns_pct,
    moving_average_7_session,
    moving_average_30_session,
    decline_rank
FROM market_analytics
ORDER BY `date`;