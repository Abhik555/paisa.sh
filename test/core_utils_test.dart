import 'package:expense_tracker_glass/core/constants/bank_codes.dart';
import 'package:expense_tracker_glass/core/utils/currency_formatter.dart';
import 'package:expense_tracker_glass/core/utils/date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats Indian grouping accurately from integer paise', () {
      expect(CurrencyFormatter.formatPaise(12345600), '₹1,23,456.00');
      expect(CurrencyFormatter.formatPaise(50000, showDecimals: false), '₹500');
      expect(CurrencyFormatter.formatPaise(50050), '₹500.50');
    });

    test('formats compact Lakh and Crore values', () {
      expect(CurrencyFormatter.formatPaise(12000000, compact: true), '₹1.2L');
      expect(CurrencyFormatter.formatPaise(3400000000, compact: true), '₹3.4Cr');
      expect(CurrencyFormatter.formatPaise(150000, compact: true), '₹1.5K');
    });

    test('masks amount when privacy mode is enabled', () {
      expect(CurrencyFormatter.formatPaise(99900, masked: true), '₹•••••');
    });
  });

  group('DateFormatter', () {
    test('resolves Indian Financial Year (Apr to Mar)', () {
      final feb2026 = DateTime(2026, 2, 15, 14, 30);
      final fyFeb = DateFormatter.resolvePeriod(
        SpendingPeriod.financialYear,
        now: feb2026,
      );
      expect(fyFeb.start, DateTime(2025, 4));

      final nov2026 = DateTime(2026, 11, 28, 10, 0);
      final fyNov = DateFormatter.resolvePeriod(
        SpendingPeriod.financialYear,
        now: nov2026,
      );
      expect(fyNov.start, DateTime(2026, 4));
    });
  });

  group('BankCodes', () {
    test('maps standard Indian bank sender fragments', () {
      expect(BankCodes.senderBankMap['HDFCBK'], 'HDFC Bank');
      expect(BankCodes.senderBankMap['SBIUPI'], 'State Bank of India');
      expect(BankCodes.senderBankMap['PAYTMB'], 'Paytm Payments Bank');
    });
  });
}
