import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get_utils/src/extensions/context_extensions.dart';

import 'base_button_style.dart';

/// The scheme's primary pair, as ElevatedButton uses. It read
/// `ThemeData.primaryColor` with `paper` text before, which in dark mode is
/// near-black on near-black: the sign-in button was unreadable.
final class PrimaryButtonStyle extends BaseButtonStyle {
  PrimaryButtonStyle({required this.context})
    : super(
        buttonColor: context.theme.colorScheme.primary,
        textColor: context.theme.colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(context.design.cardRadius),
        borderColor: context.theme.colorScheme.primary,
        padding: EdgeInsets.zero,
        textAlign: TextAlign.center,
        maxLines: 3,
        loaderColor: context.theme.colorScheme.onPrimary,
        loaderBackgroundColor: context.theme.colorScheme.primary,
        disabledColor: context.ink.withValues(alpha: 0.38),
        disabledLoaderColor: context.theme.colorScheme.onPrimary,
        disabledLoaderBackgroundColor: context.ink.withValues(alpha: 0.38),
        textStyle: context.textTheme.bodyLarge!.copyWith(
          color: context.theme.colorScheme.onPrimary,
        ),
        disabledTextStyle: context.textTheme.bodyLarge!.copyWith(
          color: context.theme.colorScheme.onPrimary,
        ),
        borderWidth: 1,
        borderHoverWidth: 1,
        loaderWidth: 24,
        loaderHeight: 24,
        textOverflow: TextOverflow.ellipsis,
        disabledBorderColor: context.ink.withValues(alpha: 0.38),
        hoverColor: context.theme.colorScheme.primary,
        disabledHoverColor: context.theme.colorScheme.primary,
      );

  final BuildContext context;
}
