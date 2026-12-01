import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/owner.dart';
import '../../providers/onboarding_provider.dart';
import '../../providers/owner_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/member_card.dart';

/// Onboarding step 5: the membership card flips in, then a welcome message.
///
/// Uses an AnimationController: one timeline (0 → 1) that several
/// animations follow, each during its own part ("Interval") of the time.
class CardRevealScreen extends ConsumerStatefulWidget {
  const CardRevealScreen({super.key});

  @override
  ConsumerState<CardRevealScreen> createState() => _CardRevealScreenState();
}

// SingleTickerProviderStateMixin: gives the controller a "ticker",
// a callback on every screen frame (60+ times a second).
class _CardRevealScreenState extends ConsumerState<CardRevealScreen>
    with SingleTickerProviderStateMixin {
  late final Owner _owner;
  late final AnimationController _controller;

  // Each one is a 0 → 1 value that moves during part of the timeline.
  late final Animation<double> _cardIn; // 0%–65%: card flips in
  late final Animation<double> _textIn; // 50%–85%: welcome text
  late final Animation<double> _buttonIn; // 75%–100%: button

  @override
  void initState() {
    super.initState();
    // Create the member (with a new member number) once, when the screen opens.
    _owner = ref.read(onboardingProvider.notifier).createOwner();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _cardIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
    );
    _textIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 0.85, curve: Curves.easeOut),
    );
    _buttonIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
    );

    // A small vibration when the card lands.
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) HapticFeedback.mediumImpact();
    });

    _controller.forward(); // play
  }

  @override
  void dispose() {
    _controller.dispose(); // stop the ticker
    super.dispose();
  }

  Future<void> _enterClub() async {
    // Onboarding is done: now is the moment to ask for notification
    // permission (not on first launch), for document reminders.
    await ref.read(notificationServiceProvider).requestPermission();
    // Saving the owner makes the router's redirect send us to /home.
    await ref.read(ownerProvider.notifier).save(_owner);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          // AnimatedBuilder: rebuilds `builder` on every frame of _controller.
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Column(
                children: [
                  const Spacer(),
                  // Welcome text: fades in and slides up 16 px.
                  Opacity(
                    opacity: _textIn.value,
                    child: Transform.translate(
                      offset: Offset(0, 16 * (1 - _textIn.value)),
                      child: Column(
                        children: [
                          Text(
                            'Welcome to the club,',
                            style: textTheme.bodyLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            _owner.firstName,
                            style: textTheme.displaySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  // The card: turns from edge-on (90°) to flat, and grows.
                  Opacity(
                    opacity: _cardIn.value.clamp(0.0, 1.0),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001) // perspective (3D depth)
                        ..rotateY((1 - _cardIn.value) * math.pi / 2)
                        ..scaleByDouble(
                          0.8 + 0.2 * _cardIn.value,
                          0.8 + 0.2 * _cardIn.value,
                          1,
                          1,
                        ),
                      child: MemberCard(
                        memberName: _owner.name,
                        memberNumber: _owner.memberNumber,
                        carName: _owner.car.displayName,
                        memberSince: _owner.joinedAt.year.toString(),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: _buttonIn.value,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        // Not tappable until it's visible.
                        onPressed: _buttonIn.value > 0.5 ? _enterClub : null,
                        child: const Text('Enter the club'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
