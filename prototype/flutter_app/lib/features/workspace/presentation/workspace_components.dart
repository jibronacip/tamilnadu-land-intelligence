import 'package:flutter/material.dart';

import '../../../data/demo_data.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';

class PageScroll extends StatelessWidget {
  const PageScroll({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width >= 980 ? 36 : 20,
            30,
            MediaQuery.sizeOf(context).width >= 980 ? 36 : 20,
            36),
        child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: child),
        ),
      );
}

class PageIntro extends StatelessWidget {
  const PageIntro(
      {required this.eyebrow, required this.title, required this.subtitle});
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final isTamil = Localizations.localeOf(context).languageCode == 'ta';
    final titleStyle = Theme.of(context).textTheme.headlineLarge?.copyWith(
          letterSpacing: isTamil ? 0 : -1.1,
          height: isTamil ? 1.3 : 1.12,
        );
    return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 12,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(eyebrow,
                style: TextStyle(
                    fontSize: isTamil ? 11 : 10,
                    letterSpacing: isTamil ? 0 : 1.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.forest)),
            const SizedBox(height: 8),
            Text(title, style: titleStyle),
            const SizedBox(height: 6),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          ]),
          OutlinedButton.icon(
            onPressed: () => showWorkspaceNotice(
                context, AppLocalizations.of(context).uploadNextStepNotice),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(AppLocalizations.of(context).addDocument),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.forest,
              side: const BorderSide(color: AppColors.line),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13)),
            ),
          ),
        ],
      );
  }
}


class PropertyHero extends StatelessWidget {
  const PropertyHero();

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.forestDark,
          borderRadius: BorderRadius.circular(25),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14104C3D),
                blurRadius: 24,
                offset: Offset(0, 10))
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: ContourPainter())),
          Padding(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxWidth < 540;
              const visual = LocatorVisual();
              final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(30)),
                        child: Text(AppLocalizations.of(context).activeCase,
                            style: TextStyle(
                                color: AppColors.lime,
                                fontSize: 9,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 8),
                      const Text('CASE · TN-00028',
                          style: TextStyle(
                              color: Color(0xFFB9D2C8),
                              fontSize: 10,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 19),
                    const Text(DemoData.caseName,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5)),
                    const SizedBox(height: 7),
                    const Row(children: [
                      Icon(Icons.location_on_outlined,
                          size: 15, color: Color(0xFFB9D2C8)),
                      SizedBox(width: 5),
                      Flexible(
                          child: Text(DemoData.location,
                              style: TextStyle(
                                  color: Color(0xFFB9D2C8), fontSize: 12))),
                    ]),
                    const SizedBox(height: 23),
                    Wrap(spacing: 28, runSpacing: 15, children: [
                      HeroDatum(
                        label: AppLocalizations.of(context).surveyNumber,
                        value: DemoData.surveyNumber,
                      ),
                      HeroDatum(
                        label: AppLocalizations.of(context).pattaReference,
                        value: DemoData.pattaNumber,
                      ),
                      HeroDatum(
                        label: AppLocalizations.of(context).recordedExtent,
                        value: DemoData.extent,
                      ),
                    ]),
                  ]);
              if (compact) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [details, const SizedBox(height: 22), visual]);
              }
              return Row(children: [
                Expanded(flex: 6, child: details),
                const SizedBox(width: 18),
                const Expanded(flex: 4, child: visual),
              ]);
            }),
          ),
        ]),
      );
}

class HeroDatum extends StatelessWidget {
  const HeroDatum({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isTamil = Localizations.localeOf(context).languageCode == 'ta';
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: const Color(0xFFB9D2C8),
                  fontSize: isTamil ? 10 : 8,
                  letterSpacing: isTamil ? 0 : 1.1,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
        ],
      );
  }
}

class LocatorVisual extends StatelessWidget {
  const LocatorVisual();

  @override
  Widget build(BuildContext context) => Container(
        height: 150,
        decoration: BoxDecoration(
            color: const Color(0xFF245F4F).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: LocatorGridPainter())),
          Align(
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: const [
                    BoxShadow(color: Color(0x44000000), blurRadius: 18)
                  ]),
              child: const Icon(Icons.location_searching_rounded,
                  color: AppColors.forestDark, size: 24),
            ),
          ),
          const Positioned(
              left: 12,
              bottom: 10,
              child: Text(AppLocalizations.of(context).parcelLocatorPreview,
                  style: TextStyle(
                      color: Color(0xFFD3E4DB),
                      fontSize: 8,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800))),
          const Positioned(
              right: 12,
              top: 10,
              child: Icon(Icons.north_rounded,
                  color: Color(0xFFD3E4DB), size: 15)),
        ]),
      );
}

