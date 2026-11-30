import 'dart:async';

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/topic/data/feeling_anonymous_preference.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_catalog.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_feeling_helper.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// 打开表态面板。
Future<ReactionEmojiModel?> showTopicFeelingSheet(BuildContext context) async {
  final palette = context.palette;
  final result = await showMaterialModalBottomSheet<ReactionEmojiModel>(
    context: context,
    // 动态页在壳层导航里，底栏画在这一层之上。挂到根导航，面板才能盖住底部胶囊。
    // 用和送礼面板同一套弹出，列表滑到顶后再下拉会把面板带走。
    useRootNavigator: true,
    duration: const Duration(milliseconds: 200),
    backgroundColor: palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => TopicFeelingSheet(
      onSelected: (emojiModel) {
        Navigator.of(sheetContext).pop(emojiModel);
      },
    ),
  );
  if (result == null) {
    return null;
  }
  // Sheet 收回到约一半时再更新 cell，让放大动效和退场动画自然衔接。
  await Future<void>.delayed(TopicFeelingHelper.animationDelay);
  return result;
}

/// 表态选择面板。上面一行常用表情会动，下面宫格是静帧。
class TopicFeelingSheet extends StatelessWidget {
  const TopicFeelingSheet({super.key, required this.onSelected});

  final ValueChanged<ReactionEmojiModel> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final height = MediaQuery.sizeOf(context).height * 0.6;
    final emojiModelList = ReactionEmojiCatalog.emojiModelList;

    return _FeelingPressHost(
      child: SizedBox(
        height: height,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.chevron,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  controller: ModalScrollController.of(context),
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  slivers: [
                    const SliverToBoxAdapter(
                      child: _CommonFeelingSectionHeader(),
                    ),
                    SliverToBoxAdapter(
                      child: _CommonFeelingRow(onSelected: onSelected),
                    ),
                    const SliverToBoxAdapter(child: _SectionLabel('全部表态')),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          return _EmojiTarget(
                            emojiModel: emojiModelList[index],
                            onTap: () => onSelected(emojiModelList[index]),
                          );
                        }, childCount: emojiModelList.length),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 长按预览的协调者。格子登记位置，手指移动时切换当前表情。
class _FeelingPressHost extends StatefulWidget {
  const _FeelingPressHost({required this.child});

  final Widget child;

  @override
  State<_FeelingPressHost> createState() => _FeelingPressHostState();
}

class _FeelingPressHostState extends State<_FeelingPressHost> {
  static _FeelingPressHostState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<_FeelingPressHostState>();
  }

  final List<_EmojiTargetState> _cellList = <_EmojiTargetState>[];
  _EmojiTargetState? _activeCell;
  OverlayEntry? _previewEntry;
  ScrollHoldController? _scrollHold;

  /// 格子进入树时登记，用来判断手指下面是哪一个。
  void registerCell(_EmojiTargetState cell) {
    _cellList.add(cell);
  }

  /// 格子离开树时取消登记。
  void unregisterCell(_EmojiTargetState cell) {
    _cellList.remove(cell);
    if (_activeCell == cell) {
      _activeCell = null;
      _removePreview();
      _releaseScrollHold();
    }
  }

  /// 长按开始，锁定当前格子并停住列表惯性。
  void beginPreview(_EmojiTargetState cell) {
    _releaseScrollHold();
    final controller = ModalScrollController.of(context);
    if (controller != null && controller.hasClients) {
      _scrollHold = controller.position.hold(() {
        _scrollHold = null;
      });
    }
    _switchTo(cell, first: true);
  }

  /// 手指移动后，改到当前坐标下的表情。
  void movePreview(Offset globalPosition) {
    final cell = _cellAt(globalPosition);
    if (cell == _activeCell) {
      return;
    }
    _switchTo(cell, first: false);
  }

  /// 松手或取消，收起气泡和高亮。
  void endPreview() {
    _switchTo(null, first: false);
    _releaseScrollHold();
  }

  void _releaseScrollHold() {
    final scrollHold = _scrollHold;
    _scrollHold = null;
    scrollHold?.cancel();
  }

  _EmojiTargetState? _cellAt(Offset globalPosition) {
    _EmojiTargetState? nearestCell;
    var nearestDistance = double.infinity;
    for (final cell in _cellList) {
      final rect = cell.cellRect;
      if (rect == null || !rect.contains(globalPosition)) {
        continue;
      }
      final distance = (rect.center - globalPosition).distance;
      if (distance < nearestDistance) {
        nearestCell = cell;
        nearestDistance = distance;
      }
    }
    return nearestCell;
  }

  void _switchTo(_EmojiTargetState? cell, {required bool first}) {
    final previousCell = _activeCell;
    if (previousCell == cell) {
      return;
    }
    _activeCell = cell;
    if (previousCell?.mounted == true) {
      previousCell!.setHighlighted(false);
    }
    if (cell?.mounted == true) {
      cell!.setHighlighted(true);
    }
    _syncPreview();
    if (cell == null) {
      return;
    }
    if (first) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _syncPreview() {
    final cell = _activeCell;
    if (cell == null) {
      _removePreview();
      return;
    }
    if (_previewEntry == null) {
      _previewEntry = OverlayEntry(builder: _buildPreview);
      Overlay.of(context).insert(_previewEntry!);
      return;
    }
    _previewEntry!.markNeedsBuild();
  }

  Widget _buildPreview(BuildContext context) {
    final cell = _activeCell;
    final origin = cell?.bubbleOrigin;
    if (cell == null || origin == null) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: origin.dx,
      top: origin.dy,
      width: _EmojiPreviewBubble.bubbleWidth,
      child: IgnorePointer(
        child: _EmojiPreviewBubble(emojiModel: cell.emojiModel),
      ),
    );
  }

  void _removePreview() {
    _previewEntry?.remove();
    _previewEntry = null;
  }

  @override
  void dispose() {
    _releaseScrollHold();
    _removePreview();
    _cellList.clear();
    _activeCell = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// 分区标题。
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(fontSize: 16, color: context.palette.ink),
        ),
      ),
    );
  }
}

