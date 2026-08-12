-- Business question: What is the "latest available" market price and FX
-- rate to use for every held instrument as of 31-Aug-2025?
-- Methodology: for each instrument business_key held, take the most recent
-- fact.InstrumentPrice row with price_date <= 2025-08-31 (NOT '=' , since a
-- price may not exist on that exact date for every instrument -- e.g.
-- illiquid names, non-trading days, market holidays). Same "last observation
-- carried forward" logic for FX via fact.ExchangeRate.
USE InvestmentBankingDW;
GO

-- Preview: latest instrument price on/before 31-Aug-2025 for every
-- instrument currently held by any client
SELECT DISTINCT
    h.instrument_business_key,
    lp.price_date  AS latest_price_date,
    lp.[close]     AS latest_close_price
FROM fact.Holding h
CROSS APPLY fact.fn_LatestPriceAsOf(h.instrument_business_key, '2025-08-31') lp
WHERE h.as_of_date = '2025-08-31'
  AND h.quantity <> 0;

-- Preview: latest FX rate (native currency -> USD) on/before 31-Aug-2025
-- for every currency instruments are traded in
SELECT DISTINCT
    i.currency_code,
    fx.rate_date AS latest_rate_date,
    fx.rate      AS latest_rate_to_usd
FROM dim.vw_CurrentInstrument i    -- currency_code is not SCD2-sensitive for this purpose
CROSS APPLY fact.fn_LatestFxRateAsOf(i.currency_code, 'USD', '2025-08-31') fx
WHERE i.currency_code <> 'USD';