class ContourPainter extends CustomPainter {
  const ContourPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 8; i++) {
      canvas.drawOval(
          Rect.fromLTWH(size.width * 0.58 - i * 16, -50 + i * 17,
              size.width * 0.62, size.height * 1.4),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LocatorGridPainter extends CustomPainter {
  const LocatorGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.09)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final road = Paint()
      ..color = Color(0xFFB6D0C4).withValues(alpha: 0.3)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(-10, size.height * 0.78)
      ..cubicTo(size.width * 0.25, size.height * 0.5,
          size.width * 0.55, size.height * 0.9, size.width + 10, size.height * 0.32);
    canvas.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class EvidenceMetrics extends StatelessWidget {
  const EvidenceMetrics();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final count = constraints.maxWidth > 760 ? 4 : 2;
          const gap = 12.0;
          final width =
              (constraints.maxWidth - gap * (count - 1)) / count;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            SizedBox(
                width: width,
                child: MetricCard(
                    value: '03',
                    label: AppLocalizations.of(context).documentsAdded,
                    icon: Icons.folder_copy_outlined,
                    tint: AppColors.blueSoft,
                    iconColor: AppColors.blue)),
            SizedBox(
                width: width,
                child: MetricCard(
                    value: '02',
                    label: AppLocalizations.of(context).fieldsToReview,
                    icon: Icons.fact_check_outlined,
                    tint: AppColors.amberSoft,
                    iconColor: Color(0xFFAD741C))),
            SizedBox(
                width: width,
                child: MetricCard(
                    value: '01',
                    label: AppLocalizations.of(context).missingEvidence,
                    icon: Icons.file_upload_outlined,
                    tint: AppColors.redSoft,
                    iconColor: AppColors.red)),
            SizedBox(
                width: width,
                child: MetricCard(
                    value: '03',
                    label: AppLocalizations.of(context).nextActions,
                    icon: Icons.route_outlined,
                    tint: AppColors.mint,
                    iconColor: AppColors.forest)),
          ]);
        },
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard(
      {required this.value,
      required this.label,
      required this.icon,
      required this.tint,
      required this.iconColor});
  final String value;
  final String label;
  final IconData icon;
  final Color tint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: tint, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: iconColor)),
          const SizedBox(height: 13),
          Text(value,
              style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.8)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600)),
        ]),
      );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
        ],
      );
}

class Panel extends StatelessWidget {
  const Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: AppColors.line)),
        child: child,
      );
}

class PanelHeader extends StatelessWidget {
  const PanelHeader({required this.title, required this.trailing});
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink))),
        Text(trailing,
            style: const TextStyle(
                fontSize: 8,
                letterSpacing: 1,
                fontWeight: FontWeight.w900,
                color: AppColors.forest)),
      ]);
}

class DocumentsPanel extends StatelessWidget {
  const DocumentsPanel();

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PanelHeader(
              title: AppLocalizations.of(context).yourDocuments,
              trailing: AppLocalizations.of(context).threeAdded,
            ),
          const SizedBox(height: 10),
          for (var i = 0; i < 3; i++) ...[
            DocumentRow(document: DemoData.documents[i]),
            if (i != 2) const Divider(height: 1),
          ],
        ]),
      );
}

class DocumentRow extends StatelessWidget {
  const DocumentRow({required this.document});
  final DemoDocument document;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final needs = document.status == EvidenceStatus.needsReview;
    final tint = needs ? AppColors.amberSoft : AppColors.mint;
    final color = needs ? const Color(0xFFAD741C) : AppColors.forest;
    final icon = document.kind == 'SURVEY'
        ? Icons.map_outlined
        : Icons.description_outlined;
    final iconTile = Container(
      width: 42,
      height: 46,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _documentTitle(l10n, document.title),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _documentSubtitle(l10n, document.subtitle),
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    );
    final status = StatusPill(
      label: _documentStatus(l10n, document.statusLabel),
      tone: needs ? StatusTone.warning : StatusTone.success,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        iconTile,
                        const SizedBox(width: 12),
                        Expanded(child: details),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 54, top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: status,
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    iconTile,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                    const SizedBox(width: 8),
                    status,
                  ],
                ),
        );
      },
    );
  }
}

enum StatusTone { success, warning, neutral, danger }

class StatusPill extends StatelessWidget {
  const StatusPill({required this.label, required this.tone});
  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      StatusTone.success => (AppColors.mint, AppColors.forest),
      StatusTone.warning => (AppColors.amberSoft, Color(0xFF956116)),
      StatusTone.danger => (AppColors.redSoft, AppColors.red),
      StatusTone.neutral => (AppColors.canvas, AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
          color: colors.$1, borderRadius: BorderRadius.circular(30)),
      child: Text(label,
          style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: colors.$2)),
    );
  }
}

class IssuesPanel extends StatelessWidget {
  const IssuesPanel();

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PanelHeader(
              title: AppLocalizations.of(context).needsYourAttention,
              trailing: AppLocalizations.of(context).twoItems,
            ),
          const SizedBox(height: 15),
          for (var i = 0; i < DemoData.issues.length; i++) ...[
            IssueRow(
                title: _issueTitle(AppLocalizations.of(context), i),
                detail: _issueDetail(AppLocalizations.of(context), i),
                warning: i == 0),
            if (i != DemoData.issues.length - 1)
              const Divider(height: 22),
          ],
        ]),
      );
}

