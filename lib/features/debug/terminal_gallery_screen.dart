import 'package:material_ui/material_ui.dart';

import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';

/// Showcase screen rendering every Terminal / Claude Code UI primitive,
/// ASCII telemetry widget, border geometry mode, and palette token.
class TerminalGalleryScreen extends StatefulWidget {
  /// Creates a [TerminalGalleryScreen].
  const TerminalGalleryScreen({
    this.initialBorderStyle = TerminalBorderStyle.roundedBox,
    super.key,
  });

  /// Initial border geometry displayed in the gallery.
  final TerminalBorderStyle initialBorderStyle;

  @override
  State<TerminalGalleryScreen> createState() => _TerminalGalleryScreenState();
}

class _TerminalGalleryScreenState extends State<TerminalGalleryScreen> {
  late TerminalBorderStyle _borderStyle = widget.initialBorderStyle;
  bool _switchValue = true;
  double _sliderValue = 0.62;
  int _segment = 0;
  final TextEditingController _textCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = TerminalTheme.of(context);
    final previewTheme = TerminalThemeData(
      brightness: baseTheme.brightness,
      isAmoled: baseTheme.isAmoled,
      paletteId: baseTheme.paletteId,
      backgroundColor: baseTheme.backgroundColor,
      surfaceColor: baseTheme.surfaceColor,
      surfaceAltColor: baseTheme.surfaceAltColor,
      borderColor: baseTheme.borderColor,
      foregroundColor: baseTheme.foregroundColor,
      mutedForegroundColor: baseTheme.mutedForegroundColor,
      accentColor: baseTheme.accentColor,
      positiveColor: baseTheme.positiveColor,
      negativeColor: baseTheme.negativeColor,
      warningColor: baseTheme.warningColor,
      uiFontFamily: baseTheme.uiFontFamily,
      cornerRadius:
          _borderStyle == TerminalBorderStyle.sharpGrid ? 0 : baseTheme.cornerRadius,
      borderStyle: _borderStyle,
      asciiChartsEnabled: baseTheme.asciiChartsEnabled,
      showPromptChrome: baseTheme.showPromptChrome,
      reduceMotion: baseTheme.reduceMotion,
      highContrast: baseTheme.highContrast,
    );

    return TerminalTheme(
      data: previewTheme,
      child: Scaffold(
        backgroundColor: previewTheme.backgroundColor,
        appBar: const TerminalAppBar(
          title: 'ui-gallery',
          commandArgs: '--terminal-primitives',
          showBackButton: true,
          showOfflineBadge: true,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned.fill(
              child: Builder(
                builder: (innerContext) => ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppTokens.space16,
                    AppTokens.space12,
                    AppTokens.space16,
                    AppTokens.space24 +
                        MediaQuery.paddingOf(innerContext).bottom +
                        84,
                  ),
          children: <Widget>[
            TerminalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const TerminalToolHeader(
                    toolName: 'Geometry',
                    argument: 'border_style',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TerminalSegmentedControl<TerminalBorderStyle>(
                    segments: const <TerminalBorderStyle, String>{
                      TerminalBorderStyle.roundedBox: 'Box ╭─╮',
                      TerminalBorderStyle.sharpGrid: 'Sharp ┌─┐',
                      TerminalBorderStyle.hairline: 'Hairline',
                    },
                    selectedValue: _borderStyle,
                    onChanged: (b) => setState(() => _borderStyle = b),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TerminalCard(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const TerminalToolHeader(
                    toolName: 'AsciiTelemetry',
                    argument: 'sparkline & meter',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Text(
                    TerminalAscii.sparkline(<int>[12, 48, 25, 80, 54, 92, 34, 65]),
                    style: previewTheme.monoStyle(
                      fontSize: 18,
                      color: previewTheme.accentColor,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TerminalProgressBar(progress: _sliderValue),
                  const SizedBox(height: AppTokens.space12),
                  const TerminalTreeOutput(
                    lines: <({String label, String value, Color? valueColor})>[
                      (label: 'strategy', value: 'hdfc_upi_v2 (98%)', valueColor: null),
                      (label: 'vpa', value: 'swiggy@okaxis', valueColor: null),
                      (label: 'ref', value: '432112345678', valueColor: null),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TerminalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const TerminalToolHeader(
                    toolName: 'Controls',
                    argument: 'chips, switches, inputs',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  const Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: <Widget>[
                      TerminalChip(label: 'Month', selected: true),
                      TerminalChip(label: 'Week', showDetentPrefix: true),
                      TerminalTooltip(
                        message: 'Monospace tooltip preview',
                        child: TerminalChip(
                          label: 'Tooltip',
                          icon: Icons.info_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TerminalListTile(
                    title: const Text('ASCII Telemetry Enabled'),
                    trailing: TerminalSwitch(
                      value: _switchValue,
                      onChanged: (v) => setState(() => _switchValue = v),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  TerminalTextField(
                    controller: _textCtrl,
                    hintText: 'Command or filter query...',
                    prefixText: '> ',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TerminalSlider(
                    label: 'Budget Utilization',
                    value: _sliderValue,
                    min: 0.0,
                    max: 1.0,
                    valueLabel: '${(_sliderValue * 100).round()}%',
                    onChanged: (v) => setState(() => _sliderValue = v),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  TerminalSegmentedControl<int>(
                    segments: const <int, String>{0: 'Debits', 1: 'Credits'},
                    selectedValue: _segment,
                    onChanged: (v) => setState(() => _segment = v),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TerminalButton(
                          label: 'Open Sheet',
                          onPressed: () => showTerminalBottomSheet<void>(
                            context: context,
                            title: 'Terminal Filter Sheet',
                            builder: (_) => const Text(
                              'Terminal bottom sheet drawer with 1px hairline border.',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Expanded(
                        child: TerminalButton(
                          label: 'Open Dialog',
                          variant: TerminalButtonVariant.secondary,
                          onPressed: () => TerminalDialog.confirm(
                            context,
                            title: 'Confirm Action',
                            message: 'Inspecting TerminalDialog layout.',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TerminalCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: AppTokens.space4,
              ),
              child: TerminalListTile(
                leading: const CategoryBadge(
                  categoryName: 'Food & Dining',
                  colorValue: 0xFFE07A5F,
                ),
                title: const Text('Swiggy'),
                subtitle: const Text('HDFC ••1234 · Today'),
                trailing: const Text('₹450.00'),
                onTap: () {},
              ),
            ),
          ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TerminalNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: const <TerminalNavItem>[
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
