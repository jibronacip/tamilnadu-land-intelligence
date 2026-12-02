import 'package:flutter/material.dart';

import 'data/demo_data.dart';
import 'theme/app_theme.dart';

void main() => runApp(const LandIntelligenceApp());

class LandIntelligenceApp extends StatelessWidget {
  const LandIntelligenceApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Nilam · Land Intelligence',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const WorkspaceShell(),
      );
}

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _destinations = [
  _Destination('Overview', Icons.grid_view_rounded),
  _Destination('Documents', Icons.folder_open_rounded),
  _Destination('Evidence', Icons.account_tree_outlined),
  _Destination('Action plan', Icons.checklist_rounded),
];

class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({super.key});

  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  int selectedIndex = 0;

  Widget get page => switch (selectedIndex) {
        0 => const OverviewPage(),
        1 => const DocumentsPage(),
        2 => const EvidencePage(),
        _ => const ActionPlanPage(),
      };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 980;
      return Scaffold(
        body: SafeArea(
          child: Row(children: [
            if (wide)
              _SideNavigation(
                selectedIndex: selectedIndex,
                onSelect: (value) => setState(() => selectedIndex = value),
              ),
            Expanded(
              child: Column(children: [
                _TopBar(wide: wide),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(selectedIndex),
                      child: page,
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                height: 72,
                selectedIndex: selectedIndex,
                onDestinationSelected: (value) =>
                    setState(() => selectedIndex = value),
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.mint,
                destinations: const [
                  NavigationDestination(
                      icon: Icon(Icons.grid_view_rounded), label: 'Overview'),
                  NavigationDestination(
                      icon: Icon(Icons.folder_open_rounded), label: 'Files'),
                  NavigationDestination(
                      icon: Icon(Icons.account_tree_outlined),
                      label: 'Evidence'),
                  NavigationDestination(
                      icon: Icon(Icons.checklist_rounded), label: 'Actions'),
                ],
              ),
      );
    });
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation(
      {required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 20, 34),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.landscape_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 11),
              const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NILAM',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                            color: AppColors.ink)),
                    Text('LAND INTELLIGENCE',
                        style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted)),
                  ]),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 16, 12),
            child: Text('WORKSPACE',
                style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted)),
          ),
          for (var i = 0; i < _destinations.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: selectedIndex == i
                    ? AppColors.mint
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(13),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 13),
                    child: Row(children: [
                      Icon(_destinations[i].icon,
                          size: 19,
                          color: selectedIndex == i
                              ? AppColors.forest
                              : AppColors.muted),
                      const SizedBox(width: 12),
                      Text(_destinations[i].label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selectedIndex == i
                                  ? AppColors.forestDark
                                  : AppColors.muted)),
                      if (selectedIndex == i) ...[
                        const Spacer(),
                        Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                                color: AppColors.forest,
                                shape: BoxShape.circle)),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(16)),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined,
                      color: AppColors.forest, size: 20),
                  SizedBox(height: 9),
                  Text('Evidence first.',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          fontSize: 13)),
                  SizedBox(height: 4),
                  Text(
                      'Your records stay organised. This platform does not certify property title.',
                      style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: AppColors.muted)),
                ]),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 20),
      decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(children: [
        if (!wide) ...[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.landscape_rounded,
                color: Colors.white, size: 19),
          ),
          const SizedBox(width: 9),
          const Text('NILAM',
              style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink)),
        ] else
          const Text('Property workspace',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(30)),
          child: const Row(children: [
            Icon(Icons.science_outlined,
                size: 15, color: AppColors.forest),
            SizedBox(width: 6),
            Text('DEMO DATA',
                style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                    color: AppColors.forest)),
          ]),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Prototype profile. Account features are not connected.'))),
          tooltip: 'Profile',
          style: IconButton.styleFrom(backgroundColor: AppColors.canvas),
          icon: const Icon(Icons.person_outline_rounded,
              color: AppColors.ink, size: 19),
        ),
      ]),
    );
  }
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.child});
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

