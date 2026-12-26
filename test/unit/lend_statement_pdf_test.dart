import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/features/lend/domain/entities/lend_entry_entity.dart';
import 'package:spendly/features/lend/domain/entities/lend_settlement_event_entity.dart';
import 'package:spendly/features/lend/presentation/services/lend_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<pw.Font> loadFont(String path) async {
    return pw.Font.ttf(await rootBundle.load(path));
  }

  test('generates a populated lend/borrow statement PDF', () async {
    final baseFont = await loadFont(
      'assets/fonts/general_sans/GeneralSans-Regular.ttf',
    );
    final boldFont = await loadFont(
      'assets/fonts/general_sans/GeneralSans-Semibold.ttf',
    );
    final now = DateTime(2026, 12, 26);
    final entries = [
      LendEntryEntity(
        id: 'e1',
        personId: 'p1',
        type: LendEntryType.lent,
        amount: 5000,
        date: DateTime(2026, 11, 10),
        note: 'Dinner',
        settledAmount: 2000,
        createdAt: now,
        updatedAt: now,
      ),
      LendEntryEntity(
        id: 'e2',
        personId: 'p1',
        type: LendEntryType.borrowed,
        amount: 1200,
        date: DateTime(2026, 12, 1),
        settledAmount: 1200,
        isSettled: true,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    final settlements = [
      LendSettlementEventEntity(
        id: 's1',
        entryId: 'e1',
        personId: 'p1',
        amount: 2000,
        date: DateTime(2026, 12, 5),
        createdAt: now,
      ),
    ];

    final bytes = await generateLendStatementPdf(
      personName: 'Aarav',
      entries: entries,
      settlementEvents: settlements,
      totalLent: 3000,
      totalBorrowed: 0,
      net: 3000,
      baseFont: baseFont,
      boldFont: boldFont,
    );

    expect(bytes.length, greaterThan(1000));
    expect(bytes.sublist(0, 4), '%PDF'.codeUnits);
  });

  test('generates an empty lend/borrow statement PDF', () async {
    final baseFont = await loadFont(
      'assets/fonts/general_sans/GeneralSans-Regular.ttf',
    );
    final bytes = await generateLendStatementPdf(
      personName: 'Maya',
      entries: const [],
      settlementEvents: const [],
      totalLent: 0,
      totalBorrowed: 0,
      net: 0,
      baseFont: baseFont,
    );

    expect(bytes.length, greaterThan(500));
    expect(bytes.sublist(0, 4), '%PDF'.codeUnits);
  });

  test('paginates a long lend/borrow history PDF', () async {
    final baseFont = await loadFont(
      'assets/fonts/general_sans/GeneralSans-Regular.ttf',
    );
    final boldFont = await loadFont(
      'assets/fonts/general_sans/GeneralSans-Semibold.ttf',
    );
    final now = DateTime(2026, 12, 26);
    final entries = [
      for (var i = 0; i < 28; i++)
        LendEntryEntity(
          id: 'e$i',
          personId: 'p2',
          type: i.isEven ? LendEntryType.lent : LendEntryType.borrowed,
          amount: 500 + i * 100.0,
          date: DateTime(2026, 1, 1 + i),
          note: 'Entry $i',
          settledAmount: i >= 22 ? 500 + i * 100.0 : 0,
          isSettled: i >= 22,
          createdAt: now,
          updatedAt: now,
        ),
    ];
    final bytes = await generateLendStatementPdf(
      personName: 'Rohan',
      entries: entries,
      settlementEvents: const [],
      totalLent: 12000,
      totalBorrowed: 8000,
      net: 4000,
      baseFont: baseFont,
      boldFont: boldFont,
    );

    expect(bytes.length, greaterThan(1000));
    expect(bytes.sublist(0, 4), '%PDF'.codeUnits);
  });
}
