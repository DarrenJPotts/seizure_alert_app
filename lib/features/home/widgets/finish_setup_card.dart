import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/widgets/completed_setup_dismissible.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_sheets.dart';
import 'package:seizure_app/features/home/widgets/neu_finish_setup_card.dart';

/// "Finish setup": a count, one pip per item, and the items in any order.
/// Each item opens a sheet; done items tick and stay tappable. When all are
/// done it says "You're all set" and can be swiped away. If something later
/// becomes undone (notifications turned off) it comes back.
class FinishSetupCard extends StatelessWidget {
  const FinishSetupCard({
    super.key,
    this.spacingBefore = 0,
    this.spacingAfter = 0,
  });

  /// Owned by the card so hiding it also removes its spacing.
  final double spacingBefore;
  final double spacingAfter;

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuFinishSetupCard(
        spacingBefore: spacingBefore,
        spacingAfter: spacingAfter,
      );
    }
    if (!Get.isRegistered<FinishSetupViewModel>()) {
      return const SizedBox.shrink();
    }
    final FinishSetupViewModel vm = Get.find<FinishSetupViewModel>();
    final AppModeService? mode = Get.isRegistered<AppModeService>()
        ? Get.find<AppModeService>()
        : null;

    return Obx(() {
      final List<SetupItem> items = vm.items;
      final List<SetupItem> counted = items
          .where((SetupItem i) => i.counted)
          .toList();
      final int done = counted.where((SetupItem i) => i.done).length;
      final bool allDone = setupComplete(items);
      if (allDone && (mode?.hideCompletedSetup.value ?? false)) {
        return const SizedBox.shrink();
      }
      final bool sosOff = vm.sosOff;
      final List<String> watched = vm.inputs.watchedNames;

      return Padding(
        padding: EdgeInsets.only(top: spacingBefore, bottom: spacingAfter),
        child: CompletedSetupDismissible(
          enabled: allDone && mode != null,
          onDismissed: () => mode?.setHideCompletedSetup(true),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.cardSurface,
              border: context.designBorder,
              boxShadow: context.designShadows,
              borderRadius: BorderRadius.circular(context.design.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Header(done: done, total: counted.length),
                _Pips(items: counted),
                if (allDone)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Dimensions.sixteen,
                      Dimensions.four,
                      Dimensions.sixteen,
                      Dimensions.eighteen,
                    ),
                    child: Text(
                      _allSetText(
                        sosOff: sosOff,
                        watched: watched,
                        watchPaired: vm.watchPaired.value,
                      ),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  )
                else
                  for (final SetupItem item in items)
                    _ItemRow(
                      item: item,
                      onTap: item.locked
                          ? null
                          : () => openSetupItem(context, vm, item),
                    ),
              ],
            ),
          ),
        ),
      );
    });
  }

  static String _allSetText({
    required bool sosOff,
    required List<String> watched,
    required bool watchPaired,
  }) {
    if (sosOff) {
      return watched.length == 1
          ? 'If ${watched.first} sends an SOS, this phone will get the alert.'
          : 'If someone you look out for sends an SOS, this phone will get '
                'the alert.';
    }
    // Only mention the watch once one is paired; it is optional.
    return watchPaired
        ? 'Your SOS will reach your Circle with your location, and your '
              'watch can send it for you.'
        : 'Your SOS will reach your Circle with your location.';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final bool allDone = done == total;
    final int left = total - done;
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      label: allDone
          ? "You're all set. $done of $total done."
          : 'Finish setup. $done of $total done, $left left.',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.sixteen,
          Dimensions.sixteen,
          Dimensions.sixteen,
          Dimensions.ten,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    allDone ? "You're all set" : 'Finish setup',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: Dimensions.two),
                  Text(
                    allDone
                        ? 'Everything is ready.'
                        : '$left left · do them in any order',
                    style: text.bodySmall?.copyWith(
                      color: context.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Dimensions.twelve),
            Text(
              '$done/$total',
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.5),
              style: context.design.displayFace(
                TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: context.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.items});

  final List<SetupItem> items;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.sixteen,
        0,
        Dimensions.sixteen,
        Dimensions.ten,
      ),
      child: Row(
        spacing: Dimensions.four,
        children: <Widget>[
          for (final SetupItem item in items)
            Expanded(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                height: Dimensions.four,
                decoration: BoxDecoration(
                  color: item.done
                      ? context.ink
                      : context.ink.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(Dimensions.two),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.onTap});

  final SetupItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool flagged = item.mostImportant && !item.done;
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: onTap != null,
      label: [
        item.title,
        if (item.done) 'done',
        if (item.optional && !item.done) 'optional',
        if (flagged) 'most important',
        item.detail,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.sixteen,
              vertical: Dimensions.ten,
            ),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: context.ink.withValues(alpha: 0.12)),
              ),
            ),
            child: Row(
              children: <Widget>[
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeInOut,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: item.done ? scheme.primary : Colors.transparent,
                    border: Border.all(
                      color: item.done ? scheme.primary : context.secondaryInk,
                      width: 1.5,
                    ),
                  ),
                  child: item.done
                      ? Icon(
                          Icons.check,
                          size: Dimensions.sixteen,
                          color: scheme.onPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: Dimensions.twelve),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: Dimensions.eight,
                        runSpacing: Dimensions.four,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            item.title,
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: item.done
                                  ? context.secondaryInk
                                  : context.ink,
                            ),
                          ),
                          if (flagged) const _MostImportantBadge(),
                          if (item.optional && !item.done) const _OptionalTag(),
                        ],
                      ),
                      const SizedBox(height: Dimensions.two),
                      Text(
                        item.detail,
                        style: text.bodySmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...<Widget>[
                  const SizedBox(width: Dimensions.eight),
                  Icon(Icons.chevron_right, color: context.secondaryInk),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The one item SOS depends on. Red in the Nothing style, where red belongs
/// to SOS; inverted ink otherwise.
class _MostImportantBadge extends StatelessWidget {
  const _MostImportantBadge();

  @override
  Widget build(BuildContext context) {
    final Color? accent = context.design.accent;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.eight,
        vertical: Dimensions.two,
      ),
      decoration: BoxDecoration(
        color: accent ?? context.ink,
        borderRadius: BorderRadius.circular(Dimensions.circular),
      ),
      child: Text(
        'MOST IMPORTANT',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          // White on the SOS red is 5.2:1.
          color: accent != null ? context.heroInk : context.paper,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// "OPTIONAL" next to an item that does not hold up "You're all set".
class _OptionalTag extends StatelessWidget {
  const _OptionalTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.eight,
      vertical: Dimensions.two,
    ),
    decoration: BoxDecoration(
      border: Border.all(color: context.secondaryInk),
      borderRadius: BorderRadius.circular(Dimensions.circular),
    ),
    child: Text(
      'OPTIONAL',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.secondaryInk,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
