import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/user_provider.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<UserProvider>().userId;
      if (userId != null) {
        context.read<JobsProvider>().loadMatchesForAcceptedJobs(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final jobsProvider = context.watch<JobsProvider>();
    final saved = jobsProvider.acceptedJobs;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Applications',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${saved.length} saved job${saved.length != 1 ? 's' : ''}',
              style: TextStyle(fontSize: 13, color: context.textSecondary),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: saved.isEmpty
                  ? _EmptyState()
                  : ListView.separated(
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final job = saved[index];
                        return _JobTile(job: job);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: context.surfaceColor,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.description_outlined,
                size: 28, color: context.textTertiary),
          ),
          const SizedBox(height: 16),
          Text(
            'No saved jobs yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Swipe right on jobs to save them here',
            style: TextStyle(fontSize: 13, color: context.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  final JobItem job;

  const _JobTile({required this.job});

  @override
  Widget build(BuildContext context) {
    final jobsProvider = context.watch<JobsProvider>();
    final applied = jobsProvider.appliedJobIds.contains(job.id);
    final match = jobsProvider.getMatchForJob(job.id);
    final loading = jobsProvider.isMatchLoading(job.id);

    final matchPct = match?.matchPct ?? 0;
    final color = matchPct >= 70
        ? MassarTheme.secondaryColor
        : matchPct >= 40
            ? const Color(0xFFFFA726)
            : const Color(0xFFFF6B6B);

    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _JobDetailSheet(job: job),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.business_rounded,
                      color: context.textTertiary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.cleanTitle,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        job.company,
                        style: TextStyle(
                            fontSize: 12, color: context.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (applied)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: MassarTheme.secondaryColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Applied ✓',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: MassarTheme.secondaryColor,
                      ),
                    ),
                  )
                else if (loading)
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.textTertiary,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$matchPct%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 20, color: context.textTertiary),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: MassarTheme.primaryColor.withAlpha(18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: MassarTheme.primaryColor.withAlpha(40), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 13, color: MassarTheme.primaryColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Your CV was tailored to this offer — your chances just got better.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: MassarTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobDetailSheet extends StatefulWidget {
  final JobItem job;

  const _JobDetailSheet({required this.job});

  @override
  State<_JobDetailSheet> createState() => _JobDetailSheetState();
}

class _JobDetailSheetState extends State<_JobDetailSheet> {
  bool _applying = false;

  Future<void> _apply() async {
    final userId = context.read<UserProvider>().userId;
    if (userId == null) return;

    setState(() => _applying = true);
    final result = await context.read<JobsProvider>().applyToJobAsync(userId, widget.job.id);
    if (mounted) {
      setState(() => _applying = false);
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Application failed. Please try again.'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobsProvider = context.watch<JobsProvider>();
    final applied = jobsProvider.appliedJobIds.contains(widget.job.id);
    final match = jobsProvider.getMatchForJob(widget.job.id);
    final cv = jobsProvider.getCVForJob(widget.job.id);
    final loading = jobsProvider.isMatchLoading(widget.job.id);

    final matchPct = match?.matchPct ?? 0;
    final color = matchPct >= 70
        ? MassarTheme.secondaryColor
        : matchPct >= 40
            ? const Color(0xFFFFA726)
            : const Color(0xFFFF6B6B);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: context.scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.textTertiary.withAlpha(60),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.job.cleanTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.job.company,
                        style: TextStyle(
                            fontSize: 12, color: context.textSecondary),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close,
                        size: 16, color: context.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.dividerThin),
          Expanded(
            child: applied
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: MassarTheme.secondaryColor.withAlpha(25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded,
                              size: 32, color: MassarTheme.secondaryColor),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Application sent',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your agent submitted to ${widget.job.company}',
                          style: TextStyle(
                              fontSize: 13, color: context.textSecondary),
                        ),
                      ],
                    ),
                  )
                : loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: MassarTheme.primaryColor,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: MassarTheme.primaryColor.withAlpha(18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: MassarTheme.primaryColor.withAlpha(50)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.auto_awesome_rounded,
                                      size: 18, color: MassarTheme.primaryColor),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Your CV has been tailored to match this offer — your chances of getting noticed are significantly higher.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: MassarTheme.primaryColor,
                                        fontWeight: FontWeight.w500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (match != null)
                              _MatchCard(match: match, color: color),
                            const SizedBox(height: 14),

                            if (cv != null) ...[
                              _Section(title: 'Professional Summary', content: cv.summary),
                              const SizedBox(height: 12),
                              _Section(title: 'Why You\'re a Fit', content: cv.whyFit),
                              const SizedBox(height: 12),
                              if (cv.skillsMatch.isNotEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: context.cardColor,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'HIGHLIGHTED SKILLS',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.5,
                                          color: context.textTertiary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: cv.skillsMatch
                                            .map((s) => Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 10, vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: MassarTheme.primaryColor
                                                        .withAlpha(20),
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Text(s,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w500,
                                                        color: MassarTheme.primaryColor,
                                                      )),
                                                ))
                                            .toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 12),
                              _Section(
                                  title: 'Experience Highlights',
                                  content: cv.experience),
                            ],
                            const SizedBox(height: 20),

                            GestureDetector(
                              onTap: _applying ? null : _apply,
                              child: Container(
                                width: double.infinity,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: MassarTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: _applying
                                      ? [
                                          const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'Agent is applying...',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ]
                                      : [
                                          const Icon(Icons.send_rounded,
                                              color: Colors.white, size: 18),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'Apply with this CV',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final JobMatchData match;
  final Color color;

  const _MatchCard({required this.match, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: CustomPaint(
                  painter: _CirclePainter(
                    pct: match.matchPct / 100,
                    color: color,
                    bg: context.surfaceColor,
                  ),
                  child: Center(
                    child: Text(
                      '${match.matchPct}%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Match Analysis',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      match.matchPct >= 70
                          ? 'Great match for your profile!'
                          : match.matchPct >= 40
                              ? 'Decent match — some gaps to fill'
                              : 'Consider upskilling first',
                      style: TextStyle(
                          fontSize: 12, color: context.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (match.matchingSkills.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('MATCHING SKILLS',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: context.textTertiary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: match.matchingSkills
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: MassarTheme.secondaryColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_outline,
                                size: 12,
                                color: MassarTheme.secondaryColor),
                            const SizedBox(width: 4),
                            Text(s,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: MassarTheme.secondaryColor)),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ],
          if (match.missingSkills.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('SKILLS TO DEVELOP',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: context.textTertiary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: match.missingSkills
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFA726).withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_circle_outline,
                                size: 12, color: Color(0xFFFFA726)),
                            const SizedBox(width: 4),
                            Text(s,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFFFA726))),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _CirclePainter extends CustomPainter {
  final double pct;
  final Color color;
  final Color bg;

  _CirclePainter({required this.pct, required this.color, required this.bg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    const stroke = 5.0;
    canvas.drawCircle(center, radius,
        Paint()..color = bg..style = PaintingStyle.stroke..strokeWidth = stroke);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * pct,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CirclePainter old) =>
      old.pct != pct || old.color != color;
}

class _Section extends StatelessWidget {
  final String title;
  final String content;

  const _Section({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: context.textTertiary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
