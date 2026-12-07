import 'dart:convert';

import 'package:expense_tracker_glass/data/repositories/export_backup_repository.dart';
import 'package:expense_tracker_glass/domain/entities/transaction_entity.dart';
import 'package:expense_tracker_glass/features/settings/app_lock_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ExportBackupRepository generates valid CSV and PDF bytes', () async {
    final now = DateTime(2026, 11, 28, 21, 15);
    final txs = <TransactionEntity>[
      TransactionEntity(
        id: 1,
        amountPaise: 50000,
        type: TransactionType.debit,
        payeeName: 'Swiggy',
        payeeVpa: 'swiggy@okaxis',
        bank: 'HDFC Bank',
        accountLast4: '1234',
        upiRef: '432112345678',
        categoryId: 1,
        categoryName: 'Food & Dining',
        categoryIcon: '🍔',
        categoryColor: 0xFFFF6B6B,
        note: 'Dinner',
        tags: const <String>['food'],
        smsSender: 'VM-HDFCBK',
        rawBody: 'Rs.500.00 debited...',
        smsTimestamp: now,
        parsedAt: now,
      ),
    ];

    final csvString = ExportBackupRepository.buildCsvContent(txs);
    expect(csvString, contains('Payee,VPA,Category'));
    expect(csvString, contains('Swiggy,swiggy@okaxis,Food & Dining'));
    expect(csvString, contains('500.00'));

    final pdfBytes = await ExportBackupRepository.buildPdfBytes(
      transactions: txs,
      stats: const DashboardStats(
        totalDebitPaise: 50000,
        totalCreditPaise: 0,
        previousDebitPaise: 0,
        transactionCount: 1,
        averagePaise: 50000,
        highestPaise: 50000,
        dailyAveragePaise: 50000,
        projectedMonthEndPaise: 50000,
      ),
      start: now.subtract(const Duration(days: 7)),
      end: now,
    );
    expect(pdfBytes.length, greaterThan(500));
    expect(utf8.decode(pdfBytes.sublist(0, 5)), '%PDF-');
  });

  test('AppLockService hashes PIN consistently with salt', () {
    final h1 = AppLockService.hashPin('2580', 'randomSalt123');
    final h2 = AppLockService.hashPin('2580', 'randomSalt123');
    final hWrong = AppLockService.hashPin('1234', 'randomSalt123');
    expect(h1, h2);
    expect(h1, isNot(hWrong));
  });
}
