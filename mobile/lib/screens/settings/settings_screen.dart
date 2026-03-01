import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/settings_provider.dart';
import '../../l10n/app_strings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _notifTypes = <(String, String, IconData, Color)>[
    ('job_match', 'job_match', Icons.work_outline, Color(0xFF6C63FF)),
    ('skill_alert', 'skill_alert', Icons.trending_up, Color(0xFFFF6B6B)),
    ('github_nudge', 'github_nudge', Icons.code, Color(0xFF00D9A6)),
    ('company_signal', 'company_signal', Icons.business, Color(0xFFFFD93D)),
    ('hackathon', 'hackathon', Icons.emoji_events, Color(0xFFFF9F43)),
    ('network_nudge', 'network_nudge', Icons.people_outline, Color(0xFF54A0FF)),
    (
      'linkedin_engagement',
      'linkedin_engagement',
      Icons.lightbulb_outline,
      Color(0xFF5F27CD),
    ),
    (
      'agent_checkin',
      'agent_checkin',
      Icons.favorite_outline,
      Color(0xFFFF6B6B),
    ),
    ('goal_tracker', 'goal_tracker', Icons.track_changes, Color(0xFF00D9A6)),
    (
      'emerging_opportunity',
      'emerging_opportunity',
      Icons.public,
      Color(0xFF48DBFB),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            Text(
              context.tr('settings'),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 28),

            // --- Appearance ---
            _SectionLabel(context.tr('appearance')),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    settings.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: settings.isDark
                        ? const Color(0xFFFFD93D)
                        : const Color(0xFFFF9F43),
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      settings.isDark
                          ? context.tr('dark_mode')
                          : context.tr('light_mode'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.isDark,
                    activeColor: MassarTheme.primaryColor,
                    onChanged: (_) => settings.toggleTheme(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // --- Language ---
            _SectionLabel(context.tr('language')),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _LangChip(
                    label: 'English',
                    code: 'en',
                    isActive: settings.language == 'en',
                    onTap: () => settings.setLanguage('en'),
                    context: context,
                  ),
                  const SizedBox(width: 8),
                  _LangChip(
                    label: 'Fran\u00e7ais',
                    code: 'fr',
                    isActive: settings.language == 'fr',
                    onTap: () => settings.setLanguage('fr'),
                    context: context,
                  ),
                  const SizedBox(width: 8),
                  _LangChip(
                    label: '\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                    code: 'ar',
                    isActive: settings.language == 'ar',
                    onTap: () => settings.setLanguage('ar'),
                    context: context,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // --- Notification Types ---
            _SectionLabel(context.tr('notification_types')),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: _notifTypes.asMap().entries.map((entry) {
                  final i = entry.key;
                  final (key, labelKey, icon, color) = entry.value;
                  final isLast = i == _notifTypes.length - 1;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color.withAlpha(30),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, color: color, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.tr(labelKey),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            Switch.adaptive(
                              value: settings.isTypeEnabled(key),
                              activeColor: color,
                              onChanged: (_) =>
                                  settings.toggleNotificationType(key),
                            ),
                          ],
                        ),
                      ),
                      if (!isLast)
                        Divider(
                          height: 1,
                          indent: 62,
                          color: context.dividerThin,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 32),

            // --- Footer ---
            Center(
              child: Column(
                children: [
                  Text(
                    'MASSAR',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Powered by AI',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.textTertiary,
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: MassarTheme.primaryColor.withAlpha(180),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  final String code;
  final bool isActive;
  final VoidCallback onTap;
  final BuildContext context;

  const _LangChip({
    required this.label,
    required this.code,
    required this.isActive,
    required this.onTap,
    required this.context,
  });

  @override
  Widget build(BuildContext _) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive
                ? MassarTheme.primaryColor.withAlpha(40)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? MassarTheme.primaryColor
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive
                    ? MassarTheme.primaryColor
                    : context.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
