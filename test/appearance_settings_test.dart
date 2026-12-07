import 'package:expense_tracker_glass/core/terminal/terminal.dart';
import 'package:expense_tracker_glass/data/repositories/settings_repository.dart';
import 'package:expense_tracker_glass/domain/entities/appearance_settings.dart';
import 'package:expense_tracker_glass/domain/providers/app_providers.dart';
import 'package:expense_tracker_glass/features/settings/appearance_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppearanceSettings serializes, merges theme presets, and persists', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final repo = SettingsRepository(prefs);

    const initial = AppearanceSettings(
      terminalPaletteId: 'tokyo_slate',
      borderStyle: TerminalBorderStyle.sharpGrid,
      compactCurrency: true,
      cardRadius: 0,
    );
    await repo.saveAppearance(initial);
    final loaded = repo.loadAppearance();

    expect(loaded.terminalPaletteId, 'tokyo_slate');
    expect(loaded.borderStyle, TerminalBorderStyle.sharpGrid);
    expect(loaded.compactCurrency, isTrue);
    expect(loaded.cardRadius, 0);

    final matrixJson = AppearanceSettings.builtInPresets
        .firstWhere((p) => p.name == 'Phosphor Matrix')
        .settings
        .toThemePresetJson('Phosphor Matrix');
    final merged = loaded.mergeThemePresetJson(matrixJson);
    expect(merged.terminalPaletteId, 'phosphor_matrix');
    expect(merged.compactCurrency, isTrue);
  });

  testWidgets('AppearanceScreen updates live preview on compact currency toggle', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: TerminalTheme(
            data: TerminalThemeData.fromSpec(TerminalPalettes.claudeObsidian),
            child: const AppearanceScreen(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Preview'), findsOneWidget);
    expect(find.text('₹1,23,456.00'), findsOneWidget);

    final compactLabel = find.text('Compact Notation (₹1.2L, ₹3.4Cr)');
    await tester.scrollUntilVisible(
      compactLabel,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(compactLabel);
    await tester.pump();
    await tester.tap(compactLabel);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('₹1.2L'), findsOneWidget);
  });
}
