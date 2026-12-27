import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:flutter/material.dart';

import 'stats.dart';
import 'chart.dart';

@JS()
external void mtStart(JSFunction callback);
@JS()
external void mtSave(String data);
@JS()
external void mtRefresh();
@JS()
external void mtLive(String s);
@JS()
external void mtListing(String raw);
@JS()
external void mtCoin(String s);
@JS()
external void mtImport();
@JS()
external void mtOpen(String url);
@JS()
external void mtWidget(String kind, String s);

void main() => runApp(
  MaterialApp(
    title: 'Market Tide',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: mint,
        brightness: Brightness.dark,
        surface: panel,
        primary: mint,
      ),
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: 'DM Sans',
        bodyColor: ink,
        displayColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
      ),
    ),
    home: const Desk(),
  ),
);

const names = ['Markets', 'Watchlist', 'Risk lab', 'Backtests', 'News'];
const symbols = [
  Icons.dashboard_outlined,
  Icons.star_border_rounded,
  Icons.shield_outlined,
  Icons.query_stats_rounded,
  Icons.newspaper_outlined,
];
const tv = {
  'India': 'BSE:RELIANCE',
  'US': 'NASDAQ:AAPL',
  'Global': 'TVC:NI225',
  'Indices': 'FOREXCOM:SPXUSD',
  'Crypto': 'COINBASE:BTCUSD',
  'FX': 'FX:EURUSD',
  'Commodities': 'TVC:GOLD',
  'Funds': 'AMEX:SPY',
};
Widget gap([double d = 14]) => SizedBox(width: d, height: d);
Widget tx(
  String s, [
  double size = 14,
  Color color = ink,
  FontWeight weight = FontWeight.w500,
  int? lines,
]) => Text(
  s,
  maxLines: lines,
  overflow: lines == null ? null : TextOverflow.ellipsis,
  style: TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.38,
    letterSpacing: size >= 20 ? -.7 : 0,
  ),
);
Widget head(String s, [double size = 19]) => tx(s, size, ink, FontWeight.w700);
Widget hint(String s) => tx(s, 13, muted);
Widget box(Widget child, {double p = 20, Color color = panel}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(p),
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.lerp(color, const Color(0xff254264), .19)!, color],
    ),
    border: Border.all(color: line),
    borderRadius: BorderRadius.circular(17),
  ),
  child: child,
);
Widget stack(List<Widget> widgets) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: widgets,
);
Widget spread(Widget a, Widget b) => Row(
  children: [
    Expanded(child: a),
    gap(8),
    b,
  ],
);
Widget badge(String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  decoration: BoxDecoration(
    color: color.withValues(alpha: .105),
    borderRadius: BorderRadius.circular(7),
  ),
  child: tx(text, 12, color, FontWeight.w700),
);
Widget action(
  String name,
  VoidCallback cb, {
  IconData? ic,
  bool on = false,
  bool fill = false,
}) => TextButton(
  style: TextButton.styleFrom(
    backgroundColor: fill
        ? mint
        : on
        ? mint.withValues(alpha: .12)
        : null,
    foregroundColor: fill
        ? bg
        : on
        ? mint
        : muted,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    textStyle: const TextStyle(
      fontFamily: 'DM Sans',
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
  ),
  onPressed: cb,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (ic != null) ...[Icon(ic, size: 18), gap(7)],
      Text(name),
    ],
  ),
);
Widget strip(List<Widget> children) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(children: children),
);
Widget two(Widget a, Widget b, {int flex = 2}) => LayoutBuilder(
  builder: (c, s) => s.maxWidth < 910
      ? stack([a, gap(18), b])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: flex, child: a),
            gap(18),
            Expanded(child: b),
          ],
        ),
);

class Desk extends StatefulWidget {
  const Desk({super.key});
  @override
  State<Desk> createState() => _Desk();
}

class _Desk extends State<Desk> {
  final demoData = demo();
  List<Asset> local = [];
  Map<String, Asset> prices = {};
  List<Asset> listing = [], coinList = [];
  String pending = '',
      directoryMessage = 'Loading share directory…',
      coinMessage = '';
  List<Asset> visible = [];
  String? lastQuery;
  int revision = 0;
  bool get usable => priv || active['demo'] != true;
  Asset listingRow(List r) {
    final aliases =
        const {
          'ETERNAL': 'ZOMATO',
          'TMPV': 'TATAMOTORS',
          'TMCV': 'TATAMOTORS',
          'SBIN': 'SBI',
          'RELIANCE': 'RIL',
          'HDFCBANK': 'HDFC BANK',
          'M&M': 'MAHINDRA',
          'BANKNIFTY': 'BANK NIFTY',
        }[r[1]] ??
        '';
    final terms = '${r.join(" ")} $aliases'.toUpperCase();
    return {
      's': r[1],
      'n': r[2],
      'g': r[0],
      'x': r[3],
      'tv': r[4],
      'y': r[5],
      'terms': terms,
      'compact': terms.replaceAll(RegExp('[^A-Z0-9]'), ''),
    };
  }

