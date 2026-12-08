import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/widgets/completed_setup_dismissible.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_sheets.dart';
import 'package:seizure_app/features/home/widgets/neu_home_style.dart';

/// Finish setup in the Neumorphic style (board `NeuHome.dc.html`): a raised
/// card with an inset count, one pip per counted
/// item and the items. Four or fewer items are raised tiles; more are flat
/// rows with soft dividers. Once everything needed is done it says "You're
/// all set" and keeps any optional extras below.
class NeuFinishSetupCard extends StatelessWidget {
  const NeuFinishSetupCard({
    super.key,
    this.spacingBefore = 0,
    this.spacingAfter = 0,
  });

  final double spacingBefore;
  final double spacingAfter;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<FinishSetupViewModel>()) {
      return const SizedBox.shrink();
    }
    final FinishSetupViewModel vm = Get.find<FinishSetupViewModel>();
    final AppModeService? mode = Get.isRegistered<AppModeService>()
        ? Get.find<AppModeService>()
        : null;

    return Obx(() {
      final SetupInputs inputs = vm.inputs;
      final List<SetupItem> items = buildSetupItems(inputs);
      final List<SetupItem> counted = items
          .where((SetupItem i) => i.counted)
          .toList();
      final int done = counted.where((SetupItem i) => i.done).length;
      final bool allDone = setupComplete(items);
      if (allDone && (mode?.hideCompletedSetup.value ?? false)) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: EdgeInsets.only(top: spacingBefore, bottom: spacingAfter),
        child: CompletedSetupDismissible(
          enabled: allDone && mode != null,
          onDismissed: () => mode?.setHideCompletedSetup(true),
          child: _Card(
            vm: vm,
            items: items,
            counted: counted,
            done: done,
            allDone: allDone,
            doneText: _allSetText(inputs),
          ),
        ),
      );
    });
  }

  static String _allSetText(SetupInputs inputs) {
    if (inputs.sosOff) {
      final List<String> watched = inputs.watchedNames;
      return watched.length == 1
          ? 'If ${watched.first} sends an SOS, this phone will get the alert.'
          : 'If someone you look out for sends an SOS, this phone will get '
                'the alert.';
    }
    // Only mention the watch once one is paired.
    return inputs.watchPaired
        ? 'Your SOS will reach your Circle with your location, and your '
              'watch can send it for you.'
        : 'Your SOS will reach your Circle with your location.';
  }
}

/// The board's setup status pill under the greeting: "Setup 1 of 5 done ·
/// Circle empty". It stays when a completed card is swiped away. The dot is
/// SOS red while the most important item is missing, green (with a glow)
/// once everything is done, faint otherwise; the words always say it too.
class NeuSetupStatusPill extends StatelessWidget {
  const NeuSetupStatusPill({super.key, this.spacingBefore = 0});

  final double spacingBefore;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<FinishSetupViewModel>()) {
      return const SizedBox.shrink();
    }
    final FinishSetupViewModel vm = Get.find<FinishSetupViewModel>();
    return Obx(() {
      final SetupInputs inputs = vm.inputs;
      final List<SetupItem> items = buildSetupItems(inputs);
      final List<SetupItem> counted = items
          .where((SetupItem i) => i.counted)
          .toList();
      final int done = counted.where((SetupItem i) => i.done).length;
      final bool allDone = setupComplete(items);
      final bool keyMissing = items.any(
        (SetupItem i) => i.mostImportant && !i.done,
      );
      final String missing = inputs.sosOff
          ? 'notifications off'
          : inputs.contacts.isEmpty
          ? 'Circle empty'
          : 'invite not accepted yet';
      return Padding(
        padding: EdgeInsets.only(top: spacingBefore),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _StatusPill(
            text:
                'Setup $done of ${counted.length} done'
                '${keyMissing ? ' · $missing' : ''}',
            dot: allDone
                ? context.neuOk
                : keyMissing
                ? context.neuSos
                : context.neuFaint,
            glow: allDone,
          ),
        ),
      );
    });
  }
}

