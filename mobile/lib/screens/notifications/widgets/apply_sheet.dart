import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../config/theme.dart';
import '../../../l10n/app_strings.dart';
import '../../../providers/jobs_provider.dart';
import '../../../providers/user_provider.dart';

enum ApplyType { agentApply, hackathonForm, quickApply, smartComment }

class ApplySheet extends StatefulWidget {
  final ApplyType type;
  final String company;
  final String role;
  final String? jobId;
  final String? userId;
  final String? person;
  final String? postTopic;
  final String? linkedInCompany;

  const ApplySheet({
    super.key,
    required this.type,
    required this.company,
    required this.role,
    this.jobId,
    this.userId,
    this.person,
    this.postTopic,
    this.linkedInCompany,
  });

  static void show(
    BuildContext context, {
    required ApplyType type,
    required String company,
    required String role,
    String? jobId,
    String? userId,
    String? person,
    String? postTopic,
    String? linkedInCompany,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ApplySheet(
        type: type,
        company: company,
        role: role,
        jobId: jobId,
        userId: userId ?? context.read<UserProvider>().userId,
        person: person,
        postTopic: postTopic,
        linkedInCompany: linkedInCompany,
      ),
    );
  }

  @override
  State<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<ApplySheet> {
  bool _isLoading = true;
  bool _isDone = false;
  String? _generatedComment;
  String? _errorText;

  final _teamNameController = TextEditingController();
  final _projectIdeaController = TextEditingController();
  String _teamSize = '2-3';

  @override
  void initState() {
    super.initState();
    if (widget.type == ApplyType.agentApply ||
        widget.type == ApplyType.quickApply) {
      _runApply();
    } else if (widget.type == ApplyType.smartComment) {
      _fetchSmartComment();
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _teamNameController.dispose();
    _projectIdeaController.dispose();
    super.dispose();
  }

  Future<void> _runApply() async {
    final userId = widget.userId ?? context.read<UserProvider>().userId;
    final jobId = widget.jobId;

    if (userId != null && jobId != null) {
      final result = await context.read<JobsProvider>().applyToJobAsync(userId, jobId);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isDone = result != null;
          _errorText = result == null ? 'Could not submit application through API.' : null;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
        _isDone = false;
        _errorText = 'Missing user or job information for API apply.';
      });
    }
  }

