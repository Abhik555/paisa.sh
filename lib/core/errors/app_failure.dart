/// Typed domain and infrastructure failures for Paisa.sh.
sealed class AppFailure {
  /// Creates an [AppFailure] with a human-readable [message].
  const AppFailure(this.message, {this.cause});

  /// User-facing or diagnostic summary of the failure.
  final String message;

  /// Optional underlying exception or error object.
  final Object? cause;
}

/// Failure when SMS permissions are denied or revoked.
final class PermissionFailure extends AppFailure {
  /// Creates a [PermissionFailure].
  const PermissionFailure(super.message, {this.isPermanentlyDenied = false, super.cause});

  /// Whether the user permanently denied permission and must open system settings.
  final bool isPermanentlyDenied;
}

/// Failure reading from or subscribing to the Android SMS store.
final class SmsSourceFailure extends AppFailure {
  /// Creates an [SmsSourceFailure].
  const SmsSourceFailure(super.message, {super.cause});
}

/// Failure in local Drift database reads, writes, or migrations.
final class DatabaseFailure extends AppFailure {
  /// Creates a [DatabaseFailure].
  const DatabaseFailure(super.message, {super.cause});
}

/// Failure importing, exporting, or backing up user files.
final class ExportFailure extends AppFailure {
  /// Creates an [ExportFailure].
  const ExportFailure(super.message, {super.cause});
}
