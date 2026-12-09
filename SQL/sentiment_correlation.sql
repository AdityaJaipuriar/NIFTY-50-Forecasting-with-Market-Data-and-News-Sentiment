USE nifty_project;

CREATE TABLE daily_sentiment (
    `Date` DATE NOT NULL PRIMARY KEY,
    sent_mean DECIMAL(12,8),
    sent_std DECIMAL(12,8),
    pos_mean DECIMAL(12,8),
    neg_mean DECIMAL(12,8),
    neu_mean DECIMAL(12,8),
    news_count INT,
    daily_sentiment VARCHAR(20)
);

SELECT COUNT(*) AS rows_loaded,
       MIN(`Date`) AS first_date,
       MAX(`Date`) AS last_date
FROM daily_sentiment;

USE nifty_project;

CREATE OR REPLACE VIEW sentiment_correlation AS
WITH nifty_sessions AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY `date`) AS session_num,
        `date`,
        `close`,
        LAG(`close`) OVER (ORDER BY `date`) AS previous_close
    FROM nifty50
),
nifty_returns AS (
    SELECT
        session_num,
        `date`,
        CASE
            WHEN previous_close IS NULL OR previous_close = 0 THEN NULL
            ELSE ((`close` / previous_close) - 1) * 100
        END AS nifty_return_pct
    FROM nifty_sessions
),
sentiment_on_market_dates AS (
    SELECT
        n.session_num,
        n.`date` AS sentiment_date,
        s.sent_mean AS sentiment_score
    FROM nifty_sessions n
    INNER JOIN daily_sentiment s
        ON s.`Date` = n.`date`
    WHERE s.sent_mean IS NOT NULL
),
lag_offsets AS (
    SELECT 0 AS lag_sessions
    UNION ALL SELECT 1
    UNION ALL SELECT 2
    UNION ALL SELECT 3
),
paired_values AS (
    SELECT
        s.sentiment_date,
        l.lag_sessions,
        s.sentiment_score,
        r.`date` AS return_date,
        r.nifty_return_pct AS subsequent_nifty_return_pct
    FROM sentiment_on_market_dates s
    CROSS JOIN lag_offsets l
    INNER JOIN nifty_returns r
        ON r.session_num = s.session_num + l.lag_sessions + 1
    WHERE r.nifty_return_pct IS NOT NULL
),
correlation_sums AS (
    SELECT
        lag_sessions,
        COUNT(*) AS pair_count,
        SUM(sentiment_score) AS sum_x,
        SUM(subsequent_nifty_return_pct) AS sum_y,
        SUM(sentiment_score * sentiment_score) AS sum_x_squared,
        SUM(subsequent_nifty_return_pct * subsequent_nifty_return_pct) AS sum_y_squared,
        SUM(sentiment_score * subsequent_nifty_return_pct) AS sum_xy
    FROM paired_values
    GROUP BY lag_sessions
),
correlations AS (
    SELECT
        lag_sessions,
        CASE
            WHEN pair_count < 2 THEN NULL
            WHEN (pair_count * sum_x_squared - sum_x * sum_x) <= 0 THEN NULL
            WHEN (pair_count * sum_y_squared - sum_y * sum_y) <= 0 THEN NULL
            ELSE
                (pair_count * sum_xy - sum_x * sum_y)
                /
                SQRT(
                    (pair_count * sum_x_squared - sum_x * sum_x)
                    *
                    (pair_count * sum_y_squared - sum_y * sum_y)
                )
        END AS correlation
    FROM correlation_sums
)
SELECT
    p.sentiment_date AS `date`,
    p.lag_sessions,
    p.sentiment_score,
    p.return_date,
    p.subsequent_nifty_return_pct,
    c.correlation AS correlation_for_lag
FROM paired_values p
INNER JOIN correlations c
    ON c.lag_sessions = p.lag_sessions;
    
SELECT
    lag_sessions,
    COUNT(*) AS paired_sessions,
    MAX(correlation_for_lag) AS correlation
FROM sentiment_correlation
GROUP BY lag_sessions
ORDER BY lag_sessions;

SELECT *
FROM sentiment_correlation
ORDER BY `date`, lag_sessions;