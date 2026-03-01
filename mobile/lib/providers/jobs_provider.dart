import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/constants.dart';

class JobItem {
  final String id;
  final String title;
  final String company;
  final String location;
  final String url;
  final String description;
  final List<String> preferences;
  final List<Map<String, String>> skills;
  bool applied;

  JobItem({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.url,
    required this.description,
    required this.preferences,
    required this.skills,
    this.applied = false,
  });

  String get cleanTitle => title.replaceAll(' with verification', '');

  List<String> get requiredSkills => skills
      .where((s) =>
          (s['section'] ?? '').toLowerCase().contains('compétence') ||
          (s['section'] ?? '').toLowerCase().contains('skill'))
      .map((s) => s['value'] ?? '')
      .where((s) => s.isNotEmpty)
      .toList();

  factory JobItem.fromJson(Map<String, dynamic> json) {
    return JobItem(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      company: json['company'] ?? '',
      location: json['location'] ?? '',
      url: json['url'] ?? '',
      description: json['description'] ?? '',
      preferences: List<String>.from(json['preferences'] ?? []),
      skills: (json['skills'] as List?)
              ?.map((s) => Map<String, String>.from(
                  (s as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
              .toList() ??
          [],
    );
  }
}

class CVData {
  final String summary;
  final String experience;
  final List<String> skillsMatch;
  final String whyFit;

  CVData({
    required this.summary,
    required this.experience,
    required this.skillsMatch,
    required this.whyFit,
  });

  factory CVData.fromJson(Map<String, dynamic> json) {
    return CVData(
      summary: json['summary'] ?? '',
      experience: json['experience'] is List
          ? (json['experience'] as List).join('\n• ')
          : json['experience']?.toString() ?? '',
      skillsMatch: List<String>.from(json['skills_match'] ?? []),
      whyFit: json['why_fit'] ?? '',
    );
  }
}

class JobMatchData {
  final int matchPct;
  final List<String> matchingSkills;
  final List<String> missingSkills;

  JobMatchData({
    required this.matchPct,
    required this.matchingSkills,
    required this.missingSkills,
  });

  factory JobMatchData.fromJson(Map<String, dynamic> json) {
    return JobMatchData(
      matchPct: ((json['match_pct'] ?? 0) as num).clamp(0, 100).toInt(),
      matchingSkills: List<String>.from(json['matching_skills'] ?? []),
      missingSkills: List<String>.from(json['missing_skills'] ?? []),
    );
  }
}

class InterviewMessage {
  final String role; // 'interviewer', 'candidate', 'feedback'
  final String content;

  InterviewMessage({required this.role, required this.content});
}

class JobsProvider extends ChangeNotifier {
  final Dio _dio = Dio(BaseOptions(baseUrl: AppConstants.backendUrl));

  List<JobItem> _jobs = [];
  List<JobItem> _acceptedJobs = [];
  final Set<String> _appliedJobIds = {};
  bool _isLoading = false;
  bool _loadAttempted = false;
  String? _jobsError;

  // Cache for real API data
  final Map<String, JobMatchData> _matchCache = {};
  final Map<String, CVData> _cvCache = {};
  final Map<String, bool> _matchLoading = {};

  // Interview state
  String? _interviewSessionId;
  List<InterviewMessage> _interviewMessages = [];
  bool _interviewLoading = false;
  bool _interviewFinished = false;
  int _questionCount = 0;
  String? _interviewError;

  List<JobItem> get jobs => _jobs;
  List<JobItem> get acceptedJobs => _acceptedJobs;
  Set<String> get appliedJobIds => _appliedJobIds;
  bool get isLoading => _isLoading;
  String? get jobsError => _jobsError;

  String? get interviewSessionId => _interviewSessionId;
  List<InterviewMessage> get interviewMessages => _interviewMessages;
  bool get interviewLoading => _interviewLoading;
  bool get interviewFinished => _interviewFinished;
  String? get interviewError => _interviewError;

  Future<void> loadJobs() async {
    if (_loadAttempted) return;
    _loadAttempted = true;
    _isLoading = true;
    _jobsError = null;
    notifyListeners();
    try {
      final response = await _dio.get('/jobs');
      final data = response.data;
      if (data is! List) {
        throw StateError('Invalid jobs payload from API');
      }
      final list = data;
      _jobs = list.map((j) => JobItem.fromJson(j)).toList();
    } catch (e) {
      _jobs = [];
      _jobsError = 'Could not load jobs from API';
      debugPrint('Error loading jobs from API: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  void swipeRight(JobItem job, {String? userId}) {
    if (userId == null || userId.isEmpty) {
      debugPrint('Swipe right aborted: missing user id');
      return;
    }
    _acceptedJobs.insert(0, job);
    _jobs.removeWhere((j) => j.id == job.id);
    _dio.post('/jobs/swipe', data: {
      'user_id': userId,
      'job_id': job.id,
      'direction': 'right',
    }).catchError((e) {
      debugPrint('Swipe failed: $e');
      return Response(
        requestOptions: RequestOptions(path: '/jobs/swipe'),
        statusCode: 0,
      );
    });
    notifyListeners();
  }

  void swipeLeft(JobItem job, {String? userId}) {
    if (userId == null || userId.isEmpty) {
      debugPrint('Swipe left aborted: missing user id');
      return;
    }
    _jobs.removeWhere((j) => j.id == job.id);
    _dio.post('/jobs/swipe', data: {
      'user_id': userId,
      'job_id': job.id,
      'direction': 'left',
    }).catchError((e) {
      debugPrint('Swipe failed: $e');
      return Response(
        requestOptions: RequestOptions(path: '/jobs/swipe'),
        statusCode: 0,
      );
    });
    notifyListeners();
  }

  Future<CVData?> generateCV(String userId, String jobId) async {
    try {
      final response = await _dio.post('/cv/generate', data: {
        'user_id': userId,
        'job_id': jobId,
      });
      return CVData.fromJson(response.data);
    } catch (e) {
      debugPrint('Error generating CV: $e');
      return null;
    }
  }

  void applyToJob(String jobId) {
    _appliedJobIds.add(jobId);
    notifyListeners();
  }

  /// Agentic apply: calls backend to generate CV and submit via Playwright.
  Future<Map<String, dynamic>?> applyToJobAsync(String userId, String jobId) async {
    try {
      final response = await _dio.post('/jobs/apply', data: {
        'user_id': userId,
        'job_id': jobId,
      });
      _appliedJobIds.add(jobId);
      notifyListeners();
      return response.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error applying to job: $e');
      return null;
    }
  }

  JobMatchData? getMatchForJob(String jobId) => _matchCache[jobId];
  CVData? getCVForJob(String jobId) => _cvCache[jobId];
  bool isMatchLoading(String jobId) => _matchLoading[jobId] ?? false;

  /// Load match and CV for a job (agentic ATS + OmniParse v2).
  Future<void> loadMatchAndCVForJob(String userId, String jobId) async {
    if (_matchCache.containsKey(jobId)) return;
    _matchLoading[jobId] = true;
    notifyListeners();
    try {
      final match = await getJobMatch(userId, jobId);
      if (match != null) _matchCache[jobId] = match;
      final cv = await generateCV(userId, jobId);
      if (cv != null) _cvCache[jobId] = cv;
    } finally {
      _matchLoading[jobId] = false;
      notifyListeners();
    }
  }

  /// Load matches for all accepted jobs.
  Future<void> loadMatchesForAcceptedJobs(String userId) async {
    for (final job in _acceptedJobs) {
      if (!_matchCache.containsKey(job.id)) {
        await loadMatchAndCVForJob(userId, job.id);
      }
    }
  }

  // --- Job Match ---
  Future<JobMatchData?> getJobMatch(String userId, String jobId) async {
    try {
      final response = await _dio.get('/jobs/match/$userId/$jobId');
      return JobMatchData.fromJson(response.data);
    } catch (e) {
      debugPrint('Error getting job match: $e');
      return null;
    }
  }

  // --- Interview ---
  Future<void> startInterview(String userId, String jobId) async {
    _interviewMessages = [];
    _interviewFinished = false;
    _interviewLoading = true;
    _questionCount = 0;
    _interviewError = null;
    notifyListeners();

    try {
      final response = await _dio.post('/interview/start', data: {
        'user_id': userId,
        'job_id': jobId,
      });
      _interviewSessionId = response.data['session_id'];
      _interviewMessages.add(InterviewMessage(
        role: 'interviewer',
        content: response.data['question'],
      ));
      _questionCount = 1;
    } catch (e) {
      _interviewSessionId = null;
      _interviewError = 'Could not start interview session.';
      debugPrint('Error starting interview: $e');
    }
    _interviewLoading = false;
    notifyListeners();
  }

  Future<void> answerInterview(String userId, String answer) async {
    _interviewError = null;
    _interviewMessages.add(InterviewMessage(role: 'candidate', content: answer));
    _interviewLoading = true;
    notifyListeners();

    try {
      final response = await _dio.post('/interview/answer', data: {
        'user_id': userId,
        'session_id': _interviewSessionId,
        'answer': answer,
      });

      if (response.data['feedback'] != null) {
        _interviewMessages.add(InterviewMessage(
          role: 'feedback',
          content: response.data['feedback'],
        ));
      }

      if (response.data['finished'] == true) {
        _interviewFinished = true;
      } else if (response.data['question'] != null) {
        _interviewMessages.add(InterviewMessage(
          role: 'interviewer',
          content: response.data['question'],
        ));
      }
      _questionCount++;
    } catch (e) {
      _interviewError = 'Could not submit answer. Try again.';
      debugPrint('Error answering interview: $e');
    }

    _interviewLoading = false;
    notifyListeners();
  }

  void resetInterview() {
    _interviewMessages = [];
    _interviewSessionId = null;
    _interviewFinished = false;
    _interviewLoading = false;
    _questionCount = 0;
    _interviewError = null;
    notifyListeners();
  }

  /// Smart comment for LinkedIn engagement.
  Future<String?> fetchSmartComment({
    required String userId,
    required String person,
    required String role,
    required String postTopic,
    String? company,
  }) async {
    try {
      final response = await _dio.post('/comment/smart', data: {
        'user_id': userId,
        'person': person,
        'role': role,
        'post_topic': postTopic,
        if (company != null && company.isNotEmpty) 'company': company,
      });
      return response.data['comment'] as String?;
    } catch (e) {
      debugPrint('Error fetching smart comment: $e');
      return null;
    }
  }
}
