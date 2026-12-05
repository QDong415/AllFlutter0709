import 'dart:async';

import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/data/gift_repository.dart';
import 'package:all_flutter0709/features/gift/presentation/controllers/gift_send_coordinator.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_sheet_right_swipe_dismiss.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_sheet_tile.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// Buddy 送礼数量档位。点一次「发送」就按这个数量计一次连击。
const giftCountOptions = <int>[1, 10, 66, 100, 188, 520, 1314];

/// 打开送礼面板。面板保持打开，可连点。
///
/// 左右滑切换页面。已经在第 0 页时，再向右滑让面板跟手向下收回。
/// [onCombo] 每次点击立刻回调，用来播动画，数量是这一轮连击的累计。
/// [type] 1 为动态，4 为聊天。动态需要带上 [feedId]。
Future<void> showGiftSheet(
  BuildContext context, {
  required String toUserId,
  required int type,
  String feedId = '0',
  GiftChatContext? chat,
  void Function(GiftModel giftModel, int count)? onCombo,
}) {
  final palette = context.palette;
  final theme = Theme.of(context);
  return showCustomModalBottomSheet<void>(
    context: context,
    containerWidget: (context, animation, child) => child,
    builder: (context) {
      return GiftSheetRightSwipeDismiss(
        child: Theme(
          data: theme,
          child: Material(
            color: palette.card,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            clipBehavior: Clip.antiAlias,
            child: GiftSheet(
              toUserId: toUserId,
              type: type,
              feedId: feedId,
              chat: chat,
              onCombo: onCombo,
            ),
          ),
        ),
      );
    },
  );
}

/// 礼物选择和确认送礼。
class GiftSheet extends ConsumerStatefulWidget {
  const GiftSheet({
    super.key,
    required this.toUserId,
    required this.type,
    required this.feedId,
    this.chat,
    this.onCombo,
  });

  final String toUserId;
  final int type;
  final String feedId;
  final GiftChatContext? chat;
  final void Function(GiftModel giftModel, int count)? onCombo;

  @override
  ConsumerState<GiftSheet> createState() => _GiftSheetState();
}

/// 一个 tab 自己的礼物目录和选中态。0 普通，1 高级。
class _GiftCatalog {
  List<GiftModel> gifts = const [];
  int? selectedGiftId;
  int? tooltipGiftId;
  int tooltipNonce = 0;
  String tooltipLabel = '';
  String tooltipLcd = '';
  bool loading = true;
  String errorText = '';

  GiftModel? get selected {
    for (final giftModel in gifts) {
      if (giftModel.giftId == selectedGiftId) {
        return giftModel;
      }
    }
    return null;
  }
}

