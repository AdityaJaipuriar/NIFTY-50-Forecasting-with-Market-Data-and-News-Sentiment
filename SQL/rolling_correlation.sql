-- ROLLING CORRELATION
USE nifty_project;
SELECT * FROM nifty50;

CREATE OR REPLACE VIEW rolling_correlation AS
WITH nifty_changes AS (
    SELECT
        `date`,
        `close`,
        LAG(`close`) OVER (ORDER BY `date`) AS previous_close
    FROM nifty50
),
vix_changes AS (
    SELECT
        `date`,
        `close`,
        LAG(`close`) OVER (ORDER BY `date`) AS previous_close
    FROM india_vix
),
aligned_changes AS (
    SELECT
        n.`date`,
        ((n.`close` / n.previous_close) - 1) * 100 AS nifty_returns_pct,
        ((v.`close` / v.previous_close) - 1) * 100 AS india_vix_changes_pct
    FROM nifty_changes n
    INNER JOIN vix_changes v
        ON n.`date` = v.`date`
    WHERE n.previous_close IS NOT NULL
      AND v.previous_close IS NOT NULL
),
rolling_sums AS (
    SELECT
        `date`,
        nifty_returns_pct,
        india_vix_changes_pct,
        COUNT(*) OVER w AS session_count,
        SUM(nifty_returns_pct) OVER w AS sum_x,
        SUM(india_vix_changes_pct) OVER w AS sum_y,
        SUM(nifty_returns_pct * nifty_returns_pct) OVER w AS sum_x_squared,
        SUM(india_vix_changes_pct * india_vix_changes_pct) OVER w AS sum_y_squared,
        SUM(nifty_returns_pct * india_vix_changes_pct) OVER w AS sum_xy
    FROM aligned_changes
    WINDOW w AS (
        ORDER BY `date`
        ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
    )
)
SELECT
    `date`,
    nifty_returns_pct,
    india_vix_changes_pct,
    CASE
        WHEN session_count < 20 THEN NULL
        WHEN (sum_x_squared - (sum_x * sum_x / session_count)) <= 0 THEN NULL
        WHEN (sum_y_squared - (sum_y * sum_y / session_count)) <= 0 THEN NULL
        ELSE
            (sum_xy - (sum_x * sum_y / session_count))
            /
            SQRT(
                (sum_x_squared - (sum_x * sum_x / session_count))
                *
                (sum_y_squared - (sum_y * sum_y / session_count))
            )
    END AS rolling_20_session_correlation
FROM rolling_sums;

SELECT *
FROM rolling_correlation
ORDER BY `date`
LIMIT 25;

SELECT *
FROM rolling_correlation
ORDER BY `date` DESC
LIMIT 10;

SELECT *
FROM rolling_correlation
ORDER BY `date`;