  Future<void> _fetchSmartComment() async {
    final userId = widget.userId ?? context.read<UserProvider>().userId;
    if (userId == null) {
      setState(() {
        _isLoading = false;
        _errorText = 'Please sign in to generate a smart comment.';
      });
      return;
    }

    final person = widget.person ?? widget.company;
    final postTopic = widget.postTopic ?? widget.role;
    final comment = await context.read<JobsProvider>().fetchSmartComment(
      userId: userId,
      person: person,
      role: widget.role,
      postTopic: postTopic,
      company: widget.linkedInCompany,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        _generatedComment = comment;
        _errorText = comment == null ? 'Could not generate comment from API.' : null;
      });
    }
  }

  Future<void> _submitForm() async {
    setState(() {
      _errorText = 'No concrete registration API is configured for this form.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.textTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _buildContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_errorText != null) return _buildError();
    if (_isDone) return _buildSuccess();

    switch (widget.type) {
      case ApplyType.agentApply:
        return _buildAgentApply();
      case ApplyType.quickApply:
        return _buildQuickApply();
      case ApplyType.hackathonForm:
        return _buildHackathonForm();
      case ApplyType.smartComment:
        return _buildSmartComment();
    }
  }

  Widget _buildAgentApply() {
    return Column(
      children: [
        const Icon(Icons.rocket_launch_rounded,
            size: 48, color: MassarTheme.secondaryColor),
        const SizedBox(height: 16),
        Text(
          _isLoading
              ? context.tr('applying_via_agent')
              : 'Ready to apply',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Applying for ${widget.role} at ${widget.company}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: context.textSecondary),
        ),
        const SizedBox(height: 24),
        if (_isLoading) ...[
          const CircularProgressIndicator(
            color: MassarTheme.secondaryColor,
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('preparing_application'),
            style: TextStyle(color: context.textTertiary, fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickApply() {
    return Column(
      children: [
        const Icon(Icons.emoji_events,
            size: 48, color: Color(0xFFFF9F43)),
        const SizedBox(height: 16),
        Text(
          _isLoading
              ? context.tr('registering')
              : context.tr('registration'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.company,
          style: TextStyle(fontSize: 14, color: context.textSecondary),
        ),
        const SizedBox(height: 24),
        if (_isLoading)
          const CircularProgressIndicator(
            color: Color(0xFFFF9F43),
            strokeWidth: 3,
          ),
      ],
    );
  }

  Widget _buildHackathonForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              const Icon(Icons.emoji_events,
                  size: 42, color: Color(0xFFFF9F43)),
              const SizedBox(height: 12),
              Text(
                '${context.tr('apply_to')} ${widget.company}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(context.tr('team_name'),
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _teamNameController,
          style: TextStyle(fontSize: 15, color: context.textPrimary),
          decoration: InputDecoration(
            hintText: 'e.g., Code Titans',
            hintStyle: TextStyle(color: context.textTertiary),
            filled: true,
            fillColor: context.surfaceColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        const SizedBox(height: 16),
        Text(context.tr('project_idea'),
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _projectIdeaController,
          maxLines: 3,
          style: TextStyle(fontSize: 15, color: context.textPrimary),
          decoration: InputDecoration(
            hintText: 'Describe your project idea...',
            hintStyle: TextStyle(color: context.textTertiary),
            filled: true,
            fillColor: context.surfaceColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
        const SizedBox(height: 16),
        Text(context.tr('team_size'),
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textSecondary)),
        const SizedBox(height: 8),
        Row(
          children: ['1', '2-3', '4-5', '5+'].map((size) {
            final isSelected = _teamSize == size;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _teamSize = size),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFFF9F43).withAlpha(50)
                        : context.surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFFF9F43)
                          : context.dividerThin,
                    ),
                  ),
                  child: Text(
                    size,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected
                          ? const Color(0xFFFF9F43)
                          : context.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submitForm,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF9F43),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(context.tr('submit_application'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _buildSmartComment() {
    if (_isLoading) {
      return Column(
        children: [
          const Icon(Icons.auto_awesome,
              size: 42, color: MassarTheme.secondaryColor),
          const SizedBox(height: 16),
          Text(context.tr('drafting_comment'),
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary)),
          const SizedBox(height: 24),
          const CircularProgressIndicator(
            color: MassarTheme.secondaryColor,
            strokeWidth: 3,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              const Icon(Icons.auto_awesome,
                  size: 42, color: MassarTheme.secondaryColor),
              const SizedBox(height: 12),
              Text(context.tr('comment_ready'),
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: MassarTheme.secondaryColor.withAlpha(75)),
          ),
          child: Text(
            _generatedComment ?? '',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: context.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _isLoading = true);
                    _fetchSmartComment();
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(context.tr('regenerate')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textSecondary,
                    side: BorderSide(color: context.dividerThin),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_generatedComment != null && _generatedComment!.isNotEmpty) {
                      Clipboard.setData(ClipboardData(text: _generatedComment!));
                    }
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.tr('comment_copied')),
                        backgroundColor: MassarTheme.secondaryColor,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(context.tr('copy')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MassarTheme.secondaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSuccess() {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [MassarTheme.secondaryColor, Color(0xFF00B894)],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: MassarTheme.secondaryColor.withAlpha(100),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.check_rounded,
              color: Colors.white, size: 40),
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('success'),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.type == ApplyType.agentApply
              ? 'Application submitted for ${widget.role} at ${widget.company}!\nWe\'ll track it for you.'
              : 'You\'re registered for ${widget.company}!\nWe\'ll keep you updated.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: context.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: MassarTheme.secondaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(context.tr('done'),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Icon(Icons.error_outline, size: 52, color: Color(0xFFFF6B6B)),
        const SizedBox(height: 16),
        Text(
          'Action failed',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _errorText ?? 'Something went wrong.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: context.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: MassarTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Close',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
