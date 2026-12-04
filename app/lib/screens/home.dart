import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/ui.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:rafiqa_quran/screens/ai_chat.dart';
import 'package:rafiqa_quran/screens/create_request.dart';
import 'package:rafiqa_quran/screens/halaqa_list.dart';
import 'package:rafiqa_quran/screens/halaqa_room.dart';
import 'package:rafiqa_quran/screens/profile.dart';
import 'package:rafiqa_quran/screens/request_details.dart';
import 'package:rafiqa_quran/screens/requests_list.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_avatar.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/empty_state.dart';
import 'package:rafiqa_quran/widgets/error_state.dart';
import 'package:rafiqa_quran/widgets/halaqa_card.dart';
import 'package:rafiqa_quran/widgets/loading_state.dart';
import 'package:rafiqa_quran/widgets/request_card.dart';
import 'package:rafiqa_quran/widgets/section_title.dart';

/// الرئيسية: تحية المشتركة، ورد اليوم، وطلبات قريبة، وحلقات، وشريط تنقّل سفلي.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  void _select(int index) {
    if (index == _index) {
      return;
    }
    setState(() {
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          _HomeTab(onSelectTab: _select),
          const RequestsListScreen(),
          const HalaqaListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _BottomBar(index: _index, onChanged: _select),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<IconData> _icons = <IconData>[
    Icons.home_outlined,
    Icons.format_list_bulleted,
    Icons.groups_outlined,
    Icons.person_outline,
  ];

  static const List<String> _labels = <String>[
    'الرئيسية',
    'الطلبات',
    'حلقات',
    'حسابي',
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              for (int position = 0; position < _labels.length; position++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(position),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          _icons[position],
                          size: 21,
                          color: position == index
                              ? (palette.isDark ? palette.gold : palette.primary)
                              : palette.inkMuted,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _labels[position],
                          style: AppTheme.body(
                            size: 10,
                            weight: position == index ? FontWeight.w600 : FontWeight.w400,
                            color: position == index
                                ? (palette.isDark ? palette.gold : palette.primary)
                                : palette.inkMuted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  bool _loading = true;
  String? _error;
  List<RecitationRequest> _requests = const <RecitationRequest>[];
  List<Halaqa> _halaqat = const <Halaqa>[];
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final ApiClient api = context.read<AppState>().api;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<RecitationRequest> requests = await api.listRequests();
      final List<Halaqa> halaqat = await api.listHalaqat();
      if (!mounted) {
        return;
      }
      setState(() {
        _requests = requests;
        _halaqat = halaqat;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _openCreateRequest() async {
    final bool? created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (BuildContext context) => const CreateRequestScreen()),
    );
    if (!mounted) {
      return;
    }
    if (created == true) {
      showMessage(context, 'تم نشر طلبك، وسيصلك إشعار عند قبوله.');
      await _load();
    }
  }

  Future<void> _openDetails(RecitationRequest request) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => RequestDetailsScreen(request: request),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _openRoom(Halaqa halaqa) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            HalaqaRoomScreen(halaqaId: halaqa.id, halaqa: halaqa),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppState state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          color: palette.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'السلام عليكن',
                          style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.heading(size: 21, color: palette.ink),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => showComingSoon(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.notifications_none, size: 19, color: palette.chipInk),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => widget.onSelectTab(3),
                    child: AppAvatar(label: state.user?.initial ?? 'ق'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _wirdCard(palette),
              const SizedBox(height: 18),
              _filterTabs(palette),
              const SizedBox(height: 16),
              ..._content(palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wirdCard(AppPalette palette) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: palette.isDark
              ? const <Color>[Color(0xFF1B4B3B), Color(0xFF0B2C23)]
              : const <Color>[AppColors.green700, AppColors.green900],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'وردك اليوم',
            style: AppTheme.body(size: 11.5, color: AppColors.green100),
          ),
          const SizedBox(height: 4),
          Text(
            'خطة حفظ ومراجعة',
            style: AppTheme.heading(size: 19, color: AppColors.white),
          ),
          const SizedBox(height: 14),
          Text(
            'وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا',
            textAlign: TextAlign.center,
            style: AppTheme.ayah(size: 18, color: AppColors.gold100),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => const AiChatScreen(),
              ),
            ),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.gold16,
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                'افتحي رفيقتي الذكية',
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: AppColors.gold100,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterTabs(AppPalette palette) {
    const List<String> labels = <String>['تسميع', 'حلقات'];
    return Row(
      children: <Widget>[
        for (int position = 0; position < labels.length; position++) ...<Widget>[
          if (position > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = position),
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _filter == position ? palette.primary : palette.surfaceAlt,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  labels[position],
                  style: AppTheme.body(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: _filter == position ? palette.primaryOn : palette.inkMuted,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _content(AppPalette palette) {
    if (_loading) {
      return const <Widget>[LoadingState()];
    }
    final String? error = _error;
    if (error != null) {
      return <Widget>[ErrorState(message: error, onRetry: _load)];
    }

    if (_filter == 0) {
      final List<RecitationRequest> items = _requests.take(3).toList();
      return <Widget>[
        SectionTitle(
          title: 'طلبات قريبة من مستواك',
          actionLabel: 'الكل',
          onAction: () => widget.onSelectTab(1),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          EmptyState(
            title: 'لا توجد طلبات جديدة الآن',
            message: 'سنخبرك عند وصول طلب يناسب مستواك',
            actionLabel: 'أنشئي طلب تسميع',
            onAction: _openCreateRequest,
          )
        else
          ...items.map(
            (RecitationRequest request) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RequestCard(
                request: request,
                onTap: () => _openDetails(request),
              ),
            ),
          ),
        const SizedBox(height: 6),
        _createCard(palette),
      ];
    }

    final List<Halaqa> halaqat = _halaqat.take(3).toList();
    return <Widget>[
      SectionTitle(
        title: 'حلقات مفتوحة',
        actionLabel: 'الكل',
        onAction: () => widget.onSelectTab(2),
      ),
      const SizedBox(height: 10),
      if (halaqat.isEmpty)
        EmptyState(
          title: 'لا توجد حلقات مفتوحة الآن',
          message: 'الحلقات تُعلن مواعيدها من المعلمات المتطوعات',
          actionLabel: 'استكشاف الحلقات',
          onAction: () => widget.onSelectTab(2),
        )
      else
        ...halaqat.map(
          (Halaqa halaqa) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HalaqaCard(
              halaqa: halaqa,
              onTap: () => _openRoom(halaqa),
            ),
          ),
        ),
    ];
  }

  Widget _createCard(AppPalette palette) {
    return AppCard(
      onTap: _openCreateRequest,
      showShadow: false,
      borderColor: palette.border,
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.goldSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.add, size: 19, color: palette.goldInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'أنشئي طلب تسميع',
                  style: AppTheme.body(size: 13.5, weight: FontWeight.w600, color: palette.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  'اختاري السورة والوقت',
                  style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_left, size: 20, color: palette.inkMuted),
        ],
      ),
    );
  }
}
