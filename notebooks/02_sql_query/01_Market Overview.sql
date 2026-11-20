
--Датасет индексов - index_daily_analytics
SELECT
    i.index_id,
    i.index_code,
    i.short_name,
    d.trade_date,
    d.close,
    d.open,
    d.high,
    d.low
FROM dwh.index as i
join dwh.index_daily as d ON d.index_id = i.index_id
limit 10


--Скорректированный Датасет по акциям - security_daily_analytics
SELECT
    s.secid,
    sd.trade_date,

    sd.volume,
    sd.value,

    (sd.open * COALESCE(sf.split_factor, 1))::numeric as open_adj,
    (sd.close * COALESCE(sf.split_factor, 1))::numeric as close_adj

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

