-- ============================================================
-- PesaPap growth analytics: SQLite
-- ============================================================

-- Q0 VALIDATION: How many transactions happen BEFORE the user's signup date
-- (impossible), how large a share of all transactions is that, and how many users are affected?
SELECT COUNT(*)                                             AS bad_txns,
       (SELECT COUNT(*) FROM transactions)                  AS total_txns,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM transactions), 1) AS pct_bad,
       COUNT(DISTINCT t.user_id)                            AS users_affected
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date < u.signup_date;

-- SETUP: Clean view that keeps only transactions on or after signup.
DROP VIEW IF EXISTS clean_transactions;
CREATE VIEW clean_transactions AS
SELECT t.*
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- Q-a (⚠️ assumed): How many signups, active users and total transaction value (GMV) are there per month?
SELECT strftime('%Y-%m', txn_date)  AS month,
       COUNT(*)                     AS txn_count,
       COUNT(DISTINCT user_id)      AS active_users,
       SUM(amount)                  AS gmv_kes
FROM clean_transactions
GROUP BY month
ORDER BY month;

-- Q-b (⚠️ assumed): Which products drive the most transactions and value, and what is each product's share of GMV?
SELECT product,
       COUNT(*)                                                    AS txn_count,
       SUM(amount)                                                 AS gmv_kes,
       ROUND(AVG(amount), 0)                                       AS avg_txn_kes,
       ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM clean_transactions), 1) AS gmv_share_pct
FROM clean_transactions
GROUP BY product
ORDER BY gmv_kes DESC;

-- Q-c (⚠️ assumed): What share of signups from each acquisition channel became active (made 1+ valid transaction)?
SELECT u.acquisition_channel,
       COUNT(DISTINCT u.user_id)  AS signups,
       COUNT(DISTINCT t.user_id)  AS activated,
       ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct
FROM users u
LEFT JOIN clean_transactions t ON t.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY activation_pct DESC;

-- Q-d (⚠️ assumed): How do counties compare on users, active users, GMV and GMV per user?
SELECT u.county,
       COUNT(DISTINCT u.user_id)                     AS users,
       COUNT(DISTINCT t.user_id)                     AS active_users,
       COALESCE(SUM(t.amount), 0)                    AS gmv_kes,
       ROUND(COALESCE(SUM(t.amount), 0) * 1.0 / COUNT(DISTINCT u.user_id), 0) AS gmv_per_user
FROM users u
LEFT JOIN clean_transactions t ON t.user_id = u.user_id
GROUP BY u.county
ORDER BY gmv_kes DESC;

-- Q-e (⚠️ assumed): Who are the top 10 users by total transaction value?
SELECT t.user_id,
       u.county,
       u.acquisition_channel,
       COUNT(*)      AS txn_count,
       SUM(t.amount) AS total_kes
FROM clean_transactions t
JOIN users u ON u.user_id = t.user_id
GROUP BY t.user_id, u.county, u.acquisition_channel
ORDER BY total_kes DESC
LIMIT 10;

-- Q-f (⚠️ assumed): How many valid transactions does each active user make (distribution)?
WITH per_user AS (
    SELECT user_id, COUNT(*) AS n_txn
    FROM clean_transactions
    GROUP BY user_id
)
SELECT n_txn AS txns_per_user,
       COUNT(*) AS users
FROM per_user
GROUP BY n_txn
ORDER BY n_txn;

-- Q-g (⚠️ assumed): What is month-over-month GMV growth, and is each month growing or declining?
-- (CTE + CASE WHEN + LAG)
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month,
           SUM(amount)                 AS gmv_kes
    FROM clean_transactions
    GROUP BY month
),
with_prev AS (
    SELECT month,
           gmv_kes,
           LAG(gmv_kes) OVER (ORDER BY month) AS prev_gmv
    FROM monthly
)
SELECT month,
       gmv_kes,
       prev_gmv,
       ROUND(100.0 * (gmv_kes - prev_gmv) / prev_gmv, 1) AS mom_growth_pct,
       CASE WHEN prev_gmv IS NULL     THEN 'First month'
            WHEN gmv_kes > prev_gmv   THEN 'Growth'
            WHEN gmv_kes < prev_gmv   THEN 'Decline'
            ELSE 'Flat' END                               AS trend
FROM with_prev
ORDER BY month;

-- Q-h (⚠️ assumed): What is month-over-month change in ACTIVE USERS, and how is each month classified?
-- (CTE + CASE WHEN + LAG)
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month,
           COUNT(DISTINCT user_id)     AS active_users
    FROM clean_transactions
    GROUP BY month
),
with_prev AS (
    SELECT month,
           active_users,
           LAG(active_users) OVER (ORDER BY month) AS prev_active
    FROM monthly
)
SELECT month,
       active_users,
       prev_active,
       active_users - prev_active AS change_users,
       CASE WHEN prev_active IS NULL            THEN 'First month'
            WHEN active_users > prev_active * 1.05 THEN 'Strong growth (>5%)'
            WHEN active_users > prev_active     THEN 'Slight growth'
            WHEN active_users < prev_active     THEN 'Decline'
            ELSE 'Flat' END                     AS trend
FROM with_prev
ORDER BY month;
