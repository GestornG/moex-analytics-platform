
-- Определить фактический объём данных, перечень инструментов и глубину доступной минутной истории
WITH candles AS (
    SELECT
        'stock' AS asset_type,
        c.security_id AS asset_id,
        s.secid AS ticker,
        c.begin_ts
    FROM dwh.candle_1m AS c
    JOIN dwh.security AS s
        ON c.security_id = s.security_id

    UNION ALL

    SELECT
        'index' AS asset_type,
        c.index_id AS asset_id,
        i.index_code AS ticker,
        c.begin_ts
    FROM dwh.candle_1m AS c
    JOIN dwh.index AS i
        ON c.index_id = i.index_id
)

SELECT
    asset_type,
    asset_id,
    ticker,
    MIN(begin_ts) AS first_ts,
    MAX(begin_ts) AS last_ts,
    COUNT(DISTINCT begin_ts::date) AS days_count,
    COUNT(*) AS candles_count,
    ROUND(
        COUNT(*)::numeric
        / NULLIF(COUNT(DISTINCT begin_ts::date), 0),
        2
    ) AS avg_candles_per_day
FROM candles
GROUP BY
    asset_type,
    asset_id,
    ticker
ORDER BY
    asset_type,
    ticker;



-- Проверка некорректных данных
SELECT
    CASE
        WHEN security_id IS NOT NULL THEN 'stock'
        WHEN index_id IS NOT NULL THEN 'index'
        ELSE 'unknown'
    END AS asset_type,

    COUNT(*) AS candles_count,

    COUNT(*) FILTER (
        WHERE open IS NULL
            OR high IS NULL
            OR low IS NULL
            OR close IS NULL
    ) AS null_ohlc_count,

    COUNT(*) FILTER (
        WHERE open <= 0
            OR high <= 0
            OR low <= 0
            OR close <= 0
    ) AS nonpositive_ohlc_count,

    COUNT(*) FILTER (
        WHERE high < low
            OR high < open
            OR high < close
            OR low > open
            OR low > close
    ) AS invalid_ohlc_count,

    COUNT(*) FILTER (
        WHERE volume IS NULL
    ) AS null_volume_count,

    COUNT(*) FILTER (
        WHERE volume = 0
    ) AS zero_volume_count,

    COUNT(*) FILTER (
        WHERE volume < 0
    ) AS negative_volume_count,

    COUNT(*) FILTER (
        WHERE value IS NULL
    ) AS null_value_count,

    COUNT(*) FILTER (
        WHERE value = 0
    ) AS zero_value_count,

    COUNT(*) FILTER (
        WHERE value < 0
    ) AS negative_value_count

FROM dwh.candle_1m
GROUP BY 1
ORDER BY 1;


-- Аномальные свечи
SELECT
    i.index_code AS ticker,
    c.begin_ts,
    c.open,
    c.high,
    c.low,
    c.close,
    c.value,
    c.volume
FROM dwh.candle_1m AS c
JOIN dwh.index AS i
    ON c.index_id = i.index_id
WHERE c.high < c.low
    OR c.high < c.open
    OR c.high < c.close
    OR c.low > c.open
    OR c.low > c.close
ORDER BY
    ticker,
    c.begin_ts;


-- Внутридневная динамика закрытий
WITH candles as (
    SELECT
        date_bin(
            make_interval(mins => {{pick_interval}}),
            begin_ts,
            TIMESTAMP '2000-01-01'
            ) AS interval_start,
        begin_ts,
        close
    FROM analytics.v_asset_intraday
    WHERE
        CASE
            WHEN asset_type = 'stock' THEN 'Акция | '
            ELSE 'Индекс | '
        END || ticker = {{pick_label}}
        AND begin_ts >= CAST({{pick_date}} AS date)
        AND begin_ts < CAST({{pick_date}} AS date) + INTERVAL '1 day'
)

SELECT DISTINCT ON (interval_start)
    TO_CHAR(interval_start, 'HH24:MI') AS interval_time,
    close
FROM candles
ORDER BY
    interval_start,
    begin_ts DESC


-- Мощность запросов
SELECT
    pid,
    application_name,
    state,
    NOW() - query_start AS duration,
    wait_event_type,
    wait_event,
    query
FROM pg_stat_activity
WHERE datname = current_database()
    AND state = 'active'
    AND pid <> pg_backend_pid()
ORDER BY duration DESC;

