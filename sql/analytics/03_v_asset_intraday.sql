CREATE OR REPLACE VIEW analytics.v_asset_intraday AS

SELECT
    CASE
        WHEN c.security_id IS NOT NULL
            THEN 'stock:' || c.security_id::text
        ELSE 'index:' || c.index_id::text
    END AS asset_key,
    CASE
        WHEN c.security_id IS NOT NULL THEN 'stock'
        ELSE 'index'
    END AS asset_type,
    COALESCE(s.secid, i.index_code) AS ticker,
    c.begin_ts::date AS trade_date,
    c.begin_ts,
    c.end_ts,
    c.open,
    GREATEST(c.high, c.open, c.close) AS high,
    LEAST(c.low, c.open, c.close) AS low,
    c.close,
    c.value,
    c.volume
FROM dwh.candle_1m AS c
LEFT JOIN dwh.security AS s
    ON c.security_id = s.security_id
LEFT JOIN dwh.index AS i
    ON c.index_id = i.index_id;

COMMENT ON COLUMN analytics.v_asset_intraday.asset_key IS
    'Уникальный идентификатор инструмента, сформированный из его типа и исходного ID.';

COMMENT ON COLUMN analytics.v_asset_intraday.asset_type IS
    'Тип инструмента: stock — акция, index — индекс.';

COMMENT ON COLUMN analytics.v_asset_intraday.trade_date IS
    'Календарная дата начала свечи по исходной временной метке.';

COMMENT ON COLUMN analytics.v_asset_intraday.high IS
    'Максимум из исходных high, open и close.';

COMMENT ON COLUMN analytics.v_asset_intraday.low IS
    'Минимум из исходных low, open и close.';
