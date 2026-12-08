import 'package:expense_tracker_glass/core/terminal/terminal.dart';
import 'package:expense_tracker_glass/features/debug/terminal_gallery_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('TerminalAscii sparkline and blockMeter produce deterministic output', () {
    expect(TerminalAscii.sparkline(<int>[0, 50, 100]), '▁▅█');
    expect(TerminalAscii.blockMeter(0.5, width: 10), '[▓▓▓▓▓░░░░░]');
    expect(TerminalAscii.blockMeter(1.2, width: 10), '[▓▓▓▓▓▓▓▓▓▓!]');
  });

  testWidgets('TerminalGalleryScreen renders all terminal & ASCII components', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const TerminalGalleryScreen(),
      ),
    );
    await tester.pump();

    expect(find.byType(TerminalAppBar), findsOneWidget);
    expect(find.byType(TerminalNavBar), findsOneWidget);
    expect(find.byType(TerminalCard), findsWidgets);
    expect(find.byType(TerminalProgressBar), findsOneWidget);
    expect(find.byType(TerminalTreeOutput), findsOneWidget);

    final mainScroll = find.byType(Scrollable).first;

    await tester.scrollUntilVisible(
      find.text('Open Sheet'),
      200,
      scrollable: mainScroll,
    );
    expect(find.byType(TerminalChip), findsWidgets);
    expect(find.byType(TerminalSwitch), findsWidgets);
    expect(find.byType(TerminalButton), findsWidgets);
    expect(find.byType(TerminalTextField), findsOneWidget);
    expect(find.byType(TerminalSlider), findsOneWidget);
    expect(find.byType(TerminalSegmentedControl<int>), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Swiggy'),
      200,
      scrollable: mainScroll,
    );
    expect(find.byType(TerminalListTile), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Open Sheet'),
      -200,
      scrollable: mainScroll,
    );
    await tester.tap(find.text('Open Sheet'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TerminalBottomSheet), findsOneWidget);
    expect(find.text('Terminal Filter Sheet'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.ensureVisible(find.text('Open Dialog'));
    await tester.tap(find.text('Open Dialog'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TerminalDialog), findsOneWidget);
    expect(find.text('Confirm Action'), findsOneWidget);
  });

  testWidgets('TerminalNavBar renders M3E toolbar and switches tabs cleanly', (
    tester,
  ) async {
    var currentIndex = 0;
    const items = <TerminalNavItem>[
      TerminalNavItem(
        icon: Icons.terminal_rounded,
        selectedIcon: Icons.terminal_rounded,
        label: 'Home',
      ),
      TerminalNavItem(
        icon: Icons.receipt_long_rounded,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Activity',
      ),
      TerminalNavItem(
        icon: Icons.pie_chart_rounded,
        selectedIcon: Icons.pie_chart_rounded,
        label: 'Budgets',
      ),
      TerminalNavItem(
        icon: Icons.tune_rounded,
        selectedIcon: Icons.tune_rounded,
        label: 'Settings',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: TerminalTheme(
          data: TerminalThemeData.fromSpec(TerminalPalettes.claudeObsidian),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    const SizedBox.expand(),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: TerminalNavBar(
                        currentIndex: currentIndex,
                        items: items,
                        onTap: (next) => setState(() => currentIndex = next),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(M3EHorizontalFloatingToolbar), findsOneWidget);
    final toolbar = tester.widget<M3EHorizontalFloatingToolbar>(
      find.byType(M3EHorizontalFloatingToolbar),
    );
    expect(toolbar.decoration?.expandedShadowElevation, 0);
    expect(toolbar.decoration?.collapsedShadowElevation, 0);
    expect(find.byType(M3EToggleButtonGroup), findsOneWidget);
    expect(find.byType(M3EToggleButton), findsWidgets);
    expect(find.text('Home'), findsWidgets);
    expect(tester.getSize(find.byTooltip('Budgets').first), const Size(48, 48));

    await tester.tap(find.byIcon(Icons.receipt_long_rounded).first);
    await tester.pumpAndSettle();

    expect(currentIndex, 1);
    expect(find.text('Activity'), findsWidgets);
  });
}
