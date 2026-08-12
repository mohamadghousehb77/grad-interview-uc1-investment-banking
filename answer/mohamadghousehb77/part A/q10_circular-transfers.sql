DECLARE @WindowDays INT = 7;

WITH TransferOut AS
(
    SELECT
        transaction_id,
        client_business_key,
        instrument_business_key,
        trade_date,
        quantity
    FROM fact.[Transaction]
    WHERE transaction_type = 'TRANSFER_OUT'
),
TransferIn AS
(
    SELECT
        transaction_id,
        client_business_key,
        instrument_business_key,
        trade_date,
        quantity
    FROM fact.[Transaction]
    WHERE transaction_type = 'TRANSFER_IN'
),
FirstLeg AS
(
    SELECT
        o.transaction_id AS out_a_transaction_id,
        o.client_business_key AS client_a,
        i.client_business_key AS client_b,
        o.instrument_business_key,
        o.quantity,
        o.trade_date AS out_a_date,
        i.trade_date AS in_b_date,
        i.transaction_id AS in_b_transaction_id
    FROM TransferOut o
    CROSS APPLY
    (
        SELECT TOP (1)
            ti.*
        FROM TransferIn ti
        WHERE ti.instrument_business_key = o.instrument_business_key
          AND ti.quantity = o.quantity
          AND ti.client_business_key <> o.client_business_key
          AND ti.trade_date >= o.trade_date
          AND ti.trade_date <= DATEADD(DAY, @WindowDays, o.trade_date)
        ORDER BY ti.trade_date, ti.transaction_id
    ) i
),
SecondLeg AS
(
    SELECT
        f.*,
        o2.transaction_id AS out_b_transaction_id,
        o2.trade_date AS out_b_date,
        i2.transaction_id AS in_a_transaction_id,
        i2.trade_date AS in_a_date
    FROM FirstLeg f
    CROSS APPLY
    (
        SELECT TOP (1)
            o.*
        FROM TransferOut o
        WHERE o.client_business_key = f.client_b
          AND o.instrument_business_key = f.instrument_business_key
          AND o.quantity = f.quantity
          AND o.trade_date >= f.in_b_date
          AND o.trade_date <= DATEADD(DAY, @WindowDays, f.in_b_date)
        ORDER BY o.trade_date, o.transaction_id
    ) o2
    CROSS APPLY
    (
        SELECT TOP (1)
            i.*
        FROM TransferIn i
        WHERE i.client_business_key = f.client_a
          AND i.instrument_business_key = f.instrument_business_key
          AND i.quantity = f.quantity
          AND i.trade_date >= o2.trade_date
          AND i.trade_date <= DATEADD(DAY, @WindowDays, o2.trade_date)
        ORDER BY i.trade_date, i.transaction_id
    ) i2
)
SELECT *
FROM SecondLeg
ORDER BY out_a_date, client_a, client_b, instrument_business_key;