/// 「常用表态」标题行，右侧匿名开关。
class _CommonFeelingSectionHeader extends StatefulWidget {
  const _CommonFeelingSectionHeader();

  @override
  State<_CommonFeelingSectionHeader> createState() =>
      _CommonFeelingSectionHeaderState();
}

class _CommonFeelingSectionHeaderState
    extends State<_CommonFeelingSectionHeader> {
  late bool _anonymous;
  late bool _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = FeelingAnonymousPreference.isLoaded;
    _anonymous = FeelingAnonymousPreference.valueOrDefault();
    if (!_loaded) {
      unawaited(_loadPreference());
    }
  }

  Future<void> _loadPreference() async {
    final enabled = await FeelingAnonymousPreference.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _anonymous = enabled;
      _loaded = true;
    });
  }

  Future<void> _onAnonymousChanged(bool value) async {
    setState(() => _anonymous = value);
    await FeelingAnonymousPreference.setEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 2),
      child: Row(
        children: [
          Text('常用表态', style: TextStyle(fontSize: 16, color: palette.ink)),
          const Spacer(),
          Text('匿名表态', style: TextStyle(fontSize: 14, color: palette.ink)),
          const SizedBox(width: 4),
          Transform.scale(
            scale: 0.88,
            child: Switch.adaptive(
              value: _loaded ? _anonymous : false,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: _loaded ? _onAnonymousChanged : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// 常用表态，一行 7 个，循环播放。
class _CommonFeelingRow extends StatelessWidget {
  const _CommonFeelingRow({required this.onSelected});

  final ValueChanged<ReactionEmojiModel> onSelected;

  @override
  Widget build(BuildContext context) {
    final emojiModelList = ReactionEmojiCatalog.commonEmojiModelList;
    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final emojiModel in emojiModelList)
            Expanded(
              child: _EmojiTarget(
                emojiModel: emojiModel,
                onTap: () => onSelected(emojiModel),
                child: RepaintBoundary(
                  child: Image.asset(
                    emojiModel.asset,
                    width: 36,
                    height: 36,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 整格都是点击区域。长按在表情上方弹出带动图的气泡。
class _EmojiTarget extends StatefulWidget {
  const _EmojiTarget({
    required this.emojiModel,
    required this.onTap,
    this.child,
  });

  final ReactionEmojiModel emojiModel;
  final VoidCallback onTap;

  /// 常用行传入已经在播的图。宫格不传，用静帧。
  final Widget? child;

  @override
  State<_EmojiTarget> createState() => _EmojiTargetState();
}

class _EmojiTargetState extends State<_EmojiTarget> {
  static const _longPressDuration = Duration(milliseconds: 250);
  static const _highlightSize = 46.0;

  final GlobalKey _imageKey = GlobalKey();
  _FeelingPressHostState? _host;
  bool _highlighted = false;

  /// 当前格子上的表情。
  ReactionEmojiModel get emojiModel => widget.emojiModel;

  /// 整格的屏幕范围，用来判断手指是否还在这一格上。
  Rect? get cellRect {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      return null;
    }
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// 气泡左上角。底边在表情图片顶边之上 15。
  Offset? get bubbleOrigin {
    final imageBox = _imageKey.currentContext?.findRenderObject();
    if (imageBox is! RenderBox || !imageBox.hasSize || !imageBox.attached) {
      return null;
    }
    final imageOrigin = imageBox.localToGlobal(Offset.zero);
    final screen = MediaQuery.sizeOf(context);
    var left =
        imageOrigin.dx +
        imageBox.size.width / 2 -
        _EmojiPreviewBubble.bubbleWidth / 2;
    final top =
        imageOrigin.dy -
        _EmojiPreviewBubble.gap -
        _EmojiPreviewBubble.bubbleHeight;
    left = left.clamp(8.0, screen.width - _EmojiPreviewBubble.bubbleWidth - 8);
    return Offset(left, top < 8 ? 8 : top);
  }

  /// 切换这一格的高亮。
  void setHighlighted(bool highlighted) {
    if (_highlighted == highlighted || !mounted) {
      return;
    }
    setState(() => _highlighted = highlighted);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = _FeelingPressHostState.maybeOf(context);
    if (host == _host) {
      return;
    }
    _host?.unregisterCell(this);
    _host = host;
    _host?.registerCell(this);
  }

  @override
  void dispose() {
    _host?.unregisterCell(this);
    _host = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.child ?? _StillEmoji(emojiModel: widget.emojiModel);
    final palette = context.palette;
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (instance) {
                instance.onTap = () {
                  HapticFeedback.lightImpact();
                  widget.onTap();
                };
              },
            ),
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: _longPressDuration),
              (instance) {
                instance.onLongPressStart = (_) => _host?.beginPreview(this);
                instance.onLongPressMoveUpdate = (details) {
                  _host?.movePreview(details.globalPosition);
                };
                instance.onLongPressEnd = (_) => _host?.endPreview();
                instance.onLongPressCancel = () => _host?.endPreview();
              },
            ),
      },
      child: Center(
        child: SizedBox(
          width: _highlightSize,
          height: _highlightSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_highlighted)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.brightness == Brightness.dark
                        ? const Color(0xFF4A4A4A)
                        : const Color(0xFFEDEDED),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.expand(),
                ),
              KeyedSubtree(key: _imageKey, child: image),
            ],
          ),
        ),
      ),
    );
  }
}

/// 长按气泡：大号动图和名称。
class _EmojiPreviewBubble extends StatelessWidget {
  const _EmojiPreviewBubble({required this.emojiModel});

  static const bubbleWidth = 132.0;
  static const bubbleHeight = 136.0;
  static const gap = 15.0;

  final ReactionEmojiModel emojiModel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: bubbleWidth,
      height: bubbleHeight,
      child: Material(
        color: palette.card,
        elevation: 10,
        shadowColor: const Color(0x33000000),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: Image.asset(
                  key: ValueKey(emojiModel.previewAsset),
                  emojiModel.previewAsset,
                  width: 92,
                  height: 92,
                  gaplessPlayback: true,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                emojiModel.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: palette.secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 宫格里的静帧表情。
class _StillEmoji extends StatelessWidget {
  const _StillEmoji({required this.emojiModel});

  final ReactionEmojiModel emojiModel;

  @override
  Widget build(BuildContext context) {
    final cacheWidth = (36 * MediaQuery.devicePixelRatioOf(context)).round();
    return Image.asset(
      emojiModel.asset,
      width: 36,
      height: 36,
      cacheWidth: cacheWidth,
      cacheHeight: cacheWidth,
    );
  }
}
