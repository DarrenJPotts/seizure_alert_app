import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/themes/app_design.dart';

OverlayEntry? _toast;
Timer? _dismissToast;

/// Informational feedback never captures taps, blocks navigation or queues up.
/// A new message replaces the previous toast.
void showAppSnackbar(
  String title,
  String message, {
  Duration duration = const Duration(seconds: 4),
  Color? backgroundColor,
  Color? foregroundColor,
}) {
  final context = Get.overlayContext;
  if (context == null) return;
  final overlay = Get.key.currentState?.overlay;
  if (overlay == null) return;
  final theme = Theme.of(context);
  final media = MediaQuery.of(context);
  final ink = theme.brightness == Brightness.dark
      ? AppDesign.neuInkDark
      : AppDesign.neuInkLight;
  final surface = theme.brightness == Brightness.dark
      ? AppDesign.neuDark
      : AppDesign.neuLight;
  final accent = backgroundColor == Colors.red.shade700
      ? theme.colorScheme.error
      : ink;
  _dismissToast?.cancel();
  _toast?.remove();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 16 + media.padding.left,
      right: 16 + media.padding.right,
      top: media.viewPadding.top + 12,
      child: IgnorePointer(
        child: Semantics(
          liveRegion: true,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: -12, end: 0),
            duration: media.disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            builder: (_, offset, child) =>
                Transform.translate(offset: Offset(0, offset), child: child),
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppDesign.neuRaised(theme.brightness, depth: 5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DefaultTextStyle(
                  style: theme.textTheme.bodyMedium!.copyWith(color: ink),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(message),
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
  _toast = entry;
  overlay.insert(entry);
  final timer = Timer(duration, () {
    if (_toast == entry) {
      entry.remove();
      _toast = null;
    }
  });
  _dismissToast = timer;
  entry.addListener(() {
    if (!entry.mounted) timer.cancel();
  });
}
