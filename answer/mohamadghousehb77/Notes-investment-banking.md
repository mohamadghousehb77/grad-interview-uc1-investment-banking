# Investment Banking SQL Assessment — Assumptions Log & Methodology

## Part A: Query Questions Assumptions Log

* **Q1 (Client portfolio value as of 31-Dec-2025):** Assumes latest holding snapshot on or before 2025-12-31 joined with the latest available instrument price and USD FX rate on or before that date.

* **Q2 (Advisor changes in 2025):** Assumes advisor transitions are measured by counting version records in `dim.ClientAdvisor` created within calendar year 2025 (`effective_from` in 2025).

* **Q3 (Sector change while held):** Assumes an open position spans from the first trade date to the last trade/holding date, intersecting with SCD2 effective date ranges of `dim.Instrument`.

* **Q4 (KYC expired transactions):** Assumes KYC expires when `trade_date >= effective_to` of the client version with no active successor version existing at trade time.

* **Q5 (Delisted holdings):** Assumes active positions are derived from `rpt.vw_LatestHolding` where `quantity > 0` and current instrument status in `dim.vw_CurrentInstrument` equals `'DELISTED'`.

* **Q6 (Realized P&L FIFO):** Assumes standard sequential FIFO lot consumption matching `SELL` trades against prior `BUY` and `TRANSFER_IN` lots for the same client and instrument.

* **Q7 (Top 10 gainers over 90 trading days):** Assumes percentage gain is calculated comparing the latest available dataset price against the close price 90 trading days prior.

* **Q8 (Stale prices):** Assumes stale instruments are those missing price records in `fact.InstrumentPrice` over the trailing 5 trading days relative to the maximum price date in the database.

* **Q9 (Negative holdings):** Assumes data integrity exceptions are identified where holding quantity is negative (`quantity < 0`) or `is_negative_flag = 1`.

* **Q10 (Circular transfers):** Assumes circular transfer chains consist of `TRANSFER_OUT` from Client A to B followed by `TRANSFER_OUT` from B to A for the same instrument and quantity within 30 days.

* **Q11 (Advisor AUM trend MoM):** Assumes month-end portfolio market values from `fact.PortfolioSnapshot` are aggregated per advisor based on active `dim.ClientAdvisor` relationships at snapshot dates.

* **Q12 (Pre-spike purchases):** Assumes a price spike occurs when `close_price` rises by $\ge 15\%$ within 7 calendar days following the purchase date.

* **Q13 (Weighted average purchase price):** Assumes total acquisition cost divided by total acquired quantity across all historical `BUY` and `TRANSFER_IN` transactions.

* **Q14 (Advisor growth ranking):** Assumes annual growth is measured as percentage change in total client portfolio value between the first and last snapshot date of the year.

* **Q15 (Advisor switch followed by decline):** Assumes portfolio decline is identified where market value drops $>20\%$ within 90 days following a client advisor switch date.

---

## Part B: Business Case — Advisor Commission & Valuation Methodology

### August 2025 Advisor Commission & Valuation Strategy

# Investment Banking SQL Assignment - Assumptions Log

