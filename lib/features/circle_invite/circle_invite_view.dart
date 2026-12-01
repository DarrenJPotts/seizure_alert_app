import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/features/circle_invite/view_models/circle_invite_view_model.dart';

class CircleInviteView extends GetView<CircleInviteViewModel> {
  const CircleInviteView({super.key});

  @override
  Widget build(BuildContext context) =>
      context.design.neumorphic ? _buildNeu(context) : _buildDotMatrix(context);

  /// Neumorphic: the board's invite-code entry (a large centred inset
  /// field and a raised pill), then the invite as the board's raised
  /// "Invite from" card with Accept and Decline as raised pills.
  Widget _buildNeu(BuildContext context) => Scaffold(
    backgroundColor: context.neuBg,
    body: SafeArea(
      child: Obx(() {
        final CircleInvitePreview? invite = controller.preview.value;
        final String? error = controller.errorMessage.value;
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.twentyFour,
            Dimensions.eight,
            Dimensions.twentyFour,
            Dimensions.twentyEight,
          ),
          children: <Widget>[
            NeuBackHeader(title: 'Enter invite code', onBack: Get.back),
            const SizedBox(height: Dimensions.sixteen),
            Text(
              'Enter the 8-digit code shared with you to join someone’s circle.',
              style: neuText(
                context,
                14,
                color: context.neuMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: Dimensions.twenty),
            NeuTextField(
              controller: controller.codeController,
              label: 'Invite code',
              hintText: '00000000',
              code: true,
              textCapitalization: TextCapitalization.characters,
              keyboardType: TextInputType.text,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp('[0-9A-Fa-f]')),
                LengthLimitingTextInputFormatter(32),
              ],
              errorText: error,
              onChanged: (_) {
                if (controller.preview.value != null) {
                  controller.preview.value = null;
                }
              },
            ),
            const SizedBox(height: Dimensions.twentyTwo),
            if (invite == null)
              NeuActionPill(
                label: 'Continue',
                size: 17,
                minHeight: 56,
                busy: controller.isLoading.value,
                onPressed: controller.lookUpCode,
              )
            else ...<Widget>[
              _NeuInviteCard(invite: invite),
              const SizedBox(height: Dimensions.twentyTwo),
              NeuActionPill(
                label: 'Accept',
                size: 18,
                minHeight: 60,
                busy: controller.isResponding.value,
                onPressed: () => controller.respond(true),
              ),
              const SizedBox(height: Dimensions.ten),
              NeuActionPill(
                label: 'Decline',
                size: 15,
                weight: FontWeight.w600,
                onPressed: controller.isResponding.value
                    ? null
                    : () => controller.respond(false),
              ),
            ],
          ],
        );
      }),
    ),
  );

  Widget _buildDotMatrix(BuildContext context) => Scaffold(
    backgroundColor: context.paper,
    appBar: AppBar(
      backgroundColor: context.paper,
      elevation: 0,
      foregroundColor: context.ink,
    ),
    body: Obx(() {
      final invite = controller.preview.value;
      return Padding(
        padding: const EdgeInsets.all(Dimensions.twentyFour),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.group_add_outlined, size: 44, color: context.ink),
            const SizedBox(height: Dimensions.twentyFour),
            Text(
              'Enter invite code',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: Dimensions.eight),
            Text(
              'Enter the 8-digit code shared with you to join someone’s circle.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk),
            ),
            const SizedBox(height: Dimensions.twentyFour),
            TextField(
              controller: controller.codeController,
              textCapitalization: TextCapitalization.characters,
              keyboardType: TextInputType.text,
              textAlign: TextAlign.center,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9A-Fa-f]')),
                LengthLimitingTextInputFormatter(32),
              ],
              decoration: const InputDecoration(
                labelText: 'Invite code',
                hintText: '00000000',
              ),
              onChanged: (_) {
                if (controller.preview.value != null) {
                  controller.preview.value = null;
                }
              },
            ),
            if (controller.errorMessage.value != null) ...[
              const SizedBox(height: Dimensions.eight),
              Text(
                controller.errorMessage.value!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.red.shade700),
              ),
            ],
            if (invite != null) ...[
              const SizedBox(height: Dimensions.twentyFour),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Dimensions.sixteen),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: context.ink.withValues(alpha: 0.12),
                  ),
                  borderRadius: BorderRadius.circular(
                    context.design.cardRadius,
                  ),
                ),
                child: Text(
                  '${invite.senderName} invited you to join their circle as ${invite.contactName}.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: Dimensions.twelve),
              Text(
                'If you accept, you can receive their SOS and Heads Up alerts.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
              ),
            ],
            const Spacer(),
            if (invite == null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.isLoading.value
                      ? null
                      : controller.lookUpCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.ink,
                    foregroundColor: context.paper,
                    padding: const EdgeInsets.symmetric(
                      vertical: Dimensions.sixteen,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        context.design.cardRadius,
                      ),
                    ),
                  ),
                  child: controller.isLoading.value
                      ? CircularProgressIndicator(color: context.paper)
                      : const Text('Continue'),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.isResponding.value
                      ? null
                      : () => controller.respond(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.ink,
                    foregroundColor: context.paper,
                    padding: const EdgeInsets.symmetric(
                      vertical: Dimensions.sixteen,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        context.design.cardRadius,
                      ),
                    ),
                  ),
                  child: controller.isResponding.value
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: context.paper,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Accept'),
                ),
              ),
              const SizedBox(height: Dimensions.twelve),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: controller.isResponding.value
                      ? null
                      : () => controller.respond(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.ink,
                    side: BorderSide(
                      color: context.ink.withValues(alpha: 0.26),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: Dimensions.sixteen,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: controller.isResponding.value
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: context.ink,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Decline'),
                ),
              ),
            ],
          ],
        ),
      );
    }),
  );
}

/// The board's invite card: initials raised inside an inset ring, "INVITE
/// FROM" over "Join Thandi’s Circle", and what accepting means.
class _NeuInviteCard extends StatelessWidget {
  const _NeuInviteCard({required this.invite});

  final CircleInvitePreview invite;

  @override
  Widget build(BuildContext context) {
    final String first = invite.senderName.trim().split(RegExp(r'\s+')).first;
    return NeuCard(
      padding: const EdgeInsets.all(Dimensions.twenty),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.fourteen,
        children: <Widget>[
          Row(
            children: <Widget>[
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 68,
                  child: NeuInset(
                    circle: true,
                    child: Center(
                      child: Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.neuBg,
                          boxShadow: context.neuRaise(5, 10),
                        ),
                        child: Text(
                          initialsOf(invite.senderName),
                          textScaler: TextScaler.noScaling,
                          style: neuText(
                            context,
                            17,
                            weight: FontWeight.w700,
                            letterSpacing: 0.34,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Dimensions.fourteen),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimensions.two,
                  children: <Widget>[
                    Text(
                      'INVITE FROM',
                      style: neuText(
                        context,
                        12,
                        weight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: context.neuFaint,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        first.isEmpty
                            ? 'Join their Circle'
                            : 'Join $first’s Circle',
                        style: neuText(
                          context,
                          24,
                          weight: FontWeight.w700,
                          letterSpacing: -0.24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            '${invite.senderName} invited you to join their circle as '
            '${invite.contactName}.',
            style: neuText(context, 14, color: context.neuMuted, height: 1.45),
          ),
          Text(
            'If you accept, you can receive their SOS and Heads Up alerts.',
            style: neuText(context, 14, weight: FontWeight.w600, height: 1.4),
          ),
        ],
      ),
    );
  }
}
