import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/user_provider.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JobsProvider>().loadJobs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final jobsProvider = context.watch<JobsProvider>();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Discover',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Swipe right to save, left to skip',
              style: TextStyle(fontSize: 13, color: context.textSecondary),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: jobsProvider.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MassarTheme.primaryColor,
                      ),
                    )
                  : jobsProvider.jobs.isEmpty
                      ? _EmptyState()
                      : _CardStack(
                          jobs: jobsProvider.jobs,
                          onSwipeRight: (job) => jobsProvider.swipeRight(job, userId: context.read<UserProvider>().userId),
                          onSwipeLeft: (job) => jobsProvider.swipeLeft(job, userId: context.read<UserProvider>().userId),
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
            child: Icon(Icons.favorite_outline_rounded,
                size: 28, color: context.textTertiary),
          ),
          const SizedBox(height: 16),
          Text(
            'No more jobs',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Check back later for new opportunities',
            style: TextStyle(fontSize: 13, color: context.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _CardStack extends StatefulWidget {
  final List<JobItem> jobs;
  final Function(JobItem) onSwipeRight;
  final Function(JobItem) onSwipeLeft;

  const _CardStack({
    required this.jobs,
    required this.onSwipeRight,
    required this.onSwipeLeft,
  });

  @override
  State<_CardStack> createState() => _CardStackState();
}

class _CardStackState extends State<_CardStack>
    with SingleTickerProviderStateMixin {
  double _dx = 0;
  double _dy = 0;

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _dx += details.delta.dx;
      _dy += details.delta.dy;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dx.abs() > 100) {
      final job = widget.jobs.first;
      if (_dx > 0) {
        widget.onSwipeRight(job);
      } else {
        widget.onSwipeLeft(job);
      }
    }
    setState(() {
      _dx = 0;
      _dy = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              // Background cards
              for (int i = (widget.jobs.length > 2 ? 2 : widget.jobs.length - 1);
                  i > 0;
                  i--)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1 - (i * 0.03),
                    child: Transform.translate(
                      offset: Offset(0, i * 8.0),
                      child: _JobCard(job: widget.jobs[i], isTop: false),
                    ),
                  ),
                ),
              // Top card (draggable)
              if (widget.jobs.isNotEmpty)
                Positioned.fill(
                  child: GestureDetector(
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: Transform.translate(
                      offset: Offset(_dx, _dy * 0.3),
                      child: Transform.rotate(
                        angle: _dx * 0.001,
                        child: Stack(
                          children: [
                            _JobCard(job: widget.jobs.first, isTop: true),
                            // SAVE label
                            if (_dx > 30)
                              Positioned(
                                top: 24,
                                left: 24,
                                child: Transform.rotate(
                                  angle: -0.2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: MassarTheme.secondaryColor,
                                          width: 2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'SAVE',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: MassarTheme.secondaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // SKIP label
                            if (_dx < -30)
                              Positioned(
                                top: 24,
                                right: 24,
                                child: Transform.rotate(
                                  angle: 0.2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: const Color(0xFFFF6B6B),
                                          width: 2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'SKIP',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFFF6B6B),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Action buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ActionButton(
              icon: Icons.close_rounded,
              color: const Color(0xFFFF6B6B),
              size: 52,
              onTap: () {
                if (widget.jobs.isNotEmpty) {
                  widget.onSwipeLeft(widget.jobs.first);
                }
              },
            ),
            const SizedBox(width: 32),
            _ActionButton(
              icon: Icons.favorite_rounded,
              color: MassarTheme.primaryColor,
              size: 60,
              filled: true,
              onTap: () {
                if (widget.jobs.isNotEmpty) {
                  widget.onSwipeRight(widget.jobs.first);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool filled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.size,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          shape: BoxShape.circle,
          border: filled ? null : Border.all(color: color.withAlpha(80), width: 2),
          boxShadow: filled
              ? [BoxShadow(color: color.withAlpha(60), blurRadius: 16, offset: const Offset(0, 4))]
              : null,
        ),
        child: Icon(icon, color: filled ? Colors.white : color, size: size * 0.45),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final JobItem job;
  final bool isTop;

  const _JobCard({required this.job, required this.isTop});

  @override
  Widget build(BuildContext context) {
    final skills = job.requiredSkills.take(5).toList();
    final prefs = job.preferences
        .where((p) => !p.toLowerCase().contains('compétence'))
        .take(3)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.dividerThin),
        boxShadow: isTop
            ? [
                BoxShadow(
                  color: Colors.black.withAlpha(15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Company row
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.business_rounded,
                    color: context.textTertiary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.company,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: 12, color: context.textTertiary),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            job.location,
                            style: TextStyle(
                                fontSize: 11, color: context.textTertiary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            job.cleanTitle,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: context.textPrimary,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          // Preferences
          if (prefs.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: prefs
                  .map((p) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(p,
                            style: TextStyle(
                                fontSize: 11, color: context.textSecondary)),
                      ))
                  .toList(),
            ),
          if (prefs.isNotEmpty) const SizedBox(height: 12),
          // Skills
          if (skills.isNotEmpty) ...[
            Text(
              'REQUIRED SKILLS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: context.textTertiary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skills
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: MassarTheme.primaryColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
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
            const SizedBox(height: 12),
          ],
          // Description
          Expanded(
            child: Text(
              job.description.replaceAll("À propos de l'offre d'emploi\n\n", ''),
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: context.textSecondary,
              ),
              overflow: TextOverflow.fade,
            ),
          ),
        ],
      ),
    );
  }
}
