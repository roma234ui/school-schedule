import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ScheduleApp());

const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
const dayNames = ['Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница', 'Суббота'];

class Lesson {
  Lesson({required this.subject, required this.start, required this.end,
    this.room = '', this.teacher = '', this.homework = ''});
  String subject, start, end, room, teacher, homework;

  Map<String, dynamic> toJson() => {
    'subject': subject, 'start': start, 'end': end, 'room': room,
    'teacher': teacher, 'homework': homework,
  };
  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
    subject: j['subject'] ?? '', start: j['start'] ?? '08:00',
    end: j['end'] ?? '08:45', room: j['room'] ?? '',
    teacher: j['teacher'] ?? '', homework: j['homework'] ?? '',
  );
}

class ScheduleApp extends StatelessWidget {
  const ScheduleApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Моё расписание',
    theme: ThemeData(
      useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF10131B),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6485FF), brightness: Brightness.dark),
      cardTheme: CardThemeData(color: const Color(0xFF1A2030), elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xFF20283A),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      ),
    ),
    home: const ScheduleHome(),
  );
}

class ScheduleHome extends StatefulWidget {
  const ScheduleHome({super.key});
  @override
  State<ScheduleHome> createState() => _ScheduleHomeState();
}

class _ScheduleHomeState extends State<ScheduleHome> {
  int selectedDay = DateTime.now().weekday.clamp(1, 6) - 1;
  List<List<Lesson>> schedule = List.generate(6, (_) => <Lesson>[]);
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('schedule_data');
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List;
        schedule = List.generate(6, (i) =>
          (decoded[i] as List).map((e) => Lesson.fromJson(Map<String, dynamic>.from(e))).toList()
            ..sort((a,b) => a.start.compareTo(b.start)));
      } catch (_) {}
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('schedule_data',
      jsonEncode(schedule.map((d) => d.map((l) => l.toJson()).toList()).toList()));
  }

  Future<void> _editLesson({Lesson? lesson, int? index}) async {
    final result = await showDialog<Lesson>(
      context: context, builder: (_) => LessonDialog(lesson: lesson));
    if (result == null) return;
    setState(() {
      if (index == null) {
        schedule[selectedDay].add(result);
      } else {
        schedule[selectedDay][index] = result;
      }
      schedule[selectedDay].sort((a,b) => a.start.compareTo(b.start));
    });
    await _save();
  }

  Future<void> _deleteLesson(int index) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Удалить урок?'),
      content: const Text('Урок будет удалён из расписания.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
      ],
    ));
    if (yes == true) { setState(() => schedule[selectedDay].removeAt(index)); await _save(); }
  }

  @override
  Widget build(BuildContext context) {
    final lessons = schedule[selectedDay];
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('МОЁ РАСПИСАНИЕ', style: TextStyle(fontSize: 12, letterSpacing: 2, color: Color(0xFF9AA9D0))),
          Text('Школьный дневник', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(tooltip: 'О приложении', icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(context: context, applicationName: 'Моё расписание',
              applicationVersion: '1.0', children: const [Text('Личное расписание уроков. Данные хранятся на этом устройстве.')]))
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: loading ? null : () => _editLesson(),
        icon: const Icon(Icons.add), label: const Text('Добавить урок'),
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 8), child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF354B9A), Color(0xFF26345F)]),
              borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ТВОЯ НЕДЕЛЯ', style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white70)),
                SizedBox(height: 5), Text('Всё по расписанию', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                SizedBox(height: 3), Text('Добавляй уроки и записывай домашку', style: TextStyle(fontSize: 12, color: Colors.white70)),
              ])),
              const Icon(Icons.calendar_month_rounded, size: 42, color: Colors.white),
            ]),
          )),
          SizedBox(height: 66, child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal, itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(days[i]), selected: selectedDay == i,
              onSelected: (_) => setState(() => selectedDay = i),
              showCheckmark: false, padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            ),
          )),
          Padding(padding: const EdgeInsets.fromLTRB(20, 7, 20, 10), child: Row(children: [
            Expanded(child: Text(dayNames[selectedDay], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
            Text('${lessons.length} ${_lessonWord(lessons.length)}', style: const TextStyle(color: Colors.white60)),
          ])),
          Expanded(child: lessons.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(
                mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 76, height: 76, decoration: BoxDecoration(
                    color: const Color(0xFF20283A), borderRadius: BorderRadius.circular(24)),
                    child: const Icon(Icons.event_note_rounded, size: 36, color: Color(0xFF8EA5FF))),
                  const SizedBox(height: 16),
                  const Text('На этот день пока нет уроков', textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 7),
                  const Text('Нажми «Добавить урок», чтобы заполнить расписание',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                ])))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                itemCount: lessons.length,
                itemBuilder: (_, i) {
                  final l = lessons[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _editLesson(lesson: l, index: i),
                      child: Padding(padding: const EdgeInsets.all(15), child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(width: 5, height: 70, decoration: BoxDecoration(
                            color: const Color(0xFF7892FF), borderRadius: BorderRadius.circular(8))),
                          const SizedBox(width: 13),
                          SizedBox(width: 72, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(l.start, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 5),
                            Text(l.end, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          ])),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(l.subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 7),
                            Wrap(spacing: 12, runSpacing: 5, children: [
                              if (l.room.isNotEmpty) _meta(Icons.meeting_room_outlined, 'Каб. ${l.room}'),
                              if (l.teacher.isNotEmpty) _meta(Icons.person_outline, l.teacher),
                            ]),
                            if (l.homework.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8),
                              child: Text('ДЗ: ${l.homework}', maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFB6C3EF), fontSize: 12))),
                          ])),
                          PopupMenuButton<String>(
                            onSelected: (v) { if (v == 'edit') _editLesson(lesson: l, index: i); else _deleteLesson(i); },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Изменить')),
                              PopupMenuItem(value: 'delete', child: Text('Удалить')),
                            ],
                          ),
                        ])),
                    ),
                  );
                },
              )),
        ]),
      ),
    );
  }

  Widget _meta(IconData icon, String value) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: Colors.white54), const SizedBox(width: 4),
    Text(value, style: const TextStyle(color: Colors.white60, fontSize: 11)),
  ]);
  String _lessonWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'урок';
    if ([2,3,4].contains(n % 10) && !(n % 100 >= 12 && n % 100 <= 14)) return 'урока';
    return 'уроков';
  }
}

