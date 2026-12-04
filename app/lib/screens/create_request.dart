import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/core/surahs.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';
import 'package:rafiqa_quran/widgets/primary_button.dart';

/// إنشاء طلب تسميع: السورة، نطاق الآيات، نوع التسميع، الوسيلة، والموعد.
class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final TextEditingController _from = TextEditingController(text: '1');
  final TextEditingController _to = TextEditingController(text: '5');

  int _sura = 36;
  bool _memorisation = true;
  bool _video = true;
  DateTime? _scheduledAt;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _pickSura() async {
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.of(context).surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      builder: (BuildContext sheetContext) => _SuraPickerSheet(selected: _sura),
    );
    if (picked == null || !mounted) {
      return;
    }
    final int limit = Surah.ayahCountOf(picked);
    setState(() {
      _sura = picked;
      final int from = int.tryParse(toAsciiDigits(_from.text).trim()) ?? 1;
      final int to = int.tryParse(toAsciiDigits(_to.text).trim()) ?? limit;
      if (from < 1 || from > limit) {
        _from.text = '1';
      }
      if (to < 1 || to > limit) {
        _to.text = '$limit';
      }
    });
  }

  Future<void> _pickSchedule() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
      helpText: 'اختاري يوم التسميع',
    );
    if (date == null || !mounted) {
      return;
    }
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt ?? now),
      helpText: 'اختاري وقت التسميع',
    );
    if (!mounted) {
      return;
    }
    final TimeOfDay chosen = time ?? TimeOfDay.fromDateTime(_scheduledAt ?? now);
    setState(() {
      _scheduledAt = DateTime(date.year, date.month, date.day, chosen.hour, chosen.minute);
    });
  }

  Future<void> _submit() async {
    final int from = int.tryParse(toAsciiDigits(_from.text).trim()) ?? 0;
    final int to = int.tryParse(toAsciiDigits(_to.text).trim()) ?? 0;
    final int limit = Surah.ayahCountOf(_sura);
    if (from < 1 || to < from || to > limit) {
      setState(() {
        _error = 'اختاري نطاقاً صحيحاً بين ${formatNumber(1)} و${formatNumber(limit)} '
            'في سورة ${Surah.nameOf(_sura)}.';
      });
      return;
    }

    final AppState state = context.read<AppState>();
    final NavigatorState navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await state.api.createRequest(
        type: _memorisation ? 'HIFZ' : 'MURAJAA',
        mediaMode: _video ? 'VIDEO' : 'AUDIO',
        sura: _sura,
        ayahFrom: from,
        ayahTo: to,
        scheduledAt: _scheduledAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
      });
      navigator.pop(true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Surah surah = Surah.byNumber(_sura);
    final String? error = _error;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(title: const Text('طلب تسميع')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            Text('السورة', style: AppTheme.body(size: 11.5, color: palette.inkMuted)),
            const SizedBox(height: 8),
            AppCard(
              onTap: _pickSura,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'سورة ${surah.name}',
                          style: AppTheme.heading(size: 17, color: palette.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatNumber(surah.ayahCount)} آية',
                          style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.unfold_more, size: 20, color: palette.inkMuted),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final int quick in <int>[36, 67, 18, 55, 78])
                  AppChip(
                    label: Surah.nameOf(quick),
                    gold: _sura == quick,
                    onTap: () => setState(() => _sura = quick),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text('الآيات', style: AppTheme.body(size: 11.5, color: palette.inkMuted)),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _from,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(size: 15, weight: FontWeight.w600, color: palette.ink),
                    decoration: AppTheme.inputDecoration(context, hint: 'من'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _to,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(size: 15, weight: FontWeight.w600, color: palette.ink),
                    decoration: AppTheme.inputDecoration(context, hint: 'إلى'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('نوع التسميع', style: AppTheme.body(size: 11.5, color: palette.inkMuted)),
            const SizedBox(height: 8),
            _segmented(
              palette,
              left: 'حفظ غيباً',
              right: 'مراجعة',
              leftSelected: _memorisation,
              onLeft: () => setState(() => _memorisation = true),
              onRight: () => setState(() => _memorisation = false),
            ),
            const SizedBox(height: 18),
            Text('وسيلة التسميع', style: AppTheme.body(size: 11.5, color: palette.inkMuted)),
            const SizedBox(height: 8),
            _segmented(
              palette,
              left: 'فيديو',
              right: 'صوت',
              leftSelected: _video,
              onLeft: () => setState(() => _video = true),
              onRight: () => setState(() => _video = false),
            ),
            const SizedBox(height: 8),
            Text(
              _video
                  ? 'الفيديو مطلوب في اختبار الحفظ غيباً ليتابعنك في المخارج.'
                  : 'الصوت يكفي للمراجعة، والكاميرا لا تُفتح أبداً في طلبات الصوت.',
              style: AppTheme.body(size: 11.5, color: palette.inkMuted),
            ),
            const SizedBox(height: 18),
            Text('الموعد', style: AppTheme.body(size: 11.5, color: palette.inkMuted)),
            const SizedBox(height: 8),
            AppCard(
              onTap: _pickSchedule,
              child: Row(
                children: <Widget>[
                  Icon(Icons.event_outlined, size: 19, color: palette.chipInk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _scheduledAt == null ? 'بدون موعد محدد' : formatSchedule(_scheduledAt),
                      style: AppTheme.body(size: 13, color: palette.ink),
                    ),
                  ),
                  if (_scheduledAt != null)
                    GestureDetector(
                      onTap: () => setState(() => _scheduledAt = null),
                      child: Text(
                        'مسح',
                        style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                      ),
                    )
                  else
                    Text(
                      'تحديد',
                      style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                    ),
                ],
              ),
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(error, style: AppTheme.body(size: 12.5, color: palette.danger)),
            ],
            const SizedBox(height: 18),
            AppCard(
              color: palette.surfaceAlt,
              borderColor: palette.isDark ? palette.border : AppColors.green100,
              showShadow: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.lock_outline, size: 17, color: palette.chipInk),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'لن تُفتح الكاميرا أو الميكروفون إلا بموافقتك داخل الغرفة، ولا يُسجَّل الاتصال افتراضياً.',
                      style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: 'نشر الطلب', loading: _saving, onPressed: _submit),
          ],
        ),
      ),
    );
  }

  Widget _segmented(
    AppPalette palette, {
    required String left,
    required String right,
    required bool leftSelected,
    required VoidCallback onLeft,
    required VoidCallback onRight,
  }) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _segment(palette, left, leftSelected, onLeft),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _segment(palette, right, !leftSelected, onRight),
        ),
      ],
    );
  }

  Widget _segment(AppPalette palette, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceAlt,
          borderRadius: AppRadius.pillAll,
        ),
        child: Text(
          label,
          style: AppTheme.body(
            size: 12.5,
            weight: FontWeight.w600,
            color: selected ? palette.primaryOn : palette.inkMuted,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// لوحة اختيار السورة مع بحث فوري.
class _SuraPickerSheet extends StatefulWidget {
  const _SuraPickerSheet({required this.selected});

  final int selected;

  @override
  State<_SuraPickerSheet> createState() => _SuraPickerSheetState();
}

class _SuraPickerSheetState extends State<_SuraPickerSheet> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String query = _query.trim();
    final List<Surah> filtered = query.isEmpty
        ? surahs
        : surahs.where((Surah item) => item.name.contains(query)).toList();
    final double height = MediaQuery.of(context).size.height * 0.72;

    return SizedBox(
      height: height,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: palette.border,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          const SizedBox(height: 12),
          Text('اختاري السورة', style: AppTheme.heading(size: 17, color: palette.ink)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              style: AppTheme.body(size: 14, color: palette.ink),
              decoration: AppTheme.inputDecoration(
                context,
                hint: 'ابحثي باسم السورة',
                prefixIcon: Icon(Icons.search, size: 19, color: palette.inkMuted),
              ),
              onChanged: (String value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'لا توجد سورة بهذا الاسم',
                      style: AppTheme.body(size: 13, color: palette.inkMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                    itemCount: filtered.length,
                    itemBuilder: (BuildContext context, int index) {
                      final Surah item = filtered[index];
                      final bool isSelected = item.number == widget.selected;
                      return InkWell(
                        borderRadius: AppRadius.smAll,
                        onTap: () => Navigator.of(context).pop(item.number),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected ? palette.goldSoft : palette.surfaceAlt,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  formatNumber(item.number),
                                  style: AppTheme.body(
                                    size: 11,
                                    color: isSelected ? palette.goldInk : palette.chipInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'سورة ${item.name}',
                                  style: AppTheme.body(
                                    size: 14,
                                    weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: palette.ink,
                                  ),
                                ),
                              ),
                              Text(
                                '${formatNumber(item.ayahCount)} آية',
                                style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                              ),
                              if (isSelected) ...<Widget>[
                                const SizedBox(width: 6),
                                Icon(Icons.check, size: 17, color: palette.goldInk),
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
    );
  }
}