class _GiftSheetState extends ConsumerState<GiftSheet>
    with SingleTickerProviderStateMixin {
  final GiftRepository _repository = const GiftRepository();
  late final TabController _tabController;
  late final PageController _pageController;
  int? _tabTapTarget;
  late final GiftSendCoordinator _sendCoordinator;
  StreamSubscription<GiftSendEvent>? _sendSubscription;
  final Map<int, _PendingCombo> _submitted = <int, _PendingCombo>{};
  final List<_GiftCatalog> _catalogs = <_GiftCatalog>[
    _GiftCatalog(),
    _GiftCatalog(),
  ];
  int _settledTab = 0;
  final Set<int> _homeHintGiftIds = <int>{};
  int _count = 1;
  int _coin = 0;
  Timer? _comboTimer;
  int _hits = 0;
  int _pendingSpent = 0;
  GiftModel? _comboGiftModel;
  int _comboUnitCount = 1;

  @override
  void initState() {
    super.initState();
    _sendCoordinator = ref.read(giftSendCoordinatorProvider);
    _sendSubscription = _sendCoordinator.events.listen(_onSendEvent);
    _tabController = TabController(length: 2, vsync: this);
    _pageController = PageController();
    _tabController.addListener(_onTabChanged);
    _load();
  }

  void _onTabChanged() {
    final index = _tabController.index;
    if (index != _settledTab) {
      setState(() => _settledTab = index);
    }
    if (!_tabController.indexIsChanging) {
      _tabTapTarget = null;
      return;
    }
    final target = _tabController.index;
    if (_tabTapTarget == target || !_pageController.hasClients) {
      return;
    }
    _tabTapTarget = target;
    _pageController.animateToPage(
      target,
      duration: _tabController.animationDuration,
      curve: Curves.ease,
    );
  }

  bool _onSheetScroll(ScrollNotification notification) {
    if (_isVerticalGiftListScroll(notification)) {
      _hideGiftTooltips();
    }
    return _syncTabOffset(notification);
  }

  /// 手指按住礼物列表上下拖。松手后的惯性、左右切 tab 不算。
  bool _isVerticalGiftListScroll(ScrollNotification notification) {
    return notification.metrics.axis == Axis.vertical &&
        notification is ScrollStartNotification &&
        notification.dragDetails != null;
  }

  void _hideGiftTooltips() {
    var changed = false;
    for (final catalog in _catalogs) {
      if (catalog.tooltipGiftId == null && catalog.tooltipNonce == 0) {
        continue;
      }
      catalog.tooltipGiftId = null;
      catalog.tooltipLabel = '';
      catalog.tooltipLcd = '';
      catalog.tooltipNonce = 0;
      changed = true;
    }
    if (changed) {
      setState(() {});
    }
  }

  bool _syncTabOffset(ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }
    if (notification is! ScrollUpdateNotification &&
        notification is! ScrollEndNotification) {
      return false;
    }
    if (!_pageController.hasClients || _tabController.indexIsChanging) {
      return false;
    }
    final page = _pageController.page;
    if (page == null) {
      return false;
    }
    if ((page - _tabController.index).abs() > 1 ||
        notification is ScrollEndNotification) {
      _tabController.index = page
          .round()
          .clamp(0, _tabController.length - 1)
          .toInt();
    }
    if (!_tabController.indexIsChanging) {
      _tabController.offset = (page - _tabController.index)
          .clamp(-1.0, 1.0)
          .toDouble();
    }
    return false;
  }

  Future<void> _load() async {
    await Future.wait<void>([_loadCatalog(0), _loadCatalog(1), _loadCoin()]);
  }

  Future<void> _loadCatalog(int standard) async {
    final catalog = _catalogs[standard];
    try {
      final gifts = await _repository.fetchGiftList(standard: standard);
      if (!mounted) {
        return;
      }
      final stillSelected = gifts.any(
        (giftModel) => giftModel.giftId == catalog.selectedGiftId,
      );
      setState(() {
        catalog.gifts = gifts;
        catalog.selectedGiftId = stillSelected
            ? catalog.selectedGiftId
            : (gifts.isEmpty ? null : gifts.first.giftId);
        catalog.loading = false;
        catalog.errorText = '';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        catalog.loading = false;
        catalog.errorText = _messageOf(error);
      });
    }
  }

  Future<void> _loadCoin() async {
    try {
      final coin = await _repository.fetchCoin();
      if (!mounted) {
        return;
      }
      setState(() => _coin = coin);
      unawaited(_sendCoordinator.syncAccountCoin(_coin));
    } catch (error) {
      if (!mounted) {
        return;
      }
      AppToast.show(context, _messageOf(error));
    }
  }

  GiftModel? get _selected => _catalogs[_settledTab].selected;

  @override
  void dispose() {
    _comboTimer?.cancel();
    final pending = _takeCombo();
    if (pending != null) {
      _submitCombo(pending);
    }
    _sendSubscription?.cancel();
    _tabController.removeListener(_onTabChanged);
    _pageController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// 连点「发送」。先播动画并本地扣金币，停 2 秒再把累计数量交给服务端。
  void _send() {
    final giftModel = _selected;
    if (giftModel == null) {
      return;
    }
    final cost = giftModel.price * _count;
    if (_coin < cost) {
      AppToast.show(context, '余额不足');
      return;
    }
    if (_comboGiftModel != null &&
        _comboGiftModel!.giftId != giftModel.giftId) {
      final pending = _takeCombo();
      if (pending != null) {
        _submitCombo(pending);
      }
    }
    _comboGiftModel = giftModel;
    _comboUnitCount = _count;
    _hits += 1;
    _pendingSpent += cost;
    final totalCount = _hits * _comboUnitCount;
    final showHomeHint = shouldShowGiftHomeEffectHint(
      spent: cost,
      alreadyShown: _homeHintGiftIds.contains(giftModel.giftId),
    );
    if (showHomeHint) {
      _homeHintGiftIds.add(giftModel.giftId);
    }
    setState(() {
      _coin -= cost;
      if (showHomeHint) {
        final catalog = _catalogs[_settledTab];
        catalog.tooltipGiftId = giftModel.giftId;
        catalog.tooltipLabel = giftHomeEffectTooltip;
        catalog.tooltipLcd = '';
        catalog.tooltipNonce++;
      }
    });
    widget.onCombo?.call(giftModel, totalCount);
    _comboTimer?.cancel();
    _comboTimer = Timer(const Duration(seconds: 2), () {
      final pending = _takeCombo();
      if (pending != null) {
        _submitCombo(pending);
      }
    });
  }

  _PendingCombo? _takeCombo() {
    _comboTimer?.cancel();
    _comboTimer = null;
    final giftModel = _comboGiftModel;
    if (giftModel == null || _hits < 1) {
      return null;
    }
    final pending = _PendingCombo(
      giftModel: giftModel,
      count: _hits * _comboUnitCount,
      spent: _pendingSpent,
    );
    _hits = 0;
    _comboGiftModel = null;
    _pendingSpent = 0;
    return pending;
  }

  void _submitCombo(_PendingCombo pending) {
    final requestId = _sendCoordinator.submit(
      GiftSendCommand(
        toUserId: widget.toUserId,
        giftModel: pending.giftModel,
        count: pending.count,
        type: widget.type,
        feedId: widget.feedId,
        chat: widget.chat,
      ),
    );
    _submitted[requestId] = pending;
  }

  void _onSendEvent(GiftSendEvent event) {
    final pending = _submitted.remove(event.requestId);
    if (pending == null || !mounted) {
      return;
    }
    if (!event.isSuccess) {
      setState(() => _coin += pending.spent);
      return;
    }
    var unresolvedSpent = _pendingSpent;
    for (final item in _submitted.values) {
      unresolvedSpent += item.spent;
    }
    setState(() => _coin = event.result!.coin - unresolvedSpent);
  }

  Future<void> _pickCount(BuildContext buttonContext) async {
    final button = buttonContext.findRenderObject();
    final overlay = Overlay.of(
      buttonContext,
      rootOverlay: true,
    ).context.findRenderObject();
    if (button is! RenderBox || overlay is! RenderBox || !button.hasSize) {
      return;
    }
    final topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final palette = buttonContext.palette;
    final selected = await showMenu<int>(
      context: buttonContext,
      useRootNavigator: true,
      color: palette.card,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      constraints: const BoxConstraints(minWidth: 108, maxWidth: 140),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(topLeft.dx, topLeft.dy, button.size.width, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        for (final count in giftCountOptions)
          PopupMenuItem<int>(
            value: count,
            height: 40,
            child: Text(
              '$count个',
              style: TextStyle(fontSize: 17, color: palette.titleText),
            ),
          ),
      ],
    );
    if (selected == null || !mounted || selected == _count) {
      return;
    }
    if (_hits > 0) {
      final pending = _takeCombo();
      if (pending != null) {
        _submitCombo(pending);
      }
    }
    setState(() => _count = selected);
  }

  @override
  Widget build(BuildContext context) {
    final giftModel = _selected;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final palette = context.palette;

    return SafeArea(
      top: false,
      bottom: false,
      child: SizedBox(
        height: 560 + bottom,
        child: Column(
          children: [
            const SizedBox(height: 8),
            _buildTabs(context),
            const SizedBox(height: 10),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onSheetScroll,
                child: PageView(
                  controller: _pageController,
                  physics: GiftSheetTabScrollPhysics(
                    parent: const PageScrollPhysics(),
                    dismiss: GiftSheetDismissScope.maybeOf(context),
                  ),
                  children: [_buildGrid(context, 0), _buildGrid(context, 1)],
                ),
              ),
            ),
            Container(
              height: 52 + bottom,
              padding: EdgeInsets.only(bottom: bottom),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.brightness == Brightness.dark
                    ? palette.bodyBackground
                    : const Color(0xFFF3F3F3),
                border: Border(
                  top: BorderSide(color: palette.divider, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Image.asset(
                    'assets/icons/gift/gift_gold_image.png',
                    width: 26,
                    height: 26,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$_coin',
                    style: TextStyle(fontSize: 16, color: palette.ink),
                  ),
                  const Spacer(),
                  _GiftCountButton(count: _count, onTap: _pickCount),
                  _GiftSendButton(onTap: giftModel == null ? null : _send),
                  const SizedBox(width: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final palette = context.palette;
    final unselectedColor = palette.brightness == Brightness.dark
        ? const Color(0xFFB8B8B8)
        : const Color(0xFF666666);
    // TabBar 在可滚动时会缩成文字宽度，外层再撑满并靠左，避免被 Column 居中。
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.only(left: 4),
        labelPadding: const EdgeInsets.symmetric(horizontal: 12),
        labelColor: palette.ink,
        unselectedLabelColor: unselectedColor,
        indicatorSize: TabBarIndicatorSize.label,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(width: 3, color: AppColors.link),
        ),
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        tabs: const [
          Tab(height: 40, text: '普通'),
          Tab(height: 40, text: '高级'),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, int tabIndex) {
    final catalog = _catalogs[tabIndex];
    final palette = context.palette;
    final scrollController = ModalScrollController.of(context);
    const scrollPhysics = AlwaysScrollableScrollPhysics(
      parent: ClampingScrollPhysics(),
    );
    if (catalog.loading) {
      return ListView(
        controller: scrollController,
        physics: scrollPhysics,
        children: const [
          SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (catalog.errorText.isNotEmpty) {
      return ListView(
        controller: scrollController,
        physics: scrollPhysics,
        children: [
          SizedBox(
            height: 220,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    catalog.errorText,
                    style: TextStyle(color: palette.secondaryText),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _loadCatalog(tabIndex),
                    child: const Text('重试'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (catalog.gifts.isEmpty) {
      return ListView(
        controller: scrollController,
        physics: scrollPhysics,
        children: [
          SizedBox(
            height: 220,
            child: Center(
              child: Text(
                '暂无礼物',
                style: TextStyle(color: palette.secondaryText),
              ),
            ),
          ),
        ],
      );
    }
    return GridView.builder(
      controller: scrollController,
      physics: scrollPhysics,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.72,
      ),
      itemCount: catalog.gifts.length,
      itemBuilder: (context, index) {
        final item = catalog.gifts[index];
        final selected = item.giftId == catalog.selectedGiftId;
        return GiftSheetTile(
          giftModel: item,
          selected: selected,
          tooltipNonce: catalog.tooltipGiftId == item.giftId
              ? catalog.tooltipNonce
              : 0,
          tooltipLabel: catalog.tooltipGiftId == item.giftId
              ? catalog.tooltipLabel
              : '',
          tooltipLcd: catalog.tooltipGiftId == item.giftId
              ? catalog.tooltipLcd
              : '',
          onTap: () {
            final changed = item.giftId != catalog.selectedGiftId;
            if (_hits > 0 && changed) {
              final pending = _takeCombo();
              if (pending != null) {
                _submitCombo(pending);
              }
            }
            if (changed) {
              HapticFeedback.lightImpact();
            }
            final broadcastCount = giftBroadcastCount(item.price);
            final alreadyBroadcast =
                item.price >= AppConfig.instance.giftBroadcastCoinThreshold;
            setState(() {
              catalog.selectedGiftId = item.giftId;
              if (broadcastCount != null) {
                catalog.tooltipGiftId = item.giftId;
                catalog.tooltipLabel = '';
                catalog.tooltipLcd = '$broadcastCount';
                catalog.tooltipNonce++;
              } else if (alreadyBroadcast) {
                catalog.tooltipGiftId = item.giftId;
                catalog.tooltipLabel = giftDirectBroadcastTooltip;
                catalog.tooltipLcd = '';
                catalog.tooltipNonce++;
              } else {
                catalog.tooltipGiftId = null;
                catalog.tooltipLabel = '';
                catalog.tooltipLcd = '';
                catalog.tooltipNonce = 0;
              }
            });
          },
        );
      },
    );
  }
}

/// 数量按钮。白底、灰边、左侧圆角，文案如「1个」。
class _GiftCountButton extends StatelessWidget {
  const _GiftCountButton({required this.count, required this.onTap});

  final int count;
  final Future<void> Function(BuildContext context) onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(context),
      child: Container(
        width: 64,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(20),
          ),
          border: Border.fromBorderSide(
            BorderSide(color: palette.divider, width: 0.5),
          ),
        ),
        child: Text(
          '$count个',
          style: TextStyle(fontSize: 15, color: palette.ink),
        ),
      ),
    );
  }
}

/// 发送按钮。蓝色、右侧圆角，和数量按钮拼成一组。
class _GiftSendButton extends StatelessWidget {
  const _GiftSendButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 64,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null
              ? const Color(0xFFB7D7F5)
              : const Color(0xFF3399FF),
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(20),
          ),
        ),
        child: const Text(
          '发送',
          style: TextStyle(fontSize: 15, color: Colors.white),
        ),
      ),
    );
  }
}

class _PendingCombo {
  const _PendingCombo({
    required this.giftModel,
    required this.count,
    required this.spent,
  });

  final GiftModel giftModel;
  final int count;
  final int spent;
}

String _messageOf(Object error) {
  final text = error.toString();
  const prefix = 'Exception: ';
  if (text.startsWith(prefix)) {
    return text.substring(prefix.length);
  }
  return text;
}