  Map totals = {};
  List stories = [];
  Set<String> stars = {};
  Map alarms = {};
  String group = 'All', filter = '', error = '', created = '';
  bool priv = false, candles = true;
  int view = 0, period = 30;
  late Asset active;
  late Timer timer;
  final query = TextEditingController(), scroll = ScrollController();
  int now = DateTime.now().millisecondsSinceEpoch;
  List<Asset> get pool => priv
      ? local
      : [
          ...listing,
          ...prices.values,
          ...coinList.where((e) => !prices.containsKey(e['s'])),
        ];
  String id(Asset a) => a['tv'] != null
      ? 'directory|${a['g']}|${a['tv']}'
      : '${a['g']}|${a['s']}';
  void save() =>
      mtSave(jsonEncode({'stars': stars.toList(), 'alarms': alarms}));
  @override
  void initState() {
    super.initState();
    active = demoData[11];
    mtStart(
      ((JSString data) {
        receive(data.toDart);
      }).toJS,
    );
    timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => setState(() => now = DateTime.now().millisecondsSinceEpoch),
    );
  }

  @override
  void dispose() {
    timer.cancel();
    query.dispose();
    scroll.dispose();
    super.dispose();
  }

  void receive(String msg) {
    if (!mounted) return;
    try {
      final m = jsonDecode(msg);
      final data = m['data'];
      setState(() {
        switch (m['kind']) {
          case 'asset':
            final a = data as Asset;
            if (!prices.containsKey(a['s'])) revision++;
            prices[a['s']] = a;
            now = DateTime.now().millisecondsSinceEpoch;
            if (!priv && (active['s'] == a['s'] || pending == a['s'])) {
              if (pending == a['s']) pending = '';
              active = a;
              error = '';
            }
            final alert = alarms[id(a)];
            if (alert != null && alert['hit'] != true && fresh(a)) {
              final price = closes(a).last;
              if ((alert['up']
                  ? price >= alert['level']
                  : price <= alert['level'])) {
                alert['hit'] = true;
                save();
                notify(
                  'Price threshold reached · ${a['s']} at ${numText(price)}',
                );
              }
            }
            break;
          case 'prefs':
            stars = Set<String>.from(data['stars'] ?? []);
            alarms = data['alarms'] ?? {};
            break;
          case 'directory':
            listing = [for (final r in data) listingRow(r)];
            directoryMessage = '';
            revision++;
            break;
          case 'directoryError':
            directoryMessage = data;
            break;
          case 'feedError':
            if (!priv && (pending == data || active['s'] == data)) {
              if (pending == data) pending = '';
              error = '$data unavailable. Retry or use Global charts.';
            }
            break;
          case 'coinError':
            coinMessage = data;
            break;
          case 'coins':
            coinMessage = '';
            coinList = [
              for (final s in data)
                <String, dynamic>{'s': s, 'n': 'Binance spot', 'g': 'Crypto'},
            ];
            revision++;
            break;
          case 'error':
            if (!priv || data.toString().contains('research.json'))
              error = data;
            break;
          case 'private':
            local = List<Asset>.from(data['assets']);
            totals = data['summary'] ?? {};
            stories = data['news'] ?? [];
            created = data['created'] ?? '';
            mode(true);
            break;
        }
      });
    } catch (_) {
      notify('Unable to read this report. Use Market Tide research.json.');
    }
  }

  bool fresh(Asset a) =>
      a['received'] != null &&
      now - a['received'] <= 120000 &&
      a['date'] == DateTime.now().toUtc().toIso8601String().substring(0, 10);
  void notify(String s) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(s)));
  }

  void mode(bool private) {
    priv = private;
    pending = '';
    revision++;
    reset();
    view = 0;
    error = '';
    active = priv
        ? local.firstWhere(
            (a) => a['s'] == 'RELIANCE',
            orElse: () => local.first,
          )
        : prices['BTCUSDT'] ?? demoData[11];
  }

  void reset() {
    group = 'All';
    filter = '';
    query.clear();
  }

  void go(int i) {
    setState(() {
      view = i;
      reset();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void choose(Asset a) {
    setState(() {
      active = a;
      pending = '';
      view = 0;
      error = '';
    });
    if (!priv && a['g'] == 'Crypto') mtCoin(a['s']);
    if (scroll.hasClients)
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
  }

  void favourite(Asset a) {
    setState(() {
      revision++;
      if (!stars.add(id(a))) stars.remove(id(a));
      save();
    });
  }

  Widget star(Asset a) => IconButton(
    tooltip: stars.contains(id(a))
        ? 'Remove from watchlist'
        : 'Add to watchlist',
    onPressed: () => favourite(a),
    icon: Icon(
      stars.contains(id(a)) ? Icons.star_rounded : Icons.star_border_rounded,
      color: stars.contains(id(a)) ? gold : muted,
      size: 21,
    ),
  );
  String name(Asset a) => a['s'];
  String source(Asset a) => a['demo'] == true
      ? 'Sample'
      : a['received'] != null
      ? fresh(a)
            ? 'Spot · 60s'
            : 'Stale'
      : 'Historical';
  Color tone(Asset a) => fresh(a)
      ? mint
      : a['received'] != null
      ? rose
      : a['demo'] == true
      ? gold
      : blue;
  Widget logo() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        decoration: BoxDecoration(
          color: mint,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.all(7),
        child: const Icon(Icons.waves_rounded, color: bg, size: 24),
      ),
      gap(10),
      head('Market Tide', 21),
    ],
  );
  Widget tab(int i) =>
      action(names[i], () => go(i), ic: symbols[i], on: view == i);
  Widget banner(bool compact) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xff102339), Color(0xff0b1427), Color(0xff102b33)],
      ),
      border: Border(bottom: BorderSide(color: line)),
    ),
    padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 30, vertical: 15),
    child: Row(
      children: [
        if (compact)
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: logo()),
            ),
          )
        else
          logo(),
        if (!compact) const Spacer(),
        if (!compact) ...[for (int i = 0; i < 5; i++) tab(i), const Spacer()],
        if (local.isNotEmpty)
          IconButton(
            tooltip: priv ? 'Use public feeds' : 'Use private report',
            onPressed: () => setState(() => mode(!priv)),
            icon: Icon(priv ? Icons.public : Icons.lock_outline, color: mint),
          ),
        if (compact)
          IconButton(
            tooltip: 'Live desk',
            icon: const Icon(Icons.sensors, color: mint),
            onPressed: () => mtLive(''),
          )
        else
          action('Live desk', () => mtLive(''), on: true, ic: Icons.sensors),
        gap(6),
        action(
          compact ? 'Import' : 'Import report',
          importHelp,
          ic: Icons.file_upload_outlined,
          fill: true,
        ),
      ],
    ),
  );
  void importHelp() => showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: const Text('Private analysis'),
      content: SizedBox(
        width: 410,
        child: stack([
          hint(
            'Open research.json from your private report. The file stays in browser memory and clears on reload. Your favourites and thresholds are stored on this device.',
          ),
          gap(),
          hint(
            'Reports are dated snapshots. The scheduled private run is available to the owner through GitHub Actions. Only import files you trust.',
          ),
        ]),
      ),
      actions: [
        action(
          'Private runs',
          () => mtOpen(
            'https://github.com/King15232001/market-tide-research/actions',
          ),
        ),
        action('Cancel', () => Navigator.pop(ctx)),
        action('Choose JSON', () {
          Navigator.pop(ctx);
          mtImport();
        }, fill: true),
      ],
    ),
  );
  Widget changeChip(Asset a) =>
      badge(pc(change(a)), change(a) >= 0 ? mint : rose);
  Widget card(Asset a, double width) => SizedBox(
    width: width,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => choose(a),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: id(a) == id(active)
                  ? const [Color(0xff144745), Color(0xff102632)]
                  : const [Color(0xff182940), Color(0xff0d1729)],
            ),
            border: Border.all(
              color: id(a) == id(active) ? mint.withValues(alpha: .55) : line,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: stack([
            spread(
              tx(name(a), 14, ink, FontWeight.w700, 1),
              tx(source(a), 11, tone(a)),
            ),
            gap(9),
            Row(
              children: [
                Expanded(
                  child: stack([
                    tx(numText(closes(a).last), 19, ink, FontWeight.w700, 1),
                    tx(pc(change(a)), 12, change(a) >= 0 ? mint : rose),
                  ]),
                ),
                CustomPaint(
                  size: const Size(62, 36),
                  painter: PricePlot(
                    (a['v'] as List).reversed
                        .take(24)
                        .toList()
                        .reversed
                        .toList(),
                    mini: true,
                  ),
                ),
              ],
            ),
          ]),
        ),
      ),
    ),
  );
  Widget rail(List<Asset> rows) => LayoutBuilder(
    builder: (c, s) {
      final keys = priv
          ? ['^NSEI', '^GSPC', 'RELIANCE', 'GC=F', 'BTCUSDT']
          : ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'XRPUSDT', 'BNBUSDT'];
      final list = [
        for (final k in keys) ...rows.where((a) => a['s'] == k).take(1),
      ];
      return strip([
        for (int i = 0; i < list.length; i++) ...[
          if (i > 0) gap(12),
          card(
            list[i],
            max(
              202,
              (s.maxWidth - 12 * (list.length - 1)) / max(1, list.length) - .1,
            ),
          ),
        ],
      ]);
    },
  );
  Widget board(List<Asset> rows, bool small) {
    final a = active, bs = a['v'] as List;
    final subset = bs.skip(max(0, bs.length - period)).toList();
    return box(
      stack([
        spread(
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [head(name(a), 22), badge(source(a), tone(a)), star(a)],
          ),
          IconButton(
            tooltip: 'Risk lab',
            onPressed: () => go(2),
            icon: const Icon(Icons.shield_outlined, color: mint),
          ),
        ),
        hint('${a['n']}  /  ${a['src']}  /  ${a['date']}'),
        gap(),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            head(numText(bs.last[4]), 32),
            tx(a['currency'], 14, muted),
            if (bs.length > 1) changeChip(a),
          ],
        ),
        if (a['lot'] != null)
          hint(
            'Lot ${a['lot']}  ·  Open interest ${a['oi']}  ·  Expiry ${a['expiry']}',
          ),
        gap(),
        strip([
          for (final n in [7, 30, 60, 100])
            action('${n}D', () => setState(() => period = n), on: period == n),
          gap(6),
          IconButton(
            tooltip: 'Candlesticks',
            onPressed: () => setState(() => candles = true),
            icon: Icon(Icons.candlestick_chart, color: candles ? mint : muted),
          ),
          IconButton(
            tooltip: 'Line chart',
            onPressed: () => setState(() => candles = false),
            icon: Icon(Icons.show_chart, color: !candles ? mint : muted),
          ),
        ]),
        gap(),
        ChartView(
          subset,
          candles,
          key: ValueKey('${id(a)}-$period-$candles-${bs.length}'),
        ),
        gap(8),
        hint(
          '${subset.length} daily bars · ${a['partial'] == true
              ? 'Last candle open · UTC · fetched ${DateTime.fromMillisecondsSinceEpoch(a['received'], isUtc: true).toIso8601String().substring(11, 19)}'
              : a['demo'] == true
              ? 'Illustration only'
              : 'Completed observations'}',
        ),
      ]),
      p: small ? 14 : 21,
    );
  }

  Widget instruments(List<Asset> rows) {
    final counts = <String, int>{};
    for (final a in rows) {
      if (view == 1 && !stars.contains(id(a))) continue;
      counts.update(a['g'], (c) => c + 1, ifAbsent: () => 1);
    }
    final groups = ['All', ...counts.keys];
    final key = '$filter|$group|$view|$revision';
    if (lastQuery != key) {
      final exact = <Asset>[], starts = <Asset>[], rest = <Asset>[];
      final words = filter
          .split(RegExp(r'[\s:]+'))
          .where((w) => w.isNotEmpty)
          .toList();
      final plain = filter.replaceAll(RegExp('[^A-Z0-9]'), '');
      for (final a in rows) {
        if (view == 1 && !stars.contains(id(a))) continue;
        if (group != 'All' && group != a['g']) continue;
        final symbol = a['s'] as String;
        if (filter.isEmpty) {
          rest.add(a);
          continue;
        }
        if (symbol == filter) {
          exact.add(a);
          continue;
        }
        if (symbol.startsWith(filter)) {
          starts.add(a);
          continue;
        }
        final terms = a['terms'] ?? '$symbol ${a['n']}'.toUpperCase();
        if (terms.contains(filter) ||
            (words.length > 1 && words.every((w) => terms.contains(w))) ||
            (plain.length > 1 &&
                a['compact'] != null &&
                a['compact'].contains(plain)))
          rest.add(a);
      }
      visible = [...exact, ...starts, ...rest];
      lastQuery = key;
    }
    final results = visible;
    final total = results.length;
    return box(
      stack([
        spread(
          head(view == 1 ? 'Saved instruments' : 'Instruments'),
          badge(numText(total, 0), blue),
        ),
        if (!priv && directoryMessage.isNotEmpty)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              hint(directoryMessage),
              if (directoryMessage.contains('Retry'))
                action('Retry', () => mtRefresh(), on: true),
            ],
          ),
        if (!priv && coinMessage.isNotEmpty) hint(coinMessage),
        gap(10),
        if (view == 0) ...[
          strip([
            for (final g in [
              'All',
              'India',
              'US',
              'Global',
              'Crypto',
              'Options',
              'Funds',
              'Indices',
              'FX',
              'Commodities',
              'Futures',
            ])
              if (groups.contains(g))
                action(
                  g,
                  () => setState(() {
                    group = g;
                    filter = '';
                    query.clear();
                  }),
                  on: g == group,
                ),
          ]),
          gap(9),
        ],
        if (priv)
          Wrap(
            children: [
              action(
                'Search full directory',
                () {
                  final text = query.text;
                  setState(() {
                    mode(false);
                    query.text = text;
                    filter = text.trim().toUpperCase();
                  });
                },
                on: true,
                ic: Icons.public,
              ),
            ],
          ),
        TextField(
          controller: query,
          onChanged: (v) => setState(() => filter = v.trim().toUpperCase()),
          decoration: InputDecoration(
            hintText: priv
                ? 'Search report'
                : 'Ticker, company, BSE code or ISIN',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: filter.isEmpty
                ? null
                : IconButton(
                    onPressed: () => setState(() {
                      query.clear();
                      filter = '';
                    }),
                    icon: const Icon(Icons.clear, size: 17),
                  ),
          ),
        ),
        gap(8),
        DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: groups.contains(group) ? group : 'All',
            dropdownColor: panel,
            items: [
              for (final g in groups)
                DropdownMenuItem(
                  value: g,
                  child: tx(
                    g == 'All'
                        ? 'All markets'
                        : '$g   ·   ${numText(counts[g]!, 0)}',
                  ),
                ),
            ],
            onChanged: (v) => setState(() => group = v!),
          ),
        ),
        const Divider(color: line),
        SizedBox(
          height: view == 1 ? 505 : 329,
          child: total == 0
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      hint(
                        view == 1 && filter.isEmpty
                            ? 'Star an instrument in Markets.'
                            : priv
                            ? 'No match in the imported report.'
                            : 'No match in this selection.',
                      ),
                      if (filter.isNotEmpty && (group != 'All' || view == 1))
                        action(
                          'Search all markets',
                          () => setState(() {
                            group = 'All';
                            view = 0;
                          }),
                          on: true,
                        ),
                      if (filter.isNotEmpty && !priv)
                        action(
                          'Look up on Yahoo Finance',
                          () => mtOpen(
                            'https://finance.yahoo.com/lookup?s=${Uri.encodeComponent(filter)}',
                          ),
                          ic: Icons.open_in_new,
                          on: true,
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  key: ValueKey('$filter-$group-$view'),
                  primary: false,
                  itemCount: total,
                  itemBuilder: (c, i) {
                    final row = results[i];
                    final a = !priv && row['g'] == 'Crypto'
                        ? prices[row['s']] ?? row
                        : row;
                    if (a['tv'] != null || a['v'] == null) {
                      final loading = pending == a['s'];
                      return InkWell(
                        onTap: () {
                          if (a['tv'] != null) {
                            mtListing(jsonEncode(a));
                            return;
                          }
                          setState(() {
                            pending = a['s'];
                            error = '';
                            view = 0;
                          });
                          mtCoin(a['s']);
                          if (scroll.hasClients) scroll.jumpTo(0);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              star(a),
                              Expanded(
                                child: stack([
                                  tx(a['s'], 14, ink, FontWeight.w700, 1),
                                  tx(a['n'], 12, muted, FontWeight.w500, 1),
                                ]),
                              ),
                              gap(5),
                              tx(
                                loading ? 'Loading…' : a['x'] ?? 'Load',
                                11,
                                blue,
                              ),
                              gap(4),
                              Icon(
                                a['g'] == 'Options'
                                    ? Icons.open_in_new
                                    : Icons.show_chart,
                                size: 17,
                                color: mint,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return InkWell(
                      onTap: () => choose(a),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          border: const Border(bottom: BorderSide(color: line)),
                          color: id(active) == id(a)
                              ? mint.withValues(alpha: .04)
                              : null,
                        ),
                        child: Row(
                          children: [
                            star(a),
                            Expanded(
                              child: stack([
                                tx(
                                  name(a),
                                  14,
                                  ink,
                                  FontWeight.w700,
                                  a['g'] == 'Options' ? 2 : 1,
                                ),
                                tx(
                                  '${a['g']} · ${source(a)}',
                                  11,
                                  tone(a),
                                  FontWeight.w500,
                                  1,
                                ),
                              ]),
                            ),
                            gap(6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                tx(numText(closes(a).last), 14),
                                tx(
                                  pc(change(a)),
                                  12,
                                  change(a) >= 0 ? mint : rose,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
      p: 15,
    );
  }

  Widget drivers() {
    final rows = <Widget>[];
    for (final tick in [
      '^NSEI',
      '^GSPC',
      '^VIX',
      '^TNX',
      'INR=X',
      'BZ=F',
      'GC=F',
      'BTCUSDT',
    ]) {
      final r = local.where((a) => a['s'] == tick);
      if (r.isEmpty) continue;
      final a = r.first;
      rows.add(
        SizedBox(
          width: 210,
          child: InkWell(
            onTap: () => choose(a),
            child: box(
              stack([
                spread(tx(tick, 14, ink, FontWeight.w700), changeChip(a)),
                gap(5),
                tx(a['n'], 13, muted, FontWeight.w500, 1),
                gap(4),
                hint(a['date']),
              ]),
              p: 13,
            ),
          ),
        ),
      );
    }
    return box(
      stack([
        head('Cross-market context'),
        gap(6),
        hint(
          'Latest daily moves across equity indices, volatility, yields, currencies and commodities. Dates can differ. These moves are context, not explanations of cause.',
        ),
        gap(),
        Wrap(spacing: 10, runSpacing: 10, children: rows),
      ]),
    );
  }

  Widget statsCard() {
    final a = active;
    final s = scores(a), n = s[0];
    final down = n - s[2] - s[4];
    final best = max(s[2], down);
    final v = closes(a);
    final atr = range14(a);
    return box(
      stack([
        spread(
          head('Signal check'),
          action('Backtests', () => go(3), ic: Icons.arrow_outward),
        ),
        gap(10),
        Wrap(
          spacing: 28,
          runSpacing: 14,
          children: [
            fact('5-session trend', bias(a)),
            fact('Direction hits', hit(n, s[1])),
            fact('Always up', hit(n, s[2])),
            fact('Always down', hit(n, down)),
            fact('Tests', '$n'),
            fact('14-bar range', numText(atr)),
          ],
        ),
        gap(),
        tx(
          a['demo'] == true
              ? 'Simulated prices. No trading signal.'
              : n < 30
              ? 'Too few observations for a reliable comparison.'
              : s[1] <= best
              ? 'No measured edge over the better fixed direction.'
              : 'Ahead of both baselines in this sample only. No validated trade.',
          14,
          gold,
        ),
        gap(8),
        hint(
          'Measure after close for the next session’s open-to-close move. Flat outcomes count as misses. Prices can gap.',
        ),
        if (atr > 0) ...[
          gap(),
          hint(
            'Recent 20-bar low / high   ${numText(v.reversed.take(20).reduce(min))}  /  ${numText(v.reversed.take(20).reduce(max))}  ·  Closing prices',
          ),
        ],
      ]),
    );
  }

  Widget fact(String k, String v) => stack([hint(k), gap(3), head(v, 18)]);
  Widget overview(List<Asset> rows, bool small) => stack([
    if (priv || prices.isNotEmpty) ...[
      rail(priv ? rows : prices.values.toList()),
      gap(18),
    ],
    if (MediaQuery.sizeOf(context).width < 970) ...[
      instruments(rows),
      gap(18),
      if (usable) board(rows, small),
    ] else if (usable)
      two(board(rows, small), instruments(rows))
    else
      instruments(rows),
    gap(18),
    if (usable) statsCard(),
    if (!priv) ...[
      gap(10),
      hint(
        'Shares open in the chart viewer. BSE data can be end of day. NSE charts and option chains open on the provider site. Use a private report for historical stock and contract analysis.',
      ),
    ],
    gap(18),
    if (priv) ...[drivers(), gap(18)],
    box(
      stack([
        head('Exchange charts'),
        gap(7),
        hint(
          'Open a TradingView chart and search for a symbol. Exchanges may delay or restrict quotes. External charts are separate from the signal test.',
        ),
        gap(10),
        Wrap(
          children: [
            for (final k in tv.keys)
              action(
                k,
                () => mtWidget('advanced-chart', tv[k]!),
                on: true,
                ic: Icons.open_in_new,
              ),
          ],
        ),
      ]),
    ),
  ]);
  Widget tests() {
    final entries = priv ? totals.entries.toList() : <MapEntry>[];
    return stack([
      statsCard(),
      gap(18),
      box(
        stack([
          head('Market-wide direction test'),
          gap(),
          hint(
            entries.isEmpty
                ? 'Import research.json to see measured results by asset class. Sample data is excluded.'
                : 'Each eligible instrument contributes up to 60 outcomes. Figures are pooled by observation. Correlated contracts are not independent trials.',
          ),
          gap(),
          if (entries.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 25,
                columns: [
                  for (final name in [
                    'Market',
                    'Tested',
                    'Outcomes',
                    'Rule',
                    'Always up',
                    'Always down',
                    'Flat',
                  ])
                    DataColumn(label: Text(name)),
                ],
                rows: [for (final row in entries) testRow(row.key, row.value)],
              ),
            ),
          gap(),
          head('How it works', 17),
          gap(7),
          hint(
            'After the close, compare the closing price with five sessions earlier. A rise forecasts an up session, a fall forecasts down. Skip unchanged signals. Score only the next open to close. The last unfinished crypto bar is excluded.',
          ),
          gap(),
          hint(
            'NSE tests use traded prices and a minimum of ten trades on the signal day. Options are tracked by underlying, strike, side and expiry. A decline in premium is not a profitable short trade by itself.',
          ),
          gap(),
          hint(
            'These are descriptive tests, not expected returns. Current listings create survivorship bias. No transaction costs, spreads, liquidity, tax, execution or forward validation are modelled.',
          ),
        ]),
      ),
    ]);
  }

  DataRow testRow(String g, Map m) {
    int n = m['tests'] ?? 0,
        up = m['up'] ?? 0,
        d = n - up - ((m['flat'] ?? 0) as int);
    return DataRow(
      cells: [
        for (final v in [
          g,
          numText(m['tested'] ?? 0, 0),
          numText(n, 0),
          hit(n, m['correct'] ?? 0),
          hit(n, up),
          hit(n, d),
          numText(m['flat'] ?? 0, 0),
        ])
          DataCell(Text(v)),
      ],
    );
  }

  Widget news() => stack([
    box(
      stack([
        head('Market moving events'),
        gap(8),
        hint(
          'Explore breaking headlines and upcoming economic releases. News is context and does not enter the price-only backtest.',
        ),
        gap(),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            action(
              'Live headlines',
              () => mtWidget('timeline', ''),
              fill: true,
              ic: Icons.newspaper,
            ),
            action(
              'Economic calendar',
              () => mtWidget('events', ''),
              on: true,
              ic: Icons.event,
            ),
          ],
        ),
        gap(),
        Wrap(
          children: [
            for (final link in {
              'Reserve Bank of India': 'https://rbi.org.in/Scripts/rss.aspx',
              'Federal Reserve':
                  'https://www.federalreserve.gov/feeds/feeds.htm',
              'ECB': 'https://www.ecb.europa.eu/press/pr/html/index.en.html',
              'SEC filings': 'https://www.sec.gov/edgar/search/',
              'CoinDesk': 'https://www.coindesk.com/',
            }.entries)
              action(link.key, () => mtOpen(link.value), ic: Icons.north_east),
          ],
        ),
      ]),
    ),
    gap(),
    if (priv) ...[drivers(), gap(18)],
    if (priv && stories.isNotEmpty)
      box(
        stack([
          head('From your report'),
          gap(),
          for (final r in stories)
            ListTile(
              onTap: () => mtOpen(r[2]),
              title: tx(r[1], 15),
              subtitle: hint('${r[0]}   ${r[3]}'),
              trailing: const Icon(Icons.arrow_outward, size: 17),
            ),
        ]),
      ),
  ]);
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final small = width < 760, compact = width < 1080;
    final data = pool;
    final warning = priv
        ? 'Private snapshot · ${created.split("T").first} · ${data.length} instruments · No live stock or option quotes'
        : !prices.values.any(fresh)
        ? 'No fresh spot quotes · Search shares and open exchange charts below'
        : 'Search by company or ticker · Exchange charts may be delayed · Crypto spot updates every minute';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            banner(compact),
            Expanded(
              child: SingleChildScrollView(
                controller: scroll,
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: small ? 12 : 28,
                      vertical: 22,
                    ),
                    constraints: const BoxConstraints(maxWidth: 1520),
                    child: stack([
                      SizedBox(
                        height: 24,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.waves_rounded,
                              color: mint,
                              size: 18,
                            ),
                            gap(8),
                            tx(
                              priv
                                  ? 'PRIVATE REPORT'
                                  : 'MARKET TIDE   /   RESEARCH',
                              11,
                              mint,
                              FontWeight.w700,
                            ),
                            gap(14),
                            Expanded(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: 1),
                                key: ValueKey(view),
                                duration: Duration(
                                  milliseconds:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? 0
                                      : 900,
                                ),
                                curve: Curves.easeOutCubic,
                                builder: (_, t, child) => CustomPaint(
                                  size: const Size(double.infinity, 24),
                                  painter: TideLines(t),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      gap(10),
                      spread(
                        head(
                          [
                            'Market overview',
                            'Your watchlist',
                            'Risk lab',
                            'Historical tests',
                            'News & events',
                          ][view],
                          small ? 24 : 34,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!small)
                              action(
                                'Global charts',
                                () => mtWidget('advanced-chart', 'NASDAQ:AAPL'),
                                ic: Icons.public,
                                on: true,
                              ),
                            if (!priv)
                              IconButton(
                                tooltip: 'Refresh spot quotes',
                                icon: const Icon(Icons.refresh_rounded),
                                onPressed: () => mtRefresh(),
                              ),
                          ],
                        ),
                      ),
                      gap(5),
                      tx(warning, 13, priv ? blue : muted),
                      if (error.isNotEmpty) ...[gap(5), tx(error, 13, gold)],
                      if (pending.isNotEmpty) hint('Loading $pending…'),
                      gap(18),
                      AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: MediaQuery.disableAnimationsOf(context)
                              ? 0
                              : 360,
                        ),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, .018),
                              end: Offset.zero,
                            ).animate(a),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(view),
                          child: !usable && [2, 3].contains(view)
                              ? box(
                                  hint(
                                    'Select a spot quote in Markets or import a private report to use this tool.',
                                  ),
                                )
                              : switch (view) {
                                  1 => instruments(data),
                                  2 => Risk(
                                    active,
                                    key: ValueKey(id(active)),
                                    enabled: fresh(active),
                                    alarm: alarms[id(active)],
                                    onAlert: (value) {
                                      setState(() {
                                        if (value == null) {
                                          alarms.remove(id(active));
                                        } else {
                                          alarms[id(active)] = value;
                                        }
                                        save();
                                      });
                                    },
                                  ),
                                  3 => tests(),
                                  4 => news(),
                                  _ => overview(data, small),
                                },
                        ),
                      ),
                      gap(26),
                      hint(
                        'Market Tide   /   Yogesh Gupta     •     Research only. Prices may be delayed. No orders or personalised advice.',
                      ),
                      gap(18),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: view,
              onDestinationSelected: go,
              height: 70,
              backgroundColor: panel,
              indicatorColor: mint.withValues(alpha: .14),
              destinations: [
                for (int i = 0; i < 5; i++)
                  NavigationDestination(
                    icon: Icon(symbols[i], color: view == i ? mint : muted),
                    label: ['Markets', 'Saved', 'Risk', 'Tests', 'News'][i],
                  ),
              ],
            )
          : null,
    );
  }
}