class LessonDialog extends StatefulWidget {
  const LessonDialog({super.key, this.lesson});
  final Lesson? lesson;
  @override
  State<LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<LessonDialog> {
  final form = GlobalKey<FormState>();
  late final subject = TextEditingController(text: widget.lesson?.subject ?? '');
  late final start = TextEditingController(text: widget.lesson?.start ?? '08:30');
  late final end = TextEditingController(text: widget.lesson?.end ?? '09:15');
  late final room = TextEditingController(text: widget.lesson?.room ?? '');
  late final teacher = TextEditingController(text: widget.lesson?.teacher ?? '');
  late final homework = TextEditingController(text: widget.lesson?.homework ?? '');

  @override
  void dispose() {
    for (final c in [subject,start,end,room,teacher,homework]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.lesson == null ? 'Новый урок' : 'Изменить урок'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Form(
      key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: subject, decoration: const InputDecoration(labelText: 'Предмет *', prefixIcon: Icon(Icons.book_outlined)),
          validator: (v) => v == null || v.trim().isEmpty ? 'Введи название предмета' : null),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextFormField(controller: start, decoration: const InputDecoration(labelText: 'Начало', hintText: '08:30'))),
          const SizedBox(width: 10),
          Expanded(child: TextFormField(controller: end, decoration: const InputDecoration(labelText: 'Конец', hintText: '09:15'))),
        ]),
        const SizedBox(height: 10),
        TextFormField(controller: room, decoration: const InputDecoration(labelText: 'Кабинет', prefixIcon: Icon(Icons.meeting_room_outlined))),
        const SizedBox(height: 10),
        TextFormField(controller: teacher, decoration: const InputDecoration(labelText: 'Учитель', prefixIcon: Icon(Icons.person_outline))),
        const SizedBox(height: 10),
        TextFormField(controller: homework, minLines: 2, maxLines: 4,
          decoration: const InputDecoration(labelText: 'Домашнее задание', alignLabelWithHint: true, prefixIcon: Icon(Icons.edit_note))),
      ]),
    ))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
      FilledButton(onPressed: () {
        if (!form.currentState!.validate()) return;
        Navigator.pop(context, Lesson(subject: subject.text.trim(),
          start: start.text.trim().isEmpty ? '08:30' : start.text.trim(),
          end: end.text.trim().isEmpty ? '09:15' : end.text.trim(),
          room: room.text.trim(), teacher: teacher.text.trim(), homework: homework.text.trim()));
      }, child: const Text('Сохранить')),
    ],
  );
}
