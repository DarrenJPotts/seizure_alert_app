import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/alert_response_dto.dart';
import 'package:seizure_app/core/dtos/alert_delivery_dto.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/widgets/alert_map_widget.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/heads_up/view_models/heads_up_view_model.dart';
import 'package:seizure_app/features/heads_up/heads_up/heads_up_bottom_sheet_widget.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/active_heads_up_card.dart';
import 'package:seizure_app/features/sos/widgets/contact_status_row.dart';
import 'package:seizure_app/features/sos/widgets/sos_bystander_panel.dart';
import 'package:seizure_app/features/sos/widgets/sos_button_widget.dart';
import 'package:seizure_app/features/sos/widgets/sos_cancelled_notice.dart';
import 'package:seizure_app/features/sos/widgets/sos_contacts_summary.dart';
import 'package:seizure_app/features/sos/widgets/sos_off_state.dart';
import 'package:seizure_app/features/sos/widgets/sos_on_phone_setting.dart';
import 'package:seizure_app/features/sos/widgets/sos_status_board_header.dart';
import 'package:seizure_app/features/sos/widgets/missed_check_in_card.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

class SosView extends StatelessWidget {
  const SosView({super.key, required this.viewModel});

  final RootViewModel viewModel;

  void _handleSOS(
    BuildContext context,
    SosViewModel sosVm, {
    required bool hasRecipients,
    VoidCallback? onComplete,
  }) {
    sosVm.countdownStarted(hasRecipients: hasRecipients);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CountdownAlertDialog(
          hasRecipients: hasRecipients,
          onConfirm: () {
            Navigator.pop(context);
            sosVm.startSos();
          },
          onCancel: () {
            Navigator.pop(context);
            sosVm.countdownCancelled();
          },
        ),
      ).whenComplete(() => onComplete?.call()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SosViewModel sosVm = Get.find<SosViewModel>();

    return Obx(() {
      final bool widgetRequested = viewModel.widgetSosRequested.value;
      if (sosVm.activeSos.value != null) {
        if (widgetRequested) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            viewModel.discardWidgetSosRequest();
          });
        }
        // An SOS started elsewhere (the watch) still shows here even with
        // SOS off on this phone, so it can be followed and ended.
        return _buildActiveState(context, sosVm);
      }
      if (!viewModel.sosOnThisPhone) {
        return SosOffState(
          busy: viewModel.switchingMode.value,
          onTurnOn: () => changeSosOnThisPhone(context, viewModel, true),
          onOpenHistory: () => Get.toNamed<void>(AppRoutes.alertHistory),
        );
      }
      if (widgetRequested) {
        final contactsVm = Get.find<ContactsViewModel>();
        final contactsState = contactsVm.screenState.value;
        if (contactsState == GenericScreenStates.initial ||
            contactsState == GenericScreenStates.loading) {
          return _buildWidgetLoadingState(context, sosVm);
        }
        if (contactsState == GenericScreenStates.error) {
          // Contacts often fail to load because the phone is offline, which
          // is exactly when an SOS must not be dropped. Start the countdown
          // anyway: the alert queues, and the delivery states on the active
          // screen say whether anyone was actually told.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!viewModel.consumeWidgetSosRequest()) return;
            _handleSOS(
              context,
              sosVm,
              hasRecipients: true,
              onComplete: viewModel.completeWidgetSosRequest,
            );
          });
          return _buildIdleState(context, sosVm);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!viewModel.consumeWidgetSosRequest()) return;
          _handleSOS(
            context,
            sosVm,
            hasRecipients: contactsVm.contacts.any(
              (contact) => contact.isPushReady,
            ),
            onComplete: viewModel.completeWidgetSosRequest,
          );
        });
      }
      return _buildIdleState(context, sosVm);
    });
  }

  Widget _buildWidgetLoadingState(BuildContext context, SosViewModel sosVm) {
    return Stack(
      children: [
        _buildIdleState(context, sosVm),
        Positioned.fill(
          child: ColoredBox(
            color: context.paper.withValues(alpha: 0.92),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppLoader(),
                  const SizedBox(height: Dimensions.sixteen),
                  Text(
                    'Checking your circle…',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveState(BuildContext context, SosViewModel sosVm) {
    final ContactsViewModel contactsVm = Get.find<ContactsViewModel>();

    return Obx(() {
      final RxList<ContactDto> contacts = contactsVm.contacts;
      final RxList<AlertResponseDto> responses = sosVm.alertResponses;
      final RxList<AlertDeliveryDto> deliveries = sosVm.alertDeliveries;
      final List<ContactDto> recipients = contacts
          .where((ContactDto c) => c.isPushReady)
          .toList();
      final int totalCount = recipients.length;
      final int seenCount = recipients
          .where(
            (ContactDto c) => responses.any(
              (AlertResponseDto r) =>
                  r.contactId == c.id && (r.seen || r.responding),
            ),
          )
          .length;
      final AlertDto? alert = sosVm.activeSos.value;
      final bool located = alert?.latitude != null && alert?.longitude != null;
      final bool circleAlerted =
          sosVm.delivery.value == SosDelivery.delivered &&
          deliveries.any((AlertDeliveryDto d) => d.status == 'sent');

      if (context.design.neumorphic) {
        return _buildNeuActive(
          context,
          sosVm,
          contacts: contacts,
          recipients: recipients,
          responses: responses,
          deliveries: deliveries,
          seenCount: seenCount,
          located: located,
          circleAlerted: circleAlerted,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SosStatusBoardHeader(
            elapsedLabel: sosVm.clockElapsed(),
            elapsedSemanticsLabel: sosVm.spokenElapsed(),
            seenCount: seenCount,
            totalCount: totalCount,
            onCancel: sosVm.cancelSos,
            delivery: sosVm.delivery.value,
            onCallForHelp: () => _callForHelp(context, contacts),
            onRetry: sosVm.retrySend,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Dimensions.twentyFour,
                Dimensions.twentyFour,
                Dimensions.twentyFour,
                Dimensions.twentyFour,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SosBystanderPanel(
                    circleAlerted: circleAlerted,
                    locationShared: located,
                    onShowMedicalCard: () => showSosMedicalCard(context),
                  ),
                  SizedBox(height: context.design.sectionGap),
                  Text(
                    'YOUR CIRCLE',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.secondaryInk,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                    ),
                  ),
                  if (recipients.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Dimensions.twelve),
                      child: Text(
                        contacts.isEmpty
                            ? 'No contacts are set up to receive this SOS.'
                            : 'No alert method is enabled for your contacts.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    )
                  else
                    Column(
                      children: _statusRows(recipients, responses, deliveries),
                    ),
                  const SizedBox(height: Dimensions.twentyFour),
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: Builder(
                      builder: (BuildContext _) {
                        final double? lat = alert?.latitude;
                        final double? lng = alert?.longitude;
                        if (lat == null || lng == null) {
                          return const AlertMapPlaceholder();
                        }
                        return AlertMapWidget(latitude: lat, longitude: lng);
                      },
                    ),
                  ),
                  const SizedBox(height: Dimensions.twentyFour),
                  OutlinedButton(
                    onPressed: () => confirmCancelSos(context, sosVm.cancelSos),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                      foregroundColor: context.ink,
                    ),
                    child: const Text('I’m OK — end alert'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  List<Widget> _statusRows(
    List<ContactDto> recipients,
    List<AlertResponseDto> responses,
    List<AlertDeliveryDto> deliveries,
  ) => recipients.map((ContactDto contact) {
    AlertResponseDto? response;
    AlertDeliveryDto? delivery;
    for (final AlertResponseDto r in responses) {
      if (r.contactId == contact.id) {
        response = r;
        break;
      }
    }
    for (final AlertDeliveryDto value in deliveries) {
      if (value.contactId == contact.id) {
        delivery = value;
        break;
      }
    }
    return ContactStatusRow(
      name: contact.name,
      phone: contact.phone,
      seen: response?.seen ?? false,
      responding: response?.responding ?? false,
      deliveryStatus: delivery?.status,
      escalationStage: delivery?.escalationStage ?? 0,
    );
  }).toList();

  /// Neumorphic (`NeuSOS.dc.html`, sent): everything on the page colour in
  /// one scroll: the raised status bar with the timer, the bystander help,
  /// who has seen it, the circle and the map, and "I'm OK — end alert".
  Widget _buildNeuActive(
    BuildContext context,
    SosViewModel sosVm, {
    required List<ContactDto> contacts,
    required List<ContactDto> recipients,
    required List<AlertResponseDto> responses,
    required List<AlertDeliveryDto> deliveries,
    required int seenCount,
    required bool located,
    required bool circleAlerted,
  }) {
    final AlertDto? alert = sosVm.activeSos.value;
    final SosDelivery delivery = sosVm.delivery.value;
    final bool undelivered =
        delivery == SosDelivery.queued ||
        delivery == SosDelivery.failed ||
        delivery == SosDelivery.notNotified;
    const SizedBox gap = SizedBox(height: Dimensions.eighteen);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.twelve,
        Dimensions.twenty,
        Dimensions.twentyFour,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SosStatusBoardHeader(
            elapsedLabel: sosVm.clockElapsed(),
            elapsedSemanticsLabel: sosVm.spokenElapsed(),
            seenCount: seenCount,
            totalCount: recipients.length,
            onCancel: sosVm.cancelSos,
            delivery: delivery,
            onCallForHelp: () => _callForHelp(context, contacts),
            onRetry: sosVm.retrySend,
          ),
          gap,
          SosBystanderPanel(
            circleAlerted: circleAlerted,
            locationShared: located,
            onShowMedicalCard: () => showSosMedicalCard(context),
          ),
          if (!undelivered) ...<Widget>[
            gap,
            Text(
              recipients.isEmpty
                  ? 'No contacts are set to receive alerts'
                  : '$seenCount of ${recipients.length} contacts have seen '
                        'this${located ? ' · location shared' : ''}',
              textAlign: TextAlign.center,
              style: neuSosText(context, 13, color: context.neuMuted),
            ),
          ],
          gap,
          NeuCard(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.sixteen,
              Dimensions.sixteen,
              Dimensions.ten,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const NeuSosCaption('Your circle'),
                const SizedBox(height: Dimensions.six),
                if (recipients.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: Dimensions.four,
                      bottom: Dimensions.eight,
                    ),
                    child: Text(
                      contacts.isEmpty
                          ? 'No contacts are set up to receive this SOS.'
                          : 'No alert method is enabled for your contacts.',
                      style: neuSosText(
                        context,
                        14,
                        height: 1.45,
                        color: context.neuMuted,
                      ),
                    ),
                  )
                else
                  ..._statusRows(recipients, responses, deliveries),
              ],
            ),
          ),
          gap,
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: context.neuBg,
              borderRadius: BorderRadius.circular(Dimensions.twentyFour),
              boxShadow: context.neuRaise(8, 18),
            ),
            clipBehavior: Clip.antiAlias,
            child: Builder(
              builder: (BuildContext _) {
                final double? lat = alert?.latitude;
                final double? lng = alert?.longitude;
                if (lat == null || lng == null) {
                  return const AlertMapPlaceholder();
                }
                return AlertMapWidget(latitude: lat, longitude: lng);
              },
            ),
          ),
          gap,
          NeuSosPill(
            label: 'I’m OK — end alert',
            minHeight: 52,
            fontSize: 15,
            onPressed: () => confirmCancelSos(context, sosVm.cancelSos),
          ),
        ],
      ),
    );
  }

  /// Lets the person choose who to call. With one contact it dials
  /// straight away; it used to always dial the top contact without saying so.
  void _callForHelp(BuildContext context, List<ContactDto> contacts) {
    HapticFeedback.heavyImpact();
    final List<ContactDto> ordered =
        contacts.where((c) => c.phone.trim().isNotEmpty).toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));
    if (ordered.length == 1) {
      CallService.call(ordered.first.phone);
      return;
    }
    AppBottomSheet.show<void>(
      context: context,
      builder: (BuildContext sheetContext) => AppBottomSheetContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Who do you want to call?',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: Dimensions.twelve),
            for (final ContactDto contact in ordered)
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 56,
                leading: const Icon(Icons.call),
                title: Text(contact.name),
                subtitle: Text(contact.phone),
                onTap: () {
                  HapticFeedback.heavyImpact();
                  Navigator.of(sheetContext).pop();
                  CallService.call(contact.phone);
                },
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              leading: const Icon(Icons.local_hospital_outlined),
              title: const Text(
                'Emergency services (${CallService.emergencyNumber})',
              ),
              onTap: () {
                HapticFeedback.heavyImpact();
                Navigator.of(sheetContext).pop();
                CallService.callEmergency();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdleState(BuildContext context, SosViewModel sosVm) {
    if (context.design.neumorphic) return _buildNeuIdle(context, sosVm);
    final ContactsViewModel contactsVm = Get.find<ContactsViewModel>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twentyFour,
        Dimensions.eight,
        Dimensions.twentyFour,
        Dimensions.twentyFour,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final bool hasRecipients = contactsVm.contacts.any(
              (c) => c.isPushReady,
            );
            return Center(
              child: SOSButton(
                hasRecipients: hasRecipients,
                prompt: hasRecipients ? 'Tap to send SOS' : 'Tap to record SOS',
                shimmer: true,
                onPressed: () =>
                    _handleSOS(context, sosVm, hasRecipients: hasRecipients),
              ),
            );
          }),
          // Everything that comes and goes sits below the target, so the SOS
          // button is always in the same place.
          Obx(
            () => sosVm.countdownJustCancelled.value
                ? Padding(
                    padding: const EdgeInsets.only(top: Dimensions.sixteen),
                    child: SosCancelledNotice(
                      onSendNow: () {
                        HapticFeedback.heavyImpact();
                        sosVm.startSos();
                      },
                      onDismiss: sosVm.dismissCancelledNotice,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Obx(() {
            final HeadsUpViewModel headsUpVm = HeadsUpViewModel.instance();
            if (headsUpVm.missedCheckIns.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: Dimensions.sixteen),
              child: MissedCheckInCard(
                vm: headsUpVm,
                alert: headsUpVm.missedCheckIns.first,
              ),
            );
          }),
          const SizedBox(height: Dimensions.sixteen),
          Obx(() => _whoLine(context, contactsVm)),
          const SizedBox(height: Dimensions.twelve),
          Obx(
            () => _nobodyToAlert(contactsVm)
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: Dimensions.twelve),
                    child: SosContactsSummary(
                      contacts: contactsVm.contacts.toList(),
                      onAddContact: () => viewModel.changePage(AppTab.circle),
                      onOpenSetup: () => Get.toNamed(AppRoutes.safetyReadiness),
                    ),
                  ),
          ),
          Obx(() {
            final HeadsUpViewModel headsUpVm = HeadsUpViewModel.instance();
            if (headsUpVm.activeHeadsUp.value != null) {
              return ActiveHeadsUpCard(vm: headsUpVm);
            }
            return OutlinedButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                HeadsUpBottomSheet.show();
              },
              icon: const Icon(Icons.timer_outlined),
              label: const Text('Heads Up — I feel off'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
                foregroundColor: context.ink,
              ),
            );
          }),
          const SizedBox(height: Dimensions.eight),
          // Sent and received alerts, each marked.
          TextButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.alertHistory),
            icon: const Icon(Icons.history),
            label: const Text('Alert history'),
          ),
        ],
      ),
    );
  }

  /// Neumorphic (`NeuSOS.dc.html`, live): the title row with alert
  /// history, an inset status pill, the red disc in its well, notices, one
  /// line saying who is alerted, the safety setup card and the Heads Up
  /// pill. The disc stays in the same place; notices come and go below it.
  Widget _buildNeuIdle(BuildContext context, SosViewModel sosVm) {
    final ContactsViewModel contactsVm = Get.find<ContactsViewModel>();
    const SizedBox gap = SizedBox(height: Dimensions.eighteen);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.eight,
        Dimensions.twenty,
        Dimensions.twentyFour,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          NeuSosHeader(
            onOpenHistory: () => Get.toNamed(AppRoutes.alertHistory),
          ),
          gap,
          Obx(() => _neuStatusPill(context, contactsVm)),
          gap,
          Obx(() {
            final bool hasRecipients = contactsVm.contacts.any(
              (c) => c.isPushReady,
            );
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.ten),
              child: Center(
                child: SOSButton(
                  hasRecipients: hasRecipients,
                  discCaption: hasRecipients ? 'Tap for help' : 'Tap to record',
                  onPressed: () =>
                      _handleSOS(context, sosVm, hasRecipients: hasRecipients),
                ),
              ),
            );
          }),
          Obx(
            () => sosVm.countdownJustCancelled.value
                ? Padding(
                    padding: const EdgeInsets.only(top: Dimensions.eighteen),
                    child: SosCancelledNotice(
                      onSendNow: sosVm.startSos,
                      onDismiss: sosVm.dismissCancelledNotice,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Obx(() {
            final HeadsUpViewModel headsUpVm = HeadsUpViewModel.instance();
            if (headsUpVm.missedCheckIns.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: Dimensions.eighteen),
              child: MissedCheckInCard(
                vm: headsUpVm,
                alert: headsUpVm.missedCheckIns.first,
              ),
            );
          }),
          gap,
          Obx(() => _neuWhoLine(context, contactsVm)),
          gap,
          Obx(
            () => _nobodyToAlert(contactsVm)
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: Dimensions.eighteen),
                    child: SosContactsSummary(
                      contacts: contactsVm.contacts.toList(),
                      onAddContact: () => viewModel.changePage(AppTab.circle),
                      onOpenSetup: () => Get.toNamed(AppRoutes.safetyReadiness),
                    ),
                  ),
          ),
          Obx(() {
            final HeadsUpViewModel headsUpVm = HeadsUpViewModel.instance();
            if (headsUpVm.activeHeadsUp.value != null) {
              return ActiveHeadsUpCard(vm: headsUpVm);
            }
            return NeuSosPill(
              label: 'Heads Up — I feel off',
              icon: Icons.timer_outlined,
              fontSize: 15,
              onPressed: HeadsUpBottomSheet.show,
            );
          }),
        ],
      ),
    );
  }

  /// "Ready · 2 in your Circle" with a green dot, or a red dot when nobody
  /// would be told. The words carry the meaning; the dot only repeats it.
  Widget _neuStatusPill(BuildContext context, ContactsViewModel contactsVm) {
    final GenericScreenStates state = contactsVm.screenState.value;
    final int ready = contactsVm.contacts
        .where((ContactDto c) => c.isPushReady)
        .length;
    final (String text, Color dot) = switch (state) {
      GenericScreenStates.initial || GenericScreenStates.loading => (
        'Checking your circle…',
        context.neuFaint,
      ),
      GenericScreenStates.error when ready == 0 => (
        'Circle not loaded · SOS will still try',
        context.neuSos,
      ),
      _ when ready == 0 => ('Nobody to alert yet', context.neuSos),
      _ => ('Connected · $ready in your Circle', context.neuOk),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: NeuStatusPill(text: text, dot: dot),
    );
  }

  /// True once the Circle has loaded and nobody would get an SOS. The
  /// warning under the disc then says so with an "Add a contact" button, so
  /// the Safety setup card, which would say it again, is hidden.
  bool _nobodyToAlert(ContactsViewModel contactsVm) {
    final GenericScreenStates state = contactsVm.screenState.value;
    return state != GenericScreenStates.initial &&
        state != GenericScreenStates.loading &&
        state != GenericScreenStates.error &&
        !contactsVm.contacts.any((ContactDto c) => c.isPushReady);
  }

  /// Neumorphic: the faint line under the disc saying who is alerted; with
  /// nobody to alert, that line and a raised warning card.
  Widget _neuWhoLine(BuildContext context, ContactsViewModel contactsVm) {
    Widget line(String text) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 37),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.twelve),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: neuSosText(context, 15, height: 1.45, color: context.neuFaint),
        ),
      ),
    );
    final GenericScreenStates state = contactsVm.screenState.value;
    if (state == GenericScreenStates.initial ||
        state == GenericScreenStates.loading) {
      return line('Checking your circle…');
    }
    final List<ContactDto> recipients = contactsVm.contacts
        .where((ContactDto c) => c.isPushReady)
        .toList();
    if (state == GenericScreenStates.error && recipients.isEmpty) {
      return line(
        'Your circle could not be loaded. SOS will still try to alert them. '
        '10 seconds to cancel.',
      );
    }
    if (recipients.isNotEmpty) {
      return line(
        'Alerts ${whoWillBeAlerted(recipients.map((c) => c.name).toList())}. '
        '10 seconds to cancel.',
      );
    }
    // Nobody would be told. That is a warning, not a hint.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        line('No one will be notified. SOS will be recorded only.'),
        const SizedBox(height: Dimensions.eighteen),
        NeuCard(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.twenty,
            Dimensions.eighteen,
            Dimensions.twenty,
            Dimensions.twenty,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const NeuSosBadge(ok: false),
                  const SizedBox(width: Dimensions.twelve),
                  Expanded(
                    child: Text(
                      'Add a contact and turn on their alerts so someone '
                      'is told.',
                      style: neuSosText(
                        context,
                        15,
                        weight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Dimensions.twelve),
              Align(
                alignment: Alignment.centerRight,
                child: NeuSosPill(
                  label: 'Add a contact',
                  minHeight: Dimensions.fortyEight,
                  fontSize: 15,
                  horizontalPadding: Dimensions.twenty,
                  onPressed: () => viewModel.changePage(AppTab.circle),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One plain line under the target: who will be alerted and how long there
  /// is to cancel. With nobody to alert, the existing warning instead.
  Widget _whoLine(BuildContext context, ContactsViewModel contactsVm) {
    final TextStyle? style = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk, height: 1.45);
    final GenericScreenStates state = contactsVm.screenState.value;
    if (state == GenericScreenStates.initial ||
        state == GenericScreenStates.loading) {
      return Text(
        'Checking your circle…',
        style: style,
        textAlign: TextAlign.center,
      );
    }
    final List<ContactDto> recipients = contactsVm.contacts
        .where((ContactDto c) => c.isPushReady)
        .toList();
    if (state == GenericScreenStates.error && recipients.isEmpty) {
      return Text(
        'Your circle could not be loaded. SOS will still try to alert them. '
        '10 seconds to cancel.',
        style: style,
        textAlign: TextAlign.center,
      );
    }
    if (recipients.isNotEmpty) {
      return Text(
        'Alerts ${whoWillBeAlerted(recipients.map((c) => c.name).toList())}. '
        '10 seconds to cancel.',
        style: style,
        textAlign: TextAlign.center,
      );
    }
    // Nobody would be told. That is a warning, not a hint.
    return Container(
      padding: const EdgeInsets.all(Dimensions.sixteen),
      decoration: BoxDecoration(
        border: Border.all(color: context.ink, width: 1.5),
        borderRadius: BorderRadius.circular(context.design.cardRadius),
      ),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.warning_amber_rounded, color: context.ink),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Text(
                  'Nobody will be notified if you press SOS. Add a '
                  'contact and turn on their alerts.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.eight),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => viewModel.changePage(AppTab.circle),
              child: const Text('Add a contact'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mom", "Mom and Jordan", "Mom, Jordan and Sam", "Mom, Jordan and 2 others".
String whoWillBeAlerted(List<String> names) {
  final List<String> clean = names
      .map((String n) => n.trim())
      .where((String n) => n.isNotEmpty)
      .toList();
  if (clean.isEmpty) return 'your circle';
  if (clean.length == 1) return clean.first;
  if (clean.length == 2) return '${clean[0]} and ${clean[1]}';
  if (clean.length == 3) return '${clean[0]}, ${clean[1]} and ${clean[2]}';
  final int others = clean.length - 2;
  return '${clean[0]}, ${clean[1]} and $others others';
}
