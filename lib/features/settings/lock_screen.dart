import 'package:material_ui/material_ui.dart';

import '../../core/terminal/terminal.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/haptics.dart';
import 'app_lock_service.dart';

/// Opaque Terminal PIN & Biometric unlock gate rendered over the app when locked.
class AppLockScreen extends StatefulWidget {
  /// Creates an [AppLockScreen].
  const AppLockScreen({
    required this.lockService,
    required this.biometricEnabled,
    required this.onUnlocked,
    super.key,
  });

  /// Lock credential service.
  final AppLockService lockService;

  /// Whether biometric prompt is enabled.
  final bool biometricEnabled;

  /// Callback invoked upon successful verification.
  final VoidCallback onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _entered = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await widget.lockService.authenticateBiometric();
    if (ok && mounted) {
      widget.onUnlocked();
    }
  }

  Future<void> _onDigit(String d) async {
    if (_entered.length >= 4) return;
    await AppHaptics.selection();
    setState(() {
      _error = null;
      _entered += d;
    });
    if (_entered.length == 4) {
      final ok = await widget.lockService.verifyPin(_entered);
      if (!mounted) return;
      if (ok) {
        await AppHaptics.medium();
        widget.onUnlocked();
      } else {
        await AppHaptics.medium();
        setState(() {
          _entered = '';
          _error = 'ERR: Incorrect PIN. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.space24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: TerminalCard(
                highlighted: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const TerminalToolHeader(
                      toolName: 'AuthGate',
                      argument: 'paisash_session_locked',
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 36,
                      color: theme.accentColor,
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      'Unlock Paisa.sh',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: theme.foregroundColor,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List<Widget>.generate(4, (i) {
                        final filled = i < _entered.length;
                        return Container(
                          width: 44,
                          height: 44,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: filled
                                ? theme.accentColor.withValues(alpha: 0.16)
                                : theme.surfaceAltColor,
                            borderRadius:
                                BorderRadius.circular(theme.controlRadius),
                            border: Border.all(
                              color: filled
                                  ? theme.accentColor
                                  : theme.borderColor,
                            ),
                          ),
                          child: Text(
                            filled ? '*' : '_',
                            style: theme.monoStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: filled
                                  ? theme.accentColor
                                  : theme.mutedForegroundColor,
                            ),
                          ),
                        );
                      }),
                    ),
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: AppTokens.space12),
                      Text(
                        _error!,
                        style: theme.monoStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.negativeColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.space20),
                    _buildKeypad(theme),
                    if (widget.biometricEnabled) ...<Widget>[
                      const SizedBox(height: AppTokens.space12),
                      TerminalButton(
                        label: 'Use Biometrics',
                        icon: Icons.fingerprint_rounded,
                        variant: TerminalButtonVariant.secondary,
                        isExpanded: true,
                        onPressed: _tryBiometric,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(TerminalThemeData theme) {
    const rows = <List<String>>[
      <String>['1', '2', '3'],
      <String>['4', '5', '6'],
      <String>['7', '8', '9'],
      <String>['', '0', '⌫'],
    ];

    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.space8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              if (key.isEmpty) {
                return const SizedBox(width: 78, height: 54);
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Semantics(
                  button: true,
                  label: key == '⌫' ? 'Backspace' : 'Digit $key',
                  child: Material(
                    color: theme.surfaceAltColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(theme.controlRadius),
                      side: BorderSide(color: theme.borderColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        if (key == '⌫') {
                          if (_entered.isNotEmpty) {
                            AppHaptics.selection();
                            setState(
                              () => _entered = _entered.substring(
                                0,
                                _entered.length - 1,
                              ),
                            );
                          }
                        } else {
                          _onDigit(key);
                        }
                      },
                      child: SizedBox(
                        width: 68,
                        height: 54,
                        child: Center(
                          child: Text(
                            key,
                            style: theme.monoStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: theme.foregroundColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        );
      }).toList(growable: false),
    );
  }
}
