
SELECT
    'stock:' || s.security_id::text as asset_key,
    s.security_id as asset_id,
    s.secid as ticker,
    'stock' as asset_type,
    sd.trade_date,
    (sd.close * COALESCE(sf.split_factor, 1))::numeric as close,
    (sd.open * COALESCE(sf.split_factor, 1))::numeric as open,
    (sd.high * COALESCE(sf.split_factor, 1))::numeric as high,
    (sd.low * COALESCE(sf.split_factor, 1))::numeric as low
FROM dwh.security as s
JOIN dwh.security_daily as sd
    on s.security_id = sd.security_id
LEFT JOIN analytics.v_split_factors as sf
    on s.security_id = sf.security_id
    AND (
        sf.date_from IS NULL
        OR sf.date_from <= sd.trade_date
    )
    AND sf.date_to > sd.trade_date

UNION ALL

SELECT
    'index:' || i.index_id::text as asset_key,
    i.index_id as asset_id,
    i.index_code as ticker,
    'index' as asset_type,
    d.trade_date,
    d.close::numeric,
    d.open::numeric,
    d.high::numeric,
    d.low::numeric
FROM dwh.index as i
JOIN dwh.index_daily as d
    using (index_id)

limit 10
