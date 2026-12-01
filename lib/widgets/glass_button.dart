import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// An "Apple glass" button: a rounded box of frosted glass with a bright
/// edge (brightest at the top, like light on the rim of a glass) and a
/// soft highlight. Shrinks slightly while pressed.
///
/// Used over the onboarding video, where a solid white pill would cover
/// the scene.
class GlassButton extends StatefulWidget {
  const GlassButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  static const double _height = 58;

  void _setPressed(bool value) {
    if (widget.onPressed != null) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const radius = AppRadius.lg;
    const glass = AppColors.pill; // white, used at low opacity

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            // Layer 1: the "edge". A gradient box, 1 px bigger than the glass
            // on every side, so only a thin rim of it shows.
            child: Container(
              height: _height,
              padding: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    glass.withValues(alpha: _pressed ? 0.4 : 0.6),
                    glass.withValues(alpha: 0.08),
                    glass.withValues(alpha: 0.25),
                  ],
                ),
              ),
              // Layer 2: the frosted glass itself.
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius - 1),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          glass.withValues(alpha: _pressed ? 0.24 : 0.18),
                          glass.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Layer 3: soft highlight on the top half.
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: _height / 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  glass.withValues(alpha: 0.14),
                                  glass.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            widget.label,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
