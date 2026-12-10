CREATE OR REPLACE VIEW analytics.v_asset_daily AS

SELECT
    'stock:' || s.security_id::text AS asset_key,
    s.security_id AS asset_id,
    s.secid AS ticker,
    'stock'::text AS asset_type,
    sd.trade_date,
    (sd.close * COALESCE(sf.split_factor, 1))::numeric AS close,
    (sd.open * COALESCE(sf.split_factor, 1))::numeric AS open,
    (sd.high * COALESCE(sf.split_factor, 1))::numeric AS high,
    (sd.low * COALESCE(sf.split_factor, 1))::numeric AS low
FROM dwh.security AS s
JOIN dwh.security_daily AS sd
    ON s.security_id = sd.security_id
LEFT JOIN analytics.v_split_factors AS sf
    ON s.security_id = sf.security_id
    AND (
        sf.date_from IS NULL
        OR sf.date_from <= sd.trade_date
    )
    AND sf.date_to > sd.trade_date

UNION ALL

SELECT
    'index:' || i.index_id::text AS asset_key,
    i.index_id AS asset_id,
    i.index_code AS ticker,
    'index'::text AS asset_type,
    d.trade_date,
    d.close::numeric,
    d.open::numeric,
    d.high::numeric,
    d.low::numeric
FROM dwh.index AS i
JOIN dwh.index_daily AS d
    ON i.index_id = d.index_id;

COMMENT ON COLUMN analytics.v_asset_daily.asset_key IS
    'Уникальный идентификатор инструмента, сформированный из его типа и исходного ID.';

COMMENT ON COLUMN analytics.v_asset_daily.asset_id IS
    'Идентификатор инструмента в соответствующем справочнике DWH.';

COMMENT ON COLUMN analytics.v_asset_daily.asset_type IS
    'Тип инструмента: stock — акция, index — индекс.';
