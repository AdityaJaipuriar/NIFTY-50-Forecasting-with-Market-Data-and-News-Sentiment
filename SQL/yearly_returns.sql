-- Yearly Returns
USE nifty_project;

CREATE OR REPLACE VIEW yearly_returns AS
WITH yearly_prices AS (
    SELECT
        YEAR(`date`) AS `year`,
        `date`,
        `close`,
        FIRST_VALUE(`close`) OVER (
            PARTITION BY YEAR(`date`)
            ORDER BY `date`
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS first_close,
        LAST_VALUE(`close`) OVER (
            PARTITION BY YEAR(`date`)
            ORDER BY `date`
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS last_close,
        MAX(`close`) OVER (
            PARTITION BY YEAR(`date`)
            ORDER BY `date`
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_peak
    FROM nifty50
),
daily_drawdowns AS (
    SELECT
        `year`,
        `date`,
        first_close,
        last_close,
        ((`close` / running_peak) - 1) * 100 AS drawdown_pct
    FROM yearly_prices
)
SELECT
    `year`,
    ((MAX(last_close) / MAX(first_close)) - 1) * 100 AS yearly_return_pct,
    MIN(drawdown_pct) AS maximum_drawdown_pct
FROM daily_drawdowns
GROUP BY `year`;

SELECT *
FROM yearly_returns
ORDER BY `year`;