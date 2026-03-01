import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/onboarding_provider.dart';
import '../../providers/user_provider.dart';
import '../../config/theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _fadeController;
  late final AnimationController _pulseController;

  final _nameController = TextEditingController();
  final _fieldController = TextEditingController();
  final _goalController = TextEditingController();
  final _customSkillController = TextEditingController();
  final _linkedinUrlController = TextEditingController();
  final _headlineController = TextEditingController();
  final _locationController = TextEditingController();
  final _aboutController = TextEditingController();
  final _experienceController = TextEditingController();
  final _educationController = TextEditingController();
  final _projectsController = TextEditingController();
  final _certificationsController = TextEditingController();
  final _languagesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _pulseController.dispose();
    _nameController.dispose();
    _fieldController.dispose();
    _goalController.dispose();
    _customSkillController.dispose();
    _linkedinUrlController.dispose();
    _headlineController.dispose();
    _locationController.dispose();
    _aboutController.dispose();
    _experienceController.dispose();
    _educationController.dispose();
    _projectsController.dispose();
    _certificationsController.dispose();
    _languagesController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  void _syncControllersFromProvider(OnboardingProvider provider) {
    void sync(TextEditingController ctrl, String val) {
      if (ctrl.text != val) ctrl.text = val;
    }
    sync(_nameController, provider.name);
    sync(_fieldController, provider.field);
    sync(_headlineController, provider.headline);
    sync(_locationController, provider.location);
    sync(_aboutController, provider.about);
    sync(_linkedinUrlController, provider.linkedinUrl);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: Consumer<OnboardingProvider>(
          builder: (context, provider, _) {
            if (provider.isComplete) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.read<UserProvider>().setUserId(provider.userId!);
              });
            }

            // Sync controllers on scrape done (pre-fill) or retry (clear URL)
            if (provider.scrapeStatus == 'done' || provider.scrapeStatus == '') {
              _syncControllersFromProvider(provider);
            }

            return FadeTransition(
              opacity: _fadeController,
              child: Column(
                children: [
                  // Progress dots + back
                  if (provider.currentStep > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              provider.prevStep();
                              _goToPage(provider.currentStep);
                            },
                            child: const Icon(Icons.arrow_back_ios,
                                size: 20, color: Colors.white70),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            // Steps 1-5 shown as dots 0-4 (step 0 is Welcome, no dots shown)
                            child: _ProgressDots(current: provider.currentStep - 1),
                          ),
                          const SizedBox(width: 32),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),

                  // Pages: 0=Welcome, 1=ProfileMethod, 2=Identity, 3=Goals, 4=Skills, 5=Ready
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _WelcomePage(
                          pulseController: _pulseController,
                          onStart: () {
                            provider.nextStep();
                            _goToPage(1);
                          },
                        ),
                        _ProfileMethodPage(
                          provider: provider,
                          linkedinUrlController: _linkedinUrlController,
                          headlineController: _headlineController,
                          locationController: _locationController,
                          aboutController: _aboutController,
                          experienceController: _experienceController,
                          educationController: _educationController,
                          projectsController: _projectsController,
                          certificationsController: _certificationsController,
                          languagesController: _languagesController,
                          nameController: _nameController,
                          onNext: () {
                            provider.nextStep();
                            _goToPage(2);
                          },
                        ),
                        _IdentityPage(
                          nameController: _nameController,
                          fieldController: _fieldController,
                          provider: provider,
                          onNext: () {
                            provider.nextStep();
                            _goToPage(3);
                          },
                        ),
                        _GoalsPage(
                          goalController: _goalController,
                          provider: provider,
                          onNext: () {
                            provider.nextStep();
                            _goToPage(4);
                          },
                        ),
                        _SkillsPage(
                          customSkillController: _customSkillController,
                          provider: provider,
                          onNext: () {
                            provider.nextStep();
                            _goToPage(5);
                          },
                        ),
                        _ReadyPage(
                          provider: provider,
                          onEnter: () => provider.completeOnboarding(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}

// --- Progress Dots ---
class _ProgressDots extends StatelessWidget {
  final int current;
  const _ProgressDots({required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final isActive = i <= current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == current ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive
                ? MassarTheme.primaryColor
                : context.textTertiary,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// --- Step 0: Welcome ---
class _WelcomePage extends StatelessWidget {
  final AnimationController pulseController;
  final VoidCallback onStart;

  const _WelcomePage({required this.pulseController, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(flex: 2),
          AnimatedBuilder(
            animation: pulseController,
            builder: (context, child) {
              final scale = 1.0 + pulseController.value * 0.05;
              return Transform.scale(scale: scale, child: child);
            },
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: MassarTheme.primaryColor.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Image.asset(
                  'assets/icons/logo.png',
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          const Text(
            'MASSAR',
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 4),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [MassarTheme.primaryColor, MassarTheme.secondaryColor],
            ).createShader(bounds),
            child: const Text(
              '\u0645\u0633\u0627\u0631',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your Personal Career Agent',
            style: TextStyle(
              fontSize: 18,
              color: context.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'I monitor the job market 24/7, find opportunities\nthat match your profile, and help you land\nyour dream career in Tunisia and beyond.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: context.textTertiary,
              height: 1.5,
            ),
          ),
          const Spacer(flex: 3),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MassarTheme.primaryColor, Color(0xFF8B83FF)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: MassarTheme.primaryColor.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onStart,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Get Started',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 22),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// --- Step 1: Profile Method (LinkedIn or Manual) ---
class _ProfileMethodPage extends StatelessWidget {
  final OnboardingProvider provider;
  final TextEditingController linkedinUrlController;
  final TextEditingController headlineController;
  final TextEditingController locationController;
  final TextEditingController aboutController;
  final TextEditingController experienceController;
  final TextEditingController educationController;
  final TextEditingController projectsController;
  final TextEditingController certificationsController;
  final TextEditingController languagesController;
  final TextEditingController nameController;
  final VoidCallback onNext;

  const _ProfileMethodPage({
    required this.provider,
    required this.linkedinUrlController,
    required this.headlineController,
    required this.locationController,
    required this.aboutController,
    required this.experienceController,
    required this.educationController,
    required this.projectsController,
    required this.certificationsController,
    required this.languagesController,
    required this.nameController,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    if (provider.profileMethod == null) {
      return _buildMethodChoice(context);
    } else if (provider.profileMethod == 'linkedin') {
      return _buildLinkedInFlow(context);
    } else {
      return _buildManualForm(context);
    }
  }

  Widget _buildMethodChoice(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            'Build your profile',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how you want to set up your professional profile.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 36),
          // LinkedIn option
          GestureDetector(
            onTap: () => provider.setProfileMethod('linkedin'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.textTertiary.withAlpha(60)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A66C2).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.link, color: Color(0xFF0A66C2), size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Import from LinkedIn',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Auto-fill from your LinkedIn profile',
                          style: TextStyle(fontSize: 13, color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.grey.shade500),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Manual option
          GestureDetector(
            onTap: () => provider.setProfileMethod('manual'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.textTertiary.withAlpha(60)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MassarTheme.primaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.edit_outlined,
                        color: MassarTheme.primaryColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Fill in manually',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Enter your details step by step',
                          style: TextStyle(fontSize: 13, color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.grey.shade500),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Skip option
          Center(
            child: GestureDetector(
              onTap: onNext,
              child: Text(
                'Skip for now',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.grey.shade500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedInFlow(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            'LinkedIn import',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Paste your LinkedIn profile URL below.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 32),
          const Text('LinkedIn URL',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white70)),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: linkedinUrlController,
            hint: 'https://www.linkedin.com/in/yourname/',
            icon: Icons.link,
            onChanged: provider.setLinkedinUrl,
          ),
          const SizedBox(height: 24),

          // Idle state — show import button
          if (provider.scrapeStatus == '')
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: provider.linkedinUrl.trim().isNotEmpty
                    ? () => provider.scrapeLinkedIn()
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: provider.linkedinUrl.trim().isNotEmpty
                      ? const Color(0xFF0A66C2)
                      : context.surfaceColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.link, size: 18),
                    SizedBox(width: 8),
                    Text('Import profile',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),

          // Scraping state — spinner
          if (provider.scrapeStatus == 'scraping')
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  const CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF0A66C2)),
                  const SizedBox(height: 16),
                  Text('Scraping your LinkedIn profile...',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade300)),
                  const SizedBox(height: 4),
                  Text('This may take a minute',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),

          // Done state — success card
          if (provider.scrapeStatus == 'done') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF00D9A6).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF00D9A6).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Color(0xFF00D9A6), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Profile imported!',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF00D9A6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (provider.name.isNotEmpty)
                    Text('Name: ${provider.name}',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade300)),
                  if (provider.skills.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Skills found: ${provider.skills.length}',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade300)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            _NextButton(enabled: true, onTap: onNext),
          ],

          // Error state
          if (provider.scrapeStatus == 'error') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFF6B6B).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.error_outline, color: Color(0xFFFF6B6B), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Import failed',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF6B6B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Could not scrape this profile. You can try again or fill in manually.',
                    style: TextStyle(fontSize: 13, color: context.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: provider.retryScrape,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: context.textTertiary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Try again',
                          style: TextStyle(color: Colors.white70)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: provider.switchToManual,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MassarTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text('Go manual',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildManualForm(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            'Your profile',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us about yourself. Our AI will structure this into a professional profile.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 28),
          _buildLabel('Full name *'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: nameController,
            hint: 'Ahmed Ben Ali',
            icon: Icons.person_outline,
            onChanged: provider.setName,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 20),
          _buildLabel('Headline / Title'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: headlineController,
            hint: 'Computer Science Student | Full Stack Developer',
            icon: Icons.badge_outlined,
            onChanged: provider.setHeadline,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 20),
          _buildLabel('Location'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: locationController,
            hint: 'Tunis, Tunisia',
            icon: Icons.location_on_outlined,
            onChanged: provider.setLocation,
          ),
          const SizedBox(height: 20),
          _buildLabel('About / Summary *'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: aboutController,
            hint: 'Brief summary of who you are and what you do...',
            icon: Icons.info_outline,
            onChanged: provider.setAbout,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          _buildLabel('Work experience'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: experienceController,
            hint: 'List your work experience...',
            icon: Icons.work_outline,
            onChanged: provider.setExperience,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          _buildLabel('Education'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: educationController,
            hint: 'Your education background...',
            icon: Icons.school_outlined,
            onChanged: provider.setEducationDetails,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          _buildLabel('Projects'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: projectsController,
            hint: 'Notable projects...',
            icon: Icons.folder_outlined,
            onChanged: provider.setProjects,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          _buildLabel('Certifications'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: certificationsController,
            hint: 'AWS Certified, Google Cloud, etc.',
            icon: Icons.verified_outlined,
            onChanged: provider.setCertifications,
          ),
          const SizedBox(height: 20),
          _buildLabel('Languages'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: languagesController,
            hint: 'Arabic, French, English (comma separated)',
            icon: Icons.language,
            onChanged: provider.setLanguages,
          ),
          const SizedBox(height: 32),
          _NextButton(enabled: provider.canProceed, onTap: onNext),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white70,
      ),
    );
  }
}

// --- Step 2: Identity ---
class _IdentityPage extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController fieldController;
  final OnboardingProvider provider;
  final VoidCallback onNext;

  const _IdentityPage({
    required this.nameController,
    required this.fieldController,
    required this.provider,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            "Let's get to know you",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us about yourself so we can personalize your experience.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 36),
          _buildLabel('Your Name'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: nameController,
            hint: 'e.g., Ahmed Ben Ali',
            icon: Icons.person_outline,
            onChanged: provider.setName,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 24),
          _buildLabel('University'),
          const SizedBox(height: 8),
          _UniversityDropdown(
            value: provider.university,
            onChanged: provider.setUniversity,
          ),
          const SizedBox(height: 24),
          _buildLabel('Field of Study'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: fieldController,
            hint: 'e.g., Computer Science, Business...',
            icon: Icons.school_outlined,
            onChanged: provider.setField,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 40),
          _NextButton(enabled: provider.canProceed, onTap: onNext),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white70,
      ),
    );
  }
}

// --- Step 3: Goals ---
class _GoalsPage extends StatelessWidget {
  final TextEditingController goalController;
  final OnboardingProvider provider;
  final VoidCallback onNext;

  const _GoalsPage({
    required this.goalController,
    required this.provider,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            "What's your dream?",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us where you want to be. We\'ll help you get there.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 36),
          const Text('Dream Job / Goal',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70)),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: goalController,
            hint: 'e.g., Full-Stack Developer at a startup',
            icon: Icons.flag_outlined,
            onChanged: provider.setGoal,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 28),
          const Text('Timeline',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70)),
          const SizedBox(height: 12),
          _ChipSelector(
            options: const ['3 months', '6 months', 'Already looking'],
            selected: provider.timeline,
            onSelected: provider.setTimeline,
          ),
          const SizedBox(height: 28),
          const Text('Where do you want to work?',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70)),
          const SizedBox(height: 12),
          _ChipSelector(
            options: const ['Tunisia', 'International', 'Both'],
            selected: provider.preference,
            onSelected: provider.setPreference,
          ),
          const SizedBox(height: 40),
          _NextButton(enabled: provider.canProceed, onTap: onNext),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// --- Step 4: Skills & CV ---
class _SkillsPage extends StatelessWidget {
  final TextEditingController customSkillController;
  final OnboardingProvider provider;
  final VoidCallback onNext;

  const _SkillsPage({
    required this.customSkillController,
    required this.provider,
    required this.onNext,
  });

  Future<void> _pickCV(OnboardingProvider provider) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result != null && result.files.isNotEmpty) {
      provider.setCvFileName(result.files.first.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text(
            'Your Toolkit',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select your skills so we can match you with the right opportunities.',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 24),
          // Show selected skills as removable chips
          if (provider.skills.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: provider.skills
                  .map((s) => GestureDetector(
                        onTap: () => provider.toggleSkill(s),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: MassarTheme.primaryColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: MassarTheme.primaryColor, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: MassarTheme.primaryColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.close,
                                  size: 14, color: MassarTheme.primaryColor),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            ),
            Divider(height: 24, color: context.dividerThin),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OnboardingProvider.popularSkills
                .where((s) => !provider.skills.contains(s))
                .map((skill) {
              return GestureDetector(
                onTap: () => provider.toggleSkill(skill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.textTertiary.withAlpha(60)),
                  ),
                  child: Text(
                    skill,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey.shade300,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StyledTextField(
                  controller: customSkillController,
                  hint: 'Add custom skill...',
                  icon: Icons.add,
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  provider.addCustomSkill(customSkillController.text);
                  customSkillController.clear();
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: MassarTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => _pickCV(provider),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: provider.cvFileName != null
                      ? MassarTheme.secondaryColor
                      : context.textTertiary.withAlpha(60),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    provider.cvFileName != null
                        ? Icons.check_circle
                        : Icons.upload_file_rounded,
                    size: 40,
                    color: provider.cvFileName != null
                        ? MassarTheme.secondaryColor
                        : context.textTertiary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    provider.cvFileName ?? 'Upload your CV (optional)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: provider.cvFileName != null
                          ? MassarTheme.secondaryColor
                          : context.textSecondary,
                    ),
                  ),
                  if (provider.cvFileName == null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'PDF, DOC, DOCX',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (provider.skills.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${provider.skills.length} skills selected',
                style: const TextStyle(
                  color: MassarTheme.secondaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          _NextButton(enabled: provider.canProceed, onTap: onNext),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// --- Step 5: Ready ---
class _ReadyPage extends StatefulWidget {
  final OnboardingProvider provider;
  final VoidCallback onEnter;

  const _ReadyPage({required this.provider, required this.onEnter});

  @override
  State<_ReadyPage> createState() => _ReadyPageState();
}

class _ReadyPageState extends State<_ReadyPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkController;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _checkController,
              curve: Curves.elasticOut,
            ),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MassarTheme.secondaryColor, Color(0xFF00B894)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: MassarTheme.secondaryColor.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 52),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            "You're all set!",
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Here\'s your profile summary',
            style: TextStyle(fontSize: 15, color: context.textSecondary),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: MassarTheme.darkCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: MassarTheme.primaryColor.withOpacity(0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryRow(
                    icon: Icons.person_outline,
                    label: 'Name',
                    value: p.name),
                if (p.university.isNotEmpty)
                  _SummaryRow(
                      icon: Icons.school_outlined,
                      label: 'University',
                      value: p.university),
                if (p.field.isNotEmpty)
                  _SummaryRow(
                      icon: Icons.book_outlined,
                      label: 'Field',
                      value: p.field),
                _SummaryRow(
                    icon: Icons.flag_outlined,
                    label: 'Goal',
                    value: p.goal),
                _SummaryRow(
                    icon: Icons.schedule,
                    label: 'Timeline',
                    value: p.timeline),
                _SummaryRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: p.preference),
                if (p.profileMethod != null)
                  _SummaryRow(
                      icon: p.profileMethod == 'linkedin'
                          ? Icons.link
                          : Icons.edit_outlined,
                      label: 'Profile',
                      value: p.profileMethod == 'linkedin'
                          ? 'LinkedIn import'
                          : 'Manual entry'),
                if (p.skills.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Icon(Icons.code, size: 18, color: Colors.white54),
                      SizedBox(width: 8),
                      Text('Skills',
                          style: TextStyle(
                              color: Colors.white54, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: p.skills
                        .map((s) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: MassarTheme.primaryColor
                                    .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: MassarTheme.primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
                if (p.cvFileName != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.attach_file,
                          size: 18, color: MassarTheme.secondaryColor),
                      const SizedBox(width: 8),
                      Text(
                        p.cvFileName!,
                        style: const TextStyle(
                          color: MassarTheme.secondaryColor,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (p.errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFF6B6B).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFFF6B6B), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.errorMessage!,
                      style: const TextStyle(fontSize: 13, color: Color(0xFFFF6B6B)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    MassarTheme.primaryColor,
                    MassarTheme.secondaryColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: MassarTheme.primaryColor.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: p.isLoading ? null : widget.onEnter,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: p.isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.rocket_launch_rounded,
                              color: Colors.white),
                          SizedBox(width: 10),
                          Text(
                            'Enter MASSAR',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white54),
          const SizedBox(width: 8),
          Text(label,
              style:
                  const TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Shared Widgets ---
class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onChanged;
  final int maxLines;
  final TextCapitalization textCapitalization;

  const _StyledTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.onChanged,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      style: const TextStyle(fontSize: 15),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: context.textTertiary),
        prefixIcon: Icon(icon, color: context.textTertiary, size: 20),
        filled: true,
        fillColor: context.surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: MassarTheme.primaryColor, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

class _UniversityDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _UniversityDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.isEmpty ? null : value,
          hint: Text('Select university',
              style: TextStyle(color: context.textTertiary)),
          isExpanded: true,
          dropdownColor: context.cardColor,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          items: OnboardingProvider.tunisianUniversities
              .map((u) => DropdownMenuItem(value: u, child: Text(u)))
              .toList(),
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
      ),
    );
  }
}

class _ChipSelector extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _ChipSelector({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final isActive = selected == option;
        return GestureDetector(
          onTap: () => onSelected(option),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isActive
                  ? MassarTheme.primaryColor.withOpacity(0.2)
                  : context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActive
                    ? MassarTheme.primaryColor
                    : context.textTertiary.withAlpha(60),
                width: isActive ? 1.5 : 1,
              ),
            ),
            child: Text(
              option,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive
                    ? MassarTheme.primaryColor
                    : context.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _NextButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _NextButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: enabled ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              enabled ? MassarTheme.primaryColor : context.surfaceColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Next',
                style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}
