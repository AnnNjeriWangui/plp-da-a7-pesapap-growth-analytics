# PesaPap Growth Analytics

## Summary
KPI scorecard, SQL analysis, RFM/cohort analysis and A/B test evaluation for PesaPap, a Kenyan digital-payments start-up.
**Headline recommendation:** <roll out / staged rollout> the simplified onboarding screen (+__ pp conversion, p = __).

## Tables
| Table | Primary key | Foreign key | Description |
|---|---|---|---|
| users | user_id | none | One row per user: signup_date, county, acquisition_channel |
| transactions | txn_id | user_id → users.user_id | One row per transaction: date, product, amount (KES) |
| experiment | user_id | user_id → users.user_id | A/B assignment (group) and converted flag |

## Data quality note
Some transactions occur before the user's signup date. They are excluded through the `clean_transactions` view (see notebook).

## How to run
1. `pip install -r requirements.txt`
2. `python generate_data.py` (creates the CSVs, seed 77)
3. Open `pesapap_analysis.ipynb` ([Open in Google Colab](https://colab.research.google.com/drive/13SZtJy7mIXVvGyIFDkTQJ7rX9z9otFPC?usp=sharing)) and run all cells (builds `pesapap.db` and runs `sql/queries.sql`)

## Repo structure
generate_data.py · sql/queries.sql · pesapap_analysis.ipynb · reports/growth_memo.md