class Risk extends StatefulWidget {
  final Asset a;
  final Function(Map?) onAlert;
  final Map? alarm;
  final bool enabled;
  const Risk(
    this.a, {
    super.key,
    required this.enabled,
    required this.alarm,
    required this.onAlert,
  });
  @override
  State<Risk> createState() => _RiskState();
}

class _RiskState extends State<Risk> {
  late double entry, stop, level, premium, strike, spot, units;
  double capital = 100000, risk = 1;
  bool call = true;
  @override
  void initState() {
    super.initState();
    final a = widget.a;
    final p = closes(a).last;
    entry = p;
    stop = p - min(p * .9, max(p * .01, range14(a) * 1.5));
    level = p * 1.02;
    strike = double.tryParse('${a['strike']}') ?? p;
    spot = strike;
    premium = a['g'] == 'Options' ? p : p * .03;
    units = double.tryParse('${a['lot']}') ?? 1;
    call = a['side'] != 'PE';
  }

  Widget field(String text, double v, Function(double) write) => SizedBox(
    width: 165,
    child: TextFormField(
      initialValue: v.toStringAsFixed(12).replaceFirst(RegExp(r'\.?0+$'), ''),
      decoration: InputDecoration(labelText: text),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (s) {
        final x = double.tryParse(s.trim());
        setState(
          () => write(x != null && x.isFinite && x >= 0 && x < 1e14 ? x : -1),
        );
      },
    ),
  );
  Widget fact(String s, String v) => stack([hint(s), head(v, 18)]);
  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final budget = capital * risk / 100;
    final valid =
        capital > 0 && risk > 0 && risk <= 100 && entry > stop && stop > 0;
    final rawQty = valid ? min(budget / (entry - stop), capital / entry) : 0.0;
    final qty = rawQty.isFinite && rawQty < 9007199254740991
        ? rawQty.floor()
        : 0;
    final ok =
        strike > 0 && premium > 0 && units >= 1 && units % 1 == 0 && spot >= 0;
    final pnl = optionNet(call, spot, strike, premium, units);
    return stack([
      tx(
        '${a['s']}  /  ${a['currency']}   ·   ${a['src']}   ·   ${a['date']}',
        15,
        mint,
      ),
      gap(),
      two(
        box(
          stack([
            head('Position size scenario'),
            gap(9),
            hint(
              'Illustrative entry at the displayed price, with a stop based on recent daily ranges. Change both to stress-test your own plan.',
            ),
            gap(22),
            Wrap(
              spacing: 14,
              runSpacing: 18,
              children: [
                field('Cash available', capital, (v) => capital = v),
                field('Risk budget %', risk, (v) => risk = v),
                field('Entry price', entry, (v) => entry = v),
                field('Stop price', stop, (v) => stop = v),
              ],
            ),
            gap(18),
            if (valid && qty == 0)
              tx(
                rawQty < 1
                    ? 'Budget permits no whole units at this risk level.'
                    : 'Quantity outside supported range.',
                14,
                gold,
              )
            else if (valid)
              Wrap(
                spacing: 22,
                runSpacing: 14,
                children: [
                  fact('Whole units', numText(qty, 0)),
                  fact('Loss at stop', numText(qty * (entry - stop))),
                  fact('2× risk level', numText(entry + 2 * (entry - stop))),
                ],
              )
            else
              tx(
                'Use a positive budget up to 100% and a stop below entry.',
                14,
                rose,
              ),
            gap(16),
            hint(
              'Whole cash units only. No leverage. Gaps or slippage can make actual losses larger. The levels are hypothetical.',
            ),
          ]),
        ),
        box(
          stack([
            head('Threshold alert'),
            gap(10),
            hint(
              'Checks a fresh spot price about once a minute while this page is open. Reconnect or keep the tab visible. No guarantee of delivery.',
            ),
            gap(20),
            if (widget.enabled) ...[
              field('Threshold', level, (v) => level = v),
              gap(),
              if (level > 0 && level != closes(a).last)
                action(
                  'Alert ${level > closes(a).last ? 'above' : 'below'} ${numText(level)}',
                  () => widget.onAlert({
                    'level': level,
                    'up': level > closes(a).last,
                    'hit': false,
                  }),
                  fill: true,
                ),
            ] else
              tx(
                'Choose an updating crypto feed. Delayed and sample prices cannot trigger alerts.',
                14,
                gold,
              ),
            if (widget.alarm != null) ...[
              gap(),
              tx(
                '${widget.alarm!['hit'] == true ? 'Triggered' : 'Watching'} · ${widget.alarm!['level']}',
              ),
              action('Remove alert', () => widget.onAlert(null)),
            ],
          ]),
        ),
        flex: 1,
      ),
      gap(18),
      box(
        stack([
          spread(head('Long option at expiry'), badge('Paper only', gold)),
          gap(9),
          hint(
            'Enter the strike, premium per unit, total units and a hypothetical settlement price. Defaults are illustrative unless an option contract is selected.',
          ),
          gap(),
          Row(
            children: [
              action('Call', () => setState(() => call = true), on: call),
              action('Put', () => setState(() => call = false), on: !call),
            ],
          ),
          gap(20),
          Wrap(
            spacing: 14,
            runSpacing: 18,
            children: [
              field('Strike', strike, (v) => strike = v),
              field('Premium', premium, (v) => premium = v),
              field('Units', units, (v) => units = v),
              field('Settlement', spot, (v) => spot = v),
            ],
          ),
          gap(20),
          if (ok)
            Wrap(
              spacing: 30,
              runSpacing: 16,
              children: [
                fact(
                  'Break-even',
                  !call && premium > strike
                      ? 'Unreachable'
                      : numText(strike + (call ? premium : -premium)),
                ),
                fact('Premium at risk', numText(units * premium)),
                fact('Expiry P&L', numText(pnl)),
              ],
            )
          else
            tx('Use positive values and whole units.', 14, rose),
          gap(),
          hint(
            'A purchased option can lose the full premium. Excludes exercise fees, taxes, physical settlement and pre-expiry changes in volatility and time value.',
          ),
        ]),
      ),
    ]);
  }
}

class TideLines extends CustomPainter {
  final double t;
  TideLines(this.t);
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    for (int n = 0; n < 6; n++) {
      final path = Path()..moveTo(0, 12);
      for (double x = 0; x <= s.width * t; x += 2) {
        final a = x / s.width;
        path.lineTo(x, 12 + sin(a * 14 + n * .42 + 3 * t) * sin(pi * a) * 9);
      }
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            colors: [
              mint.withValues(alpha: .12),
              mint.withValues(alpha: .55),
              blue.withValues(alpha: .28),
            ],
          ).createShader(Offset.zero & s),
      );
    }
  }

  @override
  bool shouldRepaint(TideLines old) => old.t != t;
}
