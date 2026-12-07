import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/app_constants.dart';
import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/providers/app_providers.dart';
import '../../domain/usecases/backfill_sms_usecase.dart';

/// Privacy-first onboarding screen requesting SMS permission and running the
/// initial batched isolate inbox backfill.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates an [OnboardingScreen].
  const OnboardingScreen({
    required this.onFinished,
    this.permissionRequester,
    super.key,
  });

  /// Callback invoked once onboarding completes or user skips to dashboard.
  final VoidCallback onFinished;

  /// Optional permission override for widget tests.
  final Future<PermissionStatus> Function()? permissionRequester;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  PermissionStatus? _status;
  BackfillRange _selectedRange = BackfillRange.last90Days;
  BackfillProgress? _progress;
  bool _scanning = false;
  String? _error;

  Future<void> _requestAndScan() async {
    setState(() {
      _error = null;
    });

    final status = widget.permissionRequester != null
        ? await widget.permissionRequester!()
        : await Permission.sms.request();

    if (!mounted) return;
    setState(() => _status = status);

    if (!status.isGranted) {
      return;
    }

    await _runBackfill();
  }

  Future<void> _runBackfill() async {
    setState(() {
      _scanning = true;
      _error = null;
      _progress = const BackfillProgress(
        processed: 0,
        total: 0,
        matched: 0,
        inserted: 0,
      );
    });

    try {
      final usecase = ref.read(backfillSmsUseCaseProvider);
      await for (final snap in usecase.execute(_selectedRange)) {
        if (!mounted) return;
        setState(() => _progress = snap);
      }
      await ref.read(liveSmsServiceProvider).start();
      await ref
          .read(appearanceControllerProvider.notifier)
          .completeOnboarding();
      if (mounted) {
        widget.onFinished();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = 'Could not scan SMS inbox: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final isPermDenied = _status?.isPermanentlyDenied ?? false;
    final isDenied = (_status?.isDenied ?? false) && !isPermDenied;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.space20),
          children: <Widget>[
            const SizedBox(height: AppTokens.space12),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  TerminalAscii.appAsciiBanner,
                  style: theme.monoStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.accentColor,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              'Welcome to Paisa.sh',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                color: theme.foregroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              'Offline UPI ledger and terminal-grade expense audit on Android.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: theme.mutedForegroundColor,
              ),
            ),
            const SizedBox(height: AppTokens.space24),

            // Privacy Guarantee
            TerminalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TerminalToolHeader(
                    toolName: 'SecurityCheck',
                    argument: 'manifest_audit',
                    dotColor: theme.positiveColor,
                    trailing: const TerminalOfflineBadge(label: 'ZERO NET'),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Text(
                    '100% On-Device Privacy',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: theme.foregroundColor,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    AppConstants.privacyStatement,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: theme.mutedForegroundColor,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TerminalTreeOutput(
                    lines: <({String label, String value, Color? valueColor})>[
                      (
                        label: 'INTERNET',
                        value: 'omitted from AndroidManifest',
                        valueColor: theme.positiveColor,
                      ),
                      (
                        label: 'READ_SMS',
                        value: 'local UPI parsing only (ignores OTPs)',
                        valueColor: null,
                      ),
                      (
                        label: 'storage',
                        value: 'on-device SQLite ledger',
                        valueColor: null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space16),

            // Scan Horizon Card
            TerminalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const TerminalToolHeader(
                    toolName: 'BackfillRange',
                    argument: 'select_window',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Text(
                    'Choose Backfill Range',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: theme.foregroundColor,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: <Widget>[
                      _rangeChip('Last 30 Days', BackfillRange.last30Days),
                      _rangeChip('Last 90 Days', BackfillRange.last90Days),
                      _rangeChip('This FY (Apr–Mar)', BackfillRange.financialYear),
                      _rangeChip('All Time', BackfillRange.allTime),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space16),

            if (_progress != null) ...<Widget>[
              TerminalCard(
                highlighted: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TerminalToolHeader(
                      toolName: _progress!.isComplete
                          ? 'ScanComplete'
                          : 'ScanningInbox',
                      argument: '${_progress!.matched} matched',
                      dotColor: _progress!.isComplete
                          ? theme.positiveColor
                          : theme.accentColor,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    TerminalProgressBar(
                      progress: _progress!.fraction,
                      warningAt80: false,
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      'Scanned ${_progress!.processed}'
                      '${_progress!.total > 0 ? ' / ${_progress!.total}' : ''}'
                      ' • ${_progress!.matched} UPI found'
                      ' • ${_progress!.inserted} added',
                      style: theme.monoStyle(
                        fontSize: 11.5,
                        color: theme.mutedForegroundColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
            ],

            if (isDenied || isPermDenied || _error != null) ...<Widget>[
              TerminalCard(
                backgroundColor: theme.warningColor.withValues(alpha: 0.12),
                borderColor: theme.warningColor.withValues(alpha: 0.55),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isPermDenied
                          ? 'SMS Permission Permanently Denied'
                          : (_error ?? 'SMS Permission Needed'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: theme.foregroundColor,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      isPermDenied
                          ? 'Enable SMS permission in Android System Settings to auto-import UPI transactions.'
                          : (_error ??
                              'Grant READ_SMS permission to scan UPI alerts, or skip to enter or paste SMS manually.'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: theme.foregroundColor.withValues(alpha: 0.88),
                      ),
                    ),
                    if (isPermDenied) ...<Widget>[
                      const SizedBox(height: AppTokens.space12),
                      const TerminalButton(
                        label: 'Open System Settings',
                        icon: Icons.settings_rounded,
                        onPressed: openAppSettings,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
            ],

            TerminalButton(
              label: _scanning
                  ? 'Scanning Inbox...'
                  : 'Grant SMS Access & Scan',
              icon: Icons.sms_outlined,
              isExpanded: true,
              isLoading: _scanning,
              onPressed: _scanning ? null : _requestAndScan,
            ),
            const SizedBox(height: AppTokens.space12),
            TerminalButton(
              label: 'Skip for Now (Manual / TestBench)',
              variant: TerminalButtonVariant.secondary,
              isExpanded: true,
              onPressed: _scanning
                  ? null
                  : () async {
                      await ref
                          .read(appearanceControllerProvider.notifier)
                          .completeOnboarding();
                      if (mounted) widget.onFinished();
                    },
            ),
            const SizedBox(height: AppTokens.space24),
          ],
        ),
      ),
    );
  }

  Widget _rangeChip(String label, BackfillRange range) {
    return TerminalChip(
      label: label,
      showDetentPrefix: true,
      selected: _selectedRange == range,
      onTap: _scanning ? null : () => setState(() => _selectedRange = range),
    );
  }
}
