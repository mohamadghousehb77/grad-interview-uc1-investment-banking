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
FifthTradingDay AS
(
    SELECT price_date
    FROM TradingCalendar
    WHERE rn = 5
),
LatestInstrumentPrice AS
(
    SELECT
        instrument_business_key,
        MAX(price_date) AS latest_price_date
    FROM fact.InstrumentPrice
    GROUP BY instrument_business_key
)
SELECT
    i.business_key AS instrument_business_key,
    i.ticker,
    i.name,
    p.latest_price_date,
    f.price_date AS fifth_latest_trading_day
FROM dim.vw_CurrentInstrument i
LEFT JOIN LatestInstrumentPrice p
    ON p.instrument_business_key = i.business_key
CROSS JOIN FifthTradingDay f
WHERE p.latest_price_date IS NULL
   OR p.latest_price_date < f.price_date
ORDER BY p.latest_price_date, i.ticker;