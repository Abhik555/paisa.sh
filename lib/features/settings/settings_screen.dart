import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/app_constants.dart';
import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/repositories/export_backup_repository.dart';
import '../../domain/entities/appearance_settings.dart';
import '../../domain/providers/app_providers.dart';
import '../../domain/usecases/backfill_sms_usecase.dart';
import 'app_lock_service.dart';

/// Main Settings Hub for Terminal Studio, SMS ingestion controls, CSV/PDF
/// exports, local DB backup/restore, App Lock, Privacy Note, and Debug tools.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates a [SettingsScreen].
  const SettingsScreen({
    required this.onOpenAppearance,
    required this.onOpenSmsDebug,
    required this.onOpenGallery,
    super.key,
  });

  /// Navigates to Terminal Studio.
  final VoidCallback onOpenAppearance;

  /// Navigates to SMS Parser TestBench.
  final VoidCallback onOpenSmsDebug;

  /// Navigates to Terminal UI Component Gallery.
  final VoidCallback onOpenGallery;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final AppLockService _lockService = AppLockService();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appearanceControllerProvider);
    final theme = TerminalTheme.of(context);

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: TerminalAppBar(
        title: 'settings',
        commandArgs: theme.showPromptChrome ? '--config' : null,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.space16,
          AppTokens.space12,
          AppTokens.space16,
          AppTokens.space24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          TerminalCard(
            highlighted: true,
            onTap: widget.onOpenAppearance,
            semanticLabel: 'Open Terminal Studio',
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(theme.controlRadius),
                    border: Border.all(
                      color: theme.accentColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Icon(Icons.terminal_rounded, color: theme.accentColor),
                ),
                const SizedBox(width: AppTokens.space16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Terminal Studio',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: theme.foregroundColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Palettes, ASCII telemetry, borders, fonts, widgets & presets',
                        style: theme.monoStyle(
                          fontSize: 11.5,
                          color: theme.mutedForegroundColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.mutedForegroundColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const TerminalToolHeader(
                  toolName: 'SmsEngine',
                  argument: 'upi_ingestion',
                ),
                const SizedBox(height: AppTokens.space8),
                TerminalListTile(
                  dense: true,
                  title: const Text('Also track money received (income)'),
                  subtitle: const Text('Store UPI credits & refunds separately'),
                  trailing: TerminalSwitch(
                    value: s.includeCredits,
                    semanticLabel: 'Track money received',
                    onChanged: (v) {
                      ref
                          .read(appearanceControllerProvider.notifier)
                          .update(s.copyWith(includeCredits: v));
                    },
                  ),
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.sync_rounded),
                  title: const Text('Scan SMS Inbox'),
                  subtitle: const Text('Choose 30d, 90d, FY, or All Time'),
                  onTap: _busy ? null : () => _showBackfillSheet(context),
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.refresh_rounded),
                  title: const Text('Re-parse Stored SMS'),
                  subtitle: const Text('Re-run parser on saved raw SMS records'),
                  onTap: _busy ? null : () => _reparseStored(s),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const TerminalToolHeader(
                  toolName: 'ExportBackup',
                  argument: 'local_files',
                ),
                const SizedBox(height: AppTokens.space8),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.table_chart_rounded),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Select date range and share/save CSV'),
                  onTap: _busy ? null : () => _exportFile(isPdf: false),
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.picture_as_pdf_rounded),
                  title: const Text('Export PDF Report'),
                  subtitle: const Text('Summary metrics & transaction table'),
                  onTap: _busy ? null : () => _exportFile(isPdf: true),
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.backup_rounded),
                  title: const Text('Backup Database File'),
                  subtitle: const Text('Save local SQLite database via picker'),
                  onTap: _busy ? null : _backupDb,
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore Database File'),
                  subtitle: const Text('Restore from a local .sqlite backup'),
                  onTap: _busy ? null : _restoreDb,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const TerminalToolHeader(
                  toolName: 'Security',
                  argument: 'lock_and_mask',
                ),
                const SizedBox(height: AppTokens.space8),
                TerminalListTile(
                  dense: true,
                  title: const Text('App Lock (PIN)'),
                  subtitle: const Text('Require 4-digit PIN on launch'),
                  trailing: TerminalSwitch(
                    value: s.appLockEnabled,
                    semanticLabel: 'App Lock',
                    onChanged: (v) => _toggleAppLock(s, v),
                  ),
                ),
                if (s.appLockEnabled)
                  TerminalListTile(
                    dense: true,
                    title: const Text('Biometric Unlock'),
                    subtitle: const Text('Fingerprint / Face unlock'),
                    trailing: TerminalSwitch(
                      value: s.biometricLockEnabled,
                      semanticLabel: 'Biometric Unlock',
                      onChanged: (v) => ref
                          .read(appearanceControllerProvider.notifier)
                          .update(s.copyWith(biometricLockEnabled: v)),
                    ),
                  ),
                TerminalListTile(
                  dense: true,
                  title: const Text('Hide Amounts (₹•••••)'),
                  subtitle: const Text('Tap amounts on Dashboard to reveal'),
                  trailing: TerminalSwitch(
                    value: s.hideAmountsByDefault,
                    semanticLabel: 'Hide Amounts',
                    onChanged: (v) => ref
                        .read(appearanceControllerProvider.notifier)
                        .update(s.copyWith(hideAmountsByDefault: v)),
                  ),
                ),
                TerminalListTile(
                  dense: true,
                  title: const Text('Privacy Shield in Recents'),
                  subtitle: const Text('Mask screen in Android App Switcher'),
                  trailing: TerminalSwitch(
                    value: s.privacyRecentsBlur,
                    semanticLabel: 'Privacy Shield in Recents',
                    onChanged: (v) => ref
                        .read(appearanceControllerProvider.notifier)
                        .update(s.copyWith(privacyRecentsBlur: v)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            borderColor: theme.positiveColor.withValues(alpha: 0.5),
            backgroundColor: theme.positiveColor.withValues(alpha: 0.08),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.verified_user_rounded, color: theme.positiveColor),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Offline Privacy Guarantee',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: theme.foregroundColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConstants.privacyStatement,
                        style: theme.monoStyle(
                          fontSize: 11.5,
                          color: theme.mutedForegroundColor,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),

          TerminalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const TerminalToolHeader(
                  toolName: 'Diagnostics',
                  argument: 'dev_tools',
                ),
                const SizedBox(height: AppTokens.space8),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.bug_report_rounded),
                  title: const Text('SMS Parser TestBench'),
                  subtitle: const Text('Paste any SMS and inspect or force-save'),
                  onTap: widget.onOpenSmsDebug,
                ),
                TerminalListTile(
                  dense: true,
                  leading: const Icon(Icons.widgets_rounded),
                  title: const Text('Terminal UI Component Gallery'),
                  subtitle: const Text('Inspect all Terminal & ASCII primitives'),
                  onTap: widget.onOpenGallery,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBackfillSheet(BuildContext context) async {
    final perm = await Permission.sms.request();
    if (!context.mounted) return;
    if (!perm.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('SMS permission required to scan inbox.'),
          action: perm.isPermanentlyDenied
              ? const SnackBarAction(
                  label: 'Settings',
                  onPressed: openAppSettings,
                )
              : null,
        ),
      );
      return;
    }

    var selected = BackfillRange.last30Days;
    await showTerminalBottomSheet<void>(
      context: context,
      title: 'Scan SMS Inbox',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: <Widget>[
                TerminalChip(
                  label: 'Last 30 Days',
                  selected: selected == BackfillRange.last30Days,
                  onTap: () =>
                      setModalState(() => selected = BackfillRange.last30Days),
                ),
                TerminalChip(
                  label: 'Last 90 Days',
                  selected: selected == BackfillRange.last90Days,
                  onTap: () =>
                      setModalState(() => selected = BackfillRange.last90Days),
                ),
                TerminalChip(
                  label: 'This FY',
                  selected: selected == BackfillRange.financialYear,
                  onTap: () => setModalState(
                    () => selected = BackfillRange.financialYear,
                  ),
                ),
                TerminalChip(
                  label: 'All Time',
                  selected: selected == BackfillRange.allTime,
                  onTap: () =>
                      setModalState(() => selected = BackfillRange.allTime),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space16),
            TerminalButton(
              label: 'Start Scan',
              isExpanded: true,
              onPressed: () async {
                Navigator.of(sheetCtx).pop();
                setState(() => _busy = true);
                BackfillProgress? last;
                await for (final p
                    in ref.read(backfillSmsUseCaseProvider).execute(selected)) {
                  last = p;
                }
                if (mounted) {
                  setState(() => _busy = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Scanned ${last?.processed ?? 0} SMS · Added ${last?.inserted ?? 0} new transactions',
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reparseStored(AppearanceSettings s) async {
    setState(() => _busy = true);
    final count = await ref
        .read(transactionRepositoryProvider)
        .reparseStoredTransactions(includeCredits: s.includeCredits);
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Re-parsed $count stored transactions')),
      );
    }
  }

  Future<void> _exportFile({required bool isPdf}) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
    );
    if (picked == null) return;

    setState(() => _busy = true);
    try {
      final exportRepo = ExportBackupRepository(
        txRepo: ref.read(transactionRepositoryProvider),
        db: ref.read(appDatabaseProvider),
      );
      if (isPdf) {
        await exportRepo.exportPdf(start: picked.start, end: picked.end);
      } else {
        await exportRepo.exportCsv(start: picked.start, end: picked.end);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backupDb() async {
    setState(() => _busy = true);
    try {
      final exportRepo = ExportBackupRepository(
        txRepo: ref.read(transactionRepositoryProvider),
        db: ref.read(appDatabaseProvider),
      );
      final saved = await exportRepo.backupDatabase();
      if (mounted && saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database backup saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreDb() async {
    final ok = await TerminalDialog.confirm(
      context,
      title: 'Restore Backup?',
      message:
          'Restoring a backup replaces your current local database. '
          'Restart the app right after restoring.',
      confirmLabel: 'Select File',
    );
    if (!ok) return;

    setState(() => _busy = true);
    try {
      final exportRepo = ExportBackupRepository(
        txRepo: ref.read(transactionRepositoryProvider),
        db: ref.read(appDatabaseProvider),
      );
      final restored = await exportRepo.restoreDatabase();
      if (mounted && restored) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup restored! Please restart Paisa.sh.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleAppLock(AppearanceSettings s, bool enable) async {
    final notifier = ref.read(appearanceControllerProvider.notifier);
    if (!enable) {
      await _lockService.clearPin();
      await notifier.update(
        s.copyWith(appLockEnabled: false, biometricLockEnabled: false),
      );
      return;
    }

    final pinCtrl = TextEditingController();
    bool? saved;
    try {
      saved = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => TerminalDialog(
          title: 'Set 4-Digit PIN',
          content: TerminalTextField(
            controller: pinCtrl,
            hintText: 'Enter 4 digits',
            keyboardType: TextInputType.number,
            obscureText: true,
          ),
          actions: <Widget>[
            TerminalButton(
              label: 'Cancel',
              variant: TerminalButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogCtx).pop(false),
            ),
            const SizedBox(width: AppTokens.space8),
            TerminalButton(
              label: 'Save PIN',
              onPressed: () async {
                final pin = pinCtrl.text.trim();
                if (pin.length != 4 || int.tryParse(pin) == null) return;
                await _lockService.setPin(pin);
                if (dialogCtx.mounted) Navigator.of(dialogCtx).pop(true);
              },
            ),
          ],
        ),
      );
    } finally {
      pinCtrl.dispose();
    }

    if (saved == true) {
      final canBio = await _lockService.canUseBiometrics();
      await notifier.update(
        s.copyWith(appLockEnabled: true, biometricLockEnabled: canBio),
      );
    }
  }
}
