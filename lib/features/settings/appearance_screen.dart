import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/appearance_settings.dart';
import '../../../domain/providers/app_providers.dart';
import 'widgets/terminal_color_picker.dart';

/// Dedicated Terminal Studio featuring a sticky live TUI preview,
/// built-in terminal palettes, border geometry controls, ASCII telemetry toggles,
/// typography, home widget drag-reorder, currency/locale, and JSON presets.
class AppearanceScreen extends ConsumerStatefulWidget {
  /// Creates an [AppearanceScreen].
  const AppearanceScreen({super.key});

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  Map<String, String> _customPresets = <String, String>{};

  @override
  void initState() {
    super.initState();
    _customPresets =
        ref.read(settingsRepositoryProvider).loadCustomThemePresets();
  }

  void _update(AppearanceSettings next) {
    ref.read(appearanceControllerProvider.notifier).update(next);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appearanceControllerProvider);
    final theme = TerminalTheme.of(context);

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'studio',
        commandArgs: theme.showPromptChrome ? '--tui-config' : null,
        showBackButton: true,
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              AppTokens.space8,
            ),
            child: _buildLivePreview(context, s, theme),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                AppTokens.space8,
                AppTokens.space16,
                AppTokens.space32,
              ),
              children: <Widget>[
                _buildPresetsSection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildThemeAndAccentSection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildTerminalGeometrySection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildTypographyAndLayoutSection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildHomeWidgetsReorderSection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildChartsAndLocaleSection(context, s, theme),
                const SizedBox(height: AppTokens.space16),
                _buildAccessibilitySection(context, s, theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreview(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      highlighted: true,
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TerminalToolHeader(
            toolName: 'Preview',
            argument: s.terminalPaletteId,
            trailing: TerminalChip(
              label: 'Swiggy · Food',
              selected: true,
              onTap: () {},
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                CurrencyFormatter.formatPaise(
                  12345600,
                  useIndianGrouping: s.indianGrouping,
                  compact: s.compactCurrency,
                  masked: s.hideAmountsByDefault,
                ),
                style: theme.monoStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: theme.foregroundColor,
                ),
              ),
              TerminalButton(
                label: 'Action',
                onPressed: () {},
              ),
            ],
          ),
          if (s.asciiChartsEnabled) ...<Widget>[
            const SizedBox(height: AppTokens.space8),
            const TerminalProgressBar(progress: 0.62, asciiWidth: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildPresetsSection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Terminal Presets',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: <Widget>[
              ...AppearanceSettings.builtInPresets.map((preset) {
                return TerminalChip(
                  label: preset.name,
                  selected: s.terminalPaletteId ==
                          preset.settings.terminalPaletteId &&
                      s.accentColorValue == preset.settings.accentColorValue &&
                      s.themeMode == preset.settings.themeMode,
                  onTap: () => _update(
                    preset.settings.copyWith(
                      onboardingCompleted: s.onboardingCompleted,
                      includeCredits: s.includeCredits,
                      appLockEnabled: s.appLockEnabled,
                      biometricLockEnabled: s.biometricLockEnabled,
                    ),
                  ),
                );
              }),
              ..._customPresets.entries.map((entry) {
                return TerminalChip(
                  label: entry.key,
                  icon: Icons.star_outline_rounded,
                  onTap: () => _update(s.mergeThemePresetJson(entry.value)),
                  onDelete: () async {
                    await ref
                        .read(settingsRepositoryProvider)
                        .deleteCustomThemePreset(entry.key);
                    setState(() {
                      _customPresets = ref
                          .read(settingsRepositoryProvider)
                          .loadCustomThemePresets();
                    });
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: <Widget>[
              TerminalButton(
                label: 'Save Preset',
                icon: Icons.bookmark_add_outlined,
                variant: TerminalButtonVariant.secondary,
                onPressed: () => _promptSavePreset(context, s),
              ),
              TerminalButton(
                label: 'Export JSON',
                icon: Icons.copy_rounded,
                variant: TerminalButtonVariant.secondary,
                onPressed: () async {
                  final json = s.toThemePresetJson('Paisa.sh Terminal');
                  await Clipboard.setData(ClipboardData(text: json));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Theme preset JSON copied to clipboard'),
                      ),
                    );
                  }
                },
              ),
              TerminalButton(
                label: 'Import JSON',
                icon: Icons.download_rounded,
                variant: TerminalButtonVariant.secondary,
                onPressed: () => _promptImportPreset(context, s),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeAndAccentSection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Theme Mode & Palette',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalSegmentedControl<AppThemeMode>(
            segments: const <AppThemeMode, String>{
              AppThemeMode.system: 'System',
              AppThemeMode.light: 'Light',
              AppThemeMode.dark: 'Dark',
              AppThemeMode.amoled: 'AMOLED',
            },
            selectedValue: s.themeMode,
            onChanged: (m) => _update(s.copyWith(themeMode: m)),
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: TerminalPalettes.all.map((spec) {
              return TerminalChip(
                label: spec.label,
                selected: s.terminalPaletteId == spec.id,
                onTap: () => _update(
                  s.copyWith(
                    terminalPaletteId: spec.id,
                    themeMode: spec.brightness == Brightness.light
                        ? AppThemeMode.light
                        : (spec.backgroundColor == Colors.black
                            ? AppThemeMode.amoled
                            : AppThemeMode.dark),
                    accentColorValue: spec.defaultAccentColor.toARGB32(),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ...AppTokens.accentPresets.map((c) {
                final active = c.toARGB32() == s.accentColorValue;
                return Semantics(
                  button: true,
                  selected: active,
                  label: 'Accent color #${c.toARGB32().toRadixString(16).substring(2)}',
                  child: InkWell(
                    onTap: () => _update(s.copyWith(accentColorValue: c.toARGB32())),
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: active
                                  ? theme.foregroundColor
                                  : theme.borderColor,
                              width: active ? 2.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              TerminalChip(
                label: 'Custom Picker',
                icon: Icons.color_lens_outlined,
                onTap: () async {
                  final picked = await TerminalColorPicker.showModal(
                    context,
                    initialColor: Color(s.accentColorValue),
                    title: 'Pick Accent Color',
                  );
                  if (picked != null) {
                    _update(s.copyWith(accentColorValue: picked.toARGB32()));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalListTile(
            dense: true,
            title: const Text('Material You Dynamic Color'),
            subtitle: const Text('Use Android wallpaper accent when available'),
            trailing: TerminalSwitch(
              value: s.useDynamicColor,
              onChanged: (v) => _update(s.copyWith(useDynamicColor: v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalGeometrySection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Terminal & ASCII Display',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalSegmentedControl<TerminalBorderStyle>(
            segments: const <TerminalBorderStyle, String>{
              TerminalBorderStyle.roundedBox: 'Box ╭─╮',
              TerminalBorderStyle.sharpGrid: 'Sharp ┌─┐',
              TerminalBorderStyle.hairline: 'Hairline',
            },
            selectedValue: s.borderStyle,
            onChanged: (b) => _update(
              s.copyWith(
                borderStyle: b,
                cardRadius: b == TerminalBorderStyle.sharpGrid ? 0 : 8,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalListTile(
            dense: true,
            title: const Text('ASCII Sparklines & Block Meters'),
            subtitle: const Text('Render ▁▂▄▃▆▅▇ trends and [▓▓▓░░░] bars'),
            trailing: TerminalSwitch(
              value: s.asciiChartsEnabled,
              onChanged: (v) => _update(s.copyWith(asciiChartsEnabled: v)),
            ),
          ),
          TerminalListTile(
            dense: true,
            title: const Text('Claude-Style Command Chrome'),
            subtitle: const Text('Show > paisa.sh flags, /tabs, and ⎿ tree prefixes'),
            trailing: TerminalSwitch(
              value: s.showPromptChrome,
              onChanged: (v) => _update(s.copyWith(showPromptChrome: v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypographyAndLayoutSection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Typography & Layout',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: AppConstants.bundledFonts.map((f) {
              return TerminalChip(
                label: f,
                selected: s.fontFamily == f,
                onTap: () => _update(s.copyWith(fontFamily: f)),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppTokens.space12),
          TerminalSlider(
            label: 'Text Scale',
            value: s.textScale,
            min: 0.85,
            max: 1.25,
            valueLabel: '${s.textScale.toStringAsFixed(2)}x',
            onChanged: (v) => _update(s.copyWith(textScale: v)),
          ),
          TerminalSlider(
            label: 'Panel Corner Radius',
            value: s.cardRadius,
            min: AppTokens.minCardRadius,
            max: AppTokens.maxCardRadius,
            valueLabel: '${s.cardRadius.round()}px',
            onChanged: (v) => _update(s.copyWith(cardRadius: v)),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalSegmentedControl<ListDensity>(
            segments: const <ListDensity, String>{
              ListDensity.comfortable: 'Comfortable',
              ListDensity.compact: 'Compact',
            },
            selectedValue: s.listDensity,
            onChanged: (d) => _update(s.copyWith(listDensity: d)),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeWidgetsReorderSection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    String labelFor(DashboardWidgetId id) => switch (id) {
      DashboardWidgetId.heroCard => 'Hero Spend Ledger',
      DashboardWidgetId.quickStats => 'Quick Stats 2x2 Grid',
      DashboardWidgetId.chartCard => 'Interactive Analytics Charts',
      DashboardWidgetId.budgetsAndInsights => 'Budget Meter Summary',
      DashboardWidgetId.recentTransactions => 'Recent UPI Stream',
    };

    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Home Screen Widgets (Drag to Reorder)',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorderItem: (oldIndex, newIndex) {
              final next = List<DashboardWidgetId>.from(s.homeWidgetOrder);
              final item = next.removeAt(oldIndex);
              next.insert(newIndex, item);
              _update(s.copyWith(homeWidgetOrder: next));
            },
            children: s.homeWidgetOrder.map((id) {
              final visible = !s.hiddenHomeWidgets.contains(id);
              return TerminalListTile(
                key: ValueKey<DashboardWidgetId>(id),
                padding: const EdgeInsets.symmetric(vertical: 4),
                leading: Icon(
                  Icons.drag_handle_rounded,
                  color: theme.mutedForegroundColor,
                ),
                title: Text(labelFor(id)),
                trailing: TerminalSwitch(
                  value: visible,
                  onChanged: (v) {
                    final nextHidden = Set<DashboardWidgetId>.from(
                      s.hiddenHomeWidgets,
                    );
                    if (v) {
                      nextHidden.remove(id);
                    } else {
                      nextHidden.add(id);
                    }
                    _update(s.copyWith(hiddenHomeWidgets: nextHidden));
                  },
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildChartsAndLocaleSection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Charts, Currency & Calendar',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: AppTokens.chartPalettes.keys.map((name) {
              return TerminalChip(
                label: 'Palette: $name',
                selected: s.chartPaletteName == name,
                onTap: () => _update(s.copyWith(chartPaletteName: name)),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalListTile(
            dense: true,
            title: const Text('Chart Animations'),
            trailing: TerminalSwitch(
              value: s.animateCharts,
              onChanged: (v) => _update(s.copyWith(animateCharts: v)),
            ),
          ),
          TerminalListTile(
            dense: true,
            title: const Text('Indian Digit Grouping (1,23,456)'),
            trailing: TerminalSwitch(
              value: s.indianGrouping,
              onChanged: (v) => _update(s.copyWith(indianGrouping: v)),
            ),
          ),
          TerminalListTile(
            dense: true,
            title: const Text('Compact Notation (₹1.2L, ₹3.4Cr)'),
            onTap: () => _update(s.copyWith(compactCurrency: !s.compactCurrency)),
            trailing: TerminalSwitch(
              value: s.compactCurrency,
              onChanged: (v) => _update(s.copyWith(compactCurrency: v)),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalSegmentedControl<int>(
            segments: const <int, String>{
              DateTime.monday: 'Week: Mon',
              DateTime.sunday: 'Week: Sun',
            },
            selectedValue: s.weekStartDay,
            onChanged: (d) => _update(s.copyWith(weekStartDay: d)),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalSegmentedControl<int>(
            segments: const <int, String>{
              4: 'FY: Apr–Mar',
              1: 'FY: Jan–Dec',
            },
            selectedValue: s.fyStartMonth,
            onChanged: (m) => _update(s.copyWith(fyStartMonth: m)),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalSegmentedControl<SpendingPeriod>(
            segments: const <SpendingPeriod, String>{
              SpendingPeriod.week: 'Week',
              SpendingPeriod.month: 'Month',
              SpendingPeriod.financialYear: 'FY',
            },
            selectedValue: s.defaultPeriod == SpendingPeriod.week ||
                    s.defaultPeriod == SpendingPeriod.month ||
                    s.defaultPeriod == SpendingPeriod.financialYear
                ? s.defaultPeriod
                : SpendingPeriod.month,
            onChanged: (p) => _update(s.copyWith(defaultPeriod: p)),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessibilitySection(
    BuildContext context,
    AppearanceSettings s,
    TerminalThemeData theme,
  ) {
    return TerminalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Accessibility',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: theme.foregroundColor,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TerminalListTile(
            dense: true,
            title: const Text('Reduce Motion'),
            subtitle: const Text('Disable entrance and count animations'),
            trailing: TerminalSwitch(
              value: s.reduceMotion,
              onChanged: (v) => _update(s.copyWith(reduceMotion: v)),
            ),
          ),
          TerminalListTile(
            dense: true,
            title: const Text('High Contrast Borders'),
            subtitle: const Text('Boost hairline border and secondary ink contrast'),
            trailing: TerminalSwitch(
              value: s.highContrast,
              onChanged: (v) => _update(s.copyWith(highContrast: v)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _promptSavePreset(
    BuildContext context,
    AppearanceSettings s,
  ) async {
    final nameCtrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => TerminalDialog(
          title: 'Save Theme Preset',
          content: TerminalTextField(
            controller: nameCtrl,
            hintText: 'My Terminal Theme',
          ),
          actions: <Widget>[
            TerminalButton(
              label: 'Cancel',
              variant: TerminalButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogCtx).pop(),
            ),
            const SizedBox(width: AppTokens.space8),
            TerminalButton(
              label: 'Save',
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final repo = ref.read(settingsRepositoryProvider);
                await repo.saveCustomThemePreset(
                  name,
                  s.toThemePresetJson(name),
                );
                setState(() {
                  _customPresets = repo.loadCustomThemePresets();
                });
                if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              },
            ),
          ],
        ),
      );
    } finally {
      nameCtrl.dispose();
    }
  }

  Future<void> _promptImportPreset(
    BuildContext context,
    AppearanceSettings s,
  ) async {
    final jsonCtrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => TerminalDialog(
          title: 'Import Theme JSON',
          content: TerminalTextField(
            controller: jsonCtrl,
            hintText: 'Paste theme preset JSON...',
            maxLines: 4,
          ),
          actions: <Widget>[
            TerminalButton(
              label: 'Cancel',
              variant: TerminalButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogCtx).pop(),
            ),
            const SizedBox(width: AppTokens.space8),
            TerminalButton(
              label: 'Apply',
              onPressed: () {
                try {
                  _update(s.mergeThemePresetJson(jsonCtrl.text.trim()));
                  Navigator.of(dialogCtx).pop();
                } catch (_) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invalid theme preset JSON')),
                  );
                }
              },
            ),
          ],
        ),
      );
    } finally {
      jsonCtrl.dispose();
    }
  }
}
