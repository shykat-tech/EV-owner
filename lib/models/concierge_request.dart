import 'package:material_ui/material_ui.dart';

/// The quick-request buttons on the Concierge tab.
///
/// Each type carries its own scripted conversation for the prototype:
/// the member's first message, the concierge's reply, and (if the job
/// can be finished without more info) the "done" message.
/// Phase 8 replaces the script with real replies from our team.
enum RequestType {
  charging(
    label: 'Charging help',
    icon: Icons.ev_station_outlined,
    firstMessage: 'I need a fast charger near me.',
    reply: "I'm checking which fast chargers near you are free right now.",
    doneReply:
        'Done! Gulshan 2 Supercharge has a free 60 kW charger. '
        "I've reserved it for 30 minutes.",
  ),
  service(
    label: 'Book a service',
    icon: Icons.build_outlined,
    firstMessage: "I'd like to book a service for my car.",
    reply: "Happy to help. I'm checking the service centre's free slots.",
    doneReply:
        "You're booked for Saturday at 10:00 AM. "
        "We'll pick the car up from your home.",
  ),
  tow(
    label: 'Flatbed tow',
    icon: Icons.local_shipping_outlined,
    firstMessage: 'My car needs a flatbed tow.',
    reply: "I'm on it. I'm finding the nearest flatbed truck.",
    doneReply: 'A flatbed is on the way, arriving in about 25 minutes.',
  ),
  detailing(
    label: 'Wash & detailing',
    icon: Icons.local_car_wash_outlined,
    firstMessage: "I'd like a wash and detailing.",
    reply: 'Lovely. Let me check with our detailing partner.',
    doneReply: 'Booked at Shine Detailing for tomorrow at 4:00 PM.',
  ),
  paperwork(
    label: 'Paperwork',
    icon: Icons.description_outlined,
    firstMessage: 'Can you help me renew my tax token?',
    reply: "Of course. I'm sending your request to our BRTA agent.",
    doneReply:
        'Your renewal is filed. The new tax token will reach you '
        'in about 5 working days.',
  ),
  other(
    label: 'Something else',
    icon: Icons.chat_bubble_outline,
    firstMessage: 'Hi, I need some help.',
    reply: 'Of course! Tell me a bit more and I will take care of it.',
    // No doneReply: an open question stays "In progress".
  );

  const RequestType({
    required this.label,
    required this.icon,
    required this.firstMessage,
    required this.reply,
    this.doneReply,
  });

  final String label;
  final IconData icon;
  final String firstMessage;
  final String reply;
  final String? doneReply;
}

/// Where a request is: Sent → In progress → Done.
enum RequestStatus {
  sent('Sent'),
  inProgress('In progress'),
  done('Done');

  const RequestStatus(this.label);

  final String label;
}

/// One chat bubble.
class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.fromMember,
    required this.sentAt,
  });

  final String text;

  /// true = the owner wrote it (right side), false = our team (left side).
  final bool fromMember;
  final DateTime sentAt;

  Map<String, Object?> toJson() => {
    'text': text,
    'fromMember': fromMember,
    'sentAt': sentAt.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, Object?> json) {
    return ChatMessage(
      text: json['text'] as String,
      fromMember: json['fromMember'] as bool,
      sentAt: DateTime.parse(json['sentAt'] as String),
    );
  }
}

/// A request to the concierge team, with its chat.
class ConciergeRequest {
  const ConciergeRequest({
    required this.id,
    required this.type,
    required this.status,
    required this.createdAt,
    required this.messages,
  });

  final String id;
  final RequestType type;
  final RequestStatus status;
  final DateTime createdAt;
  final List<ChatMessage> messages; // oldest first

  ChatMessage? get lastMessage => messages.isEmpty ? null : messages.last;

  /// true while the owner is waiting for our reply (shows "typing…").
  bool get awaitingReply => lastMessage?.fromMember ?? false;

  /// A copy with some fields changed (objects are never edited in place,
  /// like `{...request, status}` in React state).
  ConciergeRequest copyWith({
    RequestStatus? status,
    List<ChatMessage>? messages,
  }) {
    return ConciergeRequest(
      id: id,
      type: type,
      status: status ?? this.status,
      createdAt: createdAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    // Enums are saved by name ('charging'), and read back with byName.
    'type': type.name,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'messages': messages.map((message) => message.toJson()).toList(),
  };

  factory ConciergeRequest.fromJson(Map<String, Object?> json) {
    return ConciergeRequest(
      id: json['id'] as String,
      type: RequestType.values.byName(json['type'] as String),
      status: RequestStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      messages: (json['messages'] as List<Object?>)
          .map((item) => ChatMessage.fromJson(item as Map<String, Object?>))
          .toList(),
    );
  }
}
