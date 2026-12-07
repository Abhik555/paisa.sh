import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart' as plugin;

/// Lightweight raw SMS payload read from Android inbox or live broadcast.
class RawSmsMessage {
  /// Creates a [RawSmsMessage].
  const RawSmsMessage({
    required this.sender,
    required this.body,
    required this.timestampMs,
    this.simSlot,
  });

  /// SMS originating address / DLT sender ID.
  final String sender;

  /// SMS text body.
  final String body;

  /// Epoch milliseconds when sent/received.
  final int timestampMs;

  /// Optional dual-SIM slot / subscription ID.
  final int? simSlot;
}

/// Abstract SMS source isolating UI and repositories from Android/plugin APIs.
abstract class SmsDataSource {
  /// Counts inbox SMS messages on or after [startMs].
  Future<int> countInbox({int startMs = 0});

  /// Fetches a paginated batch of inbox SMS messages sorted newest-first.
  Future<List<RawSmsMessage>> queryInboxBatch({
    int startMs = 0,
    int offset = 0,
    int limit = 500,
  });

  /// Drains any background-captured SMS queued while the app was closed.
  Future<List<RawSmsMessage>> drainPendingSms();

  /// Streams live incoming SMS messages while the app is open.
  Stream<RawSmsMessage> incomingSmsStream();

  /// Enables or disables Android `FLAG_SECURE` privacy protection in Recents.
  Future<void> setPrivacyScreenEnabled(bool enabled);
}

/// Android platform implementation combining native Kotlin channels +
/// `flutter_sms_inbox` fallback.
class AndroidSmsDataSource implements SmsDataSource {
  /// Creates an [AndroidSmsDataSource].
  AndroidSmsDataSource({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel('com.abthedev.tracker.upi/sms'),
       _eventChannel =
           eventChannel ??
           const EventChannel('com.abthedev.tracker.upi/sms_events');

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final plugin.SmsQuery _fallbackQuery = plugin.SmsQuery();

  @override
  Future<int> countInbox({int startMs = 0}) async {
    try {
      final count = await _methodChannel.invokeMethod<int>(
        'countInbox',
        <String, Object?>{'startMs': startMs},
      );
      return count ?? 0;
    } on MissingPluginException {
      return 0;
    }
  }

  @override
  Future<List<RawSmsMessage>> queryInboxBatch({
    int startMs = 0,
    int offset = 0,
    int limit = 500,
  }) async {
    try {
      final rawList = await _methodChannel.invokeMethod<List<dynamic>>(
        'queryInboxBatch',
        <String, Object?>{
          'startMs': startMs,
          'offset': offset,
          'limit': limit,
        },
      );
      if (rawList != null) {
        return rawList.map(_mapToRawSms).toList(growable: false);
      }
      return const <RawSmsMessage>[];
    } on MissingPluginException {
      final pluginMsgs = await _fallbackQuery.querySms(
        kinds: <plugin.SmsQueryKind>[plugin.SmsQueryKind.inbox],
        start: offset,
        count: limit,
      );
      return pluginMsgs
          .where((m) => (m.date?.millisecondsSinceEpoch ?? 0) >= startMs)
          .map(
            (m) => RawSmsMessage(
              sender: m.address ?? '',
              body: m.body ?? '',
              timestampMs: m.date?.millisecondsSinceEpoch ?? 0,
            ),
          )
          .toList(growable: false);
    }
  }

  @override
  Future<List<RawSmsMessage>> drainPendingSms() async {
    try {
      final rawList = await _methodChannel.invokeMethod<List<dynamic>>(
        'drainPendingSms',
      );
      if (rawList == null) return const <RawSmsMessage>[];
      return rawList.map(_mapToRawSms).toList(growable: false);
    } on MissingPluginException {
      return const <RawSmsMessage>[];
    }
  }

  @override
  Stream<RawSmsMessage> incomingSmsStream() {
    return _eventChannel.receiveBroadcastStream().map(_mapToRawSms);
  }

  @override
  Future<void> setPrivacyScreenEnabled(bool enabled) async {
    try {
      await _methodChannel.invokeMethod<void>(
        'setPrivacyScreenEnabled',
        <String, Object?>{'enabled': enabled},
      );
    } on MissingPluginException {
      // Ignored on non-Android/test hosts.
    }
  }

  RawSmsMessage _mapToRawSms(Object? item) {
    final map = Map<Object?, Object?>.from(item as Map<dynamic, dynamic>);
    return RawSmsMessage(
      sender: (map['sender'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      simSlot: (map['simSlot'] as num?)?.toInt(),
    );
  }
}

/// In-memory [SmsDataSource] for unit, widget, and integration tests.
class FakeSmsDataSource implements SmsDataSource {
  /// Creates a [FakeSmsDataSource] seeded with [messages].
  FakeSmsDataSource({List<RawSmsMessage> messages = const <RawSmsMessage>[]})
      : _messages = List<RawSmsMessage>.from(messages);

  final List<RawSmsMessage> _messages;
  final List<RawSmsMessage> _pending = <RawSmsMessage>[];
  final StreamController<RawSmsMessage> _liveController =
      StreamController<RawSmsMessage>.broadcast();

  /// Emits a simulated live incoming SMS.
  void emitIncoming(RawSmsMessage msg) {
    _messages.insert(0, msg);
    _liveController.add(msg);
  }

  /// Queues a simulated background SMS.
  void enqueuePending(RawSmsMessage msg) {
    _pending.add(msg);
  }

  @override
  Future<int> countInbox({int startMs = 0}) async =>
      _messages.where((m) => m.timestampMs >= startMs).length;

  @override
  Future<List<RawSmsMessage>> queryInboxBatch({
    int startMs = 0,
    int offset = 0,
    int limit = 500,
  }) async {
    final filtered = _messages
        .where((m) => m.timestampMs >= startMs)
        .toList(growable: false);
    if (offset >= filtered.length) return const <RawSmsMessage>[];
    final end = (offset + limit).clamp(0, filtered.length);
    return filtered.sublist(offset, end);
  }

  @override
  Future<List<RawSmsMessage>> drainPendingSms() async {
    final drained = List<RawSmsMessage>.from(_pending);
    _pending.clear();
    return drained;
  }

  @override
  Stream<RawSmsMessage> incomingSmsStream() => _liveController.stream;

  @override
  Future<void> setPrivacyScreenEnabled(bool enabled) async {}

  /// Closes the simulated stream controller.
  Future<void> dispose() => _liveController.close();
}
