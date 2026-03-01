import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/user_provider.dart';

// ─── Fallback tips when backend unavailable ───────────────────────────────────

const List<String> _fallbackTips = [
  'Research the company mission and recent news',
  'Prepare 2-3 skill examples with measurable outcomes',
  'Have 2 questions ready to ask at the end',
  'Practice your 90-second personal pitch',
];

// ─── Screens ──────────────────────────────────────────────────────────────────

class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  JobItem? _selectedJob;

  @override
  Widget build(BuildContext context) {
    if (_selectedJob != null) {
      return _PrepHub(
        job: _selectedJob!,
        onBack: () => setState(() => _selectedJob = null),
      );
    }
    return _JobPicker(onSelect: (job) => setState(() => _selectedJob = job));
  }
}

// ─── Job picker ───────────────────────────────────────────────────────────────

class _JobPicker extends StatelessWidget {
  final Function(JobItem) onSelect;
  const _JobPicker({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final jobsProvider = context.watch<JobsProvider>();
    final saved = jobsProvider.acceptedJobs;
    final appliedIds = jobsProvider.appliedJobIds;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Interview Prep',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Select a job to practice for',
              style: TextStyle(fontSize: 13, color: context.textSecondary),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: saved.isEmpty
                  ? Center(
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
                            child: Icon(
                              Icons.mic_none_rounded,
                              size: 28,
                              color: context.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No saved jobs',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Save jobs from Discover to practice',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final job = saved[i];
                        final isApplied = appliedIds.contains(job.id);
                        return GestureDetector(
                          onTap: () => onSelect(job),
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
                                      child: Icon(
                                        Icons.business_rounded,
                                        color: context.textTertiary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                          Text(
                                            job.company,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: context.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: MassarTheme.primaryColor
                                            .withAlpha(20),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.mic_rounded,
                                        color: MassarTheme.primaryColor,
                                        size: 17,
                                      ),
                                    ),
                                  ],
                                ),
                                if (isApplied) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFFFA726,
                                      ).withAlpha(20),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(
                                          0xFFFFA726,
                                        ).withAlpha(50),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.hourglass_top_rounded,
                                          size: 12,
                                          color: Color(0xFFFFA726),
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Applied — waiting for response',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFFFFA726),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Prep hub (tabs: Tips / Mock Interview) ───────────────────────────────────

class _PrepHub extends StatefulWidget {
  final JobItem job;
  final VoidCallback onBack;
  const _PrepHub({required this.job, required this.onBack});

  @override
  State<_PrepHub> createState() => _PrepHubState();
}

class _PrepHubState extends State<_PrepHub>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isApplied = context.watch<JobsProvider>().appliedJobIds.contains(
      widget.job.id,
    );

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: widget.onBack,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 15,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.job.cleanTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.job.company,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (isApplied)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFA726).withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFFFA726).withAlpha(50),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hourglass_top_rounded,
                      size: 13,
                      color: Color(0xFFFFA726),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Applied — waiting for response',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFFFA726),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Tab bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: MassarTheme.primaryColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: context.textSecondary,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Tips'),
                  Tab(text: 'Mock Interview'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                const _TipsTab(tips: _fallbackTips),
                _MockInterview(job: widget.job),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tips tab ─────────────────────────────────────────────────────────────────

class _TipsTab extends StatelessWidget {
  final List<String> tips;
  const _TipsTab({required this.tips});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      itemCount: tips.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: MassarTheme.primaryColor.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MassarTheme.primaryColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tips[i],
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: context.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Mock Interview ───────────────────────────────────────────────────────────

enum _MsgType { question, answer, feedback, thinking }

class _Msg {
  final _MsgType type;
  final String text;
  _Msg(this.type, this.text);
}

class _MockInterview extends StatefulWidget {
  final JobItem job;
  const _MockInterview({required this.job});

  @override
  State<_MockInterview> createState() => _MockInterviewState();
}

class _MockInterviewState extends State<_MockInterview> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _started = false;
  bool _recording = false;
  Timer? _recordTimer;
  int _recordSeconds = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _recordTimer?.cancel();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<_Msg> _messagesFromProvider(JobsProvider provider) {
    final out = <_Msg>[];
    for (final m in provider.interviewMessages) {
      switch (m.role) {
        case 'interviewer':
          out.add(_Msg(_MsgType.question, m.content));
          break;
        case 'candidate':
          out.add(_Msg(_MsgType.answer, m.content));
          break;
        case 'feedback':
          out.add(_Msg(_MsgType.feedback, m.content));
          break;
      }
    }
    return out;
  }

  int _questionCount(JobsProvider provider) {
    return provider.interviewMessages
        .where((m) => m.role == 'interviewer')
        .length;
  }

  void _start() async {
    final userId = context.read<UserProvider>().userId;
    if (userId == null) return;

    setState(() => _started = true);
    await context.read<JobsProvider>().startInterview(userId, widget.job.id);
    if (mounted) _scrollToBottom();
  }

  void _submitAnswer(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final provider = context.read<JobsProvider>();
    if (provider.interviewLoading) return;

    final userId = context.read<UserProvider>().userId;
    if (userId == null) return;

    _ctrl.clear();
    await provider.answerInterview(userId, trimmed);
    if (mounted) _scrollToBottom();
  }

  void _toggleRecord() {
    if (_recording) {
      _recordTimer?.cancel();
      setState(() {
        _recording = false;
        _recordSeconds = 0;
      });
      _submitAnswer('(Voice response recorded — type your answer to use the real interview.)');
    } else {
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  String get _recordLabel {
    final m = _recordSeconds ~/ 60;
    final s = _recordSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _restart() {
    context.read<JobsProvider>().resetInterview();
    setState(() => _started = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JobsProvider>();
    final msgs = _messagesFromProvider(provider);
    final qCount = _questionCount(provider);

    if (!_started) return _StartScreen(job: widget.job, onStart: _start);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              Text(
                'Question ${(qCount).clamp(1, 5)} of 5',
                style: TextStyle(fontSize: 12, color: context.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (qCount / 5).clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: context.surfaceColor,
                    valueColor: const AlwaysStoppedAnimation(
                      MassarTheme.primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (provider.interviewError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFF6B6B).withAlpha(80)),
              ),
              child: Text(
                provider.interviewError!,
                style: TextStyle(
                  fontSize: 12,
                  color: context.textPrimary,
                ),
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: msgs.length +
                (provider.interviewLoading ? 1 : 0) +
                (provider.interviewFinished ? 1 : 0),
            itemBuilder: (context, i) {
              if (i < msgs.length) return _buildMsg(msgs[i]);
              if (provider.interviewLoading) return _ThinkingBubble();
              return _FinishedCard(onRestart: _restart);
            },
          ),
        ),
        if (!provider.interviewFinished)
          _InputBar(
            ctrl: _ctrl,
            thinking: provider.interviewLoading,
            recording: _recording,
            recordLabel: _recordLabel,
            onSend: () => _submitAnswer(_ctrl.text),
            onRecord: _toggleRecord,
          ),
      ],
    );
  }

  Widget _buildMsg(_Msg msg) {
    switch (msg.type) {
      case _MsgType.question:
        return _QuestionBubble(text: msg.text);
      case _MsgType.answer:
        return _AnswerBubble(text: msg.text);
      case _MsgType.feedback:
        return _FeedbackBubble(text: msg.text);
      case _MsgType.thinking:
        return _ThinkingBubble();
    }
  }
}

// ─── Start screen ─────────────────────────────────────────────────────────────

class _StartScreen extends StatelessWidget {
  final JobItem job;
  final VoidCallback onStart;
  const _StartScreen({required this.job, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: MassarTheme.primaryColor.withAlpha(20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.mic_rounded,
                size: 34,
                color: MassarTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Mock Interview',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Practice for ${job.cleanTitle} at ${job.company}.\nAnswer questions by typing or using the mic. You\'ll receive feedback after each answer.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: onStart,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: MassarTheme.primaryColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Start Interview',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Message bubbles ──────────────────────────────────────────────────────────

class _QuestionBubble extends StatelessWidget {
  final String text;
  const _QuestionBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, right: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: MassarTheme.primaryColor.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                size: 16,
                color: MassarTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerBubble extends StatelessWidget {
  final String text;
  const _AnswerBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: MassarTheme.primaryColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _FeedbackBubble extends StatelessWidget {
  final String text;
  const _FeedbackBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MassarTheme.secondaryColor.withAlpha(15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MassarTheme.secondaryColor.withAlpha(60)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            size: 16,
            color: MassarTheme.secondaryColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Feedback',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: MassarTheme.secondaryColor,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThinkingBubble extends StatefulWidget {
  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 42),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: FadeTransition(
          opacity: _anim,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: context.textTertiary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishedCard extends StatelessWidget {
  final VoidCallback onRestart;
  const _FinishedCard({required this.onRestart});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MassarTheme.secondaryColor.withAlpha(15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MassarTheme.secondaryColor.withAlpha(60)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 36,
            color: MassarTheme.secondaryColor,
          ),
          const SizedBox(height: 12),
          Text(
            'Interview complete!',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Review the feedback above to improve your answers.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: context.textSecondary),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onRestart,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Practice again',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Input bar ────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool thinking;
  final bool recording;
  final String recordLabel;
  final VoidCallback onSend;
  final VoidCallback onRecord;

  const _InputBar({
    required this.ctrl,
    required this.thinking,
    required this.recording,
    required this.recordLabel,
    required this.onSend,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.dividerThin)),
      ),
      child: recording
          ? _RecordingBar(label: recordLabel, onStop: onRecord)
          : Row(
              children: [
                // Mic button
                GestureDetector(
                  onTap: thinking ? null : onRecord,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: thinking
                          ? context.surfaceColor
                          : MassarTheme.primaryColor.withAlpha(20),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mic_rounded,
                      size: 20,
                      color: thinking
                          ? context.textTertiary
                          : MassarTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Text field
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    enabled: !thinking,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    maxLines: 3,
                    minLines: 1,
                    style: TextStyle(fontSize: 14, color: context.textPrimary),
                    decoration: InputDecoration(
                      hintText: thinking
                          ? 'Interviewer is responding...'
                          : 'Type your answer...',
                      hintStyle: TextStyle(
                        color: context.textTertiary,
                        fontSize: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: context.surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Send button
                GestureDetector(
                  onTap: thinking ? null : onSend,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: thinking
                          ? context.surfaceColor
                          : MassarTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      size: 19,
                      color: thinking ? context.textTertiary : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _RecordingBar extends StatelessWidget {
  final String label;
  final VoidCallback onStop;
  const _RecordingBar({required this.label, required this.onStop});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Color(0xFFFF6B6B),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Recording  $label',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFF6B6B),
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onStop,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B6B),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Done',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
