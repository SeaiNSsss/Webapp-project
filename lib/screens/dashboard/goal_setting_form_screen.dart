import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class GoalSettingFormScreen extends StatefulWidget {
  final User user;

  const GoalSettingFormScreen({super.key, required this.user});

  @override
  State<GoalSettingFormScreen> createState() => _GoalSettingFormScreenState();
}

class _GoalSettingFormScreenState extends State<GoalSettingFormScreen> {
  final List<TextEditingController> _goalControllers = List.generate(
    3,
    (_) => TextEditingController(),
  );
  final Map<int, int> _existingEntryIds = {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  @override
  void dispose() {
    for (final c in _goalControllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _currentWeekTag() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return monday.toIso8601String().split('T').first;
  }

  Future<void> _loadGoals() async {
    setState(() => _loading = true);
    final result = await ApiService.getSchedules(widget.user.id);
    if (!mounted) return;

    if (result['success'] != true) {
      setState(() => _loading = false);
      return;
    }

    for (final c in _goalControllers) {
      c.clear();
    }

    final weekTag = _currentWeekTag();
    final rows = result['schedules'] as List<dynamic>;
    final loaded = <int, int>{};

    for (final item in rows) {
      final map = item as Map<String, dynamic>;
      final description = (map['description'] ?? '').toString();
      if (!description.startsWith('BA_FORM3|')) continue;

      final parts = description.split('|');
      final data = <String, String>{};
      for (final p in parts.skip(1)) {
        final idx = p.indexOf('=');
        if (idx > 0) data[p.substring(0, idx)] = p.substring(idx + 1);
      }
      if (data['week'] != weekTag) continue;

      final row = int.tryParse(data['row'] ?? '');
      if (row == null || row < 1 || row > _goalControllers.length) continue;

      _goalControllers[row - 1].text = (map['title'] ?? '').toString();
      final id = map['id'] as int?;
      if (id != null) loaded[row - 1] = id;
    }

    setState(() {
      _existingEntryIds
        ..clear()
        ..addAll(loaded);
      _loading = false;
    });
  }

  Future<void> _saveGoals() async {
    setState(() => _loading = true);

    for (final id in _existingEntryIds.values.toSet()) {
      await ApiService.deleteSchedule(scheduleId: id, userId: widget.user.id);
    }
    _existingEntryIds.clear();

    final weekTag = _currentWeekTag();
    int toSave = 0;
    int success = 0;

    for (var i = 0; i < _goalControllers.length; i++) {
      final goal = _goalControllers[i].text.trim();
      if (goal.isEmpty) continue;

      toSave++;
      final result = await ApiService.addSchedule(
        userId: widget.user.id,
        title: goal,
        description: 'BA_FORM3|week=$weekTag|row=${i + 1}',
        time: '00:00',
        iconName: 'flag',
        color: 'purple',
      );
      if (result['success'] == true) success++;
    }

    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('บันทึกฟอร์ม 3 แล้ว $success/$toSave รายการ')),
    );
    _loadGoals();
  }

  Widget _goalRow(int index) {
    return SizedBox(
      height: 64,
      child: TextField(
        controller: _goalControllers[index],
        maxLines: 2,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แบบบันทึกการตั้งเป้าหมาย (ฟอร์ม 3)'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryBlue,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: Text(
                      'แบบบันทึกการตั้งเป้าหมาย\n(SMART goal)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'คำชี้แจง: โปรดตั้งเป้าหมายสำหรับการวางแผนกิจกรรมในครั้งต่อไป เพื่อเพิ่มกิจกรรมที่รู้สึกพอใจ',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Table(
                    border: TableBorder.all(color: const Color(0xFFBDBDBD)),
                    columnWidths: const {0: FlexColumnWidth()},
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFFF3F3F3)),
                        children: [
                          SizedBox(
                            height: 44,
                            child: Center(
                              child: Text('เป้าหมาย', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                      TableRow(children: [_goalRow(0)]),
                      TableRow(children: [_goalRow(1)]),
                      TableRow(children: [_goalRow(2)]),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('หมายเหตุ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('1. ความชัดเจน (Specific) ชัดเจน เข้าใจง่าย และระบุว่าอยากจะทำอะไร'),
                  const Text('2. สามารถวัดได้ (Measurable) รู้ว่าบรรลุเป้าหมายแล้วอย่างไร'),
                  const Text('3. ทำได้จริง (Achievable) เหมาะสมกับสภาพร่างกายและชีวิตประจำวัน'),
                  const Text('4. เป็นไปได้สมเหตุสมผล (Realistic) ไม่เกินกำลังและทรัพยากรที่มี'),
                  const Text('5. กรอบเวลาชัดเจน (Time Bound) กำหนดเวลาเพื่อให้บรรลุเป้าหมาย'),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveGoals,
                      icon: const Icon(Icons.save),
                      label: const Text('บันทึกแบบฟอร์ม 3'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
