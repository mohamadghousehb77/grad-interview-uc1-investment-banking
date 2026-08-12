DECLARE @AsOfDate DATE =
(
    SELECT MAX(as_of_date)
    FROM fact.Holding
);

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
PurchaseLots AS
(
    SELECT
        t.client_business_key,
        t.instrument_business_key,
        SUM(t.quantity) AS purchase_quantity,
        SUM(t.quantity * t.price) AS purchase_value
    FROM fact.[Transaction] t
    WHERE t.transaction_type IN ('BUY', 'TRANSFER_IN')
      AND t.trade_date <= @AsOfDate
    GROUP BY
        t.client_business_key,
        t.instrument_business_key
)
SELECT
    h.client_business_key,
    h.instrument_business_key,
    i.ticker,
    h.quantity AS current_quantity,
    p.purchase_quantity,
    p.purchase_value / NULLIF(p.purchase_quantity, 0)
        AS weighted_average_purchase_price
FROM LatestHolding h
JOIN dim.vw_CurrentInstrument i
    ON i.business_key = h.instrument_business_key
LEFT JOIN PurchaseLots p
    ON p.client_business_key = h.client_business_key
   AND p.instrument_business_key = h.instrument_business_key
WHERE h.rn = 1
  AND h.quantity <> 0
ORDER BY h.client_business_key, i.ticker;