class IssueRow extends StatelessWidget {
  const IssueRow(
      {required this.title, required this.detail, required this.warning});
  final String title;
  final String detail;
  final bool warning;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
              warning
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
              size: 19,
              color: warning ? const Color(0xFFAD741C) : AppColors.blue),
          const SizedBox(width: 10),
          Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink)),
            const SizedBox(height: 5),
            Text(detail,
                style: const TextStyle(
                    fontSize: 11, height: 1.45, color: AppColors.muted)),
          ])),
        ],
      );
}

class ActionPreview extends StatelessWidget {
  const ActionPreview();

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PanelHeader(
              title: AppLocalizations.of(context).yourNextSteps,
              trailing: AppLocalizations.of(context).viewActionPlan,
            ),
          const SizedBox(height: 13),
          for (var i = 0; i < DemoData.actions.length; i++) ...[
            Row(children: [
              Container(
                  width: 25,
                  height: 25,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(8)),
                  child: Text((i + 1).toString(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          color: AppColors.forest))),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_actionTitle(AppLocalizations.of(context), i),
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(height: 3),
                    Text(_actionDetail(AppLocalizations.of(context), i),
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.muted)),
                  ])),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.muted, size: 19),
            ]),
            if (i != DemoData.actions.length - 1)
              const Padding(
                  padding: EdgeInsets.only(left: 36, top: 10, bottom: 10),
                  child: Divider(height: 1)),
          ],
        ]),
      );
}

class Disclaimer extends StatelessWidget {
  const Disclaimer();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 17,
              color: AppColors.blue,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                AppLocalizations.of(context).demoDisclaimer,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.45,
                  color: Color(0xFF45657D),
                ),
              ),
            ),
          ],
        ),
      );
}

class ComparisonLine extends StatelessWidget {
  const ComparisonLine(
      {required this.source,
      required this.value,
      required this.status,
      required this.tone});
  final String source;
  final String value;
  final String status;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            flex: 3,
            child: Text(source,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600))),
        Expanded(
            flex: 5,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700))),
        StatusPill(label: status, tone: tone),
      ]);
}


class ActionDetail extends StatelessWidget {
  const ActionDetail(
      {required this.index,
      required this.title,
      required this.detail,
      required this.owner});
  final int index;
  final String title;
  final String detail;
  final String owner;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(11)),
              child: Text('$index',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.forest))),
          const SizedBox(width: 13),
          Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink)),
            const SizedBox(height: 5),
            Text(detail,
                style: const TextStyle(
                    fontSize: 11, height: 1.45, color: AppColors.muted)),
            const SizedBox(height: 7),
            Text(owner.toUpperCase(),
                style: const TextStyle(
                    fontSize: 8,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                    color: AppColors.forest)),
          ])),
          const Icon(Icons.radio_button_unchecked_rounded,
              color: AppColors.muted, size: 20),
        ],
      );
}

void showWorkspaceNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}


String _documentTitle(AppLocalizations l10n, String title) => switch (title) {
      'Patta & Chitta' => l10n.pattaChitta,
      'FMB sketch' => l10n.fmbSketch,
      'Registered sale deed' => l10n.registeredDeed,
      'Encumbrance Certificate' => l10n.encumbranceCertificate,
      _ => title,
    };

String _documentSubtitle(AppLocalizations l10n, String subtitle) {
  if (subtitle.startsWith('Revenue record')) {
    return '${l10n.revenueRecord} · ${l10n.uploadedOnDec2}';
  }
  if (subtitle.startsWith('Survey record')) {
    return '${l10n.surveyRecord} · ${l10n.uploadedOnDec2}';
  }
  if (subtitle.startsWith('Registration record')) {
    return '${l10n.registrationRecord} · ${l10n.uploadedOnDec1}';
  }
  if (subtitle.startsWith('Registration search')) {
    return l10n.registrationSearchNotUploaded;
  }
  return subtitle;
}

String _documentStatus(AppLocalizations l10n, String status) => switch (status) {
      'Reviewed' => l10n.reviewed,
      'Check extent' => l10n.checkExtent,
      'Add document' => l10n.addDocumentStatus,
      _ => status,
    };

String _issueTitle(AppLocalizations l10n, int index) => switch (index) {
      0 => l10n.extentNeedsCloserLook,
      _ => l10n.ecScopeUnavailable,
    };

String _issueDetail(AppLocalizations l10n, int index) => switch (index) {
      0 => l10n.extentMismatchDetail,
      _ => l10n.ecMissingDetail,
    };

String _actionTitle(AppLocalizations l10n, int index) => switch (index) {
      0 => l10n.confirmFmbExtent,
      1 => l10n.addEcPeriod,
      _ => l10n.askSurveyor,
    };

String _actionDetail(AppLocalizations l10n, int index) => switch (index) {
      0 => l10n.reviewHighlightedField,
      1 => l10n.chooseSroPeriod,
      _ => l10n.qualifiedReview,
    };
