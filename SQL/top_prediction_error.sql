USE nifty_project;

CREATE OR REPLACE VIEW top_prediction_errors AS
WITH model_rows AS (
    SELECT
        `date`,
        'LSTM' AS model_name,
        actual_next_close AS actual_value,
        pred_close_lstm AS predicted_value
    FROM model_predictions

    UNION ALL

    SELECT
        `date`,
        'Naive' AS model_name,
        actual_next_close AS actual_value,
        pred_close_naive AS predicted_value
    FROM model_predictions
),
ranked_errors AS (
    SELECT
        `date`,
        model_name,
        actual_value,
        predicted_value,
        ABS(actual_value - predicted_value) AS absolute_prediction_error,
        ROW_NUMBER() OVER (
            ORDER BY ABS(actual_value - predicted_value) DESC
        ) AS error_rank
    FROM model_rows
)
SELECT
    `date`,
    model_name,
    actual_value,
    predicted_value,
    absolute_prediction_error,
    CAST(NULL AS CHAR(1000)) AS associated_news_headlines,
    error_rank
FROM ranked_errors
WHERE error_rank <= 10;

SELECT *
FROM top_prediction_errors
ORDER BY error_rank;