/// Board status pill: inset, 10px dot, 14px medium muted text. The dot only
/// glows once setup is complete.
class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.text,
    required this.dot,
    required this.glow,
  });

  final String text;
  final Color dot;
  final bool glow;

  @override
  Widget build(BuildContext context) => NeuInset(
    radius: Dimensions.circular,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.ten,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: Dimensions.ten,
          height: Dimensions.ten,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dot,
            boxShadow: glow
                ? <BoxShadow>[BoxShadow(color: dot, blurRadius: 8)]
                : null,
          ),
        ),
        const SizedBox(width: Dimensions.ten),
        Flexible(
          child: Text(
            text,
            style: context.neuText(
              14,
              weight: FontWeight.w500,
              color: context.neuMuted,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Card extends StatefulWidget {
  const _Card({
    required this.vm,
    required this.items,
    required this.counted,
    required this.done,
    required this.allDone,
    required this.doneText,
  });

  final FinishSetupViewModel vm;
  final List<SetupItem> items;
  final List<SetupItem> counted;
  final int done;
  final bool allDone;
  final String doneText;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool expanded = false;
  FinishSetupViewModel get vm => widget.vm;
  List<SetupItem> get items => widget.items;
  List<SetupItem> get counted => widget.counted;
  int get done => widget.done;
  bool get allDone => widget.allDone;
  String get doneText => widget.doneText;

  @override
  Widget build(BuildContext context) {
    final int total = counted.length;
    final int left = total - done;
    // All done: only the optional extras nobody has done yet stay listed.
    final available = allDone
        ? items.where((i) => i.optional && !i.done).toList()
        : items;
    final next =
        available.where((i) => !i.done && !i.optional).firstOrNull ??
        available.where((i) => !i.done).firstOrNull;
    final List<SetupItem> shown = expanded ? available : [?next];
    final bool tiles = shown.length <= 4;
    final String sub = allDone
        ? (shown.isNotEmpty
              ? 'Everything needed is ready. Optional extras below.'
              : 'Everything is ready.')
        : '$left left · do them in any order';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.sixteen,
        Dimensions.twenty,
        Dimensions.sixteen,
        Dimensions.sixteen,
      ),
      decoration: BoxDecoration(
        color: context.neuBg,
        borderRadius: BorderRadius.circular(Dimensions.twentyFour),
        boxShadow: context.neuRaise(8, 18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.fourteen,
        children: <Widget>[
          Semantics(
            header: true,
            label: allDone
                ? "You're all set. $done of $total done."
                : 'Finish setup. $done of $total done, $left left.',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Dimensions.two,
                      children: <Widget>[
                        Text(
                          allDone ? "You're all set" : 'Finish setup',
                          style: context.neuText(18, weight: FontWeight.w700),
                        ),
                        Text(
                          sub,
                          style: context.neuText(
                            13,
                            color: context.neuMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Dimensions.twelve),
                  NeuInset(
                    radius: Dimensions.circular,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.twelve,
                      vertical: Dimensions.ten,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 44),
                      child: Text(
                        '$done/$total',
                        textAlign: TextAlign.center,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.5),
                        style: context
                            .neuText(22, weight: FontWeight.w700, height: 1)
                            .copyWith(
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
              child: Row(
                spacing: Dimensions.six,
                children: <Widget>[
                  for (final SetupItem item in counted)
                    Expanded(
                      child: SizedBox(
                        height: Dimensions.eight,
                        child: item.done
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  color: context.neuFg,
                                  borderRadius: BorderRadius.circular(
                                    Dimensions.four,
                                  ),
                                ),
                              )
                            : const NeuWell(
                                radius: Dimensions.four,
                                depth: 2,
                                child: SizedBox.expand(),
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (allDone)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimensions.four,
                0,
                Dimensions.four,
                Dimensions.four,
              ),
              child: Text(
                doneText,
                style: context.neuText(
                  15,
                  weight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
            ),
          if (shown.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: tiles ? Dimensions.twelve : 0,
              children: <Widget>[
                for (int i = 0; i < shown.length; i++)
                  _ItemButton(
                    item: shown[i],
                    tile: tiles,
                    divider: !tiles && i < shown.length - 1,
                    onTap: shown[i].locked
                        ? null
                        : () => openSetupItem(context, vm, shown[i]),
                  ),
              ],
            ),
          if (available.length > shown.length || expanded)
            TextButton(
              onPressed: () => setState(() => expanded = !expanded),
              child: Text(expanded ? 'Show less' : 'Show all setup steps'),
            ),
        ],
      ),
    );
  }
}

/// One item: a tick in an inset circle, the title with its tag, the detail
/// and a chevron. A tile is raised (`sh(5, 10)`, radius 16) unless it is a
/// fact such as "Account created"; a row is flat with a divider. Pressing
/// either sinks it.
class _ItemButton extends StatefulWidget {
  const _ItemButton({
    required this.item,
    required this.tile,
    required this.divider,
    required this.onTap,
  });

  final SetupItem item;
  final bool tile;
  final bool divider;
  final VoidCallback? onTap;

  @override
  State<_ItemButton> createState() => _ItemButtonState();
}

class _ItemButtonState extends State<_ItemButton> {
  bool _down = false;

  void _set(bool down) {
    if (mounted && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final SetupItem item = widget.item;
    final bool enabled = widget.onTap != null;
    final bool flagged = item.mostImportant && !item.done;
    final double radius = widget.tile ? Dimensions.sixteen : 0;
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 140);

    final Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: widget.tile
            ? const EdgeInsets.symmetric(
                horizontal: Dimensions.twelve,
                vertical: Dimensions.ten,
              )
            : const EdgeInsets.symmetric(
                horizontal: Dimensions.four,
                vertical: Dimensions.ten,
              ),
        child: Row(
          children: <Widget>[
            SizedBox.square(
              dimension: 28,
              child: NeuInset(
                circle: true,
                child: Center(
                  child: AnimatedOpacity(
                    duration: duration,
                    opacity: item.done ? 1 : 0,
                    child: const NeuTick(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Dimensions.twelve),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimensions.three,
                children: <Widget>[
                  Wrap(
                    spacing: Dimensions.eight,
                    runSpacing: Dimensions.four,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        item.title,
                        style: context.neuText(
                          15,
                          weight: FontWeight.w700,
                          color: item.done ? context.neuMuted : context.neuFg,
                        ),
                      ),
                      if (flagged)
                        const NeuHomeTag(label: 'MOST IMPORTANT', strong: true),
                      if (item.optional) const NeuHomeTag(label: 'OPTIONAL'),
                    ],
                  ),
                  Text(
                    item.detail,
                    style: context.neuText(
                      13,
                      color: context.neuMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (enabled) ...<Widget>[
              const SizedBox(width: Dimensions.twelve),
              NeuChevron(color: context.neuFg),
            ],
          ],
        ),
      ),
    );

    final Widget body = _down && enabled
        ? NeuWell(radius: radius, depth: 5, child: content)
        : AnimatedContainer(
            duration: duration,
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: context.neuBg,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: widget.tile && enabled
                  ? context.neuRaise(5, 10)
                  : const <BoxShadow>[],
              border: widget.divider
                  ? Border(bottom: BorderSide(color: context.neuTrack))
                  : null,
            ),
            child: content,
          );

    return Semantics(
      button: enabled,
      label: <String>[
        item.title,
        if (item.done) 'done',
        if (item.optional && !item.done) 'optional',
        if (flagged) 'most important',
        item.detail,
      ].join(', '),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: body,
      ),
    );
  }
}
