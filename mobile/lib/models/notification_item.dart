import 'dart:convert';
import 'package:flutter/material.dart';

class NotificationItem {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String? shortMessage;
  final String message;
  final DateTime sentAt;
  final bool read;
  final Map<String, dynamic> actionData;

  NotificationItem({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    this.shortMessage,
    required this.message,
    required this.sentAt,
    this.read = false,
    this.actionData = const {},
  });

  String get displayMessage => shortMessage ?? message;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> actionData = {};
    final raw = json['action_data'];
    if (raw is Map) {
      actionData = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        actionData = Map<String, dynamic>.from(jsonDecode(raw));
      } catch (_) {}
    }

    return NotificationItem(
      id: json['id'],
      userId: json['user_id'],
      type: json['type'],
      title: json['title'] ?? '',
      shortMessage: json['short_message'],
      message: json['message'] ?? '',
      sentAt: DateTime.parse(json['sent_at']),
      read: json['read'] ?? false,
      actionData: actionData,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'job_match':
        return 'Job Match';
      case 'skill_alert':
        return 'Skill Alert';
      case 'github_nudge':
        return 'GitHub';
      case 'company_signal':
        return 'Company';
      case 'hackathon':
        return 'Hackathon';
      case 'network_nudge':
        return 'Network';
      case 'linkedin_engagement':
        return 'LinkedIn';
      case 'agent_checkin':
        return 'Agent';
      case 'goal_tracker':
        return 'Goal';
      case 'emerging_opportunity':
        return 'Opportunity';
      default:
        return 'Update';
    }
  }

  IconData get icon {
    switch (type) {
      case 'job_match':
        return Icons.work_outline;
      case 'skill_alert':
        return Icons.trending_up;
      case 'github_nudge':
        return Icons.code;
      case 'company_signal':
        return Icons.business;
      case 'hackathon':
        return Icons.emoji_events;
      case 'network_nudge':
        return Icons.people_outline;
      case 'linkedin_engagement':
        return Icons.lightbulb_outline;
      case 'agent_checkin':
        return Icons.favorite_outline;
      case 'goal_tracker':
        return Icons.track_changes;
      case 'emerging_opportunity':
        return Icons.public;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color get color {
    switch (type) {
      case 'job_match':
        return const Color(0xFF6C63FF);
      case 'skill_alert':
        return const Color(0xFFFF6B6B);
      case 'github_nudge':
        return const Color(0xFF00D9A6);
      case 'company_signal':
        return const Color(0xFFFFD93D);
      case 'hackathon':
        return const Color(0xFFFF9F43);
      case 'network_nudge':
        return const Color(0xFF54A0FF);
      case 'linkedin_engagement':
        return const Color(0xFF5F27CD);
      case 'agent_checkin':
        return const Color(0xFFFF6B6B);
      case 'goal_tracker':
        return const Color(0xFF00D9A6);
      case 'emerging_opportunity':
        return const Color(0xFF48DBFB);
      default:
        return const Color(0xFF6C63FF);
    }
  }

}