This document provides a line-by-line summary of all business assumptions, edge-case logic, and point-in-time conventions applied across the SQL solutions for **Part A** and **Part B** in [jibin-pradeepkumar/grad-interview-uc1-investment-banking](https://github.com/jibin-pradeepkumar/grad-interview-uc1-investment-banking).

---

## Part A: Query Assumptions Log

* **Q1 (q01_portfolio_value_usd.sql):** Evaluates total client portfolio value on `2025-12-31` by multiplying non-zero active position quantities against the latest available closing price on or before `2025-12-31`, converted to USD using the latest exchange rate on or before `2025-12-31`.
* **Q2 (q02_advisor_changes_2025.sql):** Tracks advisor changes via effective date ranges in `dim.ClientAdvisor`. A client with more than 2 advisor changes during calendar year 2025 has more than 3 total advisor record assignments overlapping `2025-01-01` through `2025-12-31`.
* **Q3 (q03_sector_change_while_held.sql):** Compares sector classification changes across adjacent SCD2 versions (`version` and `version + 1`) in `dim.Instrument` against open position windows in `fact.Holding` to identify reclassifications during active client ownership.
* **Q4 (q04_kyc_expired_transactions.sql):** Flags transactions where `fact.[Transaction].trade_date` occurs after the `effective_to` boundary of the client's profile in `dim.Client` without a valid successor profile version active on that trade date.
* **Q5 (q05_delisted_holdings.sql):** Identifies active non-zero client holdings (`quantity > 0`) joined against `dim.vw_CurrentInstrument` where lifecycle status equals `'DELISTED'`.
* **Q6 (q06_fifo_realized_pnl.sql):** Implements First-In, First-Out (FIFO) accounting lot-matching by ordering prior `BUY` transactions chronologically per client and instrument to compute cost basis against each subsequent `SELL` transaction.
* **Q7 (q07_top_10_gainers_90d.sql):** Ranks instruments by percentage price appreciation between the latest price date available in `fact.InstrumentPrice` and the price date ranked exactly 90 trading days prior (`ROW_NUMBER()`).
* **Q8 (q08_stale_prices.sql):** Filters for active instruments whose most recent `price_date` in `fact.InstrumentPrice` is more than 5 trading days behind the global maximum `price_date` across the dataset.
* **Q9 (q09_negative_holdings.sql):** Queries `fact.Holding` for data integrity reconciliation exceptions where position quantity is less than zero (`quantity < 0`) or `is_negative_flag = 1`.
* **Q10 (q10_circular_transfers.sql):** Identifies matching `TRANSFER_OUT` and `TRANSFER_IN` events for the exact same instrument and quantity between Client A and Client B, followed by a reciprocal transfer returning back to Client A within a 30-day window.
* **Q11 (q11_advisor_aum_trend.sql):** Aggregates month-end portfolio snapshot values (`is_month_end = 1`) by the active advisor assigned in `dim.ClientAdvisor` on each snapshot date, applying `LAG()` windowing to calculate Month-over-Month percentage growth.
* **Q12 (q12_pre_spike_purchases.sql):** Flags `BUY` transactions occurring within a 7-day lookahead window preceding a single-day or multi-day price surge of 15% or greater.
* **Q13 (q13_weighted_avg_purchase_price.sql):** Computes cumulative total purchase expenditure divided by cumulative total units acquired across all `BUY` and `TRANSFER_IN` transactions to date per client and instrument.
* **Q14 (q14_advisor_growth_ranking.sql):** Compares aggregate client book valuation between `2025-01-01` and `2025-12-31` mapped through `dim.ClientAdvisor` date boundaries, ranking advisors by annual percentage growth using `RANK()`.
* **Q15 (q15_advisor_switch_decline.sql):** Measures client portfolio market value on the date of an advisor switch (`dim.ClientAdvisor.effective_from`) against the minimum portfolio market value observed in `fact.PortfolioSnapshot` over the subsequent 90 days to identify drops exceeding 20%.

---

## Part B: Business Case Assumptions & Detailed Explanation

* **B1 (b1_advisor_commissions_aug2025.sql):** All transaction commissions in August 2025 are assigned to relationship advisors using point-in-time date matching (`trade_date BETWEEN effective_from AND ISNULL(effective_to, '9999-12-31')`).


* **B2 (b2_portfolio_value_31aug2025.sql):** Client holdings on or before `2025-08-31` are valued using the latest market closing price and FX exchange rate on or before `2025-08-31`, with all final assets converted to USD.


* **B3 (b3_valuation_methodology_notes.md):** Implements carry-forward logic using `CROSS APPLY` and `OUTER APPLY` to ensure non-trading days or missing price dates do not result in null portfolio valuations.


* **B4 (b4_usd_reporting_check.sql):** Validates that all non-USD instruments and cash balances are accurately multiplied by the corresponding exchange rate to produce a uniform USD balance sheet.

### Explanation: Handling Mid-Month Advisor Changes (Client C001)

When evaluating transactional metrics such as commissions during a month where a client transfers advisors (such as client **C001** during August 2025), point-in-time attribution is critical. Joined via SCD2 date boundaries—`trade_date >= effective_from AND (trade_date < effective_to OR effective_to IS NULL)`—the queries attribute transactions strictly to the advisor who managed the client on the exact date the trade was executed. For C001, trades occurring before the mid-month transfer date are assigned to the outgoing advisor, while trades executed on or after that date are assigned to the incoming advisor. 

If a naive `is_current = 1` join were used instead, the database would evaluate only the current active advisor record at query execution time. This would incorrectly retroactively attribute all of C001’s early-August transactions and earned commissions to the incoming advisor. Consequently, historical performance reporting would be corrupted, outgoing advisors would be deprived of earned commission credits, and audit compliance for point-in-time trade responsibility would fail.