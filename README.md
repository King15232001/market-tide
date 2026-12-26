# Market Tide

[Open the Flutter web app](https://king15232001.github.io/market-tide/)

A market research dashboard by Yogesh Gupta. Track spot prices, check next-session forecasts against simple baselines and explore hypothetical losses before taking a position.

## Start here

1. Pick a market or search by ticker. Binance spot candles refresh about once a minute in an active tab where the service is available. **Sample** labels mean simulated prices. **Historical** labels mean dated report values.
2. Use Global charts or Exchange charts to look up additional stocks, indices, currencies and commodities through TradingView. Third-party quotes can be delayed or unavailable by exchange or region. They do not feed the internal test.
3. Use Risk lab to change a hypothetical cash entry, stop and risk budget, or calculate a long call or put payoff at expiry. Set an in-app threshold on a fresh crypto quote. Browser checks pause when the tab is inactive. These are paper scenarios, not trade recommendations.
4. Check Backtests for the selected series. Import a personal research.json to populate the market-wide table. Full reports are large, so a desktop browser is best.
5. Explore News for external headlines, scheduled events and central bank releases. Headlines are context only.

## Private analysis

Use Import report → Choose JSON. The page reads the file locally. Reload to clear the report. Stars and thresholds stay in browser storage. The public site connects to the spot provider for selected symbols and to TradingView on demand. Only import reports you trust.

The personal engine uses Python 3.11 or later and the standard library. The owner’s separately scheduled jobs and reports are private. No raw price archive or personal watchlist is included in the public repository. Check the provider’s terms before accessing, exporting or redistributing data. Personal-use data feeds can change, block a request or require a licence.

From the source/ directory, run:

    python engine/analyse.py --quick
    python engine/test_engine.py
    dart test/calculations.dart
    flutter pub get
    flutter run -d chrome

Omit --quick for the larger daily universe. Cache folders and private results should remain outside version control. To build for this Pages path use:

    flutter build web --release --base-href /market-tide/

## Interpreting results

The rule compares today’s close with the close five sessions earlier. It forecasts the direction from the next open to the next close, never the level of the execution price. A flat forecast is skipped. A flat outcome is a miss. Each eligible series contributes up to 60 outcomes. Compare the rule with both always-up and always-down. The better of those two is a hindsight benchmark.

NSE reports use traded rows in selected equity series and equity and index derivatives. For a test, require consecutive session indices, a span of at most 13 calendar days, at least ten trades at the signal close and a valid next bar. The engine screens previous-close discrepancies above 2% in those reports. Indian option tests track the actual premium of a particular underlying, expiry, strike and side. No trading-cost or execution model is included. Options can lose the full premium. Not every quoted contract is tradable at the observed close.

Crypto uses active USDT pairs. Other markets use selected daily series, including a present-day US stock basket, global benchmarks, funds and commodity futures proxies. These categories are not a complete list of tradable products. Different calendars, missing observations, correlated instruments, current-constituent bias, changes of contract and short histories limit comparisons. The test reports historical directional hits, not profit or future probabilities.

## Sources

[NSE reports](https://www.nseindia.com/all-reports) · [Binance public API](https://developers.binance.com/en/docs/products/spot/rest-api) · [Yahoo Finance](https://finance.yahoo.com/) · [US constituents](https://github.com/datasets/s-and-p-500-companies) · [TradingView](https://www.tradingview.com/) · [RBI](https://rbi.org.in/Scripts/rss.aspx) · [Federal Reserve](https://www.federalreserve.gov/feeds/feeds.htm) · [ECB](https://www.ecb.europa.eu/) · [CoinDesk](https://www.coindesk.com/)

DM Sans is distributed with its OFL licence. Flutter and dependency notices ship in the app assets.
