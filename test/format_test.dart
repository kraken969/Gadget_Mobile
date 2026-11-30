import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_mobile/format.dart';

void main() {
  test('baht adds thousands separators', () {
    expect(baht(0), '฿0');
    expect(baht(999), '฿999');
    expect(baht(59900), '฿59,900');
    expect(baht(1234567), '฿1,234,567');
    expect(baht(-500), '-฿500');
  });

  test('fmtDate', () {
    expect(fmtDate(DateTime(2026, 12, 3)), '3 Dec 2026');
  });

  test('deliveryBy skips weekends', () {
    // Friday 4 Dec 2026 + 3 business days = Wednesday 9 Dec.
    expect(deliveryBy(from: DateTime(2026, 12, 4)), 'Wed 9 Dec');
    // Monday 30 Nov 2026 + 3 business days = Thursday 3 Dec.
    expect(deliveryBy(from: DateTime(2026, 11, 30)), 'Thu 3 Dec');
  });
}
