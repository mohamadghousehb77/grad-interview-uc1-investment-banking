WITH TradingCalendar AS
(
    SELECT
        price_date,
        ROW_NUMBER() OVER
        (
            ORDER BY price_date DESC
        ) AS rn
    FROM
    (
        SELECT DISTINCT price_date
        FROM fact.InstrumentPrice
    ) d
),
Bounds AS
(
    SELECT
        MAX(CASE WHEN rn = 1  THEN price_date END) AS latest_date,
        MAX(CASE WHEN rn = 91 THEN price_date END) AS date_90_trading_days_ago
    FROM TradingCalendar
),
Prices AS
(
    SELECT
        p.instrument_business_key,
        p.ticker,
        MAX(CASE WHEN p.price_date = b.date_90_trading_days_ago
                 THEN p.[close] END) AS start_price,
        MAX(CASE WHEN p.price_date = b.latest_date
                 THEN p.[close] END) AS end_price
    FROM fact.InstrumentPrice p
    CROSS JOIN Bounds b
    WHERE p.price_date IN
    (
        b.date_90_trading_days_ago,
        b.latest_date
    )
    GROUP BY
        p.instrument_business_key,
        p.ticker
)
SELECT TOP (10)
    instrument_business_key,
    ticker,
    start_price,
    end_price,
    ((end_price / NULLIF(start_price, 0)) - 1) * 100 AS pct_change
FROM Prices
WHERE start_price IS NOT NULL
  AND end_price IS NOT NULL
ORDER BY pct_change DESC;