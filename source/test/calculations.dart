import '../lib/stats.dart';

void check(bool x) {
  if (!x) throw StateError('Calculation failed');
}

void main() {
  final bars = List.generate(
    7,
    (i) => <dynamic>['2025-01-0${i + 1}', 100, 120, 85, 101 + i],
  );
  check(testBars(bars).join(',') == '1,1,1,1,0');
  bars.last[4] = 98;
  check(testBars(bars).join(',') == '1,0,0,1,0');
  bars.last[4] = 100;
  check(testBars(bars).join(',') == '1,0,0,1,1');
  check(scores({'v': bars, 'partial': true}).first == 0);
  check(optionNet(true, 105, 100, 5, 10) == 0);
  check(optionNet(false, 90, 100, 5, 10) == 50);
  check(optionNet(true, 80, 100, 5, 10) == -50);
  check(optionNet(false, 120, 100, 5, 10) == -50);
  check(numText(12345.67) == '12,345.67');
  check(testBars([]).first == 0);
  check(optionNet(false, 0, 100, 5, 25) == 2375);
  check(optionNet(true, 100, 100, 5, 25) == -125);
  check(optionNet(false, 95, 100, 5, 25) == 0);
  bars.last[0] = '2025-01-23';
  check(testBars(bars).first == 0);
  check(numText(.00001234) == '0.00001234');
  print('15 calculation checks passed');
}
