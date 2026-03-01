import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/constants.dart';
import '../services/supabase_service.dart';
import '../services/notification_service.dart';
import '../models/user_profile.dart';

class OnboardingProvider extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  final NotificationService _notifService = NotificationService();
  final Dio _dio = Dio(BaseOptions(baseUrl: AppConstants.backendUrl));

  // Steps: 0=Welcome, 1=ProfileMethod, 2=Identity, 3=Goals, 4=Skills, 5=Ready
  int currentStep = 0;
  String name = '';
  String university = '';
  String field = '';
  String goal = '';
  String timeline = '6 months';
  String preference = 'Tunisia';
  List<String> skills = [];
  String? cvFileName;

  // Profile method: 'linkedin' or 'manual' (null = skipped)
  String? profileMethod;

  // LinkedIn scraping
  String linkedinUrl = '';
  String scrapeStatus = ''; // '', 'scraping', 'done', 'error'

  // Manual profile fields
  String headline = '';
  String location = '';
  String about = '';
  String experience = '';
  String educationDetails = '';
  String projects = '';
  String certifications = '';
  String languages = '';

  // Structured profile from AI
  Map<String, dynamic>? structuredProfile;

  bool isLoading = false;
  bool isComplete = false;
  String? errorMessage;
  String? userId;

  static const List<String> tunisianUniversities = [
    'ESPRIT', 'INSAT', 'ENIS', 'ENSI', 'TEK-UP', 'FST',
    'ISIMM', 'ISET', 'ISG', 'IHEC', 'ISTIC', 'SUP\'COM',
    'ENIT', 'FSB', 'ISSAT', 'Other',
  ];

  static const List<String> popularSkills = [
    'Flutter', 'React', 'Python', 'Java', 'Node.js',
    'JavaScript', 'TypeScript', 'SQL', 'Docker', 'AWS',
    'Git', 'Figma', 'UI/UX', 'Machine Learning', 'Data Science',
    'Marketing', 'Finance', 'Accounting', 'Sales',
    'Project Management', 'Business Analysis', 'Consulting',
    'Leadership', 'Communication', 'Public Speaking', 'Teamwork',
    'Graphic Design', 'Content Writing', 'Video Editing',
    'Social Media', 'Photography',
    'CAD', 'Electronics', 'Mechanical Design',
    'Excel', 'Power BI', 'Tableau', 'SAP',
  ];

  void nextStep() {
    if (currentStep < 5) {
      currentStep++;
      notifyListeners();
    }
  }

  void prevStep() {
    if (currentStep > 0) {
      // Reset profile method state when going back to step 0 from step 1
      if (currentStep == 1) {
        profileMethod = null;
        scrapeStatus = '';
        linkedinUrl = '';
      }
      currentStep--;
      notifyListeners();
    }
  }

  void setProfileMethod(String method) {
    profileMethod = method;
    notifyListeners();
  }

  void setLinkedinUrl(String val) {
    linkedinUrl = val;
    notifyListeners();
  }

  void setHeadline(String val) { headline = val; notifyListeners(); }
  void setLocation(String val) { location = val; notifyListeners(); }
  void setAbout(String val) { about = val; notifyListeners(); }
  void setExperience(String val) { experience = val; notifyListeners(); }
  void setEducationDetails(String val) { educationDetails = val; notifyListeners(); }
  void setProjects(String val) { projects = val; notifyListeners(); }
  void setCertifications(String val) { certifications = val; notifyListeners(); }
  void setLanguages(String val) { languages = val; notifyListeners(); }
  void setName(String val) { name = val; notifyListeners(); }
  void setUniversity(String val) { university = val; notifyListeners(); }
  void setField(String val) { field = val; notifyListeners(); }
  void setGoal(String val) { goal = val; notifyListeners(); }
  void setTimeline(String val) { timeline = val; notifyListeners(); }
  void setPreference(String val) { preference = val; notifyListeners(); }
  void setCvFileName(String? val) { cvFileName = val; notifyListeners(); }

  void toggleSkill(String skill) {
    if (skills.contains(skill)) {
      skills.remove(skill);
    } else {
      skills.add(skill);
    }
    notifyListeners();
  }

  void addCustomSkill(String skill) {
    final trimmed = skill.trim();
    if (trimmed.isNotEmpty && !skills.contains(trimmed)) {
      skills.add(trimmed);
      notifyListeners();
    }
  }

  // LinkedIn scraping (API only)
  Future<void> scrapeLinkedIn() async {
    if (linkedinUrl.trim().isEmpty) return;
    scrapeStatus = 'scraping';
    errorMessage = null;
    notifyListeners();

    try {
      final response = await _dio.post(
        '/profile/scrape',
        data: {'linkedin_url': linkedinUrl.trim()},
        options: Options(receiveTimeout: const Duration(seconds: 10)),
      );
      final data = response.data;
      if (data['status'] == 'ok' && data['profile'] != null) {
        structuredProfile = Map<String, dynamic>.from(data['profile']);
        _prefillFromProfile(structuredProfile!);
        scrapeStatus = 'done';
      } else {
        scrapeStatus = 'error';
        errorMessage = 'Could not fetch profile from LinkedIn.';
      }
    } catch (e) {
      debugPrint('LinkedIn scrape error: $e');
      scrapeStatus = 'error';
      errorMessage = 'Could not fetch profile from LinkedIn.';
    }
    notifyListeners();
  }

  void _prefillFromProfile(Map<String, dynamic> profile) {
    final pi = profile['personal_information'] as Map<String, dynamic>? ?? {};
    if (pi['name'] != null && (pi['name'] as String).isNotEmpty) {
      name = pi['name'] as String;
    }
    if (pi['headline'] != null) headline = pi['headline'] as String;
    if (pi['location'] != null) location = pi['location'] as String;
    if (pi['field'] != null) field = pi['field'] as String;

    final hardSkills = profile['hard_skills'];
    if (hardSkills is List) {
      for (final s in hardSkills) {
        if (s is String && s.isNotEmpty && !skills.contains(s)) {
          skills.add(s);
        } else if (s is Map) {
          for (final v in s.values) {
            if (v is String && v.isNotEmpty && !skills.contains(v)) {
              skills.add(v);
            } else if (v is List) {
              for (final item in v) {
                if (item is String && item.isNotEmpty && !skills.contains(item)) {
                  skills.add(item);
                }
              }
            }
          }
        }
      }
      if (skills.length > 20) skills = skills.sublist(0, 20);
    }
  }

  void retryScrape() {
    scrapeStatus = '';
    linkedinUrl = '';
    errorMessage = null;
    notifyListeners();
  }

  void switchToManual() {
    profileMethod = 'manual';
    scrapeStatus = '';
    errorMessage = null;
    notifyListeners();
  }

  // Manual profile submission — returns true on success
  Future<bool> submitManualProfile() async {
    try {
      final manualData = {
        'personal_information': {
          'name': name,
          'headline': headline,
          'location': location,
          'about': about,
        },
        'education': educationDetails.isNotEmpty
            ? [{'description': educationDetails}] : [],
        'work_experience': experience.isNotEmpty
            ? [{'description': experience}] : [],
        'projects': projects.isNotEmpty
            ? [{'description': projects}] : [],
        'hard_skills': skills,
        'soft_skills': <String>[],
        'certifications': certifications.isNotEmpty
            ? [{'description': certifications}] : [],
        'languages': languages.isNotEmpty
            ? languages.split(',').map((l) => l.trim()).where((l) => l.isNotEmpty).toList()
            : [],
        'interests': <String>[],
        'achievements': <String>[],
      };

      final response = await _dio.post('/profile/manual', data: manualData);
      final data = response.data;
      if (data['status'] == 'ok' && data['profile'] != null) {
        structuredProfile = Map<String, dynamic>.from(data['profile']);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Manual profile error: $e');
      return false;
    }
  }

  Future<void> _saveProfile(String uid) async {
    if (structuredProfile == null) return;
    try {
      await _dio.post('/profile/save/$uid', data: structuredProfile);
    } catch (e) {
      debugPrint('Profile save error: $e');
    }
  }

  bool get canProceed {
    switch (currentStep) {
      case 0: return true; // Welcome
      case 1: // Profile method
        if (profileMethod == null) return true; // skip allowed
        if (profileMethod == 'linkedin') return scrapeStatus == 'done';
        if (profileMethod == 'manual') return name.trim().isNotEmpty && about.trim().isNotEmpty;
        return false;
      case 2: return name.trim().isNotEmpty; // Identity
      case 3: return goal.trim().isNotEmpty; // Goals
      case 4: return skills.isNotEmpty;      // Skills
      case 5: return true;                   // Ready
      default: return false;
    }
  }

  Future<void> completeOnboarding() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      // Submit manual profile — abort if it fails so data isn't lost
      if (profileMethod == 'manual' && structuredProfile == null) {
        final ok = await submitManualProfile();
        if (!ok) {
          errorMessage = 'Could not process your profile. Please try again.';
          isLoading = false;
          notifyListeners();
          return;
        }
      }

      final prefValue = preference == 'Tunisia'
          ? 'local'
          : preference == 'International' ? 'international' : 'both';

      final profile = UserProfile(
        name: name.trim(),
        university: university.isNotEmpty ? university : null,
        field: field.isNotEmpty ? field : null,
        goal: goal.trim(),
        skills: skills,
        timeline: timeline,
        preference: prefValue,
      );

      final userData = await _supabaseService.createUser(profile);
      userId = userData['id'];
      await _notifService.registerToken(userId!);
      await _saveProfile(userId!);

      isComplete = true;
    } catch (e) {
      debugPrint('Onboarding error: $e');
      errorMessage = 'Something went wrong. Please try again.';
    }

    isLoading = false;
    notifyListeners();
  }
}