class _PageIntro extends StatelessWidget {
  const _PageIntro(
      {required this.eyebrow, required this.title, required this.subtitle});
  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 12,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(eyebrow,
                style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.forest)),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          ]),
          OutlinedButton.icon(
            onPressed: () => _notice(
                context, 'Document upload will be connected in the next step.'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add documents'),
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

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) => _PageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PageIntro(
                eyebrow: 'YOUR PROPERTY CASE',
                title: 'Good morning.',
                subtitle:
                    'Here is the latest view of your property records.'),
            const SizedBox(height: 22),
            const _PropertyHero(),
            const SizedBox(height: 22),
            const _SectionHeading(
                title: 'Evidence at a glance',
                subtitle: 'What has been added to this case'),
            const SizedBox(height: 12),
            const _EvidenceMetrics(),
            const SizedBox(height: 24),
            LayoutBuilder(builder: (context, constraints) {
              final split = constraints.maxWidth >= 820;
              if (split) {
                return const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 11, child: _DocumentsPanel()),
                      SizedBox(width: 16),
                      Expanded(flex: 9, child: _IssuesPanel()),
                    ]);
              }
              return const Column(children: [
                _DocumentsPanel(),
                SizedBox(height: 16),
                _IssuesPanel()
              ]);
            }),
            const SizedBox(height: 24),
            const _ActionPreview(),
            const SizedBox(height: 20),
            const _Disclaimer(),
          ],
        ),
      );
}

class _PropertyHero extends StatelessWidget {
  const _PropertyHero();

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
          const Positioned.fill(child: CustomPaint(painter: _ContourPainter())),
          Padding(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxWidth < 540;
              const visual = _LocatorVisual();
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
                        child: const Text('ACTIVE CASE',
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
                    const Wrap(spacing: 28, runSpacing: 15, children: [
                      _HeroDatum(
                          label: 'SURVEY NUMBER',
                          value: DemoData.surveyNumber),
                      _HeroDatum(
                          label: 'PATTA REFERENCE',
                          value: DemoData.pattaNumber),
                      _HeroDatum(
                          label: 'RECORDED EXTENT', value: DemoData.extent),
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

class _HeroDatum extends StatelessWidget {
  const _HeroDatum({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Color(0xFFB9D2C8),
                  fontSize: 8,
                  letterSpacing: 1.1,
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

class _LocatorVisual extends StatelessWidget {
  const _LocatorVisual();

  @override
  Widget build(BuildContext context) => Container(
        height: 150,
        decoration: BoxDecoration(
            color: const Color(0xFF245F4F).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: _LocatorGridPainter())),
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
              child: Text('PARCEL LOCATOR PREVIEW',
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

class _ContourPainter extends CustomPainter {
  const _ContourPainter();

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

class _LocatorGridPainter extends CustomPainter {
  const _LocatorGridPainter();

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
      ..color = const Color(0xFFB6D0C4).withValues(alpha: 0.3)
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

class _EvidenceMetrics extends StatelessWidget {
  const _EvidenceMetrics();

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
                child: const _MetricCard(
                    value: '03',
                    label: 'Documents added',
                    icon: Icons.folder_copy_outlined,
                    tint: AppColors.blueSoft,
                    iconColor: AppColors.blue)),
            SizedBox(
                width: width,
                child: const _MetricCard(
                    value: '02',
                    label: 'Fields to review',
                    icon: Icons.fact_check_outlined,
                    tint: AppColors.amberSoft,
                    iconColor: Color(0xFFAD741C))),
            SizedBox(
                width: width,
                child: const _MetricCard(
                    value: '01',
                    label: 'Missing evidence',
                    icon: Icons.file_upload_outlined,
                    tint: AppColors.redSoft,
                    iconColor: AppColors.red)),
            SizedBox(
                width: width,
                child: const _MetricCard(
                    value: '03',
                    label: 'Next actions',
                    icon: Icons.route_outlined,
                    tint: AppColors.mint,
                    iconColor: AppColors.forest)),
          ]);
        },
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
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

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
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

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.title, required this.trailing});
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

class _DocumentsPanel extends StatelessWidget {
  const _DocumentsPanel();

  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PanelHeader(title: 'Your documents', trailing: '03 ADDED'),
          const SizedBox(height: 10),
          for (var i = 0; i < 3; i++) ...[
            _DocumentRow(document: DemoData.documents[i]),
            if (i != 2) const Divider(height: 1),
          ],
        ]),
      );
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.document});
  final DemoDocument document;

  @override
  Widget build(BuildContext context) {
    final needs = document.status == EvidenceStatus.needsReview;
    final tint = needs ? AppColors.amberSoft : AppColors.mint;
    final color = needs ? const Color(0xFFAD741C) : AppColors.forest;
    final icon = document.kind == 'SURVEY'
        ? Icons.map_outlined
        : Icons.description_outlined;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(
            width: 42,
            height: 46,
            decoration: BoxDecoration(
                color: tint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(document.title,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.ink)),
          const SizedBox(height: 4),
          Text(document.subtitle,
              style:
                  const TextStyle(fontSize: 10, color: AppColors.muted)),
        ])),
        const SizedBox(width: 8),
        _StatusPill(
            label: document.statusLabel,
            tone: needs ? _StatusTone.warning : _StatusTone.success),
      ]),
    );
  }
}

