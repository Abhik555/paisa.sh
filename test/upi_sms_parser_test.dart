// ignore_for_file: avoid_print
import 'package:expense_tracker_glass/domain/parsing/parsing.dart';
import 'package:flutter_test/flutter_test.dart';

class _SmsFixture {
  const _SmsFixture({
    required this.id,
    required this.sender,
    required this.body,
    required this.expectMatch,
    this.expectedPaise,
    this.expectedUpiRef,
    this.expectedLast4,
    this.expectedBank,
    this.expectedPayeeContains,
    this.expectedCategory,
  });

  final String id;
  final String sender;
  final String body;
  final bool expectMatch;
  final int? expectedPaise;
  final String? expectedUpiRef;
  final String? expectedLast4;
  final String? expectedBank;
  final String? expectedPayeeContains;
  final String? expectedCategory;
}

void main() {
  final parser = UpiSmsParser();
  final ts = DateTime(2026, 11, 12, 19, 30).millisecondsSinceEpoch;

  final fixtures = <_SmsFixture>[
    // === REQUIRED PROMPT FIXTURES ===
    const _SmsFixture(
      id: 'REQ-01-Axis-VPA',
      sender: 'BZ-AXISBK',
      body:
          'Rs.500.00 debited from A/c XX1234 on 12-11-26 to VPA swiggy@okaxis (UPI Ref No 432112345678)',
      expectMatch: true,
      expectedPaise: 50000,
      expectedUpiRef: '432112345678',
      expectedLast4: '1234',
      expectedBank: 'Axis Bank',
      expectedPayeeContains: 'Swiggy',
      expectedCategory: 'Food & Dining',
    ),
    const _SmsFixture(
      id: 'REQ-02-HDFC-Person',
      sender: 'VM-HDFCBK',
      body:
          'Sent Rs.150.00 from HDFC Bank A/c *1234 to RAMESH KUMAR on 12/11/26. UPI Ref 432112345678',
      expectMatch: true,
      expectedPaise: 15000,
      expectedUpiRef: '432112345678',
      expectedLast4: '1234',
      expectedBank: 'HDFC Bank',
      expectedPayeeContains: 'Ramesh Kumar',
    ),
    const _SmsFixture(
      id: 'REQ-03-SBI-Trf',
      sender: 'AX-SBIUPI',
      body:
          'Dear UPI user A/C X1234 debited by 100.0 on date 12Nov26 trf to NAME Refno 432112345678',
      expectMatch: true,
      expectedPaise: 10000,
      expectedUpiRef: '432112345678',
      expectedLast4: '1234',
      expectedBank: 'State Bank of India',
      expectedPayeeContains: 'Name',
    ),

    // === NEGATIVE CASES ===
    const _SmsFixture(
      id: 'NEG-01-OTP',
      sender: 'VM-HDFCBK',
      body:
          '482910 is your OTP for UPI transaction of Rs.500.00 on HDFC Bank. Do not share with anyone.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-02-Credit',
      sender: 'JD-ICICIB',
      body:
          'Your ICICI Bank Acct XX5678 is credited with Rs.2,500.00 on 12-Nov-26 from VPA rahul@okicici. UPI Ref 512345678901.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-03-Failed',
      sender: 'AX-SBIUPI',
      body:
          'Dear UPI user, your transaction of Rs.450.00 to zomato@okaxis has failed due to insufficient balance. Refno 432112345679.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-04-Promo',
      sender: 'VK-PAYTMB',
      body:
          'Congratulations! Win up to Rs.1000 cashback offer on your next UPI scan & pay. Avail now!',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-05-CardSpend',
      sender: 'VM-HDFCBK',
      body:
          'Rs.1,299.00 spent on your HDFC Bank Credit Card ending 8821 at Amazon on 12-11-26.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-06-ATM',
      sender: 'AX-SBIUPI',
      body:
          'Rs.2,000.00 withdrawn at ATM from A/c XX4321 on 12Nov26. Avl Bal Rs.12,400.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-07-MandateReminder',
      sender: 'VM-HDFCBK',
      body:
          'Reminder: Rs.649.00 will be debited from A/c XX1234 on 15-Nov-26 towards Netflix Autopay Mandate.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-08-BalanceOnly',
      sender: 'AD-KOTAKB',
      body:
          'Available balance in your Kotak A/c XX9911 as on 12-11-2026 is INR 45,210.50.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-09-Reversed',
      sender: 'BZ-AXISBK',
      body:
          'Transaction of Rs.320.00 via UPI Ref 432112345680 has been reversed to your A/c XX1234.',
      expectMatch: false,
    ),
    const _SmsFixture(
      id: 'NEG-10-UnknownSender',
      sender: '+919876543210',
      body: 'Sent Rs.500.00 to friend via UPI Ref 432112345681',
      expectMatch: false,
    ),

    // === 30+ MULTI-BANK POSITIVE FIXTURES ===
    const _SmsFixture(
      id: 'POS-01-HDFC-Multiline',
      sender: 'VM-HDFCBK',
      body:
          'Sent Rs.249.50\nFrom HDFC Bank A/C *4421\nTo zomato@okicici\nZomato Media\nOn 12/11/2026\nRef 612345678901',
      expectMatch: true,
      expectedPaise: 24950,
      expectedLast4: '4421',
      expectedUpiRef: '612345678901',
      expectedBank: 'HDFC Bank',
      expectedCategory: 'Food & Dining',
    ),
    const _SmsFixture(
      id: 'POS-02-HDFC-INR',
      sender: 'AD-HDFCBK-S',
      body:
          'INR 1,23,456.00 debited from HDFC Bank A/c XX9876 on 12-Nov-2026 to VPA makemytrip@okhdfcbank (UPI Ref No 612345678902)',
      expectMatch: true,
      expectedPaise: 12345600,
      expectedLast4: '9876',
      expectedUpiRef: '612345678902',
      expectedCategory: 'Travel',
    ),
    const _SmsFixture(
      id: 'POS-03-HDFC-RupeeSymbol',
      sender: 'JX-HDFCBK',
      body:
          'Paid ₹45.00 from HDFC Bank A/c *3021 to CHAI POINT on 12Nov26. UPI Ref 612345678903',
      expectMatch: true,
      expectedPaise: 4500,
      expectedLast4: '3021',
      expectedCategory: 'Food & Dining',
    ),
    const _SmsFixture(
      id: 'POS-04-SBI-YONO',
      sender: 'AD-SBIPSG',
      body:
          'Dear SBI User, your A/c X7741-debited by Rs 1,850.75 on 12Nov26 trf to BLINKIT GROCER Refno 612345678904.',
      expectMatch: true,
      expectedPaise: 185075,
      expectedLast4: '7741',
      expectedBank: 'State Bank of India',
      expectedCategory: 'Groceries',
    ),
    const _SmsFixture(
      id: 'POS-05-SBI-P2M',
      sender: 'VM-SBIUPI',
      body:
          'Dear UPI user A/C X2209 debited by 399.00 on date 12-11-2026 trf to UBER INDIA Refno 612345678905. If not u, call 1800111109.',
      expectMatch: true,
      expectedPaise: 39900,
      expectedLast4: '2209',
      expectedCategory: 'Transport & Fuel',
    ),
    const _SmsFixture(
      id: 'POS-06-SBI-NoRef',
      sender: 'AX-SBIINB',
      body:
          'Your A/c XX5501 debited by Rs.80 on 12Nov26 trf to metro@okicici via UPI.',
      expectMatch: true,
      expectedPaise: 8000,
      expectedLast4: '5501',
      expectedCategory: 'Transport & Fuel',
    ),
    const _SmsFixture(
      id: 'POS-07-ICICI-Info',
      sender: 'JD-ICICIB',
      body:
          'ICICI Bank Acct XX4112 debited for Rs 899.00 on 12-Nov-26; Info: UPI/612345678907/Zepto Now. Avl Bal Rs 24,100.',
      expectMatch: true,
      expectedPaise: 89900,
      expectedLast4: '4112',
      expectedUpiRef: '612345678907',
      expectedBank: 'ICICI Bank',
      expectedCategory: 'Groceries',
    ),
    const _SmsFixture(
      id: 'POS-08-ICICI-TailCredited',
      sender: 'VM-ICICIB',
      body:
          'ICICI Bank Acct XX1100 debited for Rs 1,499.00 on 12-Nov-26; Amazon Seller Services credited. UPI:612345678908.',
      expectMatch: true,
      expectedPaise: 149900,
      expectedLast4: '1100',
      expectedUpiRef: '612345678908',
      expectedCategory: 'Shopping',
    ),
    const _SmsFixture(
      id: 'POS-09-ICICI-VPA',
      sender: 'AX-ICICIB',
      body:
          'Dear Customer, INR 299.00 debited from ICICI Bank Acct XX8832 on 12/11/2026 to spotify@okicici UPI Ref 612345678909.',
      expectMatch: true,
      expectedPaise: 29900,
      expectedLast4: '8832',
      expectedCategory: 'Subscriptions',
    ),
    const _SmsFixture(
      id: 'POS-10-Axis-P2M',
      sender: 'BZ-AXISBK',
      body:
          'INR 650.00 debited from A/c no. XX7621 on 12-11-26 at UPI/P2M/612345678910/BOOKMYSHOW. Avl bal INR 15,000.',
      expectMatch: true,
      expectedPaise: 65000,
      expectedLast4: '7621',
      expectedUpiRef: '612345678910',
      expectedCategory: 'Entertainment',
    ),
    const _SmsFixture(
      id: 'POS-11-Axis-P2A',
      sender: 'VM-AXISBK',
      body:
          'Rs 2,200.00 debited from Axis Bank A/c XX3344 on 12-Nov-26 UPI/P2A/612345678911/ANITA SHARMA',
      expectMatch: true,
      expectedPaise: 220000,
      expectedLast4: '3344',
      expectedUpiRef: '612345678911',
      expectedPayeeContains: 'Anita Sharma',
    ),
    const _SmsFixture(
      id: 'POS-12-Kotak-VPA',
      sender: 'AD-KOTAKB',
      body:
          'Sent Rs.420.00 from Kotak Bank A/c X6677 to apollo@ybl on 12-11-26. UPI Ref 612345678912.',
      expectMatch: true,
      expectedPaise: 42000,
      expectedLast4: '6677',
      expectedBank: 'Kotak Mahindra Bank',
      expectedCategory: 'Health & Pharmacy',
    ),
    const _SmsFixture(
      id: 'POS-13-Kotak-Debited',
      sender: 'VM-KOTAKB',
      body:
          'Rs.1,150.00 debited from Kotak Acct XX6677 to BigBasket on 12Nov26 via UPI Ref No 612345678913.',
      expectMatch: true,
      expectedPaise: 115000,
      expectedLast4: '6677',
      expectedCategory: 'Groceries',
    ),
    const _SmsFixture(
      id: 'POS-14-PNB-UPI',
      sender: 'JM-PNBSMS',
      body:
          'A/c XX1902 debited by Rs.749.00 on 12-11-2026 trf to airtel@okaxis via UPI Ref No 612345678914.',
      expectMatch: true,
      expectedPaise: 74900,
      expectedLast4: '1902',
      expectedBank: 'Punjab National Bank',
      expectedCategory: 'Bills & Utilities',
    ),
    const _SmsFixture(
      id: 'POS-15-PNB-INR',
      sender: 'AD-PNBSMS',
      body:
          'INR 350.00 debited from PNB A/c XX1902 on 12Nov26 towards HPCL FUEL via UPI RRN 612345678915.',
      expectMatch: true,
      expectedPaise: 35000,
      expectedLast4: '1902',
      expectedCategory: 'Transport & Fuel',
    ),
    const _SmsFixture(
      id: 'POS-16-BoB-UPI',
      sender: 'VM-BOBTXN',
      body:
          'Rs.1,899.00 debited from Bank of Baroda A/c XX4512 on 12-11-26 to flipkart@axl (UPI Ref 612345678916).',
      expectMatch: true,
      expectedPaise: 189900,
      expectedLast4: '4512',
      expectedBank: 'Bank of Baroda',
      expectedCategory: 'Shopping',
    ),
    const _SmsFixture(
      id: 'POS-17-BoB-Trf',
      sender: 'AD-BOBTXN',
      body:
          'Your BoB A/c X4512 debited by INR 95.00 on 12/11/2026 trf to IRCTC Rail Refno 612345678917.',
      expectMatch: true,
      expectedPaise: 9500,
      expectedLast4: '4512',
      expectedCategory: 'Travel',
    ),
    const _SmsFixture(
      id: 'POS-18-Canara-UPI',
      sender: 'JD-CANBNK',
      body:
          'An amount of INR 560.00 has been DEBITED to your Canara Bank A/c XX3189 on 12-11-2026 trf to domino@okicici UPI Ref 612345678918.',
      expectMatch: true,
      expectedPaise: 56000,
      expectedLast4: '3189',
      expectedBank: 'Canara Bank',
    ),
    const _SmsFixture(
      id: 'POS-19-Canara-Short',
      sender: 'VM-CANBNK',
      body:
          'Rs.210.00 debited from Canara A/c *3189 to RAPIDO BIKE on 12Nov26 Ref No 612345678919 via UPI.',
      expectMatch: true,
      expectedPaise: 21000,
      expectedLast4: '3189',
      expectedCategory: 'Transport & Fuel',
    ),
    const _SmsFixture(
      id: 'POS-20-IDFC-UPI',
      sender: 'AX-IDFCFB',
      body:
          'Your IDFC FIRST Bank A/c XX9021 is debited by Rs.1,250.00 on 12-Nov-26 paid to BESCOM POWER. UPI Ref No: 612345678920.',
      expectMatch: true,
      expectedPaise: 125000,
      expectedLast4: '9021',
      expectedBank: 'IDFC First Bank',
      expectedCategory: 'Bills & Utilities',
    ),
    const _SmsFixture(
      id: 'POS-21-IDFC-VPA',
      sender: 'VM-IDFCFB',
      body:
          'INR 310.00 debited from IDFC A/c XX9021 to VPA pharmeasy@okaxis on 12/11/26 RRN 612345678921.',
      expectMatch: true,
      expectedPaise: 31000,
      expectedLast4: '9021',
      expectedCategory: 'Health & Pharmacy',
    ),
    const _SmsFixture(
      id: 'POS-22-YesBank-UPI',
      sender: 'BZ-YESBNK',
      body:
          'INR 480.00 debited from YES BANK A/c XX6402 on 12-11-26 to starbucks@okhdfcbank. UPI Ref 612345678922.',
      expectMatch: true,
      expectedPaise: 48000,
      expectedLast4: '6402',
      expectedBank: 'Yes Bank',
      expectedCategory: 'Food & Dining',
    ),
    const _SmsFixture(
      id: 'POS-23-IndusInd-UPI',
      sender: 'VM-INDUSB',
      body:
          'Rs.3,499.00 debited from IndusInd A/c XX7123 on 12-Nov-2026 to myntra@ibl via UPI Ref 612345678923.',
      expectMatch: true,
      expectedPaise: 349900,
      expectedLast4: '7123',
      expectedBank: 'IndusInd Bank',
      expectedCategory: 'Shopping',
    ),
    const _SmsFixture(
      id: 'POS-24-PaytmBank-Paid',
      sender: 'VK-PAYTMB',
      body:
          'Paid Rs.75.00 to SURESH TEA STALL using Paytm Payments Bank A/c XX0045 on 12Nov26. UPI Ref 612345678924.',
      expectMatch: true,
      expectedPaise: 7500,
      expectedLast4: '0045',
      expectedBank: 'Paytm Payments Bank',
      expectedPayeeContains: 'Suresh Tea Stall',
    ),
    const _SmsFixture(
      id: 'POS-25-Paytm-QR',
      sender: 'VM-PYTM',
      body:
          'Sent ₹120 from Paytm Payments Bank A/c *0045 to paytmqr281005@paytm on 12/11/26. Refno 612345678925.',
      expectMatch: true,
      expectedPaise: 12000,
      expectedLast4: '0045',
      expectedUpiRef: '612345678925',
    ),
    const _SmsFixture(
      id: 'POS-26-Federal-UPI',
      sender: 'AX-FEDBNK',
      body:
          'Rs.649.00 debited from Federal Bank A/c XX5109 to netflix@okicici on 12-11-2026. UPI Ref No 612345678926.',
      expectMatch: true,
      expectedPaise: 64900,
      expectedLast4: '5109',
      expectedBank: 'Federal Bank',
      expectedCategory: 'Subscriptions',
    ),
    const _SmsFixture(
      id: 'POS-27-UnionBank-UPI',
      sender: 'AD-UNIONB',
      body:
          'A/c XX2847 debited by Rs.265.00 on 12Nov26 to 1mg@okaxis via UPI RRN 612345678927.',
      expectMatch: true,
      expectedPaise: 26500,
      expectedLast4: '2847',
      expectedBank: 'Union Bank of India',
      expectedCategory: 'Health & Pharmacy',
    ),
    const _SmsFixture(
      id: 'POS-28-AirtelPB-UPI',
      sender: 'VM-AIRTPB',
      body:
          'Rs.199.00 debited from Airtel Payments Bank A/c XX9001 to jio@okaxis on 12-11-26. UPI Ref 612345678928.',
      expectMatch: true,
      expectedPaise: 19900,
      expectedLast4: '9001',
      expectedBank: 'Airtel Payments Bank',
      expectedCategory: 'Bills & Utilities',
    ),
    const _SmsFixture(
      id: 'POS-29-RBL-UPI',
      sender: 'JD-RBLBNK',
      body:
          'INR 1,120.50 debited from RBL Bank A/c XX3390 on 12Nov26 to nykaa@okhdfcbank UPI Ref 612345678929.',
      expectMatch: true,
      expectedPaise: 112050,
      expectedLast4: '3390',
      expectedBank: 'RBL Bank',
      expectedCategory: 'Shopping',
    ),
    const _SmsFixture(
      id: 'POS-30-StandardChartered',
      sender: 'BZ-SCBANK',
      body:
          'Rs.840.00 transferred from A/c XX4098 to pvr@ybl on 12/11/2026. UPI Ref 612345678930.',
      expectMatch: true,
      expectedPaise: 84000,
      expectedLast4: '4098',
      expectedBank: 'Standard Chartered',
      expectedCategory: 'Entertainment',
    ),
    const _SmsFixture(
      id: 'POS-31-AU-Bank',
      sender: 'VM-AUFB',
      body:
          'Rs.1,540.00 debited from AU Bank A/c XX8110 to indigo@okaxis on 12-11-26 UPI Ref 612345678931.',
      expectMatch: true,
      expectedPaise: 154000,
      expectedLast4: '8110',
      expectedBank: 'AU Small Finance Bank',
      expectedCategory: 'Travel',
    ),
    const _SmsFixture(
      id: 'POS-32-JioPB-UPI',
      sender: 'AX-JIOPB',
      body:
          'Paid ₹55.00 from Jio Payments Bank A/c XX7712 to dmart@paytm on 12Nov26 Refno 612345678932.',
      expectMatch: true,
      expectedPaise: 5500,
      expectedLast4: '7712',
      expectedBank: 'Jio Payments Bank',
      expectedCategory: 'Groceries',
    ),
  ];

  test('evaluates all 45 UPI & negative fixtures with >= 95% precision', () {
    var tp = 0;
    var fp = 0;
    var tn = 0;
    var fn = 0;
    final failures = <String>[];

    for (final f in fixtures) {
      final outcome = parser.parse(
        sender: f.sender,
        body: f.body,
        smsTimestampMs: ts,
      );

      if (f.expectMatch) {
        if (outcome is ParsedTransactionOutcome) {
          final tx = outcome.transaction;
          var fieldOk = true;
          if (f.expectedPaise != null && tx.amountPaise != f.expectedPaise) {
            fieldOk = false;
            failures.add(
              '${f.id}: amount ${tx.amountPaise} != ${f.expectedPaise}',
            );
          }
          if (f.expectedUpiRef != null && tx.upiRef != f.expectedUpiRef) {
            fieldOk = false;
            failures.add('${f.id}: ref ${tx.upiRef} != ${f.expectedUpiRef}');
          }
          if (f.expectedLast4 != null && tx.accountLast4 != f.expectedLast4) {
            fieldOk = false;
            failures.add(
              '${f.id}: last4 ${tx.accountLast4} != ${f.expectedLast4}',
            );
          }
          if (f.expectedBank != null && tx.bank != f.expectedBank) {
            fieldOk = false;
            failures.add('${f.id}: bank ${tx.bank} != ${f.expectedBank}');
          }
          if (f.expectedPayeeContains != null &&
              !tx.payeeName.toLowerCase().contains(
                    f.expectedPayeeContains!.toLowerCase(),
                  )) {
            fieldOk = false;
            failures.add(
              '${f.id}: payee "${tx.payeeName}" missing "${f.expectedPayeeContains}"',
            );
          }
          if (f.expectedCategory != null &&
              tx.categoryName != f.expectedCategory) {
            fieldOk = false;
            failures.add(
              '${f.id}: category ${tx.categoryName} != ${f.expectedCategory}',
            );
          }
          if (fieldOk) {
            tp++;
          } else {
            fp++;
          }
        } else if (outcome is RejectedSmsOutcome) {
          fn++;
          failures.add('${f.id}: false negative (${outcome.reason})');
        }
      } else {
        if (outcome is RejectedSmsOutcome) {
          tn++;
        } else if (outcome is ParsedTransactionOutcome) {
          fp++;
          failures.add(
            '${f.id}: false positive (${outcome.transaction.strategyId})',
          );
        }
      }
    }

    final precision = (tp + fp) == 0 ? 0.0 : tp / (tp + fp);
    final recall = (tp + fn) == 0 ? 0.0 : tp / (tp + fn);
    final accuracy = (tp + tn) / fixtures.length;

    print('=== PAISA.SH UPI PARSER TEST REPORT ===');
    print('Total Fixtures: ${fixtures.length}');
    print('True Positives (Exact Field Match): $tp');
    print('True Negatives (Correctly Rejected): $tn');
    print('False Positives / Field Mismatches: $fp');
    print('False Negatives: $fn');
    print('Precision: ${(precision * 100).toStringAsFixed(2)}%');
    print('Recall:    ${(recall * 100).toStringAsFixed(2)}%');
    print('Accuracy:  ${(accuracy * 100).toStringAsFixed(2)}%');
    if (failures.isNotEmpty) {
      print('Failures:\n  ${failures.join('\n  ')}');
    }
    print('==========================================');

    expect(failures, isEmpty);
    expect(precision, greaterThanOrEqualTo(0.95));
  });

  test('tracks credits separately only when includeCredits is enabled', () {
    final creditParser = UpiSmsParser(includeCredits: true);
    final outcome = creditParser.parse(
      sender: 'JD-ICICIB',
      body:
          'Your ICICI Bank Acct XX5678 is credited with Rs.2,500.00 on 12-Nov-26 from VPA rahul@okicici. UPI Ref 512345678901.',
      smsTimestampMs: ts,
    );

    expect(outcome, isA<ParsedTransactionOutcome>());
    final tx = (outcome as ParsedTransactionOutcome).transaction;
    expect(tx.type, ParsedTransactionType.credit);
    expect(tx.amountPaise, 250000);
    expect(tx.upiRef, '512345678901');
  });

  test('manual override parses missed non-standard sender SMS', () {
    final tx = parser.forceParseManual(
      sender: 'CUSTOM-LOCAL',
      body: 'Paid Rs 85.50 to chaiwala@ybl via UPI Ref 998877665544',
      smsTimestampMs: ts,
    );

    expect(tx, isNotNull);
    expect(tx!.amountPaise, 8550);
    expect(tx.payeeVpa, 'chaiwala@ybl');
    expect(tx.upiRef, '998877665544');
  });

  test('computes deterministic dedupe hash for missing-ref SMS', () {
    final h1 = UpiSmsParser.computeDedupeHash(
      sender: 'VM-HDFCBK',
      body: 'Sent Rs.50   to Chai',
      smsTimestampMs: ts,
    );
    final h2 = UpiSmsParser.computeDedupeHash(
      sender: 'vm-hdfcbk',
      body: 'Sent Rs.50 to Chai',
      smsTimestampMs: ts,
    );
    expect(h1, h2);
  });
}
