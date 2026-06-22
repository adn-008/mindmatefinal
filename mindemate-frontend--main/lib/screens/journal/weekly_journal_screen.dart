import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/primary_button.dart';

class WeeklyJournalEntry {
  final String id;
  final String content;
  final DateTime createdAt;

  WeeklyJournalEntry({
    required this.id,
    required this.content,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'created_at': createdAt.toIso8601String(),
      };

  factory WeeklyJournalEntry.fromJson(Map<String, dynamic> json) =>
      WeeklyJournalEntry(
        id: json['id'] as String,
        content: json['content'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class WeeklyJournalScreen extends ConsumerStatefulWidget {
  const WeeklyJournalScreen({super.key});

  @override
  ConsumerState<WeeklyJournalScreen> createState() => _WeeklyJournalScreenState();
}

class _WeeklyJournalScreenState extends ConsumerState<WeeklyJournalScreen> {
  static const String _storageKey = 'weekly_journals_key';
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final _contentController = TextEditingController();
  List<WeeklyJournalEntry> _entries = [];
  bool _isLoading = true;
  bool _isSaving = false;
  Timer? _countdownTimer;
  Duration? _timeRemaining;

  @override
  void initState() {
    super.initState();
    _loadJournalData();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadJournalData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final jsonString = await _storage.read(key: _storageKey);
      if (jsonString != null) {
        final List<dynamic> list = json.decode(jsonString);
        _entries = list.map((item) => WeeklyJournalEntry.fromJson(item)).toList();
        // Sort: newest first
        _entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    } catch (_) {
      _entries = [];
    }

    _checkLockStatus();

    setState(() {
      _isLoading = false;
    });
  }

  void _checkLockStatus() {
    _countdownTimer?.cancel();
    if (_entries.isEmpty) {
      _timeRemaining = null;
      return;
    }

    final lastEntry = _entries.first;
    final nextAllowedTime = lastEntry.createdAt.add(const Duration(days: 7));
    final now = DateTime.now();

    if (now.isBefore(nextAllowedTime)) {
      _timeRemaining = nextAllowedTime.difference(now);
      _startCountdown(nextAllowedTime);
    } else {
      _timeRemaining = null;
    }
  }

  void _startCountdown(DateTime nextAllowedTime) {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      if (now.isBefore(nextAllowedTime)) {
        setState(() {
          _timeRemaining = nextAllowedTime.difference(now);
        });
      } else {
        timer.cancel();
        setState(() {
          _timeRemaining = null;
        });
      }
    });
  }

  Future<void> _handleSave() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء كتابة تأملاتك الأسبوعية أولاً', textAlign: TextAlign.right),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final newEntry = WeeklyJournalEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: content,
        createdAt: DateTime.now(),
      );

      _entries.insert(0, newEntry);
      final jsonString = json.encode(_entries.map((e) => e.toJson()).toList());
      await _storage.write(key: _storageKey, value: jsonString);

      _contentController.clear();
      _checkLockStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ مذكراتك الأسبوعية بنجاح! نراك الأسبوع القادم.', textAlign: TextAlign.right),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل حفظ المذكرات. حاول مرة أخرى.', textAlign: TextAlign.right),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _formatArabicDate(DateTime date) {
    final months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatDuration(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    return '$days أيام و $hours ساعة و $minutes دقيقة و $seconds ثانية';
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = _timeRemaining != null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface.withValues(alpha: 0.9),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'المذكرات الأسبوعية',
          style: TextStyle(
            color: AppColors.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Feature Info Header
                  Text(
                    isLocked ? 'مكتملة للأسبوع الحالي' : 'مساحة التأمل الأسبوعي',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: AppColors.primary,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'مذكرات الـ 7 أيام',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'مساحة هادئة للتأمل وتلخيص أحداث أسبوعك، متاحة للتسجيل مرة كل 7 أيام فقط لتتبع نضوجك النفسي وسلامك الداخلي.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 24),

                  if (isLocked) ...[
                    // Locked Card with Countdown
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.lock_clock_rounded,
                            color: AppColors.primary,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'المذكرات مغلقة حالياً',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'لقد قمت بكتابة تأملاتك الأسبوعية بالفعل. يمكنك تسجيل مدخلة جديدة بعد:',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Text(
                              _formatDuration(_timeRemaining!),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Editor view when Unlocked
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 20,
                            offset: Offset(0, 10),
                          )
                        ],
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'أسئلة مقترحة للتأمل الأسبوعي:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '• ما هي أبرز ثلاثة إنجازات حققتها هذا الأسبوع؟\n• ما هي التحديات التي واجهتها وكيف تعاملت معها؟\n• ما الذي تود تحسينه أو التركيز عليه في أسبوعك القادم؟',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                              height: 1.6,
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _contentController,
                            maxLines: 8,
                            enabled: !_isSaving,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.5,
                              color: AppColors.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: 'ابدأ بكتابة ملخص وتأملات أسبوعك هنا...',
                              hintStyle: const TextStyle(color: Colors.black38),
                              filled: true,
                              fillColor: AppColors.surfaceContainerLow,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _isSaving
                              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                              : PrimaryButton(
                                  text: 'حفظ وتأمين المدخلة',
                                  icon: Icons.vpn_key_rounded,
                                  onPressed: _handleSave,
                                ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),

                  // History Section
                  const Text(
                    'أرشيف مذكراتك الأسبوعية',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 16),

                  if (_entries.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 48,
                            color: AppColors.outlineVariant,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'لا توجد مذكرات أسبوعية مسجلة بعد.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _entries.length,
                      itemBuilder: (context, index) {
                        final entry = _entries[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              )
                            ],
                            border: Border.all(
                              color: AppColors.outlineVariant.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Icon(
                                    Icons.bookmark_added_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  Text(
                                    _formatArabicDate(entry.createdAt),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                entry.content,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.onSurface,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }
}
