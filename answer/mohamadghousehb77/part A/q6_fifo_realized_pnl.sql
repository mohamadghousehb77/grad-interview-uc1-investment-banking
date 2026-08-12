WITH BuyLots AS
(
    SELECT
        t.client_business_key,
        t.instrument_business_key,
        t.transaction_id AS buy_transaction_id,
        t.trade_date AS buy_date,
        t.quantity AS buy_quantity,
        t.price AS buy_price,

        COALESCE
        (
            SUM(t.quantity) OVER
            (
                PARTITION BY t.client_business_key, t.instrument_business_key
                ORDER BY t.trade_date, t.transaction_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ),
            0
        ) AS buy_start,

        SUM(t.quantity) OVER
        (
            PARTITION BY t.client_business_key, t.instrument_business_key
            ORDER BY t.trade_date, t.transaction_id
            ROWS UNBOUNDED PRECEDING
        ) AS buy_end
    FROM fact.[Transaction] t
    WHERE t.transaction_type = 'BUY'
),
SellLots AS
(
    SELECT
        t.client_business_key,
        t.instrument_business_key,
        t.transaction_id AS sell_transaction_id,
        t.trade_date AS sell_date,
        t.quantity AS sell_quantity,
        t.price AS sell_price,

        COALESCE
        (
            SUM(t.quantity) OVER
            (
                PARTITION BY t.client_business_key, t.instrument_business_key
                ORDER BY t.trade_date, t.transaction_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ),
            0
        ) AS sell_start,

        SUM(t.quantity) OVER
        (
            PARTITION BY t.client_business_key, t.instrument_business_key
            ORDER BY t.trade_date, t.transaction_id
            ROWS UNBOUNDED PRECEDING
        ) AS sell_end
    FROM fact.[Transaction] t
    WHERE t.transaction_type = 'SELL'
),
MatchedLots AS
(
    SELECT
        s.sell_transaction_id,
        s.sell_date,
        s.client_business_key,
        s.instrument_business_key,
        s.sell_price,
        b.buy_transaction_id,
        b.buy_date,
        b.buy_price,

        x.matched_quantity,

        x.matched_quantity * b.buy_price AS cost_basis,
        x.matched_quantity * s.sell_price AS proceeds
    FROM SellLots s
    JOIN BuyLots b
        ON b.client_business_key = s.client_business_key
       AND b.instrument_business_key = s.instrument_business_key
       AND
       (
           b.buy_date < s.sell_date
           OR
           (
               b.buy_date = s.sell_date
               AND b.buy_transaction_id < s.sell_transaction_id
           )
       )
       AND b.buy_end > s.sell_start
       AND b.buy_start < s.sell_end
    CROSS APPLY
    (
        SELECT
            CASE
                WHEN
                    (
                        CASE
                            WHEN s.sell_end < b.buy_end
                                THEN s.sell_end
                            ELSE b.buy_end
                        END
                    )
                    -
                    (
                        CASE
                            WHEN s.sell_start > b.buy_start
                                THEN s.sell_start
                            ELSE b.buy_start
                        END
                    ) > 0
                THEN
                    (
                        CASE
                            WHEN s.sell_end < b.buy_end
                                THEN s.sell_end
                            ELSE b.buy_end
                        END
                    )
                    -
                    (
                        CASE
                            WHEN s.sell_start > b.buy_start
                                THEN s.sell_start
                            ELSE b.buy_start
                        END
                    )
                ELSE 0
            END AS matched_quantity
    ) x
    WHERE x.matched_quantity > 0
)
SELECT
    s.sell_transaction_id,
    s.client_business_key,
    s.instrument_business_key,
    s.sell_date,
    s.sell_quantity,
    COALESCE(SUM(m.matched_quantity), 0) AS quantity_matched,
    COALESCE(SUM(m.cost_basis), 0) AS cost_basis,
    COALESCE(SUM(m.proceeds), 0) AS proceeds,
    COALESCE(SUM(m.proceeds), 0)
        - COALESCE(SUM(m.cost_basis), 0) AS realized_pnl
FROM SellLots s
LEFT JOIN MatchedLots m
    ON m.sell_transaction_id = s.sell_transaction_id
GROUP BY
    s.sell_transaction_id,
    s.client_business_key,
    s.instrument_business_key,
    s.sell_date,
    s.sell_quantity
ORDER BY s.sell_date, s.sell_transaction_id;