import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:agrostream_mobile/features/map/providers/map_providers.dart';


// ── Провайдеры ────────────────────────────────────────────────────────────────

final irrigationLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(agroRepositoryProvider).getIrrigationLogs();
});

final irrigationAnalysisProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(agroRepositoryProvider).getIrrigationPatternAnalysis();
});

// ── Виджет вкладки История с Календарём ──────────────────────────────────────

class IrrigationCalendarTab extends ConsumerStatefulWidget {
  final ScrollController scrollController;

  const IrrigationCalendarTab({super.key, required this.scrollController});

  @override
  ConsumerState<IrrigationCalendarTab> createState() => _IrrigationCalendarTabState();
}

class _IrrigationCalendarTabState extends ConsumerState<IrrigationCalendarTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  static const _primaryColor = Color(0xFF2E7D32);
  static const _waterColor = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
  }

  // Возвращает список записей для конкретного дня
  List<Map<String, dynamic>> _logsForDay(
    List<Map<String, dynamic>> allLogs,
    DateTime day,
  ) {
    final dayStr =
        "${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}";
    return allLogs.where((l) => l['date'] == dayStr).toList();
  }

  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<void> _toggleIrrigation(
    List<Map<String, dynamic>> allLogs,
    DateTime day,
  ) async {
    final dayLogs = _logsForDay(allLogs, day);
    final repo = ref.read(agroRepositoryProvider);

    if (dayLogs.isEmpty) {
      // Показываем диалог для добавления
      await _showAddDialog(repo, day);
    } else {
      // Удаляем все записи за этот день
      for (final log in dayLogs) {
        await repo.deleteIrrigationLog(log['id']);
      }
      ref.invalidate(irrigationLogsProvider);
      ref.invalidate(irrigationAnalysisProvider);
    }
  }

  Future<void> _showAddDialog(dynamic repo, DateTime day) async {
    String? selectedTime;
    int? duration;
    final durationCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.water_drop, color: _waterColor),
              const SizedBox(width: 8),
              Text(
                "Полив ${day.day}.${day.month}.${day.year}",
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Время суток:", style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _timeChip("Утро", "morning", selectedTime, (v) => setS(() => selectedTime = v)),
                  _timeChip("День", "afternoon", selectedTime, (v) => setS(() => selectedTime = v)),
                  _timeChip("Вечер", "evening", selectedTime, (v) => setS(() => selectedTime = v)),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: durationCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Длительность (мин)",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.timer_outlined),
                ),
                onChanged: (v) => duration = int.tryParse(v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("ОТМЕНА"),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _waterColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.check, color: Colors.white),
              label: const Text("СОХРАНИТЬ", style: TextStyle(color: Colors.white)),
              onPressed: () async {
                Navigator.pop(ctx);
                await repo.addIrrigationLog(
                  date: _formatDate(day),
                  timeOfDay: selectedTime,
                  durationMinutes: duration,
                );
                ref.invalidate(irrigationLogsProvider);
                ref.invalidate(irrigationAnalysisProvider);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeChip(
    String label,
    String value,
    String? selected,
    ValueChanged<String> onSelected,
  ) {
    final isSelected = selected == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: _waterColor.withOpacity(0.2),
      checkmarkColor: _waterColor,
      onSelected: (_) => onSelected(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(irrigationLogsProvider);
    final analysisAsync = ref.watch(irrigationAnalysisProvider);

    return logsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: _primaryColor)),
      error: (e, _) => Center(child: Text("Ошибка: $e")),
      data: (logs) {
        final selectedLogs = _selectedDay != null
            ? _logsForDay(logs, _selectedDay!)
            : <Map<String, dynamic>>[];

        return ListView(
          controller: widget.scrollController,
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // ── Календарь ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: TableCalendar(
                firstDay: DateTime.utc(2025, 1, 1),
                lastDay: DateTime.utc(2027, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                calendarFormat: CalendarFormat.month,
                startingDayOfWeek: StartingDayOfWeek.monday,
                locale: 'ru_RU',
                eventLoader: (day) => _logsForDay(logs, day),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: _primaryColor.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: const BoxDecoration(
                    color: _primaryColor,
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: const BoxDecoration(
                    color: _waterColor,
                    shape: BoxShape.circle,
                  ),
                  markersMaxCount: 1,
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                onPageChanged: (focused) {
                  _focusedDay = focused;
                },
              ),
            ),

            // ── Кнопка "Отметить полив" ───────────────────────────────────
            if (_selectedDay != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: _buildToggleButton(logs),
              ),

            // ── Детали выбранного дня ─────────────────────────────────────
            if (selectedLogs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      "Записи о поливе",
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...selectedLogs.map((log) => _buildLogCard(log, logs)),
                  ],
                ),
              ),

            // ── Разделитель ───────────────────────────────────────────────
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Divider(),
            ),

            // ── AI Анализ паттернов ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_outlined, color: _primaryColor),
                      const SizedBox(width: 8),
                      const Text(
                        "ИИ Анализ паттернов",
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  analysisAsync.when(
                    loading: () => const LinearProgressIndicator(color: _primaryColor),
                    error: (e, _) => Text("$e", style: const TextStyle(color: Colors.red)),
                    data: (analysis) => _buildAnalysisCard(analysis),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToggleButton(List<Map<String, dynamic>> logs) {
    final hasLog = _logsForDay(logs, _selectedDay!).isNotEmpty;
    return GestureDetector(
      onTap: () => _toggleIrrigation(logs, _selectedDay!),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: hasLog
                ? [_waterColor, const Color(0xFF0D47A1)]
                : [Colors.grey.shade200, Colors.grey.shade300],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: hasLog
              ? [BoxShadow(color: _waterColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasLog ? Icons.water_drop : Icons.water_drop_outlined,
              color: hasLog ? Colors.white : Colors.grey.shade600,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              hasLog ? "✓ Поливал(а) в этот день" : "Отметить полив",
              style: TextStyle(
                color: hasLog ? Colors.white : Colors.grey.shade700,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log, List<Map<String, dynamic>> allLogs) {
    final timeLabels = {'morning': '🌅 Утро', 'afternoon': '☀️ День', 'evening': '🌙 Вечер'};
    return Card(
      elevation: 0,
      color: _waterColor.withOpacity(0.06),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: _waterColor,
          child: Icon(Icons.water_drop, color: Colors.white, size: 18),
        ),
        title: Text(
          timeLabels[log['time_of_day']] ?? 'Время не указано',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: log['duration_minutes'] != null
            ? Text("${log['duration_minutes']} минут")
            : const Text("Длительность не указана"),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () async {
            await ref.read(agroRepositoryProvider).deleteIrrigationLog(log['id']);
            ref.invalidate(irrigationLogsProvider);
            ref.invalidate(irrigationAnalysisProvider);
          },
        ),
      ),
    );
  }

  Widget _buildAnalysisCard(Map<String, dynamic> analysis) {
    final total = analysis['total_irrigations'] ?? 0;
    final interval = analysis['avg_interval_days'];
    final time = analysis['preferred_time'];
    final recommendation = analysis['recommendation'] ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: _primaryColor.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Статистика в ряд
          Row(
            children: [
              _statBox("$total", "Поливов", Icons.history),
              const SizedBox(width: 12),
              _statBox(
                interval != null ? "${interval}д" : "—",
                "Интервал",
                Icons.calendar_today,
              ),
              const SizedBox(width: 12),
              _statBox(time ?? "—", "Время", Icons.access_time),
            ],
          ),
          const SizedBox(height: 14),
          // Рекомендация ИИ
          if (recommendation.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                recommendation,
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statBox(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            Text(label,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
