import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/car_catalog.dart';
import '../models/car.dart';
import '../models/owner.dart';

/// What the owner has entered so far during onboarding.
/// Kept in memory only; it becomes a saved [Owner] at the end.
class OnboardingDraft {
  const OnboardingDraft({
    this.name = '',
    this.phone = '',
    this.brand,
    this.model,
    this.colour,
  });

  final String name;
  final String phone;
  final CarBrand? brand;
  final CarModelInfo? model;
  final CarColourOption? colour;

  bool get hasCar => brand != null && model != null && colour != null;
}

/// The onboarding draft, shared by all onboarding screens.
final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingDraft>(
      OnboardingNotifier.new,
    );

class OnboardingNotifier extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  // Each method replaces `state` with a NEW draft (never edits the old one).
  // Riverpod sees a new object and rebuilds the widgets that watch it.

  void setName(String name) {
    state = OnboardingDraft(
      name: name,
      phone: state.phone,
      brand: state.brand,
      model: state.model,
      colour: state.colour,
    );
  }

  void setPhone(String phone) {
    state = OnboardingDraft(
      name: state.name,
      phone: phone,
      brand: state.brand,
      model: state.model,
      colour: state.colour,
    );
  }

  /// New brand: starts on its first model (and that model's first colour),
  /// so the carousel always shows a car.
  void selectBrand(CarBrand brand) {
    final model = brand.models.first;
    state = OnboardingDraft(
      name: state.name,
      phone: state.phone,
      brand: brand,
      model: model,
      colour: model.colours.first,
    );
  }

  /// New model: pre-select its first colour, so the preview shows something.
  void selectModel(CarModelInfo model) {
    state = OnboardingDraft(
      name: state.name,
      phone: state.phone,
      brand: state.brand,
      model: model,
      colour: model.colours.first,
    );
  }

  void selectColour(CarColourOption colour) {
    state = OnboardingDraft(
      name: state.name,
      phone: state.phone,
      brand: state.brand,
      model: state.model,
      colour: colour,
    );
  }

  /// Turns the finished draft into an [Owner] with a new member number.
  /// Only call when [OnboardingDraft.hasCar] is true.
  Owner createOwner() {
    final draft = state;
    return Owner(
      name: draft.name,
      phone: draft.phone,
      memberNumber: _newMemberNumber(),
      joinedAt: DateTime.now(),
      car: Car(
        brand: draft.brand!.name,
        model: draft.model!.name,
        bodyType: draft.model!.bodyType,
        colourName: draft.colour!.name,
        colour: draft.colour!.colour,
        imagePath: draft.model!.imagePath,
      ),
    );
  }

  /// 'EVC 4821 0937': random for the prototype; the server assigns it later.
  String _newMemberNumber() {
    final random = Random();
    String fourDigits() => random.nextInt(10000).toString().padLeft(4, '0');
    return 'EVC ${fourDigits()} ${fourDigits()}';
  }
}
