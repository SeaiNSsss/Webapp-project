import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class ActivityScheduleFormScreen extends StatefulWidget {
  final User user;

  const ActivityScheduleFormScreen({super.key, required this.user});

  @override
  State<ActivityScheduleFormScreen> createState() => _ActivityScheduleFormScreenState();
}

class _ActivityScheduleFormScreenState extends State<ActivityScheduleFormScreen> {
  static const List<String> _days = ['จันทร์', 'อังคาร', 'พุธ', 'พฤหัส', 'ศุกร์', 'เสาร์', 'อาทิตย์'];
  static const List<Map<String, String>> _timeSlots = [
    {'label': '6-7 น.', 'start': '06:00'},
    {'label': '7-8 น.', 'start': '07:00'},
    {'label': '8-9 น.', 'start': '08:00'},
    {'label': '9-10 น.', 'start': '09:00'},
    {'label': '10-11 น.', 'start': '10:00'},
    {'label': '11-12 น.', 'start': '11:00'},
    {'label': '12-13 น.', 'start': '12:00'},
    {'label': '13-14 น.', 'start': '13:00'},
    {'label': '14-15 น.', 'start': '14:00'},
    {'label': '15-16 น.', 'start': '15:00'},
    {'label': '16-17 น.', 'start': '16:00'},
    {'label': '17-18 น.', 'start': '17:00'},
    {'label': '18-19 น.', 'start': '18:00'},
    {'label': '19-20 น.', 'start': '19:00'},
    {'label': '20-21 น.', 'start': '20:00'},
    {'label': '21-22 น.', 'start': '21:00'},
    {'label': '22-23 น.', 'start': '22:00'},
    {'label': '23-24 น.', 'start': '23:00'},
    {'label': '0-3 น.', 'start': '00:00'},
    {'label': '4-5 น.', 'start': '04:00'},
  ];

  final Map<String, TextEditingController> _activityControllers = {};
  final Map<String, TextEditingController> _scoreControllers = {};
  final Map<String, int> _existingEntryIds = {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentWeekEntries();
  }

