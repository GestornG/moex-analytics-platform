
--Обьединенный Датасет по акциям  и инлексам - v_asset_dailty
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


-- Датасет для выбора всех инструментов или отображать только акции входящие в индекс.

SELECT
    i.index_code AS benchmark,
    a.ticker,
    FALSE AS restrict
FROM dwh.index AS i
CROSS JOIN (
    SELECT secid AS ticker
    FROM dwh.security

    UNION

    SELECT index_code AS ticker
    FROM dwh.index
) AS a

UNION ALL

SELECT DISTINCT
    i.index_code AS benchmark,
    s.secid AS ticker,
    TRUE AS restrict
FROM dwh.index AS i
JOIN dwh.index_composition AS c
    ON i.index_id = c.index_id
JOIN dwh.security AS s
    ON s.security_id = c.security_id


-- Нормированный график для сравнения инструментов, QL чарт
SELECT
    asset_key,
    ticker,
    asset_type,
    trade_date,
    close,
    (
        close / FIRST_VALUE(close) OVER(
            PARTITION BY asset_key
            ORDER BY trade_date
        ) -1

    ) * 100 AS cumulative_return
FROM analytics.v_asset_daily
WHERE (
    ticker IN {{instruments}}
    OR ticker = {{benchmark}}
)
AND trade_date BETWEEN {{period_from}} AND {{period_to}}
AND close > 0
ORDER BY trade_date;
