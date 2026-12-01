import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/themes/app_palette.dart';
import '../../../core/widgets/bottom_sheet/app_bottom_sheet.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../core/widgets/neu/neu.dart';
import '../../analytics/models/analytics_summary.dart';
import '../../cycle/view_models/cycle_view_model.dart';
import '../view_models/seizure_log_view_model.dart';
import 'neu_log_parts.dart';

part 'neu_clinical_report_sheet.dart';

/// Opens the clinical report sheet from Daily log's Report button.
Future<void> shareClinicalReport(
  BuildContext context,
  SeizureLogViewModel controller,
) async {
  HapticFeedback.selectionClick();
  CycleBinding().dependencies();
  final cycle = Get.find<CycleViewModel>();
  await cycle.load();
  if (!context.mounted) return;
  final available = cycle.data.value.enabled && cycle.error.value == null;
  await AppBottomSheet.show<void>(
    context: context,
    builder: (_) =>
        ClinicalReportSheet(controller: controller, cycleAvailable: available),
  );
}

/// Share a report: last 30 or 90 days, what goes in it and what stays out,
/// then the system share sheet.
class ClinicalReportSheet extends StatefulWidget {
  const ClinicalReportSheet({
    super.key,
    required this.controller,
    this.cycleAvailable = false,
    this.clock,
  });

  final SeizureLogViewModel controller;
  final bool cycleAvailable;
  final DateTime Function()? clock;

  @override
  State<ClinicalReportSheet> createState() => _ClinicalReportSheetState();
}

class _ClinicalReportSheetState extends State<ClinicalReportSheet> {
  int days = 30;
  bool includeCycle = false;

  Future<void> _share() async {
    HapticFeedback.selectionClick();
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final String? error = await widget.controller.shareReport(
      includeCycleData: includeCycle,
      days: days,
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// setState for the Neumorphic build in `neu_clinical_report_sheet.dart`.
  void _set(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final TextTheme text = Theme.of(context).textTheme;
    return AppBottomSheetContent(
      child: Obx(() {
        final AnalyticsSummary summary = widget.controller.reportSummary(
          days,
          now: widget.clock?.call(),
        );
        final int rescue = summary.current
            .where((e) => e.rescueMedicationUsed)
            .length;
        final bool busy = widget.controller.exporting.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.sixteen,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Share a report',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Close'),
                ),
              ],
            ),
            Text(
              'A PDF and spreadsheet for your doctor or neurologist. You choose where it goes next.',
              style: text.bodyMedium?.copyWith(color: context.secondaryInk),
            ),
            ChoiceSegments<int>(
              key: const ValueKey('report-period'),
              pill: true,
              allowClear: false,
              semanticsLabel: 'Period',
              options: const [
                ChoiceOption(30, 'Last 30 days'),
                ChoiceOption(90, 'Last 90 days'),
              ],
              selected: days,
              onChanged: busy
                  ? null
                  : (int? value) => setState(() => days = value ?? days),
            ),
            Container(
              padding: const EdgeInsets.all(Dimensions.fourteen),
              decoration: BoxDecoration(
                border: context.designBorder,
                borderRadius: BorderRadius.circular(Dimensions.eighteen),
              ),
              child: Row(
                spacing: Dimensions.eight,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ReportStat(
                    key: const ValueKey('report-stat-seizures'),
                    value: '${summary.count}',
                    label: summary.count == 1 ? 'seizure' : 'seizures',
                  ),
                  _ReportStat(value: '$rescue', label: 'rescue med'),
                  _ReportStat(value: '$days', label: 'days'),
                ],
              ),
            ),
            const _Included(
              included: true,
              text: 'Each seizure with time, length, type and triggers',
            ),
            const _Included(
              included: true,
              text: 'Rescue medication use and your notes',
            ),
            const _Included(
              included: false,
              text: 'Check-ins stay private and are left out',
            ),
            Text(
              'Choose a trusted recipient. Shared copies can be kept or forwarded and cannot be recalled by deleting your account.',
              style: text.bodySmall?.copyWith(color: context.secondaryInk),
            ),
            if (widget.cycleAvailable)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include cycle data'),
                subtitle: const Text(
                  'Adds recorded period dates, flow, symptoms and notes from this period to the PDF and a separate CSV. Off by default.',
                ),
                value: includeCycle,
                onChanged: busy
                    ? null
                    : (value) {
                        HapticFeedback.selectionClick();
                        setState(() => includeCycle = value == true);
                      },
              ),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: busy ? null : _share,
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                child: Text(busy ? 'Preparing…' : 'Share report'),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _ReportStat extends StatelessWidget {
  const _ReportStat({super.key, required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimensions.two,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.5),
              style: context.design.displayFace(
                TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: context.ink,
                ),
              ),
            ),
          ),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ],
      ),
    ),
  );
}

class _Included extends StatelessWidget {
  const _Included({required this.included, required this.text});
  final bool included;
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    label: included ? 'Included: $text' : 'Not included: $text',
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimensions.ten,
      children: [
        Container(
          width: Dimensions.twentyTwo,
          height: Dimensions.twentyTwo,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.ink, width: 1.5),
          ),
          child: Icon(
            included ? Icons.check : Icons.close,
            size: Dimensions.fourteen,
            color: context.ink,
          ),
        ),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
