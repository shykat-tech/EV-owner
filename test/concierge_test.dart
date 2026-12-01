import 'package:flutter_test/flutter_test.dart';

import 'package:ev_club/models/concierge_request.dart';

void main() {
  final request = ConciergeRequest(
    id: '1',
    type: RequestType.tow,
    status: RequestStatus.inProgress,
    createdAt: DateTime(2026, 12, 1, 10),
    messages: [
      ChatMessage(
        text: 'My car needs a tow.',
        fromMember: true,
        sentAt: DateTime(2026, 12, 1, 10),
      ),
    ],
  );

  test('A request survives a JSON round trip', () {
    final copy = ConciergeRequest.fromJson(request.toJson());

    expect(copy.type, RequestType.tow);
    expect(copy.status, RequestStatus.inProgress);
    expect(copy.messages.single.text, 'My car needs a tow.');
    expect(copy.messages.single.fromMember, isTrue);
  });

  test('awaitingReply is true until our team answers', () {
    expect(request.awaitingReply, isTrue);

    final answered = request.copyWith(
      messages: [
        ...request.messages,
        ChatMessage(text: 'On it!', fromMember: false, sentAt: DateTime.now()),
      ],
    );
    expect(answered.awaitingReply, isFalse);
    expect(answered.status, RequestStatus.inProgress); // unchanged
  });

  test('"Something else" has no scripted Done step', () {
    expect(RequestType.other.doneReply, isNull);
    expect(RequestType.charging.doneReply, isNotNull);
  });
}
