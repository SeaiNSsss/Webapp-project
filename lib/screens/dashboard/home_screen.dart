import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../services/supabase_service.dart';
import 'activity_ranking_form_screen.dart';
import 'goal_setting_form_screen.dart';
import '../../theme/app_theme.dart';
import 'activity_schedule_form_screen.dart';
import 'caretaker_screen.dart';
import 'history_screen.dart';
import 'mini_games_screen.dart';
import 'nutrition_screen.dart';
import 'settings_screen.dart';
import 'test_screen.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _latestTestResult;
  Map<String, dynamic>? _latestBrainwave;
  bool _healthLoaded = false;

  StreamSubscription? _testResultSub;
  StreamSubscription? _brainwaveSub;

  @override
  void initState() {
    super.initState();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    final userId = widget.user.id;

    _testResultSub = SupabaseService.client
        .from('test_results')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('test_date', ascending: false)
        .limit(1)
        .listen((data) {
      if (!mounted) return;
      setState(() {
        _healthLoaded = true;
        if (data.isNotEmpty) {
          _latestTestResult = data.first;
        }
      });
    }, onError: (_) {
      _loadTestResultFallback();
    });

    _brainwaveSub = SupabaseService.client
        .from('brainwave_data')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('recorded_at', ascending: false)
        .limit(1)
        .listen((data) {
      if (!mounted) return;
      setState(() {
        _healthLoaded = true;
        if (data.isNotEmpty) {
          _latestBrainwave = data.first;
        }
      });
    }, onError: (_) {
      _loadBrainwaveFallback();
    });
  }

  Future<void> _loadTestResultFallback() async {
    try {
      final result = await ApiService.getTestResults(widget.user.id);
      if (!mounted) return;
      setState(() {
        _healthLoaded = true;
        if (result['success'] == true &&
            result['results'] != null &&
            (result['results'] as List).isNotEmpty) {
          _latestTestResult = (result['results'] as List).first;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _healthLoaded = true);
    }
  }

  Future<void> _loadBrainwaveFallback() async {
    try {
      final result = await ApiService.getBrainwaveData(widget.user.id);
      if (!mounted) return;
      setState(() {
        if (result['success'] == true &&
            result['data'] != null &&
            (result['data'] as List).isNotEmpty) {
          _latestBrainwave = (result['data'] as List).first;
        }
      });
    } catch (_) {}
  }

  Future<void> _reloadHealthData() async {
    try {
      final testResult = await ApiService.getTestResults(widget.user.id);
      final brainResult = await ApiService.getBrainwaveData(widget.user.id);
      if (!mounted) return;

      setState(() {
        if (testResult['success'] == true &&
            testResult['results'] != null &&
            (testResult['results'] as List).isNotEmpty) {
          _latestTestResult = (testResult['results'] as List).first;
        }
        if (brainResult['success'] == true &&
            brainResult['data'] != null &&
            (brainResult['data'] as List).isNotEmpty) {
          _latestBrainwave = (brainResult['data'] as List).first;
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _testResultSub?.cancel();
    _brainwaveSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHealthSummaryCard(),
                    const SizedBox(height: 20),
                    _buildPrimaryAssessmentCard(),
                    const SizedBox(height: 20),
                    _buildFormSection(),
                    const SizedBox(height: 28),
                    _buildActivitySection(),
                    const SizedBox(height: 14),
                    _buildQuickAction(
                      icon: Icons.history_rounded,
                      label: 'ดูประวัติการใช้งาน',
                      gradient: const [Color(0xFF6C63FF), Color(0xFF8B7FFF)],
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HistoryScreen(user: widget.user),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A7FC1), Color(0xFF6BA3E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A7FC1).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              image: widget.user.avatarUrl != null && widget.user.avatarUrl!.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(widget.user.avatarUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: widget.user.avatarUrl == null || widget.user.avatarUrl!.isEmpty
                ? Center(
                    child: Text(
                      (widget.user.fullName ?? widget.user.username).isNotEmpty
                          ? (widget.user.fullName ?? widget.user.username)[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4A7FC1),
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'สวัสดี!',
                  style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                ),
                Text(
                  widget.user.fullName ?? widget.user.username,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(user: widget.user),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.settings_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getStressDisplay(String? stressLevel) {
    switch (stressLevel) {
      case 'normal':
        return {'label': 'ปกติ', 'color': const Color(0xFF4CAF50)};
      case 'mild':
        return {'label': 'ซึมเศร้าเล็กน้อย', 'color': const Color(0xFFFFC107)};
      case 'moderate':
        return {'label': 'ซึมเศร้าปานกลาง', 'color': const Color(0xFFFF9800)};
      case 'high':
      case 'severe':
        return {'label': 'ซึมเศร้ารุนแรง', 'color': const Color(0xFFF44336)};
      default:
        return {'label': 'ยังไม่ได้ทดสอบ', 'color': Colors.grey};
    }
  }

  Widget _buildHealthSummaryCard() {
    final stressLevel = _latestTestResult?['stress_level'];
    final stressScore = _latestTestResult?['stress_score'] as int?;
    final depressionScore = _latestTestResult?['depression_score'] as int?;
    final display = _getStressDisplay(stressLevel);
    final Color statusColor = display['color'] as Color;

    final attention = (_latestBrainwave?['attention_score'] as num?)?.toDouble();
    final alpha = (_latestBrainwave?['alpha_wave'] as num?)?.toDouble();
    final beta = (_latestBrainwave?['beta_wave'] as num?)?.toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor.withValues(alpha: 0.08), statusColor.withValues(alpha: 0.03)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_graph, color: statusColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'สรุปสุขภาพสมอง',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              const Spacer(),
              if (!_healthLoaded)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_latestTestResult != null) ...[
            Text(
              display['label'] as String,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
            Text(
              'TGDS: ${stressScore ?? depressionScore ?? '-'}/30 คะแนน',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            if (_latestTestResult?['test_date'] != null)
              Text(
                'ทดสอบล่าสุด: ${_formatDate(_latestTestResult!['test_date'])}',
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
          ] else ...[
            const Text(
              'ยังไม่ได้ทดสอบ',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            Text(
              'ทำแบบทดสอบ TGDS หรือ MMSE เพื่อประเมินผล',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
          if (attention != null || alpha != null || beta != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (attention != null) _buildMiniStatChip('Attention', '${attention.round()}%'),
                if (alpha != null) _buildMiniStatChip('Alpha', alpha.toStringAsFixed(1)),
                if (beta != null) _buildMiniStatChip('Beta', beta.toStringAsFixed(1)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniStatChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$label: $value', style: const TextStyle(fontSize: 11)),
    );
  }

  Widget _buildActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'กิจกรรมเสริม',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'หลังทำแบบทดสอบและแบบบันทึกแล้ว สามารถทำกิจกรรมเพิ่มได้',
          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildGradientActivityCard(
                icon: Icons.people_alt_rounded,
                label: 'ผู้ดูแล',
                subtitle: 'ติดต่อผู้ดูแลของคุณ',
                colors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CaretakerScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildGradientActivityCard(
                icon: Icons.sports_esports_rounded,
                label: 'เกมคลายเครียด',
                subtitle: 'บริหารสมองด้วยมินิเกม',
                colors: const [Color(0xFF11998e), Color(0xFF38ef7d)],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MiniGamesScreen(user: widget.user)),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildFeaturedActivityCard(
          icon: Icons.restaurant_rounded,
          title: 'โภชนาการคลายเครียด',
          subtitle: 'อาหารและสารอาหารที่ช่วยลดความเครียด พร้อมสรรพคุณ',
          colors: const [Color(0xFFFF7E5F), Color(0xFFFEB47B)],
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NutritionScreen()),
            );
          },
        ),
        const SizedBox(height: 22),
        _buildTipCard(
          icon: Icons.self_improvement_rounded,
          title: 'หายใจลึกๆ 4-7-8',
          description: 'หายใจเข้า 4 วินาที กลั้น 7 วินาที หายใจออก 8 วินาที ช่วยลดความเครียดทันที',
          color: const Color(0xFF6C63FF),
        ),
        _buildTipCard(
          icon: Icons.directions_walk_rounded,
          title: 'เดินเล่น 15 นาที',
          description: 'การเดินเล่นในธรรมชาติช่วยลดระดับ cortisol และช่วยผ่อนคลาย',
          color: const Color(0xFF4CAF50),
        ),
      ],
    );
  }

  Widget _buildPrimaryAssessmentCard() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TestScreen(user: widget.user)),
        ).then((_) => _reloadHealthData());
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF6B6B), Color(0xFFFF8E8E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.quiz_rounded, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'เริ่มจากแบบทดสอบ',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ทำแบบประเมิน TGDS / MMSE ก่อน เพื่อวางแผนการดูแลต่อ',
                    style: TextStyle(fontSize: 14, color: Colors.white),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildFormSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'แบบบันทึกที่ควรทำต่อ',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        _buildFeaturedActivityCard(
          icon: Icons.calendar_view_week_rounded,
          title: 'แบบบันทึกตารางกิจกรรม',
          subtitle: 'ฟอร์ม 1: บันทึกรายชั่วโมงตลอด 7 วัน',
          colors: const [Color(0xFF4ECDC4), Color(0xFF44A08D)],
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ActivityScheduleFormScreen(user: widget.user),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildFeaturedActivityCard(
          icon: Icons.format_list_numbered_rounded,
          title: 'แบบบันทึกการจัดลำดับกิจกรรม',
          subtitle: 'ฟอร์ม 2: เรียงกิจกรรมและให้คะแนนความพึงพอใจ',
          colors: const [Color(0xFF7F7FD5), Color(0xFF86A8E7)],
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ActivityRankingFormScreen(user: widget.user),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildFeaturedActivityCard(
          icon: Icons.flag_rounded,
          title: 'แบบบันทึกการตั้งเป้าหมาย',
          subtitle: 'ฟอร์ม 3: ตั้ง SMART goal สำหรับสัปดาห์ถัดไป',
          colors: const [Color(0xFFB06AB3), Color(0xFF4568DC)],
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GoalSettingFormScreen(user: widget.user),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildGradientActivityCard({
    required IconData icon,
    required String label,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.85)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedActivityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.9)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTipCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500], height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    List<Color> gradient = const [Color(0xFF4A7FC1), Color(0xFF6BA3E8)],
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 30),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }
}
