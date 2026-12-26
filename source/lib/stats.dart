import 'dart:math';

typedef Asset = Map<String, dynamic>;
List<double> closes(Asset a) =>
    (a['v'] as List).map((b) => (b[4] as num).toDouble()).toList();
String numText(num value, [int? places]) {
  if (!value.isFinite) return '—';
  int digits =
      places ??
      (value.abs() >= 1
          ? 2
          : value == 0
          ? 2
          : min(12, 3 - (log(value.abs()) / ln10).floor()));
  final parts = value.toStringAsFixed(digits).split('.');
  parts[0] = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return parts.join('.');
}

String pc(num v) => '${v > 0 ? '+' : ''}${v.toStringAsFixed(2)}%';
double change(Asset a) {
  final p = closes(a);
  return p.length > 1 ? 100 * (p.last / p[p.length - 2] - 1) : 0;
}

List<int> testBars(List bars) {
  final result = List.filled(5, 0);
  for (int i = max(5, bars.length - 61); i < bars.length - 1; i++) {
    final a = bars[i - 5], b = bars[i], c = bars[i + 1];
    if (DateTime.parse(c[0]).difference(DateTime.parse(a[0])).inDays > 13)
      continue;
    final m = b[4] / a[4] - 1;
    if (m.abs() < 1e-8) continue;
    final r = c[4] - c[1];
    result[0]++;
    if (m * r > 0) result[1]++;
    if (r > 0) result[2]++;
    if (m > 0) result[3]++;
    if (r == 0) result[4]++;
  }
  return result;
}

List<int> scores(Asset a) => a['stats'] != null
    ? List<int>.from(a['stats'])
    : testBars(
        (a['v'] as List)
            .take(a['v'].length - (a['partial'] == true ? 1 : 0))
            .toList(),
      );
String hit(num n, num k) =>
    n == 0 ? '—' : '${(100 * k / n).toStringAsFixed(1)}%';
String bias(Asset a) {
  var x = closes(a);
  if (a['partial'] == true) x.removeLast();
  if (x.length < 6) return 'Too little data';
  return x.last > x[x.length - 6]
      ? 'Up'
      : x.last < x[x.length - 6]
      ? 'Down'
      : 'Flat';
}

double range14(Asset a) {
  final List b = a['v'];
  double s = 0;
  int n = 0;
  for (int i = max(1, b.length - 14); i < b.length; i++) {
    s +=
        max(b[i][2] as num, b[i - 1][4] as num) -
        min(b[i][3] as num, b[i - 1][4] as num);
    n++;
  }
  return n == 0 ? 0 : s / n;
}

double optionNet(
  bool call,
  double spot,
  double strike,
  double premium,
  double units,
) => (max(0.0, call ? spot - strike : strike - spot) - premium) * units;
List<Asset> demo() {
  const specs = [
    ['NIFTY 50', 'Nifty 50', 'Indices', 'INR', 24000.0],
    ['RELIANCE', 'Reliance Industries', 'India', 'INR', 1400.0],
    ['AAPL', 'Apple', 'US', 'USD', 240.0],
    ['NVDA', 'NVIDIA', 'US', 'USD', 175.0],
    ['MSFT', 'Microsoft', 'US', 'USD', 415.0],
    ['SENSEX', 'BSE Sensex', 'Indices', 'INR', 79000.0],
    ['NIKKEI', 'Nikkei 225', 'Global', 'JPY', 39000.0],
    ['GOLD', 'Gold futures', 'Commodities', 'USD', 3150.0],
    ['USDINR', 'US dollar / Rupee', 'FX', 'INR', 87.0],
    ['QQQ', 'Nasdaq 100 ETF', 'Funds', 'USD', 510.0],
    ['NIFTY CE', 'Illustrative call premium', 'Options', 'INR', 143.0],
    ['BTCUSDT', 'Bitcoin', 'Crypto', 'USDT', 64000.0],
    ['ETHUSDT', 'Ether', 'Crypto', 'USDT', 2800.0],
    ['SOLUSDT', 'Solana', 'Crypto', 'USDT', 135.0],
    ['XRPUSDT', 'XRP', 'Crypto', 'USDT', 2.25],
    ['BNBUSDT', 'BNB', 'Crypto', 'USDT', 720.0],
  ];
  return List.generate(specs.length, (i) {
    final rnd = Random(348 + i);
    final t = specs[i];
    double p = t[4] as double;
    final v = List.generate(100, (j) {
      final x = p;
      p = x * (1 + (.54 - rnd.nextDouble()) * .055);
      return [
        DateTime.utc(
          2025,
          1,
          1,
        ).add(Duration(days: j)).toIso8601String().substring(0, 10),
        x,
        max(x, p) * (1 + rnd.nextDouble() * .012),
        min(x, p) * (1 - rnd.nextDouble() * .012),
        p,
      ];
    });
    return <String, dynamic>{
      's': t[0],
      'n': t[1],
      'g': t[2],
      'currency': t[3],
      'v': v,
      'date': v.last[0],
      'src': 'Simulated',
      'demo': true,
    };
  });
}