enum _StatusTone { success, warning, neutral, danger }

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.tone});
  final String label;
  final _StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      _StatusTone.success => (AppColors.mint, AppColors.forest),
      _StatusTone.warning => (AppColors.amberSoft, Color(0xFF956116)),
      _StatusTone.danger => (AppColors.redSoft, AppColors.red),
      _StatusTone.neutral => (AppColors.canvas, AppColors.muted),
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

class _IssuesPanel extends StatelessWidget {
  const _IssuesPanel();

  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PanelHeader(
              title: 'Needs your attention', trailing: '02 ITEMS'),
          const SizedBox(height: 15),
          for (var i = 0; i < DemoData.issues.length; i++) ...[
            _IssueRow(
                title: DemoData.issues[i].title,
                detail: DemoData.issues[i].detail,
                warning: i == 0),
            if (i != DemoData.issues.length - 1)
              const Divider(height: 22),
          ],
        ]),
      );
}

class _IssueRow extends StatelessWidget {
  const _IssueRow(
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

class _ActionPreview extends StatelessWidget {
  const _ActionPreview();

  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PanelHeader(
              title: 'Your next steps', trailing: 'VIEW ACTION PLAN'),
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
                    Text(DemoData.actions[i].title,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(height: 3),
                    Text(DemoData.actions[i].detail,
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

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.blueSoft,
            borderRadius: BorderRadius.circular(15)),
        child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 17, color: AppColors.blue),
              SizedBox(width: 9),
              Expanded(
                  child: Text(
                      'This is a synthetic demonstration. Uploaded or extracted records are not official verification. The workspace does not certify title, ownership or legal status.',
                      style: TextStyle(
                          fontSize: 10,
                          height: 1.45,
                          color: Color(0xFF45657D)))),
            ]),
      );
}

