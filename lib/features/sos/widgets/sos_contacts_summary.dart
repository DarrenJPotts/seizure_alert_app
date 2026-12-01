import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

/// Who SOS reaches, as a flat outlined row under the SOS target. Tapping it
/// opens [onOpenSetup] (Safety readiness) when given.
class SosContactsSummary extends StatelessWidget {
  const SosContactsSummary({
    super.key,
    required this.contacts,
    this.onAddContact,
    this.onOpenSetup,
  });

  final List<ContactDto> contacts;
  final VoidCallback? onAddContact;
  final VoidCallback? onOpenSetup;

  List<ContactDto> get recipients =>
      contacts.where((ContactDto c) => c.isPushReady).toList();

  List<ContactDto> get visible => recipients.take(3).toList();

  int get overflow => recipients.length - visible.length;

  /// Neumorphic (`NeuSOS.dc.html`, "Safety setup"): one raised card with a
  /// status mark, a caption, what is set up and a chevron. Tapping it opens
  /// Safety readiness, or with nobody to alert, My Circle.
  Widget _buildNeu(BuildContext context) {
    final bool ready = recipients.isNotEmpty;
    final String title = ready
        ? '${recipients.length} contact${recipients.length == 1 ? '' : 's'} set to receive alerts'
        : contacts.isEmpty
        ? 'No emergency contacts are set up.'
        : 'No linked contacts are ready for app alerts.';
    final String subtitle = ready
        ? 'Push notifications only'
        : contacts.isEmpty
        ? 'Add emergency contact'
        : 'Invite a contact or enable push alerts.';
    final VoidCallback? onTap = ready
        ? onOpenSetup
        : onAddContact ?? onOpenSetup;
    final Widget row = Row(
      children: <Widget>[
        NeuSosBadge(ok: ready, size: Dimensions.thirtyTwo),
        const SizedBox(width: Dimensions.fourteen),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'SAFETY SETUP',
                style: neuSosText(
                  context,
                  12,
                  weight: FontWeight.w600,
                  letterSpacing: 0.72,
                  color: context.neuFaint,
                ),
              ),
              const SizedBox(height: Dimensions.two),
              Text(
                title,
                style: neuSosText(context, 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: Dimensions.two),
              Text(
                subtitle,
                style: neuSosText(context, 13, color: context.neuMuted),
              ),
            ],
          ),
        ),
        if (onTap != null) ...<Widget>[
          const SizedBox(width: Dimensions.eight),
          Icon(
            Icons.chevron_right,
            size: Dimensions.twentyFour,
            color: context.neuFg,
          ),
        ],
      ],
    );
    const EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: Dimensions.eighteen,
      vertical: Dimensions.fourteen,
    );
    if (onTap == null) {
      return NeuCard(padding: padding, child: row);
    }
    return Semantics(
      button: true,
      label: 'Safety setup: $title. $subtitle',
      hint: ready ? 'Opens Safety readiness' : null,
      excludeSemantics: true,
      child: NeuPressable(
        radius: 24,
        offset: 8,
        blur: 18,
        minHeight: 68,
        padding: padding,
        onTap: onTap,
        child: row,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final TextTheme text = Theme.of(context).textTheme;
    final BorderRadius radius = BorderRadius.circular(
      context.design.cardRadius,
    );

    if (recipients.isEmpty) {
      return _Outlined(
        radius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Caption(),
            const SizedBox(height: Dimensions.four),
            Text(
              contacts.isEmpty
                  ? 'No emergency contacts are set up.'
                  : 'No linked contacts are ready for app alerts. Invite a contact or enable push alerts.',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (onAddContact != null) ...[
              const SizedBox(height: Dimensions.four),
              TextButton.icon(
                onPressed: onAddContact,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: Text(
                  contacts.isEmpty
                      ? 'Add emergency contact'
                      : 'Review My Circle',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: context.ink,
                  minimumSize: const Size(0, Dimensions.fortyEight),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final String count =
        '${recipients.length} contact${recipients.length == 1 ? '' : 's'} set to receive alerts';
    final Widget row = Row(
      children: [
        SizedBox(
          width: 34.0 + (visible.length - 1) * 24 + (overflow > 0 ? 24 : 0),
          height: 34,
          child: Stack(
            children: [
              for (int i = 0; i < visible.length; i++)
                Positioned(
                  left: i * 24.0,
                  child: _Avatar(contact: visible[i]),
                ),
              if (overflow > 0)
                Positioned(
                  left: visible.length * 24.0,
                  child: _Avatar.overflow(overflow),
                ),
            ],
          ),
        ),
        const SizedBox(width: Dimensions.twelve),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Caption(),
              const SizedBox(height: Dimensions.two),
              Text(
                count,
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                'Push notifications only',
                style: text.bodySmall?.copyWith(color: context.secondaryInk),
              ),
            ],
          ),
        ),
        if (onOpenSetup != null) ...[
          const SizedBox(width: Dimensions.eight),
          Icon(Icons.chevron_right, color: context.secondaryInk),
        ],
      ],
    );

    if (onOpenSetup == null) return _Outlined(radius: radius, child: row);
    return Semantics(
      button: true,
      label: 'Safety setup: $count. Push notifications only.',
      hint: 'Opens Safety readiness',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            onOpenSetup!();
          },
          child: _Outlined(radius: radius, child: row),
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption();

  @override
  Widget build(BuildContext context) => Text(
    'SAFETY SETUP',
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.secondaryInk,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _Outlined extends StatelessWidget {
  const _Outlined({required this.radius, required this.child});

  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: 64),
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.twelve,
    ),
    decoration: BoxDecoration(
      color: context.cardSurface,
      border: context.designBorder,
      borderRadius: radius,
    ),
    child: child,
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.contact}) : overflowCount = null;

  const _Avatar.overflow(this.overflowCount) : contact = null;

  final ContactDto? contact;
  final int? overflowCount;

  @override
  Widget build(BuildContext context) {
    final bool muted = contact != null && !contact!.isPushReady;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: muted ? context.ink.withValues(alpha: 0.08) : context.ink,
        border: Border.all(color: context.cardSurface, width: 2),
      ),
      child: Center(
        child: Text(
          contact != null ? _initials(contact!.name) : '+$overflowCount',
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: muted ? context.secondaryInk : context.paper,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  String _initials(String value) {
    final List<String> parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
