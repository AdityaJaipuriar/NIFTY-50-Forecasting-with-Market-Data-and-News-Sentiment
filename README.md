# NIFTY 50 Forecasting with Market Data and News Sentiment

A Code Indrome hard-level project investigating whether statistical, machine-learning, and deep-learning methods can improve next-trading-day NIFTY 50 forecasts, and whether external indicators or financial-news sentiment add predictive value.

## Project question

Can a forecasting model predict the next NIFTY 50 move more reliably than simple baselines? Does including market indicators or news sentiment improve out-of-sample performance? The work emphasizes chronological evaluation and reducing look-ahead bias.

## Data

The raw market CSVs contain daily OHLCV data and source ticker identifiers. The reviewed files cover approximately 2018 through November 2026, with market-specific calendars and endpoints.

| File | Instrument / use |
|---|---|
| `nifty50.csv` | NIFTY 50 target series and price features |
| `india_vix.csv` | India VIX volatility indicator |
| `usd_inr.csv` | USD/INR currency indicator |
| `sp500.csv` | S&P 500 international market indicator |
| `brent.csv` | Brent crude indicator |
| `daily_sentiment_2018_2025 (2).csv` | Daily aggregated news sentiment through 2025-06-11 |
| `model_predictions.csv` | Dated actuals and LSTM / Naive predictions, 2025-01-01 to 2026-11-27 |
| `model_metrics.csv` | Overall model metric summary |
| `all_models_comparison.csv` | Price-only vs sentiment comparison summaries for multiple windows |

The notebook uses the CSV `close` values for market features and targets. The `source_ticker` column records symbols such as `^NSEI`, `^INDIAVIX`, `INR=X`, `^GSPC`, and `BZ=F`.

## Modeling workflow

The primary target is the next trading session's NIFTY return and direction (positive vs. non-positive). Predicted returns are converted to predicted close levels for price-based MAE, RMSE, and MAPE.

### Exploratory analysis and statistical baselines

`exp.ipynb` loads and orders the NIFTY data, plots the close with moving averages and rolling volatility, and marks the March 2020 COVID-19 market decline and June 4, 2024 election-result decline. It runs ADF and KPSS stationarity tests on closing prices and log returns using data through 2024. The test period begins in 2025.

The notebook compares a naive forecast, 5-day moving average, Simple Exponential Smoothing, and ARIMA(1,1,0), using chronological test observations and rolling refits for the smoothing and ARIMA baselines.

### Market features and machine learning

The notebook aligns VIX, USD/INR, and Brent using the most recent available close on or before each NIFTY date. It aligns S&P 500 using only dates strictly before the NIFTY session, since the U.S. market closes after the NSE session. It engineers lagged returns, rolling volatility, moving-average ratios, RSI, MACD, Bollinger Band measures, intraday range/return, calendar fields, and external-market changes.

Random Forest and XGBoost regression/classification models are tuned with 5-fold expanding time-series splits within the training period. Final results are evaluated on the chronological test data beginning 2025-01-01.

### Deep learning

The notebook builds 30-trading-session sequences for LSTM and GRU regression/classification models. Scaling is fit on training data through 2023; 2024 is used for validation and 2025 onward for testing. A shuffled-target LSTM control is included to check whether temporal structure improves results.

### Sentiment comparison

`all_models_comparison.csv` contains price-only and price-plus-sentiment summaries for an active-news period (January–June 2025) and the full test window. The supplied daily sentiment CSV contains numeric aggregate scores such as `sent_mean`, but it has no article text or publication timestamps. Therefore, the existing files support an exploratory daily sentiment comparison, not a timestamp-verified news backtest or headline-level explanation.

## SQL analytics

The SQL work uses MySQL 8+ features such as CTEs and window functions. The raw market data is loaded into `nifty_project` tables (`nifty50`, `india_vix`, `usd_inr`, `sp500`, and `brent`). Additional tables hold `model_predictions` and `daily_sentiment`.

| SQL script | View / analysis | Export |
|---|---|---|
| `market_analytics.sql` | Daily NIFTY return, 7- and 30-session moving averages, rank of daily declines | `market_analytics.csv` |
| `rolling_correlation.sql` | NIFTY return vs. India VIX percentage change; rolling 20-session correlation | `rolling_correlation.csv` |
| `yearly_returns.sql` | Calendar-year return and within-year maximum drawdown | `yearly_returns.csv` |
| `golden_death_cross.sql` | Dates when 50-session and 200-session moving averages cross | `golden_death_cross.csv` |
| `monthly_model_metrices.sql` | Monthly price-point MAE and directional accuracy for LSTM and Naive predictions | `monthly_model_metrices.csv` |
| `sentiment_correlation.sql` | Sentiment score paired with future NIFTY returns at lags 0–3 | `sentiment_correlation.csv` |
| `top_prediction_error.sql` | Ten largest absolute price prediction errors across the available LSTM and Naive predictions | `top_prediction_error.csv` |

SQL output conventions:

