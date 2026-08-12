WITH Tx AS
(
    SELECT
        t.client_business_key,
        t.instrument_business_key,
        t.transaction_id,
        t.trade_date,
        SUM
        (
            CASE t.transaction_type
                WHEN 'BUY'          THEN  t.quantity
                WHEN 'TRANSFER_IN'  THEN  t.quantity
                WHEN 'BONUS'        THEN  t.quantity
                WHEN 'SELL'         THEN -t.quantity
                WHEN 'TRANSFER_OUT' THEN -t.quantity
                ELSE 0
            END
        ) OVER
        (
            PARTITION BY t.client_business_key, t.instrument_business_key
            ORDER BY t.trade_date, t.transaction_id
            ROWS UNBOUNDED PRECEDING
        ) AS quantity_after
    FROM fact.[Transaction] t
),
TxWithPrev AS
(
    SELECT
        *,
        LAG(quantity_after) OVER
        (
            PARTITION BY client_business_key, instrument_business_key
            ORDER BY trade_date, transaction_id
        ) AS previous_quantity
    FROM Tx
),
PositionOpens AS
(
    SELECT
        client_business_key,
        instrument_business_key,
        transaction_id AS open_transaction_id,
        trade_date AS open_date
    FROM TxWithPrev
    WHERE quantity_after > 0
      AND COALESCE(previous_quantity, 0) <= 0
),
PositionEpisodes AS
(
    SELECT
        o.client_business_key,
        o.instrument_business_key,
        o.open_date,
        close_event.close_date
    FROM PositionOpens o
    OUTER APPLY
    (
        SELECT TOP (1)
            t.trade_date AS close_date
        FROM TxWithPrev t
        WHERE t.client_business_key = o.client_business_key
          AND t.instrument_business_key = o.instrument_business_key
          AND
          (
              t.trade_date > o.open_date
              OR
              (
                  t.trade_date = o.open_date
                  AND t.transaction_id > o.open_transaction_id
              )
          )
          AND t.quantity_after <= 0
        ORDER BY t.trade_date, t.transaction_id
    ) close_event
),
InstrumentHistory AS
(
    SELECT
        i.business_key AS instrument_business_key,
        i.ticker,
        i.effective_from AS sector_change_date,
        i.sector,
        LAG(i.sector) OVER
        (
            PARTITION BY i.business_key
            ORDER BY i.effective_from, i.version
        ) AS previous_sector
    FROM dim.Instrument i
),
SectorChanges AS
(
    SELECT *
    FROM InstrumentHistory
    WHERE previous_sector IS NOT NULL
      AND sector <> previous_sector
)
SELECT DISTINCT
    s.instrument_business_key,
    s.ticker,
    s.sector_change_date,
    s.previous_sector,
    s.sector,
    p.client_business_key,
    p.open_date,
    p.close_date
FROM SectorChanges s
JOIN PositionEpisodes p
    ON p.instrument_business_key = s.instrument_business_key
   AND s.sector_change_date >= p.open_date
   AND
   (
       p.close_date IS NULL
       OR s.sector_change_date <= p.close_date
   )
ORDER BY s.instrument_business_key, p.client_business_key;