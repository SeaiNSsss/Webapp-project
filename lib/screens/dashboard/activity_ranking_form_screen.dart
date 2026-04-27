import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class ActivityRankingFormScreen extends StatefulWidget {
  final User user;

  const ActivityRankingFormScreen({super.key, required this.user});

  @override
  State<ActivityRankingFormScreen> createState() => _ActivityRankingFormScreenState();
}

class _ActivityRankingFormScreenState extends State<ActivityRankingFormScreen> {
  static const int _rowCount = 10;

  final List<TextEditingController> _happyActivityControllers = List.generate(
    _rowCount,
    (_) => TextEditingController(),
  );
  final List<TextEditingController> _sadActivityControllers = List.generate(
    _rowCount,
    (_) => TextEditingController(),
  );
  final List<TextEditingController> _funScoreControllers = List.generate(
    _rowCount,
    (_) => TextEditingController(text: '0'),
  );
  final List<TextEditingController> _successScoreControllers = List.generate(
    _rowCount,
    (_) => TextEditingController(text: '0'),
  );
  final List<TextEditingController> _socialScoreControllers = List.generate(
    _rowCount,
    (_) => TextEditingController(text: '0'),
  );

  final Map<int, int> _existingEntryIds = {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    for (final c in _happyActivityControllers) {
      c.dispose();
    }
    for (final c in _sadActivityControllers) {
      c.dispose();
    }
    for (final c in _funScoreControllers) {
      c.dispose();
    }
    for (final c in _successScoreControllers) {
      c.dispose();
    }
    for (final c in _socialScoreControllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _currentWeekTag() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return monday.toIso8601String().split('T').first;
  }

  int _scoreFrom(TextEditingController controller) {
    final value = int.tryParse(controller.text) ?? 0;
    return value.clamp(0, 10);
  }

  Future<void> _loadFormData() async {
    setState(() => _loading = true);
    final result = await ApiService.getSchedules(widget.user.id);
    if (!mounted) return;

    if (result['success'] != true) {
      setState(() => _loading = false);
      return;
    }

    final weekTag = _currentWeekTag();
    final rows = result['schedules'] as List<dynamic>;
    final loadedIds = <int, int>{};

    for (var i = 0; i < _rowCount; i++) {
      _happyActivityControllers[i].clear();
      _sadActivityControllers[i].clear();
      _funScoreControllers[i].text = '0';
      _successScoreControllers[i].text = '0';
      _socialScoreControllers[i].text = '0';
    }

    for (final item in rows) {
      final map = item as Map<String, dynamic>;
      final description = (map['description'] ?? '').toString();
      if (!description.startsWith('BA_FORM2|')) continue;

      final parts = description.split('|');
      final data = <String, String>{};
      for (final p in parts.skip(1)) {
        final idx = p.indexOf('=');
        if (idx > 0) data[p.substring(0, idx)] = p.substring(idx + 1);
      }

      if (data['week'] != weekTag) continue;
      final rank = int.tryParse(data['rank'] ?? '');
      if (rank == null || rank < 1 || rank > _rowCount) continue;

      final row = rank - 1;
      _happyActivityControllers[row].text = (map['title'] ?? '').toString();
      _sadActivityControllers[row].text = data['sad'] ?? '';
      _funScoreControllers[row].text = (int.tryParse(data['fun'] ?? '') ?? 0).toString();
      _successScoreControllers[row].text = (int.tryParse(data['success'] ?? '') ?? 0).toString();
      _socialScoreControllers[row].text = (int.tryParse(data['social'] ?? '') ?? 0).toString();

      final id = map['id'] as int?;
      if (id != null) loadedIds[row] = id;
    }

    setState(() {
      _existingEntryIds
        ..clear()
        ..addAll(loadedIds);
      _loading = false;
    });
  }

  Future<void> _saveFormData() async {
    setState(() => _loading = true);

    for (final scheduleId in _existingEntryIds.values.toSet()) {
      await ApiService.deleteSchedule(scheduleId: scheduleId, userId: widget.user.id);
    }
    _existingEntryIds.clear();

    final weekTag = _currentWeekTag();
    int success = 0;
    int toSave = 0;

    for (var i = 0; i < _rowCount; i++) {
      final happy = _happyActivityControllers[i].text.trim();
      final sad = _sadActivityControllers[i].text.trim();
      final fun = _scoreFrom(_funScoreControllers[i]);
      final successScore = _scoreFrom(_successScoreControllers[i]);
      final social = _scoreFrom(_socialScoreControllers[i]);

      if (happy.isEmpty && sad.isEmpty && fun == 0 && successScore == 0 && social == 0) {
        continue;
      }

      toSave++;
      final description =
          'BA_FORM2|week=$weekTag|rank=${i + 1}|fun=$fun|success=$successScore|social=$social|sad=$sad';

      final addResult = await ApiService.addSchedule(
        userId: widget.user.id,
        title: happy,
        description: description,
        time: '00:00',
        iconName: 'format_list_numbered',
        color: 'teal',
      );

      if (addResult['success'] == true) success++;
    }

    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('บันทึกฟอร์ม 2 แล้ว $success/$toSave รายการ')),
    );
    _loadFormData();
  }

  Widget _scoreInput(TextEditingController controller) {
    return SizedBox(
      width: 56,
      height: 38,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        onChanged: (value) {
          if (value.isEmpty) {
            controller.text = '0';
          } else {
            final parsed = int.tryParse(value) ?? 0;
            if (parsed > 10) controller.text = '10';
          }
          controller.selection = TextSelection.collapsed(offset: controller.text.length);
        },
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  TableCell _headerCell(String text, {double height = 58}) {
    return TableCell(
      verticalAlignment: TableCellVerticalAlignment.middle,
      child: Container(
        height: height,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(6),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แบบบันทึกการจัดลำดับกิจกรรม (ฟอร์ม 2)'),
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
                          border: TableBorder.all(color: const Color(0xFFBDBDBD)),
                          columnWidths: const {
                            0: FixedColumnWidth(60),
                            1: FixedColumnWidth(220),
                            2: FixedColumnWidth(90),
                            3: FixedColumnWidth(90),
                            4: FixedColumnWidth(90),
                            5: FixedColumnWidth(60),
                            6: FixedColumnWidth(220),
                          },
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(color: Color(0xFFF3F3F3)),
                              children: [
                                _headerCell('ลำดับ', height: 84),
                                _headerCell('กิจกรรมสร้างสุข\n🙂', height: 84),
                                _headerCell('คะแนนสุข\n(0-10)', height: 84),
                                _headerCell('คะแนนสำเร็จ\n(0-10)', height: 84),
                                _headerCell('คะแนนสังคม\n(0-10)', height: 84),
                                _headerCell('ลำดับ', height: 84),
                                _headerCell('กิจกรรมสร้างทุกข์\n🙁', height: 84),
                              ],
                            ),
                            ...List.generate(_rowCount, (index) {
                              final rank = index + 1;
                              return TableRow(
                                children: [
                                  _cellText('$rank'),
                                  _cellInput(_happyActivityControllers[index]),
                                  _cellWidget(_scoreInput(_funScoreControllers[index])),
                                  _cellWidget(_scoreInput(_successScoreControllers[index])),
                                  _cellWidget(_scoreInput(_socialScoreControllers[index])),
                                  _cellText('$rank'),
                                  _cellInput(_sadActivityControllers[index]),
                                ],
                              );
                            }),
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
                      onPressed: _saveFormData,
                      icon: const Icon(Icons.save),
                      label: const Text('บันทึกแบบฟอร์ม 2'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue, foregroundColor: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _cellText(String text) => SizedBox(height: 54, child: Center(child: Text(text)));

  Widget _cellWidget(Widget child) => SizedBox(height: 54, child: Center(child: child));

  Widget _cellInput(TextEditingController c) {
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: TextField(
          controller: c,
          decoration: const InputDecoration(isDense: true, border: InputBorder.none),
        ),
      ),
    );
  }
}
