import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/ui.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:rafiqa_quran/screens/halaqa_room.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/empty_state.dart';
import 'package:rafiqa_quran/widgets/error_state.dart';
import 'package:rafiqa_quran/widgets/halaqa_card.dart';
import 'package:rafiqa_quran/widgets/loading_state.dart';

/// حلقات القرآن: الحلقات المفتوحة مع إمكانية الانضمام أو دخول الغرفة.
class HalaqaListScreen extends StatefulWidget {
  const HalaqaListScreen({super.key});

  @override
  State<HalaqaListScreen> createState() => _HalaqaListScreenState();
}

class _HalaqaListScreenState extends State<HalaqaListScreen> {
  bool _loading = true;
  String? _error;
  List<Halaqa> _items = const <Halaqa>[];
  String? _joiningId;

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
      final List<Halaqa> items = await api.listHalaqat();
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

  Future<void> _join(Halaqa halaqa) async {
    final ApiClient api = context.read<AppState>().api;
    setState(() {
      _joiningId = halaqa.id;
    });
    try {
      await api.joinHalaqa(halaqa.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _joiningId = null;
      });
      showMessage(context, 'تم انضمامك إلى «${halaqa.title}».');
      await _load();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _joiningId = null;
      });
      showMessage(context, error.message);
    }
  }

  Future<void> _openRoom(Halaqa halaqa) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => HalaqaRoomScreen(halaqaId: halaqa.id, halaqa: halaqa),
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
        title: const Text('حلقات القرآن'),
        actions: <Widget>[
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'تحديث'),
        ],
      ),
      body: SafeArea(top: false, child: _body(palette)),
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

    if (_items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: <Widget>[
          EmptyState(
            title: 'لم تُفتح حلقة بعد',
            message: 'الحلقات يفتحها المعلمات المتطوعات، وتظهر هنا فور نشرها',
            actionLabel: 'تحديث',
            onAction: _load,
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: palette.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: _items.length + 1,
        separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) {
          if (index == _items.length) {
            return AppCard(
              color: palette.surfaceAlt,
              borderColor: palette.isDark ? palette.border : AppColors.green100,
              showShadow: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.volunteer_activism_outlined, size: 18, color: palette.chipInk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تسجيل المعلمات المتطوعات وفتح حلقات جديدة يأتي في التحديث القادم.',
                      style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                    ),
                  ),
                ],
              ),
            );
          }
          final Halaqa halaqa = _items[index];
          return HalaqaCard(
            halaqa: halaqa,
            joining: _joiningId == halaqa.id,
            onTap: () => _openRoom(halaqa),
            onJoin: halaqa.isFull ? null : () => _join(halaqa),
          );
        },
      ),
    );
  }
}
