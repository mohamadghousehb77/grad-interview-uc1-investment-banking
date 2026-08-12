-- Business question: For every open position (client + instrument) as of
-- 31-Aug-2025, what is the market value expressed in USD, using the latest
-- price on/before that date and the latest FX rate on/before that date?
USE InvestmentBankingDW;
GO

SELECT
    h.client_business_key,
    h.instrument_business_key,
    i.ticker,
    i.currency_code,
    h.quantity,
    lp.price_date                              AS price_as_of,
    lp.[close]                                  AS local_price,
    CASE WHEN i.currency_code = 'USD' THEN 1
         ELSE fx.rate END                       AS fx_rate_to_usd,
    fx.rate_date                                AS fx_as_of,   -- NULL for USD positions; no FX lookup needed
    h.quantity * lp.[close]
        * CASE WHEN i.currency_code = 'USD' THEN 1 ELSE fx.rate END
                                                 AS market_value_usd
FROM fact.Holding h
CROSS APPLY dim.fn_InstrumentAsOf(h.instrument_business_key, '2025-08-31') i
CROSS APPLY fact.fn_LatestPriceAsOf(h.instrument_business_key, '2025-08-31') lp
OUTER APPLY fact.fn_LatestFxRateAsOf(i.currency_code, 'USD', '2025-08-31') fx
WHERE h.as_of_date = '2025-08-31'
  AND h.quantity <> 0;