- Daily returns and India VIX changes are percentage changes; moving averages and price errors use NIFTY index points.
- Moving-average and rolling windows count trading-session rows, not calendar days.
- `market_analytics.csv` includes all NIFTY sessions; `decline_rank` ranks the daily return across the full loaded history, with rank 1 being the steepest decline.
- `rolling_correlation.csv` uses matching NIFTY/VIX dates and reports percentage changes for both series. Correlation is unitless.
- Yearly return is first available close to last available close within each calendar year. Maximum drawdown uses a running peak within that year. 2026 is a partial year in the supplied data.
- Sentiment lag 0 is defined in the SQL as the return on the next NIFTY trading session after the sentiment date; lags 1–3 move forward by one more trading session each. Correlations are repeated on each row for the corresponding lag.
- Monthly MAE and top-error values are in NIFTY points. Direction uses positive vs. non-positive return. The available dated prediction file contains only LSTM and Naive prediction columns.
- Headline fields in the top-error export are blank because no headline text/timestamps were supplied with the reviewed sentiment data.

## Reported results (provided metric files)

The overall summary in `model_metrics.csv` reports similar price-level errors across models. For example, the naive baseline has regression MAE 153.30 points and RMSE 204.33 points; Random Forest reports MAE 153.47 and RMSE 202.97; XGBoost reports MAE 153.41 and RMSE 204.60. Regression directional accuracy in that file ranges from 46.61% for the 5-day moving average to 52.75% for ARIMA among rows where it is reported. This indicates that the supplied results do not establish a clear, consistent directional advantage over simple baselines.

`all_models_comparison.csv` gives separate comparisons by features and evaluation window. In its January–June 2025 active-news rows, sentiment does not consistently improve scores: for example, XGBoost price-only MAE is 184.45 points vs. 186.74 with sentiment, while reported directional accuracy is 58.33% vs. 56.25%. Treat these as window-specific exploratory results, not proof of predictive value.

The two metric files contain different evaluation summaries and some full-test values differ between them. Reconcile the model run, target definition, and exact test dates before citing a single final score in a presentation or paper.

## Reproducing the work

### Python notebook

1. Place `exp.ipynb` in a working directory with the five raw market CSVs.
2. Install the notebook dependencies: `numpy`, `pandas`, `matplotlib`, `statsmodels`, `scikit-learn`, `xgboost`, and `torch`.
3. Open the notebook in Jupyter and run the cells in order. The notebook expects the CSV names shown above in its working directory.
4. Keep chronological boundaries intact when rerunning or changing features. Do not use random train/test splitting for this time-series problem.

### MySQL analysis

1. Start MySQL Server and connect with MySQL Workbench. Use MySQL 8.0 or later for the CTE/window-function queries.
2. Create/select the `nifty_project` database and import the five raw CSVs into tables named `nifty50`, `india_vix`, `usd_inr`, `sp500`, and `brent`, preserving the CSV columns.
3. Import `model_predictions.csv` into `model_predictions` and the sentiment CSV into `daily_sentiment` before running those related analyses. The relevant SQL files contain their table definitions and views.
4. Run each SQL file in Workbench. Query the resulting view, then export the result grid to the CSV filename in the table above.
5. The SQL script named `monthly_model_metrices.sql` uses the spelling `metrices` in the current file set; keep that filename or rename it consistently with the export process.

## Power BI handoff

The SQL exports are shaped as date-indexed tables suitable for Power BI. Recommended report pages are market overview (close and moving averages), forecast/model scorecard, external market cues, sentiment trend, and strategy/results. A `.pbix` file was not present among the reviewed project files, so the README documents the intended handoff rather than a verified dashboard artifact.

## Limitations and outstanding items

- News sentiment ends on 2025-06-11, is aggregated by date, and lacks headline text and publication timestamps. Same-day availability and look-ahead safety cannot be verified from this file alone.
- `model_predictions.csv` includes LSTM and Naive dated predictions only. Monthly metrics and top prediction-error SQL therefore cover those two models; dated predictions for Random Forest, XGBoost, GRU, and other models are needed to include them.
- The top-error export returns ten rows total across the available models. Related headline values are null because headline-level data is unavailable.
- `model_metrics.csv` and `all_models_comparison.csv` contain differing summaries; document the exact run/window used for any final reported metric.
- The reviewed project files did not include a `predict.py` entry point, saved trained model files, a model card, a documented 10-run experiment log, or a Power BI `.pbix`. Add these if they exist elsewhere or are required in the final submission.
- The supplied data runs through November 2026 in the market files; 2026 annual-return and drawdown figures are partial-year values, not full-year results.



## Contributors

| Name | GitHub Profile |
|------|----------------|
| Hiten Upreti | [@hitenupreti](https://github.com/hitenupreti) |
| Aditya Jaipuriar | [@AdityaJaipuriar](https://github.com/AdityaJaipuriar) |
| Dhairya Vishwakarma | [@Dhairya-v72](https://github.com/Dhairya-v72) |
| Ankur Gangwar | [@ankurgangwar4575-tech](https://github.com/ankurgangwar4575-tech) |
