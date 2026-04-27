import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import 'settings_screen.dart';

enum AssessmentType { tgds, mmse }
enum MmseEducationLevel { illiterate, primary, higher }

class TestScreen extends StatefulWidget {
  final User? user;

  const TestScreen({super.key, this.user});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> with SingleTickerProviderStateMixin {
  bool _hasStarted = false;
  int _currentQuestion = 0;
  final List<int> _answers = [];
  int? _selectedAnswer;
  AssessmentType _selectedAssessment = AssessmentType.tgds;
  MmseEducationLevel _mmseEducationLevel = MmseEducationLevel.primary;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  static const List<String> _tgdsAnswerOptions = ['ใช่', 'ไม่ใช่'];
  static const List<String> _mmseAnswerOptions = ['ทำได้ถูกต้อง', 'ทำไม่ได้/ผิด'];

  static const List<Map<String, dynamic>> _tgdsQuestions = [
    {'question': 'ท่านพอใจกับชีวิตความเป็นอยู่ขณะนี้', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านไม่อยากทำในสิ่งที่เคยสนใจหรือทำเป็นประจำ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกชีวิตของท่านช่วงนี้ว่างเปล่า ไม่รู้จะทำอะไร', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกเบื่อหน่ายบ่อยๆ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านหวังว่าจะมีสิ่งที่ดีเกิดขึ้นในวันหน้า', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านมีเรื่องกังวลตลอดเวลา และเลิกคิดไม่ได้', 'yesScore': 1, 'noScore': 0},
    {'question': 'ส่วนใหญ่แล้วท่านรู้สึกอารมณ์ดี', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านรู้สึกกลัวว่าจะมีเรื่องไม่ดีเกิดกับท่าน', 'yesScore': 1, 'noScore': 0},
    {'question': 'ส่วนใหญ่ท่านรู้สึกมีความสุข', 'yesScore': 0, 'noScore': 1},
    {'question': 'บ่อยครั้งที่ท่านรู้สึกไม่มีที่พึ่ง', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกกระวนกระวาย กระสับกระส่ายบ่อยๆ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านชอบอยู่กับบ้านมากกว่าที่จะออกนอกบ้าน', 'yesScore': 1, 'noScore': 0},
    {'question': 'บ่อยครั้งที่ท่านรู้สึกวิตกกังวลเกี่ยวกับชีวิตข้างหน้า', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านคิดว่าความจำท่านไม่ดีเท่ากับคนอื่น', 'yesScore': 1, 'noScore': 0},
    {'question': 'การมีชีวิตอยู่ถึงปัจจุบันนี้เป็นเรื่องน่ายินดีหรือไม่', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านรู้สึกหมดกำลังใจหรือเศร้าใจบ่อยๆ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกว่าชีวิตของท่านช่วงนี้ไม่มีคุณค่า', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกกังวลมากกับชีวิตที่ผ่านมา', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกว่าชีวิตนี้ยังมีเรื่องน่าสนุกอีกมาก', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านรู้สึกลำบากที่จะเริ่มต้นทำอะไรใหม่', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกกระตือรือร้น', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านรู้สึกสิ้นหวัง', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านคิดว่าคนอื่นดีกว่าท่าน', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านอารมณ์เสียง่ายกับเรื่องเล็กๆ น้อยๆ อยู่เสมอ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกอยากร้องไห้บ่อยๆ', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านมีความตั้งใจทำสิ่งใดสิ่งหนึ่งได้ไม่นาน', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านรู้สึกสดชื่นในเวลาตื่นนอนตอนเช้า', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านไม่อยากพบปะพูดคุยกับคนอื่น', 'yesScore': 1, 'noScore': 0},
    {'question': 'ท่านตัดสินใจอะไรได้เร็ว', 'yesScore': 0, 'noScore': 1},
    {'question': 'ท่านมีจิตใจสบายแจ่มใสเหมือนก่อน', 'yesScore': 0, 'noScore': 1},
  ];

  static const List<Map<String, dynamic>> _mmseQuestions = [
    {'section': 'Orientation for Time', 'question': 'ตอบวันที่ได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Time', 'question': 'ตอบวันในสัปดาห์ได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Time', 'question': 'ตอบเดือนได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Time', 'question': 'ตอบปีได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Time', 'question': 'ตอบฤดูกาลได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Place', 'question': 'ตอบชื่อสถานที่ได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Place', 'question': 'ตอบตำแหน่ง/ชั้นของสถานที่ได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Place', 'question': 'ตอบเขต/อำเภอได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Place', 'question': 'ตอบจังหวัดได้ถูกต้อง', 'score': 1},
    {'section': 'Orientation for Place', 'question': 'ตอบภาคได้ถูกต้อง', 'score': 1},
    {'section': 'Registration', 'question': 'จำคำที่ 1 ได้', 'score': 1},
    {'section': 'Registration', 'question': 'จำคำที่ 2 ได้', 'score': 1},
    {'section': 'Registration', 'question': 'จำคำที่ 3 ได้', 'score': 1},
    {'section': 'Attention/Calculation', 'question': 'ตอบข้อคำนวณ/สะกดถอยหลัง ข้อที่ 1 ถูกต้อง', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Attention/Calculation', 'question': 'ตอบข้อคำนวณ/สะกดถอยหลัง ข้อที่ 2 ถูกต้อง', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Attention/Calculation', 'question': 'ตอบข้อคำนวณ/สะกดถอยหลัง ข้อที่ 3 ถูกต้อง', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Attention/Calculation', 'question': 'ตอบข้อคำนวณ/สะกดถอยหลัง ข้อที่ 4 ถูกต้อง', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Attention/Calculation', 'question': 'ตอบข้อคำนวณ/สะกดถอยหลัง ข้อที่ 5 ถูกต้อง', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Recall', 'question': 'ระลึกคำที่ 1 ได้', 'score': 1},
    {'section': 'Recall', 'question': 'ระลึกคำที่ 2 ได้', 'score': 1},
    {'section': 'Recall', 'question': 'ระลึกคำที่ 3 ได้', 'score': 1},
    {'section': 'Naming', 'question': 'บอกชื่อวัตถุชิ้นที่ 1 ได้ถูกต้อง', 'score': 1},
    {'section': 'Naming', 'question': 'บอกชื่อวัตถุชิ้นที่ 2 ได้ถูกต้อง', 'score': 1},
    {'section': 'Repetition', 'question': 'พูดตามประโยคได้ถูกต้อง', 'score': 1},
    {'section': 'Verbal command', 'question': 'ทำคำสั่งข้อ 1 ถูกต้อง', 'score': 1},
    {'section': 'Verbal command', 'question': 'ทำคำสั่งข้อ 2 ถูกต้อง', 'score': 1},
    {'section': 'Verbal command', 'question': 'ทำคำสั่งข้อ 3 ถูกต้อง', 'score': 1},
    {'section': 'Written command', 'question': 'อ่านคำสั่งและทำตามได้', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Writing', 'question': 'เขียนประโยคที่มีความหมายได้', 'score': 1, 'requiresLiteracy': true},
    {'section': 'Visuo-construction', 'question': 'วาดรูปห้าเหลี่ยมซ้อนกันได้ถูกต้อง', 'score': 1},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeInOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _activeQuestions {
    if (_selectedAssessment == AssessmentType.tgds) return _tgdsQuestions;
    if (_mmseEducationLevel == MmseEducationLevel.illiterate) {
      return _mmseQuestions.where((q) => q['requiresLiteracy'] != true).toList();
    }
    return _mmseQuestions;
  }

  int get _maxScore => _activeQuestions.fold<int>(0, (sum, q) => sum + (q['score'] as int? ?? 1));

  String get _currentTitle {
    if (!_hasStarted) return 'แบบทดสอบ';
    return _selectedAssessment == AssessmentType.tgds ? 'แบบประเมิน TGDS' : 'แบบประเมิน MMSE-Thai 2002';
  }

  void _startTest() {
    setState(() {
      _hasStarted = true;
      _currentQuestion = 0;
      _answers.clear();
      _selectedAnswer = null;
    });
    _animController.reset();
    _animController.forward();
  }

  void _selectAnswer(int optionIndex) {
    final question = _activeQuestions[_currentQuestion];
    final int score;
    if (_selectedAssessment == AssessmentType.tgds) {
      score = optionIndex == 0 ? question['yesScore'] as int : question['noScore'] as int;
    } else {
      score = optionIndex == 0 ? (question['score'] as int? ?? 1) : 0;
    }

    setState(() => _selectedAnswer = optionIndex);
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _answers.add(score);
        _selectedAnswer = null;
      });
      if (_currentQuestion < _activeQuestions.length - 1) {
        _animController.reset();
        _animController.forward();
        setState(() => _currentQuestion++);
      } else {
        _showResults();
      }
    });
  }

  Map<String, dynamic> _interpretTgds(int totalScore) {
    if (totalScore <= 12) {
      return {'title': 'ปกติ', 'subtitle': 'Normal', 'color': const Color(0xFF4CAF50), 'icon': Icons.sentiment_very_satisfied, 'stressLevel': 'normal', 'recommendation': 'ไม่พบภาวะซึมเศร้า อยู่ในเกณฑ์ปกติ'};
    } else if (totalScore <= 18) {
      return {'title': 'ซึมเศร้าเล็กน้อย', 'subtitle': 'Mild Depression (TGDS)', 'color': const Color(0xFFFFC107), 'icon': Icons.sentiment_satisfied, 'stressLevel': 'mild', 'recommendation': 'ควรติดตามอาการและเพิ่มกิจกรรมเชิงบวกในชีวิตประจำวัน'};
    } else if (totalScore <= 24) {
      return {'title': 'ซึมเศร้าปานกลาง', 'subtitle': 'Moderate Depression (TGDS)', 'color': const Color(0xFFFF9800), 'icon': Icons.sentiment_neutral, 'stressLevel': 'moderate', 'recommendation': 'ควรปรึกษาผู้เชี่ยวชาญด้านสุขภาพจิตเพื่อประเมินเพิ่มเติม'};
    }
    return {'title': 'ซึมเศร้ารุนแรง', 'subtitle': 'Severe Depression (TGDS)', 'color': const Color(0xFFF44336), 'icon': Icons.sentiment_very_dissatisfied, 'stressLevel': 'high', 'recommendation': 'ควรเข้าพบแพทย์หรือจิตแพทย์โดยเร็ว'};
  }

  Map<String, dynamic> _interpretMmse(int totalScore) {
    final bool impaired;
    final String cutOffText;
    if (_mmseEducationLevel == MmseEducationLevel.illiterate) {
      impaired = totalScore <= 14;
      cutOffText = 'เกณฑ์อ่านไม่ออกเขียนไม่ได้: <= 14 จาก 23';
    } else if (_mmseEducationLevel == MmseEducationLevel.primary) {
      impaired = totalScore <= 17;
      cutOffText = 'เกณฑ์ประถมศึกษา: <= 17 จาก 30';
    } else {
      impaired = totalScore <= 22;
      cutOffText = 'เกณฑ์สูงกว่าประถม: <= 22 จาก 30';
    }

    if (impaired) {
      return {
        'title': 'สงสัยภาวะสมองเสื่อม',
        'subtitle': 'Cognitive Impairment Suspected',
        'color': const Color(0xFFFF9800),
        'icon': Icons.warning_amber_rounded,
        'stressLevel': 'moderate',
        'recommendation': 'ผลอยู่ในช่วงที่ควรส่งต่อประเมินโดยบุคลากรทางการแพทย์',
        'extra': cutOffText,
      };
    }
    return {
      'title': 'ไม่เข้าเกณฑ์ภาวะสมองเสื่อม',
      'subtitle': 'Within Normal Range',
      'color': const Color(0xFF4CAF50),
      'icon': Icons.check_circle_outline,
      'stressLevel': 'normal',
      'recommendation': 'ผลยังไม่เข้าเกณฑ์สงสัยภาวะสมองเสื่อม ควรติดตามเป็นระยะ',
      'extra': cutOffText,
    };
  }

  Future<void> _showResults() async {
    final totalScore = _answers.fold<int>(0, (a, b) => a + b);
    final interpretation = _selectedAssessment == AssessmentType.tgds ? _interpretTgds(totalScore) : _interpretMmse(totalScore);

    if (widget.user != null && _selectedAssessment == AssessmentType.tgds) {
      await ApiService.saveTestResult(
        userId: widget.user!.id,
        stressScore: totalScore,
        depressionScore: totalScore,
        stressLevel: interpretation['stressLevel'] as String,
      );
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _buildResultSheet(totalScore, _maxScore, interpretation),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios, color: AppColors.primaryBlue), onPressed: () => Navigator.pop(context)),
        title: Text(_currentTitle, style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600)),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              if (widget.user != null) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(user: widget.user!)));
              }
            },
            icon: Icon(Icons.settings, color: AppColors.primaryBlue),
          ),
        ],
      ),
      body: Padding(padding: const EdgeInsets.all(20), child: _hasStarted ? _buildQuiz() : _buildStart()),
    );
  }

  Widget _buildStart() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAssessmentSelector(),
          const SizedBox(height: 16),
          _buildAssessmentInfo(),
          const SizedBox(height: 16),
          if (_selectedAssessment == AssessmentType.mmse) _buildMmseOptions(),
          if (_selectedAssessment == AssessmentType.mmse) const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _startTest,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text('เริ่มทำแบบประเมิน', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentSelector() {
    Widget card({required AssessmentType type, required IconData icon, required String title, required String subtitle}) {
      final selected = _selectedAssessment == type;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _selectedAssessment = type),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryBlue.withOpacity(0.08) : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? AppColors.primaryBlue : Colors.grey.shade300, width: selected ? 2 : 1),
            ),
            child: Column(
              children: [
                Icon(icon, color: selected ? AppColors.primaryBlue : Colors.grey.shade700),
                const SizedBox(height: 8),
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? AppColors.primaryBlue : Colors.black87)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        card(type: AssessmentType.tgds, icon: Icons.mood, title: 'TGDS', subtitle: 'คัดกรองซึมเศร้า'),
        const SizedBox(width: 10),
        card(type: AssessmentType.mmse, icon: Icons.psychology_alt_rounded, title: 'MMSE', subtitle: 'คัดกรองสมองเสื่อม'),
      ],
    );
  }

  Widget _buildAssessmentInfo() {
    final bool isTgds = _selectedAssessment == AssessmentType.tgds;
    final String title = isTgds ? 'Thai Geriatric Depression Scale' : 'MMSE-Thai 2002';
    final String detail = isTgds
        ? 'จำนวนคำถาม 30 ข้อ, ใช้เวลา 5-8 นาที, คะแนนเต็ม 30'
        : 'แบบประเมินสภาพสมองเบื้องต้น 11 หมวด, ใช้สำหรับผู้ประเมินบันทึกผลถูก/ผิด';
    final String caution = isTgds
        ? 'ใช้เพื่อคัดกรองเบื้องต้น ไม่ใช้แทนการวินิจฉัย'
        : 'แนะนำให้ผู้ดูแลหรือบุคลากรสาธารณสุขเป็นผู้กรอกระหว่างสัมภาษณ์';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.blue.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue, fontSize: 16)),
          const SizedBox(height: 8),
          Text(detail, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          Text(caution, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _buildMmseOptions() {
    Widget chip(MmseEducationLevel level, String label) {
      final selected = _mmseEducationLevel == level;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _mmseEducationLevel = level),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade300)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('เลือกระดับการศึกษาเพื่อใช้เกณฑ์แปลผล', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip(MmseEducationLevel.illiterate, 'อ่านไม่ออกเขียนไม่ได้'),
              chip(MmseEducationLevel.primary, 'ประถมศึกษา'),
              chip(MmseEducationLevel.higher, 'สูงกว่าประถม'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuiz() {
    final questions = _activeQuestions;
    final question = questions[_currentQuestion];
    final progress = (_currentQuestion + 1) / questions.length;
    final answerOptions = _selectedAssessment == AssessmentType.tgds ? _tgdsAnswerOptions : _mmseAnswerOptions;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('ข้อ ${_currentQuestion + 1} / ${questions.length}', style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('${(progress * 100).round()}%', style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress, minHeight: 8, borderRadius: BorderRadius.circular(6), valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue)),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.primaryBlue.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectedAssessment == AssessmentType.mmse)
                    Text('${question['section']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                  if (_selectedAssessment == AssessmentType.mmse) const SizedBox(height: 6),
                  Text('${question['question']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...List.generate(answerOptions.length, (index) {
              final selected = _selectedAnswer == index;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _selectAnswer(index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primaryBlue.withOpacity(0.1) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: selected ? AppColors.primaryBlue : Colors.grey.shade300, width: selected ? 2 : 1),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(answerOptions[index], style: TextStyle(fontSize: 15, fontWeight: selected ? FontWeight.w600 : FontWeight.w400))),
                        if (selected) Icon(Icons.check_circle, color: AppColors.primaryBlue),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildResultSheet(int totalScore, int maxScore, Map<String, dynamic> interpretation) {
    final Color color = interpretation['color'] as Color;
    final double percentage = maxScore == 0 ? 0 : totalScore / maxScore;
    final bool isMmse = _selectedAssessment == AssessmentType.mmse;

    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Icon(interpretation['icon'] as IconData, size: 54, color: color),
            const SizedBox(height: 12),
            Text(interpretation['title'] as String, style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: color), textAlign: TextAlign.center),
            Text(interpretation['subtitle'] as String, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  Text('$totalScore / $maxScore', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: color)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: percentage, minHeight: 8, borderRadius: BorderRadius.circular(8), valueColor: AlwaysStoppedAnimation<Color>(color)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.2))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('สรุปผล', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                  const SizedBox(height: 6),
                  Text(interpretation['recommendation'] as String),
                  if (interpretation['extra'] != null) ...[
                    const SizedBox(height: 8),
                    Text('${interpretation['extra']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                  ],
                ],
              ),
            ),
            if (!isMmse && totalScore >= 25) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.shade300)),
                child: Text('หากมีความคิดทำร้ายตนเอง โทร 1323 ได้ตลอด 24 ชั่วโมง', style: TextStyle(color: Colors.red.shade700)),
              ),
            ],
            if (_selectedAssessment == AssessmentType.mmse) ...[
              const SizedBox(height: 10),
              Text('หมายเหตุ: MMSE ในแอปนี้เป็นแบบช่วยบันทึกคะแนนสำหรับผู้ประเมิน', style: TextStyle(fontSize: 12, color: Colors.grey.shade600), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    child: const Text('ปิด'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        _hasStarted = false;
                        _currentQuestion = 0;
                        _answers.clear();
                        _selectedAnswer = null;
                      });
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue),
                    child: const Text('ทำแบบทดสอบใหม่', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
