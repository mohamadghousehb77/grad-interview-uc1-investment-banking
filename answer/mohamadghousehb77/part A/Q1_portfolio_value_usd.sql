DECLARE @AsOfDate DATE = '2025-12-31';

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
    WHERE h.as_of_date <= @AsOfDate
),
ClientValues AS
(
    SELECT
        h.client_business_key,
        SUM
        (
            CASE
                WHEN i.currency_code = 'USD'
                    THEN h.quantity * p.[close]
                ELSE
                    h.quantity * p.[close] * fx.rate
            END
        ) AS portfolio_value_usd
    FROM LatestHolding h
    CROSS APPLY dim.fn_InstrumentAsOf
    (
        h.instrument_business_key,
        @AsOfDate
    ) i
    CROSS APPLY fact.fn_LatestPriceAsOf
    (
        h.instrument_business_key,
        @AsOfDate
    ) p
    OUTER APPLY fact.fn_LatestFxRateAsOf
    (
        i.currency_code,
        'USD',
        @AsOfDate
    ) fx
    WHERE h.rn = 1
      AND h.quantity <> 0
    GROUP BY h.client_business_key
)
SELECT
    c.business_key AS client_business_key,
    c.client_code,
    COALESCE(v.portfolio_value_usd, 0) AS portfolio_value_usd
FROM dim.Client c
LEFT JOIN ClientValues v
    ON v.client_business_key = c.business_key
WHERE c.effective_from <= @AsOfDate
  AND (c.effective_to IS NULL OR c.effective_to > @AsOfDate)
ORDER BY c.business_key;