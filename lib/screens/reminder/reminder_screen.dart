import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_colors.dart';
import '../../services/notification_service.dart';

class _Reminder {
  final int id;
  final String tabletName;
  final String dosage;
  final TimeOfDay time;
  final DateTime date;
  final String frequency;
  final String notes;
  bool active;

  _Reminder({
    required this.id,
    required this.tabletName,
    required this.dosage,
    required this.time,
    required this.date,
    required this.frequency,
    required this.notes,
  }) : active = true;

  String get timeString {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get dateString => DateFormat('yyyy-MM-dd').format(date);
  String get displayTime => DateFormat('hh:mm a')
      .format(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  String get displayDate => DateFormat('MMM d, yyyy').format(date);

  Map<String, dynamic> toJson() => {
        'id': id,
        'tabletName': tabletName,
        'dosage': dosage,
        'timeHour': time.hour,
        'timeMinute': time.minute,
        'date': date.toIso8601String(),
        'frequency': frequency,
        'notes': notes,
        'active': active,
      };

  factory _Reminder.fromJson(Map<String, dynamic> j) {
    final r = _Reminder(
      id: j['id'] as int,
      tabletName: j['tabletName'] as String,
      dosage: j['dosage'] as String,
      time: TimeOfDay(
          hour: j['timeHour'] as int, minute: j['timeMinute'] as int),
      date: DateTime.parse(j['date'] as String),
      frequency: j['frequency'] as String,
      notes: j['notes'] as String,
    );
    r.active = j['active'] as bool? ?? true;
    return r;
  }
}

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  static const _prefKey = 'lifelink_reminders';

  final _formKey = GlobalKey<FormState>();
  final _tabletNameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  TimeOfDay _selectedTime = TimeOfDay.now();
  DateTime _selectedDate = DateTime.now();
  String _selectedFrequency = 'once';

  final List<_Reminder> _reminders = [];
  final Set<String> _sentNotifications = {};
  Timer? _checkTimer;
  String _statusMsg = 'Monitoring active';
  bool _isSending = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadReminders().then((_) {
      _checkTimer =
          Timer.periodic(const Duration(seconds: 5), (_) => _checkReminders());
      _checkReminders();
    });
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _tabletNameCtrl.dispose();
    _dosageCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw != null) {
        final list = (jsonDecode(raw) as List)
            .map((e) => _Reminder.fromJson(e as Map<String, dynamic>))
            .toList();
        if (mounted) {
          setState(() {
            _reminders.clear();
            _reminders.addAll(list);
            _loaded = true;
          });
        }
      } else {
        if (mounted) setState(() => _loaded = true);
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _saveReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _prefKey, jsonEncode(_reminders.map((r) => r.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> _checkReminders() async {
    final now = DateTime.now();
    final currentTime =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final currentDate = DateFormat('yyyy-MM-dd').format(now);

    if (mounted) {
      setState(() {
        _statusMsg =
            '$currentTime  •  $currentDate  •  ${_reminders.length} reminder${_reminders.length == 1 ? '' : 's'}';
      });
    }

    final toRemove = <int>[];

    for (final reminder in List.of(_reminders)) {
      if (reminder.time.hour != now.hour ||
          reminder.time.minute != now.minute ||
          !reminder.active) continue;

      bool shouldFire = false;
      if (reminder.frequency == 'once') {
        shouldFire = reminder.dateString == currentDate;
      } else if (reminder.frequency == 'daily') {
        final start = DateTime(
            reminder.date.year, reminder.date.month, reminder.date.day);
        final today = DateTime(now.year, now.month, now.day);
        shouldFire = !today.isBefore(start);
      } else if (reminder.frequency == 'weekly') {
        final start = DateTime(
            reminder.date.year, reminder.date.month, reminder.date.day);
        final today = DateTime(now.year, now.month, now.day);
        final diff = today.difference(start).inDays;
        shouldFire = diff >= 0 && diff % 7 == 0;
      }

      if (!shouldFire) continue;

      final key = '${reminder.id}_${currentDate}_$currentTime';
      if (_sentNotifications.contains(key)) continue;

      await NotificationService.instance.showReminder(
        tabletName: reminder.tabletName,
        dosage: reminder.dosage,
        notes: reminder.notes.isNotEmpty ? reminder.notes : null,
      );

      _sentNotifications.add(key);
      _pruneOldKeys(currentDate);

      if (mounted) {
        _showSnack('Time to take ${reminder.tabletName}!', isError: false);
      }
      if (reminder.frequency == 'once') toRemove.add(reminder.id);
    }

    if (toRemove.isNotEmpty && mounted) {
      setState(() => _reminders.removeWhere((r) => toRemove.contains(r.id)));
      await _saveReminders();
    }
  }

  void _pruneOldKeys(String currentDate) {
    _sentNotifications.removeWhere((k) => !k.contains('_${currentDate}_'));
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    final reminder = _Reminder(
      id: DateTime.now().millisecondsSinceEpoch,
      tabletName: _tabletNameCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim(),
      time: _selectedTime,
      date: _selectedDate,
      frequency: _selectedFrequency,
      notes: _notesCtrl.text.trim(),
    );

    await NotificationService.instance
        .showReminderConfirm(reminder.tabletName, reminder.timeString);

    if (mounted) {
      setState(() {
        _isSending = false;
        _reminders.add(reminder);
        _tabletNameCtrl.clear();
        _dosageCtrl.clear();
        _notesCtrl.clear();
        _selectedTime = TimeOfDay.now();
        _selectedDate = DateTime.now();
        _selectedFrequency = 'once';
      });
      await _saveReminders();
      _showSnack('Reminder set for ${reminder.timeString}', isError: false);
    }
  }

  void _deleteReminder(int id) {
    setState(() => _reminders.removeWhere((r) => r.id == id));
    _saveReminders();
    _showSnack('Reminder removed', isError: false);
  }

  void _showSnack(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor:
          isError ? AppColors.statusHigh : AppColors.statusGood,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (ctx, child) => Theme(
        data: ThemeData(
          colorScheme: ColorScheme.light(
            primary: AppColors.primary,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: ThemeData(
          colorScheme: ColorScheme.light(
            primary: AppColors.primary,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildAppBar()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildIntroCard(),
                  const SizedBox(height: 20),
                  _buildForm(),
                  const SizedBox(height: 24),
                  if (!_loaded)
                    const Center(
                        child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(
                          color: AppColors.primary, strokeWidth: 2),
                    ))
                  else ...[
                    _buildRemindersList(),
                    const SizedBox(height: 16),
                    _buildStatusBar(),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.alertReminder, Color(0xFFAB47BC)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Text(
            'Medication Reminder',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.alertReminder.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.alertReminder.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined,
              color: AppColors.alertReminder, size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Reminders are saved and will notify you even after restarting.',
              style: TextStyle(
                color: AppColors.alertReminder,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final timeLabel = _selectedTime.format(context);
    final dateLabel = DateFormat('MMM d, yyyy').format(_selectedDate);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'New Reminder',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 18),
            _buildField(
              controller: _tabletNameCtrl,
              label: 'Medication Name',
              hint: 'e.g. Aspirin, Vitamin D',
              icon: Icons.medication_outlined,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            _buildField(
              controller: _dosageCtrl,
              label: 'Dosage',
              hint: 'e.g. 1 tablet, 500 mg',
              icon: Icons.monitor_heart_outlined,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildPickerBtn(
                    label: 'Time',
                    value: timeLabel,
                    icon: Icons.access_time_rounded,
                    onTap: _pickTime,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildPickerBtn(
                    label: 'Date',
                    value: dateLabel,
                    icon: Icons.calendar_today_rounded,
                    onTap: _pickDate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Frequency',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _buildFrequencySelector(),
            const SizedBox(height: 14),
            _buildField(
              controller: _notesCtrl,
              label: 'Notes (Optional)',
              hint: 'Additional instructions…',
              icon: Icons.notes_rounded,
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _onSubmit,
                icon: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white)))
                    : const Icon(Icons.add_alert_rounded, size: 18),
                label:
                    Text(_isSending ? 'Setting...' : 'Set Reminder'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemindersList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Active Reminders',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (_reminders.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_reminders.length}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_reminders.isEmpty)
          _buildEmptyState()
        else
          ..._reminders.map(_buildReminderCard),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.medication_liquid_outlined,
              color: AppColors.textSecondary.withValues(alpha: 0.35),
              size: 44),
          const SizedBox(height: 10),
          const Text(
            'No active reminders',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Add a reminder above to get started',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(_Reminder r) {
    final freqColor = r.frequency == 'daily'
        ? AppColors.statusGood
        : r.frequency == 'weekly'
            ? AppColors.primary
            : const Color(0xFF6A1B9A);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: freqColor, width: 4)),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: freqColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.medication_rounded,
                    color: freqColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  r.tabletName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _deleteReminder(r.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.statusHigh.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Remove',
                    style: TextStyle(
                        color: AppColors.statusHigh,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoChip(
              Icons.medical_services_outlined, r.dosage, AppColors.textSecondary),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _infoChip(Icons.access_time_rounded, r.displayTime,
                  AppColors.primary),
              _infoChip(Icons.calendar_today_rounded, r.displayDate,
                  AppColors.primary),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: freqColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  r.frequency[0].toUpperCase() + r.frequency.substring(1),
                  style: TextStyle(
                      color: freqColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            _infoChip(
                Icons.notes_rounded, r.notes, AppColors.textSecondary),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
                color: AppColors.statusGood, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMsg,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          style:
              const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                const TextStyle(color: AppColors.textHint, fontSize: 13),
            prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.statusHigh),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: AppColors.statusHigh, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPickerBtn({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(value,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencySelector() {
    const options = ['once', 'daily', 'weekly'];
    return Row(
      children: options.asMap().entries.map((entry) {
        final freq = entry.value;
        final isLast = entry.key == options.length - 1;
        final isActive = _selectedFrequency == freq;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedFrequency = freq),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: isLast
                  ? EdgeInsets.zero
                  : const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      isActive ? AppColors.primary : AppColors.divider,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                            color: AppColors.shadowBlue,
                            blurRadius: 8,
                            offset: const Offset(0, 2))
                      ]
                    : [],
              ),
              alignment: Alignment.center,
              child: Text(
                freq[0].toUpperCase() + freq.substring(1),
                style: TextStyle(
                  color: isActive
                      ? Colors.white
                      : AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: isActive
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _infoChip(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 12),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
