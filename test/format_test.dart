import 'package:credify/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatMoney formats exact decimal strings without doubles', () {
    expect(formatMoney('NGN', '1234567.50'), '₦1,234,567.50');
    expect(formatMoney('NGN', '0.00'), '₦0.00');
    expect(formatMoney('NGN', '-40.00'), '−₦40.00');
    expect(formatMoney('NGN', '500'), '₦500');
    expect(
      formatMoney('NGN', '999999999999999999.99'),
      '₦999,999,999,999,999,999.99',
    );
    expect(formatMoney('USD', '1250.00'), 'USD 1,250.00');
    expect(formatMoney('NGN', 'invalid'), 'NGN invalid');
    expect(formatMoney('NGN', '12.3.4'), 'NGN 12.3.4');
  });

  test('initialsOf extracts up to two uppercase initials', () {
    expect(initialsOf('Ada Obi'), 'AO');
    expect(initialsOf('  john   paul   doe '), 'JP');
    expect(initialsOf('Kolawole'), 'K');
    expect(initialsOf('   '), 'C');
    expect(initialsOf(''), 'C');
  });

  test('greeting handles morning, afternoon and evening boundaries', () {
    expect(greeting(DateTime(2026, 12, 24, 0, 0)), 'Good morning');
    expect(greeting(DateTime(2026, 12, 24, 11, 59)), 'Good morning');
    expect(greeting(DateTime(2026, 12, 24, 12, 0)), 'Good afternoon');
    expect(greeting(DateTime(2026, 12, 24, 16, 59)), 'Good afternoon');
    expect(greeting(DateTime(2026, 12, 24, 17, 0)), 'Good evening');
    expect(greeting(DateTime(2026, 12, 24, 23, 59)), 'Good evening');
  });
}
