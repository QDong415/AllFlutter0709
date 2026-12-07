import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_user_avatar.dart';
import 'package:all_flutter0709/features/topic/data/models/coin_photo_buyer_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:all_flutter0709/shared/widgets/common_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 打开某条动态的购买人列表。
void openTopicCoinBuyerPage(BuildContext context, {required String tid}) {
  final value = tid.trim();
  if (value.isEmpty) {
    return;
  }
  context.push(
    Uri(
      path: AppRoutes.topicCoinBuyers,
      queryParameters: <String, String>{'tid': value},
    ).toString(),
  );
}

/// 买过这条金币照片的人，从新到旧。
class TopicCoinBuyerPage extends StatefulWidget {
  const TopicCoinBuyerPage({super.key, required this.tid});

  final String tid;

  @override
  State<TopicCoinBuyerPage> createState() => _TopicCoinBuyerPageState();
}

class _TopicCoinBuyerPageState extends State<TopicCoinBuyerPage> {
  final TopicRepository _repository = const TopicRepository();
  final List<CoinPhotoBuyer> _buyerList = <CoinPhotoBuyer>[];

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _errorText;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loadingMore || !_hasMore)) {
      return;
    }
    final page = reset ? 1 : _page;
    setState(() {
      if (reset) {
        _loading = true;
        _errorText = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final items = await _repository.fetchCoinBuyerList(
        tid: widget.tid,
        page: page,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        if (reset) {
          _buyerList
            ..clear()
            ..addAll(items);
        } else {
          _buyerList.addAll(items);
        }
        _page = page + 1;
        _hasMore = items.length >= 20;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) {
          _errorText = '$error'.replaceFirst('Exception: ', '');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: const CommonAppBar(title: '购买的人'),
      backgroundColor: palette.plainBackground,
      body: _buildBody(palette),
    );
  }

  Widget _buildBody(AppPalette palette) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorText != null && _buyerList.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorText!, style: TextStyle(color: palette.secondaryText)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _load(reset: true),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    if (_buyerList.isEmpty) {
      return Center(
        child: Text('还没有人购买', style: TextStyle(color: palette.secondaryText)),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >
            notification.metrics.maxScrollExtent - 240) {
          _load(reset: false);
        }
        return false;
      },
      child: ListView.separated(
        itemCount: _buyerList.length + (_loadingMore ? 1 : 0),
        separatorBuilder: (_, _) =>
            Divider(height: 1, indent: 72, color: palette.divider),
        itemBuilder: (context, index) {
          if (index >= _buyerList.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final buyer = _buyerList[index];
          return ListTile(
            onTap: () => openUserDetailPage(
              context,
              userId: buyer.userId,
              name: buyer.name,
              avatar: buyer.avatar,
            ),
            leading: GiftUserAvatar(url: buyer.avatarUrl, size: 44),
            title: Text(
              buyer.name.isEmpty ? '用户' : buyer.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, color: palette.titleText),
            ),
          );
        },
      ),
    );
  }
}
