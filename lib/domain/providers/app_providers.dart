import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/category_budget_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/sms_source/sms_data_source.dart';
import '../entities/appearance_settings.dart';
import '../usecases/backfill_sms_usecase.dart';
import '../usecases/live_sms_service.dart';

/// Provides initialized [SharedPreferences] (overridden in `main.dart` / tests).
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Provides the singleton Drift [AppDatabase].
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Provides the platform [SmsDataSource].
final smsDataSourceProvider = Provider<SmsDataSource>((ref) {
  return AndroidSmsDataSource();
});

/// Provides [SettingsRepository].
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(sharedPreferencesProvider));
});

/// Provides [TransactionRepository].
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final repo = TransactionRepository(ref.watch(appDatabaseProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Provides [CategoryBudgetRepository].
final categoryBudgetRepositoryProvider = Provider<CategoryBudgetRepository>((
  ref,
) {
  final repo = CategoryBudgetRepository(ref.watch(appDatabaseProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Provides [BackfillSmsUseCase].
final backfillSmsUseCaseProvider = Provider<BackfillSmsUseCase>((ref) {
  return BackfillSmsUseCase(
    smsSource: ref.watch(smsDataSourceProvider),
    txRepo: ref.watch(transactionRepositoryProvider),
    catRepo: ref.watch(categoryBudgetRepositoryProvider),
    settingsRepo: ref.watch(settingsRepositoryProvider),
  );
});

/// Provides [LiveSmsService].
final liveSmsServiceProvider = Provider<LiveSmsService>((ref) {
  final service = LiveSmsService(
    smsSource: ref.watch(smsDataSourceProvider),
    txRepo: ref.watch(transactionRepositoryProvider),
    catRepo: ref.watch(categoryBudgetRepositoryProvider),
    settingsRepo: ref.watch(settingsRepositoryProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Reactive tick incremented whenever transactions, categories, or budgets change.
final dataMutationProvider = StreamProvider<int>((ref) async* {
  var tick = 0;
  yield tick;
  final txRepo = ref.watch(transactionRepositoryProvider);
  final catRepo = ref.watch(categoryBudgetRepositoryProvider);
  await for (final _ in _mergeStreams(<Stream<void>>[
    txRepo.changes,
    catRepo.changes,
  ])) {
    tick++;
    yield tick;
  }
});

Stream<void> _mergeStreams(List<Stream<void>> streams) async* {
  final merged = Stream<void>.multi((controller) {
    final subs = streams
        .map((s) => s.listen((_) => controller.add(null)))
        .toList(growable: false);
    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };
  });
  yield* merged;
}

/// Manages [AppearanceSettings] with immediate persistence and privacy hooks.
class AppearanceController extends Notifier<AppearanceSettings> {
  @override
  AppearanceSettings build() {
    final repo = ref.watch(settingsRepositoryProvider);
    return repo.loadAppearance();
  }

  /// Updates and persists [next] appearance/app settings.
  Future<void> update(AppearanceSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).saveAppearance(next);
    await ref
        .read(smsDataSourceProvider)
        .setPrivacyScreenEnabled(next.privacyRecentsBlur);
  }

  /// Marks onboarding as completed.
  Future<void> completeOnboarding() =>
      update(state.copyWith(onboardingCompleted: true));

  /// Toggles privacy amount masking.
  Future<void> toggleHideAmounts() =>
      update(state.copyWith(hideAmountsByDefault: !state.hideAmountsByDefault));
}

/// Riverpod provider exposing reactive [AppearanceSettings].
final appearanceControllerProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );
