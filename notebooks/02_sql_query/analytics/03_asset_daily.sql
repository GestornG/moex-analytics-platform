SELECT
    asset_key,
    trade_date,
    COUNT(*) AS cnt
FROM analytics.v_asset_daily
GROUP BY
    asset_key,
    trade_date
HAVING COUNT(*) > 1;