class DocumentsPage extends StatelessWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context) => _PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PageIntro(
              eyebrow: 'CASE FILES',
              title: 'Documents',
              subtitle:
                  'Keep every record organised and review extracted details.'),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: AppColors.forestDark,
                borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Build your evidence file',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    SizedBox(height: 6),
                    Text(
                        'Add a clear scan or PDF. You can continue with partial records.',
                        style: TextStyle(
                            color: Color(0xFFB9D2C8), fontSize: 12)),
                  ])),
              IconButton.filled(
                  onPressed: () =>
                      _notice(context, 'Upload flow is planned next.'),
                  style: IconButton.styleFrom(
                      backgroundColor: AppColors.lime,
                      foregroundColor: AppColors.forestDark),
                  icon: const Icon(Icons.add_rounded)),
            ]),
          ),
          const SizedBox(height: 20),
          const _SectionHeading(
              title: 'Uploaded records',
              subtitle: 'Synthetic sample documents for this prototype'),
          const SizedBox(height: 12),
          _Panel(
              child: Column(children: [
            for (var i = 0; i < DemoData.documents.length; i++) ...[
              _DocumentRow(document: DemoData.documents[i]),
              if (i != DemoData.documents.length - 1)
                const Divider(height: 1),
            ],
          ])),
          const SizedBox(height: 18),
          const _Disclaimer(),
        ]),
      );
}

class EvidencePage extends StatelessWidget {
  const EvidencePage({super.key});

  @override
  Widget build(BuildContext context) => _PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PageIntro(
              eyebrow: 'RECORD COMPARISON',
              title: 'Evidence review',
              subtitle:
                  'Compare what each source records. Keep differences visible.'),
          const SizedBox(height: 22),
          const _EvidenceMetrics(),
          const SizedBox(height: 20),
          _Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const _PanelHeader(
                    title: 'Extent comparison', trailing: 'NEEDS REVIEW'),
                const SizedBox(height: 17),
                const _ComparisonLine(
                    source: 'Registered deed',
                    value: '1,200 sq. ft.',
                    status: 'Extracted',
                    tone: _StatusTone.success),
                const Divider(height: 22),
                const _ComparisonLine(
                    source: 'FMB sketch',
                    value: 'Extent field needs confirmation',
                    status: 'Review',
                    tone: _StatusTone.warning),
                const Divider(height: 22),
                const _ComparisonLine(
                    source: 'Patta / Chitta',
                    value: 'Not compared in this sample',
                    status: 'Pending',
                    tone: _StatusTone.neutral),
                const SizedBox(height: 15),
                Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(13)),
                    child: const Text(
                        'The platform has not established whether these values refer to the same parcel or whether a subdivision or later event explains the difference.',
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.5,
                            color: Color(0xFF79531B)))),
              ])),
          const SizedBox(height: 16),
          const _IssuesPanel(),
          const SizedBox(height: 18),
          const _Disclaimer(),
        ]),
      );
}

class _ComparisonLine extends StatelessWidget {
  const _ComparisonLine(
      {required this.source,
      required this.value,
      required this.status,
      required this.tone});
  final String source;
  final String value;
  final String status;
  final _StatusTone tone;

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
        _StatusPill(label: status, tone: tone),
      ]);
}

class ActionPlanPage extends StatelessWidget {
  const ActionPlanPage({super.key});

  @override
  Widget build(BuildContext context) => _PageScroll(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _PageIntro(
              eyebrow: 'GUIDED NEXT STEPS',
              title: 'Action plan',
              subtitle:
                  'A practical list of what to check next and why.'),
          const SizedBox(height: 22),
          _Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const _PanelHeader(
                    title: 'Recommended sequence', trailing: '03 ACTIONS'),
                const SizedBox(height: 18),
                for (var i = 0; i < DemoData.actions.length; i++) ...[
                  _ActionDetail(
                      index: i + 1,
                      title: DemoData.actions[i].title,
                      detail: DemoData.actions[i].detail,
                      owner: DemoData.actions[i].owner),
                  if (i != DemoData.actions.length - 1)
                    const Padding(
                        padding: EdgeInsets.only(left: 15, top: 12, bottom: 12),
                        child: Divider(height: 1)),
                ],
              ])),
          const SizedBox(height: 18),
          const _Disclaimer(),
        ]),
      );
}

class _ActionDetail extends StatelessWidget {
  const _ActionDetail(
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

void _notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}
