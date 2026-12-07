import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/entities/transaction_entity.dart';
import '../db/app_database.dart';
import 'transaction_repository.dart';

/// Handles CSV/PDF report generation and local SQLite database backup/restore.
class ExportBackupRepository {
  /// Creates an [ExportBackupRepository].
  ExportBackupRepository({
    required this.txRepo,
    required this.db,
  });

  /// Transaction repository.
  final TransactionRepository txRepo;

  /// Drift database instance.
  final AppDatabase db;

  /// Generates RFC-4180 CSV content for [transactions].
  static String buildCsvContent(List<TransactionEntity> transactions) {
    final rows = <List<Object?>>[
      <Object?>[
        'ID',
        'Date',
        'Time',
        'Type',
        'Amount (INR)',
        'Payee',
        'VPA',
        'Category',
        'Bank',
        'Account',
        'UPI Ref',
        'Note',
        'Tags',
      ],
      for (final tx in transactions)
        <Object?>[
          tx.id,
          DateFormatter.fullDate(tx.smsTimestamp),
          DateFormatter.timeOnly(tx.smsTimestamp),
          tx.type.name,
          (tx.amountPaise / 100.0).toStringAsFixed(2),
          tx.effectivePayeeName,
          tx.payeeVpa ?? '',
          tx.categoryName,
          tx.bank ?? '',
          tx.accountLast4 ?? '',
          tx.upiRef ?? '',
          tx.note ?? '',
          tx.tags.join('; '),
        ],
    ];
    return csv.encode(rows);
  }

  /// Generates a PDF spending report byte buffer for [transactions] and [stats].
  static Future<Uint8List> buildPdfBytes({
    required List<TransactionEntity> transactions,
    required DashboardStats stats,
    required DateTime start,
    required DateTime end,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    final hasUnicode = regularFont != null;
    String fmt(int paise) {
      final raw = CurrencyFormatter.formatPaise(paise);
      return hasUnicode ? raw : raw.replaceAll('₹', 'Rs. ');
    }

    final doc = pw.Document(
      theme: regularFont != null
          ? pw.ThemeData.withFont(
              base: regularFont,
              bold: boldFont ?? regularFont,
            )
          : null,
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) => <pw.Widget>[
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'Paisa.sh - UPI Spending Report',
                  style: const pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${DateFormatter.fullDate(start)} to ${DateFormatter.fullDate(end)} | '
                  'Generated offline on device',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              _pdfMetric('Total Spent', fmt(stats.totalDebitPaise)),
              _pdfMetric('Transactions', '${stats.transactionCount}'),
              _pdfMetric('Avg / Txn', fmt(stats.averagePaise)),
              _pdfMetric('Highest', fmt(stats.highestPaise)),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: const <String>[
              'Date',
              'Payee',
              'Category',
              'Bank',
              'UPI Ref',
              'Amount',
            ],
            data: transactions
                .take(400)
                .map(
                  (t) => <String>[
                    DateFormatter.shortDate(t.smsTimestamp),
                    t.effectivePayeeName,
                    t.categoryName,
                    '${t.bank ?? 'UPI'} ${t.accountLast4 ?? ''}'.trim(),
                    t.upiRef ?? '-',
                    fmt(t.amountPaise),
                  ],
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _pdfMetric(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// Exports transactions in `[start, end]` to a `.csv` file and opens share/save.
  Future<String> exportCsv({
    required DateTime start,
    required DateTime end,
  }) async {
    final txs = await txRepo.queryTransactions(
      filter: TransactionFilter(startDate: start, endDate: end),
      limit: 20000,
    );
    final content = buildCsvContent(txs);
    final dir = await getTemporaryDirectory();
    final fileName =
        'paisash_${start.year}${start.month.toString().padLeft(2, '0')}.csv';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsString(content, encoding: utf8);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
        subject: 'Paisa.sh CSV Export',
      ),
    );
    return file.path;
  }

  /// Exports transactions in `[start, end]` to a `.pdf` report and opens share/save.
  Future<String> exportPdf({
    required DateTime start,
    required DateTime end,
  }) async {
    final txs = await txRepo.queryTransactions(
      filter: TransactionFilter(startDate: start, endDate: end),
      limit: 20000,
    );
    final stats = await txRepo.fetchDashboardStats(start: start, end: end);
    pw.Font? regular;
    pw.Font? bold;
    try {
      regular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
      );
      bold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/JetBrainsMono-Bold.ttf'),
      );
    } catch (_) {
      try {
        regular = pw.Font.ttf(
          await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
        );
        bold = pw.Font.ttf(
          await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
        );
      } catch (_) {
        // Fallback to Helvetica ASCII labels if assets aren't bundled in unit test.
      }
    }
    final bytes = await buildPdfBytes(
      transactions: txs,
      stats: stats,
      start: start,
      end: end,
      regularFont: regular,
      boldFont: bold,
    );
    final dir = await getTemporaryDirectory();
    final fileName =
        'paisash_report_${start.year}${start.month.toString().padLeft(2, '0')}.pdf';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Paisa.sh PDF Report',
      ),
    );
    return file.path;
  }

  /// Resolves the on-disk Drift SQLite database file path.
  Future<File> _resolveDbFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final candidate1 = File('${dir.path}${sep}rupee_glass_db.sqlite');
    if (await candidate1.exists()) return candidate1;
    final candidate2 = File('${dir.path}${sep}rupee_glass_db');
    if (await candidate2.exists()) return candidate2;
    final parentSupport = await getApplicationSupportDirectory();
    return File('${parentSupport.path}${sep}rupee_glass_db.sqlite');
  }

  /// Backs up the local SQLite DB via the system file picker save dialog.
  Future<bool> backupDatabase() async {
    await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    final dbFile = await _resolveDbFile();
    if (!await dbFile.exists()) {
      throw const ExportFailure('Local database file not found.');
    }
    final bytes = await dbFile.readAsBytes();
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Paisa.sh Backup',
      fileName: 'paisash_backup.sqlite',
      bytes: bytes,
    );
    return savedUri != null;
  }

  /// Restores a local `.sqlite` / `.db` backup selected by the user.
  Future<bool> restoreDatabase() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select Paisa.sh Backup',
    );
    final path = picked?.path;
    if (path == null) return false;

    final source = File(path);
    final bytes = await source.readAsBytes();
    if (bytes.length < 16 ||
        utf8.decode(bytes.sublist(0, 15), allowMalformed: true) !=
            'SQLite format 3') {
      throw const ExportFailure('Selected file is not a valid SQLite backup.');
    }

    final target = await _resolveDbFile();
    await db.close();
    await target.writeAsBytes(bytes, flush: true);
    return true;
  }
}
