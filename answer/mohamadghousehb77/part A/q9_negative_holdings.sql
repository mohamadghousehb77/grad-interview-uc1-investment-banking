WITH LatestHolding AS
(
    SELECT
        h.*,
        ROW_NUMBER() OVER
        (
            PARTITION BY h.client_business_key, h.instrument_business_key
            ORDER BY h.as_of_date DESC, h.holding_id DESC
        ) AS rn
    FROM fact.Holding h
)
SELECT
    h.client_business_key,
    h.instrument_business_key,
    i.ticker,
    h.quantity,
    h.avg_cost,
    h.as_of_date,
    h.is_negative_flag
FROM LatestHolding h
JOIN dim.vw_CurrentInstrument i
    ON i.business_key = h.instrument_business_key
WHERE h.rn = 1
  AND h.quantity < 0
ORDER BY h.client_business_key, i.ticker;