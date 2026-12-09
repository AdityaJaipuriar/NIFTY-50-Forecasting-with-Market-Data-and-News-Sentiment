import argparse
import json
import pandas as pd
from xgboost import XGBClassifier, XGBRegressor

SENTIMENT_COLS = ["sent_lag1", "sent_ma3", "sent_ma7", "sent_chg_1d", "news_vol_ma5"]


def generate_signal(prob_up: float, prev_pos: int = 0) -> tuple[str, int]:
    """0.52 / 0.48 deadband rule."""
    if prob_up >= 0.52:
        return "LONG", 1
    elif prob_up <= 0.48:
        return "FLAT", 0
    return ("HOLD (LONG)" if prev_pos == 1 else "HOLD (FLAT)"), prev_pos


def predict_latest(
    clf_path: str = "xgb_clf.json",
    reg_path: str = "xgb_reg.json",
    meta_path: str = "model_meta.json",
    data_path: str = "master_features.csv",
    prev_pos: int = 0,
):
    clf_model = XGBClassifier()
    clf_model.load_model(clf_path)

    reg_model = XGBRegressor()
    reg_model.load_model(reg_path)

    with open(meta_path, "r") as f:
        features = json.load(f)["features"]

    df = pd.read_csv(data_path)
    date_col = "Date" if "Date" in df.columns else "date"
    close_col = "Close" if "Close" in df.columns else "close"

    df[date_col] = pd.to_datetime(df[date_col], format="mixed", dayfirst=True)
    df = df.sort_values(date_col).reset_index(drop=True)

    # Default missing sentiment features to 0.0 (neutral) if using price-only master_features.csv
    for col in SENTIMENT_COLS:
        if col in features and col not in df.columns:
            df[col] = 0.0

    missing = [f for f in features if f not in df.columns]
    if missing:
        raise ValueError(f"Missing required features in {data_path}: {missing}")

    latest_row = df.iloc[[-1]]
    latest_date = latest_row[date_col].dt.strftime("%Y-%m-%d").iloc[0]
    current_close = float(latest_row[close_col].iloc[0])
    X_latest = latest_row[features]

    # Regression forecast
    pred_ret = float(reg_model.predict(X_latest)[0])
    # Guard against cross-version XGBoost load_model() resetting base_score to 0.5
    if abs(pred_ret) > 0.25:
        pred_ret -= 0.5
    pred_close = current_close * (1.0 + pred_ret)

    # Classification & strategy signal
    prob_up = float(clf_model.predict_proba(X_latest)[:, 1][0])
    pred_dir = "UP" if prob_up >= 0.50 else "DOWN"
    signal_label, new_pos = generate_signal(prob_up, prev_pos=prev_pos)

    return {
        "forecast_date": latest_date,
        "current_close": round(current_close, 2),
        "predicted_return": round(pred_ret, 6),
        "predicted_close": round(pred_close, 2),
        "prob_up": round(prob_up, 4),
        "predicted_direction": pred_dir,
        "strategy_signal": signal_label,
        "target_position": new_pos,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="NIFTY 50 Next-Day Forecast (Price + Direction)")
    parser.add_argument("--clf", default="xgb_clf.json", help="Path to classifier JSON")
    parser.add_argument("--reg", default="xgb_reg.json", help="Path to regressor JSON")
    parser.add_argument("--meta", default="model_meta.json", help="Path to metadata JSON")
    parser.add_argument("--data", default="master_features.csv", help="Path to feature CSV")
    parser.add_argument("--prev-pos", type=int, default=0, choices=[0, 1], help="Previous position (0=Flat, 1=Long)")
    args = parser.parse_args()

    out = predict_latest(
        clf_path=args.clf,
        reg_path=args.reg,
        meta_path=args.meta,
        data_path=args.data,
        prev_pos=args.prev_pos,
    )
    print("\n--- NIFTY 50 Next-Day Forecast ---")
    for k, v in out.items():
        print(f"{k:20s}: {v}")