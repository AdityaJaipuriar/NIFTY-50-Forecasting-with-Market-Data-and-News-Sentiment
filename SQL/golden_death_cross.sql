-- Golden and Death Cross Date
USE nifty_project;
CREATE OR REPLACE VIEW golden_death_cross AS
WITH moving_averages AS (
    SELECT
        `date`,
        `close`,
        AVG(`close`) OVER (
            ORDER BY `date`
            ROWS BETWEEN 49 PRECEDING AND CURRENT ROW
        ) AS moving_average_50,
        AVG(`close`) OVER (
            ORDER BY `date`
            ROWS BETWEEN 199 PRECEDING AND CURRENT ROW
        ) AS moving_average_200,
        COUNT(*) OVER (
            ORDER BY `date`
            ROWS BETWEEN 49 PRECEDING AND CURRENT ROW
        ) AS sessions_in_50_day_window,
        COUNT(*) OVER (
            ORDER BY `date`
            ROWS BETWEEN 199 PRECEDING AND CURRENT ROW
        ) AS sessions_in_200_day_window
    FROM nifty50
),
with_previous AS (
    SELECT
        `date`,
        moving_average_50,
        moving_average_200,
        sessions_in_50_day_window,
        sessions_in_200_day_window,
        LAG(moving_average_50) OVER (ORDER BY `date`) AS previous_ma_50,
        LAG(moving_average_200) OVER (ORDER BY `date`) AS previous_ma_200
    FROM moving_averages
)
SELECT
    `date`,
    moving_average_50,
    moving_average_200,
    CASE
        WHEN previous_ma_50 <= previous_ma_200
         AND moving_average_50 > moving_average_200
            THEN 'Golden Cross'
        WHEN previous_ma_50 >= previous_ma_200
         AND moving_average_50 < moving_average_200
            THEN 'Death Cross'
    END AS 'signal'
FROM with_previous
WHERE sessions_in_50_day_window = 50
  AND sessions_in_200_day_window = 200
  AND previous_ma_50 IS NOT NULL
  AND previous_ma_200 IS NOT NULL
  AND (
      (previous_ma_50 <= previous_ma_200
       AND moving_average_50 > moving_average_200)
      OR
      (previous_ma_50 >= previous_ma_200
       AND moving_average_50 < moving_average_200)
  );
  
SELECT *
FROM golden_death_cross
ORDER BY `date`;