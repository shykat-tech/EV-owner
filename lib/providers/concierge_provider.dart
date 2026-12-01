import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/concierge_request.dart';
import 'owner_provider.dart';
import 'storage_provider.dart';

/// All concierge requests, newest first, with their chats. Saved on the phone.
///
/// Prototype: our team's replies are scripted and arrive after a few
/// seconds (timers). Phase 8 replaces this with a real backend.
final conciergeProvider =
    NotifierProvider<ConciergeNotifier, List<ConciergeRequest>>(
      ConciergeNotifier.new,
    );

class ConciergeNotifier extends Notifier<List<ConciergeRequest>> {
  static const _storageKey = 'concierge_requests';

  /// The name of the (fake) concierge who answers.
  static const agentName = 'Ayesha';

  /// How long until the concierge replies, and until a job is done.
  static const replyDelay = Duration(seconds: 3);
  static const doneDelay = Duration(seconds: 10);

  /// Scripted replies waiting to happen. Cancelled if the provider is
  /// thrown away (like clearing timeouts in a useEffect cleanup).
  final _timers = <Timer>[];

  @override
  List<ConciergeRequest> build() {
    ref.onDispose(_cancelTimers);

    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const [];
    final list = jsonDecode(saved) as List<Object?>;
    return list
        .map((item) => ConciergeRequest.fromJson(item as Map<String, Object?>))
        .toList();
  }

  /// Starts a request from a quick-request button. Returns its id,
  /// so the screen can open its chat.
  String start(RequestType type) {
    final now = DateTime.now();
    final request = ConciergeRequest(
      id: now.microsecondsSinceEpoch.toString(),
      type: type,
      status: RequestStatus.sent,
      createdAt: now,
      messages: [
        ChatMessage(text: type.firstMessage, fromMember: true, sentAt: now),
      ],
    );
    _save([request, ...state]); // newest first

    // The script: a reply after a few seconds ("In progress")...
    final firstName = ref.read(ownerProvider)?.firstName ?? 'there';
    _later(replyDelay, () {
      _addMessage(
        request.id,
        _fromTeam('Hi $firstName, $agentName here. ${type.reply}'),
        status: RequestStatus.inProgress,
      );
    });
    // ...and, if this kind of job can be finished, "Done" a bit later.
    final doneReply = type.doneReply;
    if (doneReply != null) {
      _later(doneDelay, () {
        _addMessage(
          request.id,
          _fromTeam(doneReply),
          status: RequestStatus.done,
        );
      });
    }
    return request.id;
  }

  /// The owner types a message in a chat. A short scripted answer follows.
  void send(String requestId, String text) {
    _addMessage(
      requestId,
      ChatMessage(text: text, fromMember: true, sentAt: DateTime.now()),
    );
    _later(replyDelay, () {
      _addMessage(
        requestId,
        _fromTeam("Got it, thank you! I'll keep you updated here."),
      );
    });
  }

  void clearAll() {
    _cancelTimers();
    _save(const []);
  }

  // --- helpers -------------------------------------------------------------

  ChatMessage _fromTeam(String text) =>
      ChatMessage(text: text, fromMember: false, sentAt: DateTime.now());

  /// Adds [message] to one request (and maybe changes its status).
  /// Builds a new list: state is never edited in place.
  void _addMessage(
    String requestId,
    ChatMessage message, {
    RequestStatus? status,
  }) {
    _save([
      for (final request in state)
        if (request.id == requestId)
          request.copyWith(
            status: status,
            messages: [...request.messages, message],
          )
        else
          request,
    ]);
  }

  /// Runs [action] after [delay] (like JS `setTimeout`).
  void _later(Duration delay, void Function() action) {
    _timers.add(Timer(delay, action));
  }

  void _cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _save(List<ConciergeRequest> requests) {
    state = requests;
    final json = jsonEncode(requests.map((r) => r.toJson()).toList());
    // Saving is async, but the screen already shows the new state, so we
    // don't wait for it. `unawaited` says "on purpose, not forgotten".
    unawaited(ref.read(sharedPreferencesProvider).setString(_storageKey, json));
  }
}
