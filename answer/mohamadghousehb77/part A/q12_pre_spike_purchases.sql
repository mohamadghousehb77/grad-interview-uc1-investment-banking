WITH PriceMoves AS
(
    SELECT
        p.instrument_business_key,
        p.ticker,
        p.price_date,
        p.[close],
        LAG(p.[close]) OVER
        (
            PARTITION BY p.instrument_business_key
            ORDER BY p.price_date
        ) AS previous_close
    FROM fact.InstrumentPrice p
),
Spikes AS
(
    SELECT
        instrument_business_key,
        ticker,
        price_date AS spike_date,
        previous_close,
        [close] AS spike_close,
        (([close] / NULLIF(previous_close, 0)) - 1) * 100 AS spike_pct
    FROM PriceMoves
    WHERE previous_close IS NOT NULL
      AND [close] >= previous_close * 1.15
)
SELECT DISTINCT
    t.client_business_key,
    t.instrument_business_key,
    s.ticker,
    t.transaction_id AS buy_transaction_id,
    t.trade_date AS buy_date,
    s.spike_date,
    s.spike_pct
FROM fact.[Transaction] t
JOIN Spikes s
    ON s.instrument_business_key = t.instrument_business_key
   AND t.trade_date >= DATEADD(DAY, -7, s.spike_date)
   AND t.trade_date < s.spike_date
WHERE t.transaction_type = 'BUY'
ORDER BY s.spike_date, t.client_business_key;