import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/notification_item.dart';
import '../../config/theme.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/user_provider.dart';
import 'widgets/apply_sheet.dart';

class NotificationDetailScreen extends StatelessWidget {
  final NotificationItem notification;

  const NotificationDetailScreen({super.key, required this.notification});

  @override
  Widget build(BuildContext context) {
    final ad = notification.actionData;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // App bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: notification.color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      notification.typeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: notification.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Emoji + Title
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: notification.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(notification.icon,
                              color: notification.color, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notification.title,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('MMM d, yyyy \u2022 h:mm a')
                                    .format(notification.sentAt),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Full message
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        notification.message,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Action data details
                    if (ad.isNotEmpty) ...[
                      ..._buildActionDetails(ad),
                      const SizedBox(height: 24),
                    ],

                    // Type-specific action buttons
                    ..._buildActionButtons(context, ad),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActionDetails(Map<String, dynamic> ad) {
    final details = <Widget>[];

    if (ad['company'] != null) {
      details.add(_DetailChip(
          icon: Icons.business, label: 'Company', value: '${ad['company']}'));
    }
    if (ad['role'] != null) {
      details.add(_DetailChip(
          icon: Icons.work_outline, label: 'Role', value: '${ad['role']}'));
    }
    if (ad['match_pct'] != null) {
      details.add(_DetailChip(
          icon: Icons.analytics,
          label: 'Match',
          value: '${ad['match_pct']}%',
          valueColor: MassarTheme.secondaryColor));
    }
    if (ad['salary_range'] != null) {
      details.add(_DetailChip(
          icon: Icons.payments_outlined,
          label: 'Salary',
          value: '${ad['salary_range']}'));
    }
    if (ad['location'] != null) {
      details.add(_DetailChip(
          icon: Icons.location_on_outlined,
          label: 'Location',
          value: '${ad['location']}'));
    }
    if (ad['skill'] != null) {
      details.add(_DetailChip(
          icon: Icons.code, label: 'Skill', value: '${ad['skill']}'));
    }
    if (ad['trend_pct'] != null) {
      details.add(_DetailChip(
          icon: Icons.trending_up,
          label: 'Trending',
          value: '+${ad['trend_pct']}%',
          valueColor: MassarTheme.secondaryColor));
    }
    if (ad['days_since_commit'] != null) {
      details.add(_DetailChip(
          icon: Icons.schedule,
          label: 'Days inactive',
          value: '${ad['days_since_commit']}',
          valueColor: const Color(0xFFFF6B6B)));
    }
    if (ad['deadline'] != null) {
      details.add(_DetailChip(
          icon: Icons.event,
          label: 'Deadline',
          value: '${ad['deadline']}',
          valueColor: const Color(0xFFFF9F43)));
    }
    if (ad['name'] != null && notification.type == 'hackathon') {
      details.add(_DetailChip(
          icon: Icons.emoji_events, label: 'Event', value: '${ad['name']}'));
    }

    if (details.isEmpty) return [];

    return [
      Wrap(spacing: 8, runSpacing: 8, children: details),
    ];
  }

  List<Widget> _buildActionButtons(
      BuildContext context, Map<String, dynamic> ad) {
    final buttons = <Widget>[];

    switch (notification.type) {
      case 'job_match':
      case 'emerging_opportunity':
        if (ad['url'] != null) {
          buttons.add(_ActionBtn(
            label: 'View Job',
            icon: Icons.open_in_new,
            color: MassarTheme.primaryColor,
            onTap: () => _launchUrl('${ad['url']}'),
          ));
        }
        buttons.add(_ActionBtn(
          label: 'Apply via Agent',
          icon: Icons.rocket_launch_rounded,
          color: MassarTheme.secondaryColor,
          isPrimary: true,
          onTap: () {
            final company = '${ad['company'] ?? 'Company'}';
            final role = '${ad['role'] ?? 'Position'}';
            final matches = context.read<JobsProvider>().acceptedJobs
                .where((j) =>
                    j.company == company &&
                    j.cleanTitle.toLowerCase().contains(role.toLowerCase()));
            final jobId = ad['job_id']?.toString() ??
                (matches.isEmpty ? null : matches.first.id);
            ApplySheet.show(
              context,
              type: ApplyType.agentApply,
              company: company,
              role: role,
              jobId: jobId,
              userId: context.read<UserProvider>().userId,
            );
          },
        ));
        break;

      case 'skill_alert':
        final resources = ad['resources'] as List<dynamic>?;
        if (resources != null && resources.isNotEmpty) {
          buttons.add(_ActionBtn(
            label: 'Start Learning',
            icon: Icons.play_circle_outline,
            color: const Color(0xFFFF6B6B),
            onTap: () => _launchUrl(resources.first.toString()),
          ));
        }
        buttons.add(_ActionBtn(
          label: 'Add to My Skills',
          icon: Icons.add_circle_outline,
          color: MassarTheme.secondaryColor,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    Text('${ad['skill'] ?? 'Skill'} added to your profile!'),
                backgroundColor: MassarTheme.secondaryColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
        ));
        break;

      case 'github_nudge':
        buttons.add(_ActionBtn(
          label: 'Open GitHub',
          icon: Icons.code,
          color: const Color(0xFF00D9A6),
          isPrimary: true,
          onTap: () => _launchUrl('https://github.com'),
        ));
        break;

      case 'company_signal':
        if (ad['url'] != null) {
          buttons.add(_ActionBtn(
            label: 'View Positions',
            icon: Icons.work_outline,
            color: MassarTheme.primaryColor,
            onTap: () => _launchUrl('${ad['url']}'),
          ));
        }
        buttons.add(_ActionBtn(
          label: 'Follow Company',
          icon: Icons.bookmark_add_outlined,
          color: const Color(0xFFFFD93D),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    Text('Now following ${ad['company'] ?? 'company'}!'),
                backgroundColor: const Color(0xFFFFD93D),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
        ));
        break;

      case 'hackathon':
        buttons.add(_ActionBtn(
          label: 'Open Registration',
          icon: Icons.emoji_events,
          color: const Color(0xFFFF9F43),
          isPrimary: true,
          onTap: () {
            final url = ad['url']?.toString();
            if (url != null && url.isNotEmpty) {
              _launchUrl(url);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('No registration link provided.'),
                  backgroundColor: const Color(0xFFFF9F43),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }
          },
        ));
        if (ad['url'] != null) {
          buttons.add(_ActionBtn(
            label: 'Event Details',
            icon: Icons.open_in_new,
            color: Colors.grey.shade400,
            onTap: () => _launchUrl('${ad['url']}'),
          ));
        }
        break;

      case 'network_nudge':
        if (ad['linkedin_url'] != null) {
          buttons.add(_ActionBtn(
            label: 'View Profile',
            icon: Icons.person_outline,
            color: const Color(0xFF54A0FF),
            onTap: () => _launchUrl('${ad['linkedin_url']}'),
          ));
        }
        buttons.add(_ActionBtn(
          label: 'Send Message',
          icon: Icons.message_outlined,
          color: MassarTheme.primaryColor,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'Message sent to ${ad['person'] ?? 'contact'}!'),
                backgroundColor: MassarTheme.primaryColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
        ));
        break;

      case 'linkedin_engagement':
        if (ad['linkedin_url'] != null) {
          buttons.add(_ActionBtn(
            label: 'Open Post',
            icon: Icons.open_in_new,
            color: const Color(0xFF5F27CD),
            onTap: () => _launchUrl('${ad['linkedin_url']}'),
          ));
        }
        buttons.add(_ActionBtn(
          label: 'Draft Smart Comment',
          icon: Icons.auto_awesome,
          color: MassarTheme.secondaryColor,
          isPrimary: true,
          onTap: () => ApplySheet.show(
            context,
            type: ApplyType.smartComment,
            company: '${ad['person'] ?? 'Contact'}',
            role: '${ad['post_topic'] ?? 'post'}',
            person: ad['person']?.toString(),
            postTopic: ad['post_topic']?.toString(),
            linkedInCompany: ad['company']?.toString(),
          ),
        ));
        break;

      case 'agent_checkin':
        buttons.add(_ActionBtn(
          label: "Let's Debrief",
          icon: Icons.chat_rounded,
          color: MassarTheme.primaryColor,
          isPrimary: true,
          onTap: () => context.go('/chat'),
        ));
        break;

      case 'goal_tracker':
        if (ad['current'] != null && ad['target'] != null) {
          final current = (ad['current'] as num).toDouble();
          final target = (ad['target'] as num).toDouble();
          buttons.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Progress',
                          style: TextStyle(
                              color: context.textSecondary, fontSize: 13)),
                      Text(
                        '${current.toInt()} / ${target.toInt()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: MassarTheme.secondaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: target > 0
                          ? (current / target).clamp(0.0, 1.0)
                          : 0,
                      backgroundColor: context.surfaceColor,
                      color: MassarTheme.secondaryColor,
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        buttons.add(_ActionBtn(
          label: 'Find More Jobs',
          icon: Icons.search,
          color: MassarTheme.primaryColor,
          onTap: () => context.go('/home'),
        ));
        break;
    }

    return buttons;
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _DetailChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailChip({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.textTertiary),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(fontSize: 12, color: context.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: valueColor ?? context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isPrimary;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor:
                isPrimary ? color : color.withOpacity(0.12),
            foregroundColor: isPrimary ? Colors.white : color,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }
}
