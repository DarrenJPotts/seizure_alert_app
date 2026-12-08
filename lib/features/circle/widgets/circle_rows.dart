import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_sheet.dart';

/// Someone in "Your alerts go to".
class CircleContactRow extends StatelessWidget {
  const CircleContactRow({
    super.key,
    required this.contact,
    required this.onTap,
  });

  final ContactDto contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final CircleContactState state = circleStateOf(contact);
    final TextTheme text = Theme.of(context).textTheme;
    return CirclePersonRow(
      semanticsLabel: '${contact.name}, ${state.via}, ${state.label}',
      initials: initialsOf(contact.name),
      name: contact.name,
      sub: state.via,
      trailing: '${state.glyph} ${state.label}',
      trailingStyle: text.labelLarge?.copyWith(
        color: state.ready ? context.ink : context.secondaryInk,
        fontWeight: state.ready ? FontWeight.w700 : FontWeight.w500,
      ),
      onTap: onTap,
    );
  }
}

/// Someone this user looks out for.
class CircleWatchedRow extends StatelessWidget {
  const CircleWatchedRow({super.key, required this.person});

  final WatchedPersonDto person;

  @override
  Widget build(BuildContext context) {
    final bool sos = person.status == WatchedPersonStatus.sos;
    final String trailing = switch (person.status) {
      WatchedPersonStatus.sos => 'SOS',
      WatchedPersonStatus.headsUp => '! Heads Up',
      WatchedPersonStatus.monitoring => '✓ Ready',
      WatchedPersonStatus.unknown => 'Status not refreshed',
    };
    final TextTheme text = Theme.of(context).textTheme;
    return CirclePersonRow(
      semanticsLabel:
          '${person.ownerName}, you get their alerts, ${person.statusLabel}',
      initials: initialsOf(person.ownerName),
      name: person.ownerName,
      sub: sos ? person.statusLabel : 'Their alerts come to you',
      trailing: trailing,
      trailingStyle: text.labelLarge?.copyWith(
        color: sos ? context.paper : context.ink,
        fontWeight: FontWeight.w700,
      ),
      trailingFilled: sos,
      onTap: () => showWatchedPersonSheet(context, person),
    );
  }
}

/// Initials, name, one line under it and a status at the end. The whole row
/// is one button.
class CirclePersonRow extends StatelessWidget {
  const CirclePersonRow({
    super.key,
    required this.semanticsLabel,
    required this.initials,
    required this.name,
    required this.sub,
    required this.trailing,
    required this.onTap,
    this.trailingStyle,
    this.trailingFilled = false,
  });

  final String semanticsLabel;
  final String initials;
  final String name;
  final String sub;
  final String trailing;
  final TextStyle? trailingStyle;
  final bool trailingFilled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final Widget status = Container(
      padding: trailingFilled
          ? const EdgeInsets.symmetric(
              horizontal: Dimensions.ten,
              vertical: Dimensions.four,
            )
          : EdgeInsets.zero,
      decoration: trailingFilled
          ? BoxDecoration(
              color: context.design.accent ?? context.ink,
              borderRadius: BorderRadius.circular(Dimensions.circular),
            )
          : null,
      child: Text(trailing, style: trailingStyle),
    );
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.sixteen,
            vertical: Dimensions.twelve,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.ink,
                ),
                child: Text(
                  initials,
                  textScaler: TextScaler.noScaling,
                  style: text.labelLarge?.copyWith(
                    color: context.paper,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Dimensions.two),
                    Text(
                      sub,
                      style: text.bodySmall?.copyWith(
                        color: context.secondaryInk,
                      ),
                    ),
                    // Large text: the status goes under the name instead of
                    // squeezing the row.
                    if (stacked) ...<Widget>[
                      const SizedBox(height: Dimensions.six),
                      status,
                    ],
                  ],
                ),
              ),
              if (!stacked) ...<Widget>[
                const SizedBox(width: Dimensions.eight),
                status,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
