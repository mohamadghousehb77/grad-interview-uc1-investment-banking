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
    i.name,
    h.quantity,
    h.as_of_date
FROM LatestHolding h
JOIN dim.Instrument i
    ON i.business_key = h.instrument_business_key
   AND i.is_current = 1
WHERE h.rn = 1
  AND h.quantity <> 0
  AND i.status = 'DELISTED'
ORDER BY h.client_business_key, i.ticker;