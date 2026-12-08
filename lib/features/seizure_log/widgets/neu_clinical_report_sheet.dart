part of 'clinical_report_action.dart';

/// The Neumorphic report sheet (board `NeuDailyLog`, Share a report): title
/// and Close pill, the flat 30 / 90 day choice, three plain numbers, what
/// goes in (filled ✓) and what stays out (inset ×), then Share as a raised
/// pill. Same summary and sharing as Dot matrix.
extension _NeuReportSheet on _ClinicalReportSheetState {
  Widget _buildNeu(BuildContext context) => AppBottomSheetContent(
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
        spacing: Dimensions.eighteen,
        children: [
          NeuSheetHeader(
            title: 'Share a report',
            onClose: () => Navigator.of(context).maybePop(),
          ),
          Text(
            'A PDF and spreadsheet for your doctor or neurologist. You choose where it goes next.',
            style: neuText(context, 14, color: context.neuMuted, height: 1.45),
          ),
          NeuFlatSegments<int>(
            key: const ValueKey('report-period'),
            semanticsLabel: 'Period',
            fontSize: 14,
            options: const [(30, 'Last 30 days'), (90, 'Last 90 days')],
            selected: days,
            onChanged: busy ? null : (int value) => _set(() => days = value),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Dimensions.ten,
            children: [
              _NeuReportStat(
                key: const ValueKey('report-stat-seizures'),
                value: '${summary.count}',
                label: summary.count == 1 ? 'seizure' : 'seizures',
              ),
              _NeuReportStat(value: '$rescue', label: 'rescue med'),
              _NeuReportStat(value: '$days', label: 'days'),
            ],
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimensions.twelve,
            children: [
              _NeuIncluded(
                included: true,
                text: 'Each seizure with time, length, type and triggers',
              ),
              _NeuIncluded(
                included: true,
                text: 'Rescue medication use and your notes',
              ),
              _NeuIncluded(
                included: false,
                text: 'Check-ins stay private and are left out',
              ),
            ],
          ),
          Text(
            'Choose a trusted recipient. Shared copies can be kept or forwarded and cannot be recalled by deleting your account.',
            style: neuText(context, 13, color: context.neuMuted, height: 1.45),
          ),
          if (widget.cycleAvailable)
            NeuSwitchRow(
              title: 'Include cycle data',
              subtitle:
                  'Adds recorded period dates, flow, symptoms and notes from this period to the PDF and a separate CSV. Off by default.',
              value: includeCycle,
              onChanged: busy
                  ? null
                  : (bool value) => _set(() => includeCycle = value),
            ),
          NeuActionPill(
            primary: true,
            label: busy ? 'Preparing…' : 'Share report',
            minHeight: 56,
            fontSize: 17,
            weight: FontWeight.w700,
            onPressed: busy ? null : _share,
          ),
        ],
      );
    }),
  );
}

class _NeuReportStat extends StatelessWidget {
  const _NeuReportStat({super.key, required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.four,
          vertical: Dimensions.twelve,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.four,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.5),
                style: neuText(
                  context,
                  26,
                  weight: FontWeight.w700,
                  height: 1,
                  tabular: true,
                ),
              ),
            ),
            Text(label, style: neuText(context, 12, color: context.neuMuted)),
          ],
        ),
      ),
    ),
  );
}

/// Board: a filled ink circle with ✓ for what goes in, an inset circle
/// with × for what stays out.
class _NeuIncluded extends StatelessWidget {
  const _NeuIncluded({required this.included, required this.text});
  final bool included;
  final String text;

  @override
  Widget build(BuildContext context) {
    final Widget glyph = SizedBox.square(
      dimension: Dimensions.twentyFour,
      child: Icon(
        included ? Icons.check : Icons.close,
        size: Dimensions.fourteen,
        color: included ? context.neuBg : context.neuFg,
      ),
    );
    return Semantics(
      label: included ? 'Included: $text' : 'Not included: $text',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimensions.twelve,
        children: [
          if (included)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.neuFg,
              ),
              child: glyph,
            )
          else
            NeuInset(circle: true, depth: 2, child: glyph),
          Expanded(
            child: Text(text, style: neuText(context, 14, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
