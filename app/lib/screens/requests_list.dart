import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:rafiqa_quran/screens/request_details.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';
import 'package:rafiqa_quran/widgets/empty_state.dart';
import 'package:rafiqa_quran/widgets/error_state.dart';
import 'package:rafiqa_quran/widgets/loading_state.dart';
import 'package:rafiqa_quran/widgets/request_card.dart';

/// الطلبات المتاحة: كل طلبات التسميع المفتوحة مع تصفية بالنوع والوسيلة.
class RequestsListScreen extends StatefulWidget {
  const RequestsListScreen({super.key});

  @override
  State<RequestsListScreen> createState() => _RequestsListScreenState();
}

class _RequestsListScreenState extends State<RequestsListScreen> {
  static const List<String> _filters = <String>[
    'الكل',
    'حفظ',
    'مراجعة',
    'صوت',
    'فيديو',
  ];

  bool _loading = true;
  String? _error;
  int _filter = 0;
  List<RecitationRequest> _items = const <RecitationRequest>[];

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
      final List<RecitationRequest> items = await api.listRequests();
      if (!mounted) {
        return;
      }
      setState(() {
        _items = items;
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

  List<RecitationRequest> get _visible {
    switch (_filter) {
      case 1:
        return _items.where((RecitationRequest item) => item.isMemorisation).toList();
      case 2:
        return _items.where((RecitationRequest item) => !item.isMemorisation).toList();
      case 3:
        return _items.where((RecitationRequest item) => !item.isVideo).toList();
      case 4:
        return _items.where((RecitationRequest item) => item.isVideo).toList();
      default:
        return _items;
    }
  }

  Future<void> _open(RecitationRequest request) async {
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

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('الطلبات المتاحة'),
        actions: <Widget>[
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: _filters.length,
                separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) => AppChip(
                  label: _filters[index],
                  selected: _filter == index,
                  onTap: () => setState(() => _filter = index),
                ),
              ),
            ),
            Expanded(child: _body(palette)),
          ],
        ),
      ),
    );
  }

  Widget _body(AppPalette palette) {
    if (_loading) {
      return const LoadingState();
    }
    final String? error = _error;
    if (error != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ErrorState(message: error, onRetry: _load),
      );
    }

    final List<RecitationRequest> items = _visible;
    if (items.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: EmptyState(
          title: _items.isEmpty ? 'لا توجد طلبات متاحة الآن' : 'لا توجد طلبات مطابقة للتصفية',
          message: _items.isEmpty
              ? 'كوني أول من ينشر طلب تسميع، وستصلك الطلبات الجديدة فوراً'
              : 'جرّبي اختيار «الكل» لعرض جميع الطلبات',
          actionLabel: 'تحديث',
          onAction: _load,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: palette.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        itemCount: items.length,
        separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) => RequestCard(
          request: items[index],
          onTap: () => _open(items[index]),
        ),
      ),
    );
  }
}
