USE nifty_project;

CREATE TABLE model_predictions (
    `date` DATE NOT NULL PRIMARY KEY,
    close_t DECIMAL(18,8),
    actual_next_close DECIMAL(18,8),
    actual_ret DECIMAL(18,12),
    actual_dir TINYINT,
    pred_ret_lstm DECIMAL(18,12),
    pred_close_lstm DECIMAL(18,8),
    pred_dir_lstm TINYINT,
    prob_up_lstm DECIMAL(10,8),
    pred_close_naive DECIMAL(18,8),
    pred_ret_naive DECIMAL(18,12)
);

SELECT COUNT(*) AS rows_loaded,
       MIN(`date`) AS first_date,
       MAX(`date`) AS last_date
FROM model_predictions;

CREATE OR REPLACE VIEW monthly_model_metrics AS
WITH model_rows AS (
    SELECT
        `date`,
        'LSTM' AS model_name,
        actual_next_close,
        pred_close_lstm AS predicted_close,
        actual_dir,
        pred_dir_lstm AS predicted_dir
    FROM model_predictions

    UNION ALL

    SELECT
        `date`,
        'Naive' AS model_name,
        actual_next_close,
        pred_close_naive AS predicted_close,
        actual_dir,
        CASE
            WHEN pred_ret_naive > 0 THEN 1
            ELSE 0
        END AS predicted_dir
    FROM model_predictions
)
SELECT
    DATE_FORMAT(`date`, '%Y-%m') AS `month`,
    model_name,
    AVG(ABS(actual_next_close - predicted_close)) AS mae_points,
    AVG(actual_dir = predicted_dir) * 100 AS directional_accuracy_pct
FROM model_rows
GROUP BY DATE_FORMAT(`date`, '%Y-%m'), model_name;

SELECT *
FROM monthly_model_metrics
ORDER BY `month`, model_name;