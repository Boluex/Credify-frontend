import 'package:credify/features/verification/verification_model.dart';
import 'package:credify/features/wallet/funding_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'identity numbers require exactly 11 digits and reject repeated digits',
    () {
      for (final kind in IdentityKind.values) {
        expect(validateIdentifier(null, kind), isNotNull);
        expect(validateIdentifier('1234567890', kind), isNotNull);
        expect(validateIdentifier('123456789012', kind), isNotNull);
        expect(validateIdentifier('1234567890a', kind), isNotNull);
        expect(validateIdentifier('00000000000', kind), isNotNull);
        expect(validateIdentifier('01234567890', kind), isNull);
      }
    },
  );
  test(
    'date validation rejects impossible dates, future dates and ambiguous formats',
    () {
      for (final value in [
        '',
        '2000-01-01',
        '31/02/2000',
        '31/04/2000',
        '00/12/2000',
        '01/13/2000',
        '01/01/9999',
      ]) {
        expect(validateBirthDate(value), isNotNull, reason: value);
      }
      expect(validateBirthDate('29/02/2000'), isNull);
      expect(validateBirthDate('29/02/2001'), isNotNull);
    },
  );
  test(
    'amount validation rejects zero, negatives, non-numeric and extra precision',
    () {
      for (final value in [
        '',
        '0',
        '-50',
        '1.234',
        '1.2.3',
        'NaN',
        'Infinity',
      ]) {
        expect(validateAmount(value), isNotNull, reason: value);
      }
      expect(validateAmount('1000.50'), isNull);
    },
  );
  test(
    'verification service is explicitly unavailable and policies have no invented limits',
    () {
      expect(const UnconnectedVerificationGateway().isAvailable, isFalse);
      expect(defaultTierPolicies.map((p) => p.number), [1, 2, 3]);
      expect(
        defaultTierPolicies.every((p) => p.approvedLimitDescription == null),
        isTrue,
      );
    },
  );
}
