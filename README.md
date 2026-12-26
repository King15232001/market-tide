# Market Tide

[Open the Flutter web app](https://king15232001.github.io/market-tide/)

A market research dashboard by Yogesh Gupta. Track spot prices, check next-session forecasts against simple baselines and explore hypothetical losses before taking a position.

## Start here

1. In Markets, search for a ticker or a company. Select a market tab or use the dropdown to see counts. India includes NSE and BSE listings. Stars save this device’s favourites. A directory match is a chart link, with no promise of price availability. The stock directory is a snapshot and may include stale names or omit recent listings.
2. Select a listing to open its provider. Where the same symbol and ISIN are present in the two Indian directories, the viewer uses a labelled BSE chart and a separate NSE link. NSE-only charts open externally. Options entries are links to the exchange chain tools. Select the underlying and expiry there. The private report contains individual historical contracts. Provider restrictions, holidays and delays apply. A chart in the viewer does not change the price series used for the risk and backtest screens.
3. Select a crypto pair to load daily Binance candles. These update about once a minute in an active tab when available. Import a private report to work with historical data for the other markets.
4. Use Risk lab to change a hypothetical cash entry, stop and risk budget, or calculate a long call or put payoff at expiry. Set an in-app threshold on a fresh crypto quote. Browser checks pause when the tab is inactive. These are paper scenarios, not trade recommendations.
5. Check Backtests for the selected series. Import a personal research.json to populate the market-wide table. Full reports are large, so a desktop browser is best.
6. Explore News for external headlines, scheduled events and central bank releases. Headlines are context only.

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


## Symbol directory

The December 2026 reference snapshot covers the [NSE equities](https://nsearchives.nseindia.com/content/equities/EQUITY_L.csv) and [NSE SME](https://nsearchives.nseindia.com/emerge/corporates/content/SME_EQUITY_L.csv) lists, selected BSE equity groups matched by ISIN using [Upstox instrument identifiers](https://upstox.com/developer/api-documentation/instruments/) and the [Nasdaq Trader directories](https://www.nasdaqtrader.com/trader.aspx?id=symboldirdefs) of Nasdaq and other US listings, excluding test issues. ETFs appear in Funds. The US list includes share classes, units, depositary receipts, preferred securities and warrants. Listings can change after the snapshot. OTC listings and all BSE groups are outside the verified scope.

Open a listing to see exchange and company identifiers in Details. Company profiles, financials and charts use TradingView where supported. For NSE-only entries select the external exchange link. Quote availability, refresh time and coverage differ from the directory. A missing data field means unavailable. It does not imply zero.

Additional names, sectors and identifiers come from [FinanceDatabase](https://github.com/JerBouma/FinanceDatabase/tree/b7b8cdb6ed7d5d3391babd85e349eaaab924eef0), © 2023 Jeroen Bouma. The [MIT licence](FinanceDatabase-LICENSE.txt) is included.

## Live desk

Select Live desk in the Flutter header or [open it directly](https://king15232001.github.io/market-tide/live.html). It uses Binance spot trade streams for BTC, ETH and SOL against USDT. Deribit supplies BTC and ETH options. Select expiry to subscribe to up to five nearby strikes on each side. The displayed underlying and premiums use different units. The overall stream status does not indicate that every option has traded recently.

Public rules run while this tab is open. Prices are observed after the rule is created. Reaching or exceeding an upper threshold or reaching or falling below a lower threshold triggers once. A threshold already beyond the current price may trigger immediately. Browser notifications require permission. Rules and events on this page clear on reload.

The private service runs separately at http://127.0.0.1:8787/ by default. Only its owner can configure broker data and server notifications. The public site contains no private feed credentials. Keep the service on loopback or host behind HTTPS with persistent storage. Upstox subscriptions require an active authorised account. US quotes via Alpaca are from IEX. The private desk does not trade or send orders. Quotes, alerts and availability vary by venue.

[Binance streams](https://developers.binance.com/docs/binance-spot-api-docs/web-socket-streams) · [Deribit API](https://docs.deribit.com/) · [Upstox](https://upstox.com/developer/api-documentation/v3/get-market-data-feed/) · [Alpaca](https://docs.alpaca.markets/docs/real-time-stock-pricing-data)
