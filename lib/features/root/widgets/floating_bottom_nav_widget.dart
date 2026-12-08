import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/root/root_view.dart';

/// The one navigation bar. With SOS on: Home, Daily log, the raised SOS
/// button, Circle and Profile. With SOS off: Home, SOS, Circle and Profile;
/// Daily log is hidden and SOS is an ordinary tab, because a red button
/// would promise an SOS this phone will not send.
class FloatingBottomNavWidget extends StatelessWidget {
  const FloatingBottomNavWidget({super.key, required this.controller});

  final RootViewModel controller;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    // Padding belongs inside SafeArea so it is added to the native bottom
    // inset, rather than competing with it as a minimum.
    child: Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.twenty),
      child: Obx(
        () => context.design.neumorphic
            ? _buildNeuNav(context)
            : controller.sosOnThisPhone
            ? Padding(
                padding: const EdgeInsets.only(top: Dimensions.thirtyTwo),
                child: _buildPatientNav(context),
              )
            : _buildSosOffNav(context),
      ),
    ),
  );

  /// Neumorphic: one raised bar of icon tabs; the active tab is pressed in
  /// and its icon turns SOS red. Icons only, as in the design; each tab has
  /// a tooltip and a spoken label.
  Widget _buildNeuNav(BuildContext context) {
    final bool sosOn = controller.sosOnThisPhone;
    final List<(int, String, IconData, IconData)>
    tabs = <(int, String, IconData, IconData)>[
      (AppTab.home, 'Home', Icons.home_outlined, Icons.home_rounded),
      if (sosOn)
        (AppTab.dailyLog, 'Daily log', Icons.book_outlined, Icons.book_rounded),
      if (sosOn) (AppTab.sos, 'SOS', Icons.emergency_outlined, Icons.emergency),
      (AppTab.circle, 'Circle', Icons.people_outline, Icons.people),
      (AppTab.profile, 'Profile', Icons.person_outline, Icons.person),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 340 ? 8 : 24,
      ),
      child: Container(
        padding: const EdgeInsets.all(Dimensions.eight),
        decoration: BoxDecoration(
          color: context.paper,
          borderRadius: BorderRadius.circular(Dimensions.twentyFour),
          boxShadow: context.designShadows,
        ),
        child: Row(
          children: <Widget>[
            for (final (int tab, String label, IconData icon, IconData on)
                in tabs)
              Expanded(
                child: _NeuNavItem(
                  label: label,
                  icon: icon,
                  activeIcon: on,
                  isActive: controller.currentIndex.value == tab,
                  onTap: () => controller.changePage(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, Widget child) => Container(
    height: 70,
    decoration: BoxDecoration(
      color: context.paper,
      borderRadius: BorderRadius.circular(context.design.navRadius),
      border: context.designBorder,
      boxShadow: context.design.neumorphic
          ? context.designShadows
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
    ),
    child: child,
  );

  /// Each tab shares the bar's width, so labels ellipsise on narrow phones
  /// instead of overflowing the bar.
  Widget _item(int tab, String label, IconData icon, IconData activeIcon) =>
      Expanded(
        child: Center(
          child: _FloatingNavItem(
            icon: icon,
            activeIcon: activeIcon,
            isActive: controller.currentIndex.value == tab,
            onTap: () => controller.changePage(tab),
            semanticLabel: label,
          ),
        ),
      );

  Widget _buildSosOffNav(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Container(
      margin: EdgeInsets.symmetric(
        horizontal: constraints.maxWidth < 296
            ? Dimensions.sixteen
            : Dimensions.twentyFour,
      ),
      child: _bar(
        context,
        Obx(
          () => Row(
            children: [
              _item(AppTab.home, 'Home', Icons.home_outlined, Icons.home),
              _item(
                AppTab.circle,
                'Circle',
                Icons.people_outline,
                Icons.people,
              ),
              _item(
                AppTab.profile,
                'Profile',
                Icons.person_outline,
                Icons.person,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildPatientNav(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Container(
      margin: EdgeInsets.symmetric(
        horizontal: constraints.maxWidth < 296
            ? Dimensions.sixteen
            : Dimensions.twentyFour,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // Makes the Stack tall enough to contain the raised SOS button.
          // Flutter only delivers taps inside a widget's bounds, so the top
          // 25 dp of the button, above the bar, used to ignore taps.
          const SizedBox(height: 95, width: double.infinity),
          _bar(
            context,
            Obx(
              () => Row(
                children: [
                  _item(AppTab.home, 'Home', Icons.home_outlined, Icons.home),
                  _item(
                    AppTab.dailyLog,
                    'Daily log',
                    Icons.book_outlined,
                    Icons.book_rounded,
                  ),
                  // Room for the raised SOS button.
                  const SizedBox(width: Dimensions.fortyEight),
                  _item(
                    AppTab.circle,
                    'Circle',
                    Icons.people_outline,
                    Icons.people,
                  ),
                  _item(
                    AppTab.profile,
                    'Profile',
                    Icons.person_outline,
                    Icons.person,
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            top: 0,
            child: Semantics(
              button: true,
              label: 'SOS',
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.changePage(AppTab.sos);
                },
                child: Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.design.accent ?? context.heroSurface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.emergency,
                    color: context.design.onAccent,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),

          Obx(() {
            if (controller.currentIndex.value == AppTab.sos) {
              return Positioned(
                bottom: 8,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.ink,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    ),
  );
}

class _FloatingNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final bool isActive;
  final VoidCallback onTap;
  final String semanticLabel;

  const _FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.isActive,
    required this.onTap,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isActive,
      label: semanticLabel,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          constraints: const BoxConstraints(
            minWidth: Dimensions.fortyEight,
            minHeight: Dimensions.fortyEight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.eight,
            vertical: Dimensions.eight,
          ),
          // Neumorphic: the active tab is pressed into the bar. Dot matrix:
          // it fills with ink.
          decoration: BoxDecoration(
            color: !isActive
                ? Colors.transparent
                : context.design.neumorphic
                ? context.heroSurface
                : context.design.filledSelection
                ? context.ink
                : Colors.transparent,
            borderRadius: BorderRadius.circular(context.design.cardRadius),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive
                    ? (context.design.filledSelection &&
                              !context.design.neumorphic
                          ? context.paper
                          : context.ink)
                    : context.secondaryInk,
                size: 26,
              ),
              const SizedBox(height: Dimensions.two),
              // Icons alone were hard to read for someone just after a
              // seizure; each tab now says what it is. The Semantics label
              // above already names it for screen readers.
              ExcludeSemantics(
                child: ConstrainedBox(
                  // Bounded so a long label ellipsises instead of overflowing
                  // the bar on narrow phones.
                  constraints: const BoxConstraints(maxWidth: 72),
                  child: Text(
                    semanticLabel,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isActive
                          ? (context.design.filledSelection &&
                                    !context.design.neumorphic
                                ? context.paper
                                : context.ink)
                          : context.secondaryInk,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NeuNavItem extends StatelessWidget {
  const _NeuNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget glyph = Icon(
      isActive ? activeIcon : icon,
      size: 24,
      color: isActive
          ? (context.design.accent ?? context.ink)
          : context.secondaryInk,
    );
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            height: 48 + MediaQuery.textScalerOf(context).scale(10) * 1.5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
              child: isActive
                  ? NeuWell(
                      radius: Dimensions.sixteen,
                      depth: 4,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            glyph,
                            const SizedBox(height: 3),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: context.neuFg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          glyph,
                          const SizedBox(height: 3),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: context.neuFg,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