  @override
  void dispose() {
    for (final c in _activityControllers.values) {
      c.dispose();
    }
    for (final c in _scoreControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _cellKey(String day, String slot) => '$day|$slot';

  String _currentWeekTag() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return monday.toIso8601String().split('T').first;
  }

  TextEditingController _activityControllerFor(String key) {
    return _activityControllers.putIfAbsent(key, () => TextEditingController());
  }

  TextEditingController _scoreControllerFor(String key) {
    return _scoreControllers.putIfAbsent(key, () => TextEditingController(text: '0'));
  }

  int _scoreFor(String key) {
    final v = int.tryParse(_scoreControllerFor(key).text) ?? 0;
    return v.clamp(0, 10);
  }

  void _normalizeScoreInput(TextEditingController controller, String value) {
    if (value.isEmpty) {
      controller.value = const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
      return;
    }

    final parsed = int.tryParse(value);
    if (parsed == null) {
      controller.value = const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
      return;
    }

    final normalized = parsed.clamp(0, 10).toString();
    if (normalized != value) {
      controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
  }

  Map<int, TableColumnWidth> _buildColumnWidths() {
    final widths = <int, TableColumnWidth>{0: const FixedColumnWidth(80)};
    for (var i = 0; i < _days.length; i++) {
      widths[i + 1] = const FixedColumnWidth(140);
    }
    return widths;
  }

  Future<void> _loadCurrentWeekEntries() async {
    setState(() => _loading = true);
    final result = await ApiService.getSchedules(widget.user.id);
    if (!mounted) return;
    if (result['success'] != true) {
      setState(() => _loading = false);
      return;
    }

    final weekTag = _currentWeekTag();
    final List<dynamic> schedules = result['schedules'] as List<dynamic>;
    final Map<String, _ActivityCellData> restored = {};
    final Map<String, int> restoredIds = {};

    for (final dynamic row in schedules) {
      final map = row as Map<String, dynamic>;
      final description = (map['description'] ?? '').toString();
      if (!description.startsWith('BA_FORM1|')) continue;

      final parts = description.split('|');
      final data = <String, String>{};
      for (final p in parts.skip(1)) {
        final idx = p.indexOf('=');
        if (idx > 0) data[p.substring(0, idx)] = p.substring(idx + 1);
      }
      if (data['week'] != weekTag) continue;
      final day = data['day'];
      final slot = data['slot'];
      if (day == null || slot == null) continue;
      final id = map['id'] as int?;
      if (id == null) continue;

      final key = _cellKey(day, slot);
      restored[key] = _ActivityCellData(
        activity: (map['title'] ?? '').toString(),
        score: int.tryParse(data['score'] ?? '') ?? 0,
      );
      restoredIds[key] = id;
    }

    setState(() {
      for (final c in _activityControllers.values) {
        c.clear();
      }
      for (final c in _scoreControllers.values) {
        c.text = '0';
      }
      for (final entry in restored.entries) {
        _activityControllerFor(entry.key).text = entry.value.activity;
        _scoreControllerFor(entry.key).text = entry.value.score.toString();
      }
      _existingEntryIds
        ..clear()
        ..addAll(restoredIds);
      _loading = false;
    });
  }

  Future<void> _saveToSupabase() async {
    final entries = <Map<String, dynamic>>[];
    for (final day in _days) {
      for (final slot in _timeSlots) {
        final slotLabel = slot['label']!;
        final key = _cellKey(day, slotLabel);
        final activity = _activityControllerFor(key).text.trim();
        if (activity.isEmpty) continue;
        entries.add({'day': day, 'slot': slotLabel, 'activity': activity, 'score': _scoreFor(key)});
      }
    }

    setState(() => _loading = true);
    for (final id in _existingEntryIds.values.toSet()) {
      await ApiService.deleteSchedule(scheduleId: id, userId: widget.user.id);
    }
    _existingEntryIds.clear();

    final weekTag = _currentWeekTag();
    int success = 0;
    for (final e in entries) {
      final slot = e['slot'] as String;
      final startTime = _timeSlots.firstWhere((s) => s['label'] == slot)['start']!;
      final result = await ApiService.addSchedule(
        userId: widget.user.id,
        title: e['activity'] as String,
        description: 'BA_FORM1|week=$weekTag|day=${e['day']}|slot=$slot|score=${e['score']}',
        time: startTime,
        iconName: 'calendar_month',
        color: 'teal',
      );
      if (result['success'] == true) success++;
    }

    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('บันทึกฟอร์ม 1 แล้ว $success/${entries.length} รายการ')));
    _loadCurrentWeekEntries();
  }

  Widget _buildCell(String day, Map<String, String> slot) {
    final key = _cellKey(day, slot['label']!);
    final activityController = _activityControllerFor(key);
    final scoreController = _scoreControllerFor(key);

    return Container(
      width: 140,
      height: 110,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDDDDDD))),
      child: Column(
        children: [
          Expanded(
            child: TextField(
              controller: activityController,
              maxLines: null,
              expands: true,
              keyboardType: TextInputType.multiline,
              textAlign: TextAlign.left,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(isDense: true, border: InputBorder.none),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('คะแนน', style: TextStyle(fontSize: 10)),
              const SizedBox(width: 6),
              SizedBox(
                width: 46,
                height: 30,
                child: TextField(
                  controller: scoreController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                  onChanged: (value) => _normalizeScoreInput(scoreController, value),
                  style: const TextStyle(fontSize: 12, height: 1.2),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แบบบันทึกตารางกิจกรรม (ฟอร์ม 1)'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryBlue,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Table(
                          border: TableBorder.all(color: const Color(0xFFDDDDDD)),
                          columnWidths: _buildColumnWidths(),
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(color: Color(0xFFF5F7FA)),
                              children: [_headerCell('เวลา/วัน'), ..._days.map(_headerCell)],
                            ),
                            ..._timeSlots.map((slot) => TableRow(children: [_timeCell(slot['label']!), ..._days.map((d) => _buildCell(d, slot))])),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveToSupabase,
                      icon: const Icon(Icons.save),
                      label: const Text('บันทึกแบบฟอร์ม 1'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue, foregroundColor: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _headerCell(String text) => SizedBox(height: 44, width: 120, child: Center(child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))));

  Widget _timeCell(String text) => SizedBox(height: 110, width: 80, child: Center(child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))));
}

class _ActivityCellData {
  final String activity;
  final int score;

  const _ActivityCellData({required this.activity, required this.score});
}
