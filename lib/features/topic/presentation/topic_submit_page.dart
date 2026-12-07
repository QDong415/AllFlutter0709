import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/emoji/qq_emoji_catalog.dart';
import 'package:all_flutter0709/core/emoji/qq_emoji_span.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_panel_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_emoji_panel.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_input_bar.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_submit_media_model.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_media_pick_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_submit_voice_recorder.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_mention_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_publish_controller.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_submit_audio_preview.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_submit_local_preview_page.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_submit_coin_price_section.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_submit_media_grid.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_submit_toolbar.dart';
import 'package:all_flutter0709/features/user/data/models/user_base_model.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:all_flutter0709/shared/widgets/recording_amplitude_bars.dart';
import 'package:all_flutter0709/shared/widgets/common_app_bar.dart';
import 'package:chat_bottom_container/chat_bottom_container.dart';
import 'package:extended_text_field/extended_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 发布图文 / 视频动态页，对齐 Android `TopicSubmitActivity`。
class TopicSubmitPage extends ConsumerStatefulWidget {
  const TopicSubmitPage({super.key});

  @override
  ConsumerState<TopicSubmitPage> createState() => _TopicSubmitPageState();
}

class _TopicSubmitPageState extends ConsumerState<TopicSubmitPage>
    with TickerProviderStateMixin {
  final TopicMentionEditingController _textController =
      TopicMentionEditingController();
  final FocusNode _focusNode = FocusNode();
  final TopicMediaPickHelper _mediaPickHelper = const TopicMediaPickHelper();
  final List<TopicSubmitMediaModel> _mediaList = <TopicSubmitMediaModel>[];
  late final TopicSubmitVoiceRecorder _voiceRecorder;
  File? _audioFile;
  int _audioSeconds = 0;
  bool _showCoinBuyer = true;

  late final AnimationController _shakeController;
  late final ChatPanelHelper _panelHelper;
  late final QqEmojiSpanBuilder _emojiSpanBuilder;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _panelHelper = ChatPanelHelper(
      inputFocusNode: _focusNode,
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
    );
    _emojiSpanBuilder = QqEmojiSpanBuilder(
      mentionRanges: () => [
        for (final rangeModel in _textController.mentionList)
          (from: rangeModel.from, to: rangeModel.to),
      ],
    );
    _textController.setOnAtTyped(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_openUserSelect(byInput: true));
      });
    });
    _voiceRecorder = TopicSubmitVoiceRecorder(
      onTick: () {
        if (mounted) {
          setState(() {});
        }
      },
      onAmplitude: () {
        if (mounted) {
          setState(() {});
        }
      },
      onAutoStop: (file, seconds) {
        if (!mounted) {
          return;
        }
        setState(() {
          _audioFile = file;
          _audioSeconds = seconds;
        });
      },
    );
    _textController.addListener(_onTextOrSelectionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (!mounted) return;
        _panelHelper.updatePanelType(ChatPanelType.keyboard);
      });
    });
  }

  @override
  void dispose() {
    _textController
      ..removeListener(_onTextOrSelectionChanged)
      ..dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    unawaited(_voiceRecorder.dispose());
    super.dispose();
  }

  void _onTextOrSelectionChanged() {
    _textController.handleTextChanged();
    _textController.snapSelection();
  }

  Future<void> _openUserSelect({required bool byInput}) async {
    _panelHelper.hidePanel();
    final userModel = await context.push<UserBaseModel>(
      '${AppRoutes.topic}/${AppRoutes.topicUserSelect}',
      extra: byInput,
    );
    if (!mounted || userModel == null) {
      return;
    }
    _textController.insertUser(userModel: userModel, byInput: byInput);
    setState(() {});
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _panelHelper.updatePanelType(ChatPanelType.keyboard);
    });
  }

  void _toggleEmoji() {
    _panelHelper.handleEmojiBtnClick();
  }

  /// 手指拖动整页列表时收起软键盘或表情面板。
  bool _hidePanelOnPageDrag(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification is! ScrollStartNotification ||
        notification.dragDetails == null) {
      return false;
    }
    _panelHelper.hidePanel();
    return false;
  }

  void _insertEmoji(String emoji) {
    _textController.insertPlainText(emoji);
    setState(() {});
  }

  void _deleteEmoji() {
    _textController.value = QqEmojiEditing.deleteBackward(
      _textController.value,
    );
    setState(() {});
  }

  Future<void> _onAddMedia() async {
    _panelHelper.hidePanel();
    final canPickImage = _mediaPickHelper.remainImageCount(_mediaList) > 0;
    final canPickCoinPhoto = _mediaList.isEmpty;
    final canPickVideo = _mediaList.isEmpty;
    final sheetPalette = context.palette;
    final sheetTitle = TextStyle(fontSize: 16, color: sheetPalette.titleText);
    final action = await showModalBottomSheet<TopicMediaPickAction>(
      context: context,
      backgroundColor: sheetPalette.card,
      builder: (sheetContext) {
        return ColoredBox(
          color: sheetPalette.card,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canPickCoinPhoto)
                  ListTile(
                    title: Center(child: Text('金币照片', style: sheetTitle)),
                    onTap: () => Navigator.pop(
                      sheetContext,
                      TopicMediaPickAction.pickCoinPhoto,
                    ),
                  ),
                if (canPickImage)
                  ListTile(
                    title: Center(child: Text('从相册选择图片', style: sheetTitle)),
                    onTap: () => Navigator.pop(
                      sheetContext,
                      TopicMediaPickAction.pickImages,
                    ),
                  ),
                if (canPickVideo)
                  ListTile(
                    title: Center(child: Text('从相册选择视频', style: sheetTitle)),
                    onTap: () => Navigator.pop(
                      sheetContext,
                      TopicMediaPickAction.pickVideo,
                    ),
                  ),
                Divider(height: 1, color: sheetPalette.divider),
                ListTile(
                  title: Center(child: Text('取消', style: sheetTitle)),
                  onTap: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || action == null) {
      return;
    }
    await _handleMediaAction(action);
  }

  Future<void> _handleMediaAction(TopicMediaPickAction action) async {
    switch (action) {
      case TopicMediaPickAction.pickCoinPhoto:
        final pickedList = await _mediaPickHelper.pickImages(
          context: context,
          remainCount: 1,
        );
        if (pickedList.isEmpty || !mounted) {
          return;
        }
        final mediaModel = pickedList.first;
        setState(() {
          _mediaList
            ..clear()
            ..add(
              TopicSubmitMediaModel(
                file: mediaModel.file,
                isVideo: false,
                isLive: mediaModel.isLive,
                asset: mediaModel.asset,
                coin: TopicSubmitCoinPriceSection.defaultCoin,
              ),
            );
          _showCoinBuyer = true;
        });
      case TopicMediaPickAction.pickImages:
        final pickedList = await _mediaPickHelper.pickImages(
          context: context,
          remainCount: _mediaPickHelper.remainImageCount(_mediaList),
        );
        if (pickedList.isNotEmpty) {
          setState(() => _mediaList.addAll(pickedList));
        }
      case TopicMediaPickAction.pickVideo:
        final mediaModel = await _mediaPickHelper.pickVideo(context: context);
        if (mediaModel != null) {
          setState(() {
            _mediaList
              ..clear()
              ..add(mediaModel);
          });
        }
    }
  }

  Future<void> _startRecord() async {
    final message = await _voiceRecorder.start();
    if (!mounted) {
      return;
    }
    if (message != null) {
      AppToast.show(context, message);
    }
    setState(() {});
  }

  Future<void> _stopRecord() async {
    final result = await _voiceRecorder.stop();
    if (!mounted) {
      return;
    }
    setState(() {
      if (result.file != null) {
        _audioFile = result.file;
        _audioSeconds = result.seconds;
      }
    });
    if (result.message != null) {
      AppToast.show(context, result.message!);
    }
  }

  TopicSubmitMediaModel? get _coinPhotoModel {
    for (final mediaModel in _mediaList) {
      if (mediaModel.isCoinPhoto) {
        return mediaModel;
      }
    }
    return null;
  }

  Future<void> _pickCoinPrice() async {
    final mediaModel = _coinPhotoModel;
    if (mediaModel == null) {
      return;
    }
    _panelHelper.hidePanel();
    final coin = await TopicSubmitCoinPriceSection.pick(
      context,
      current: mediaModel.coin,
    );
    if (!mounted || coin == null || coin == mediaModel.coin) {
      return;
    }
    setState(() {
      final index = _mediaList.indexOf(mediaModel);
      if (index < 0) {
        return;
      }
      _mediaList[index] = TopicSubmitMediaModel(
        file: mediaModel.file,
        isVideo: mediaModel.isVideo,
        isLive: mediaModel.isLive,
        duration: mediaModel.duration,
        asset: mediaModel.asset,
        coin: coin,
      );
    });
  }

  void _onSubmit() {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final content = _textController.text.trim();
    final hasVideo = _mediaList.any((mediaModel) => mediaModel.isVideo);
    if (hasVideo && _audioFile != null) {
      AppToast.show(context, '语音和视频不能同时发布');
      return;
    }
    if (_audioFile != null && content.isEmpty) {
      _shakeController.forward(from: 0);
      AppToast.show(context, '请填写动态内容');
      return;
    }
    if (content.isEmpty && _mediaList.isEmpty && _audioFile == null) {
      _shakeController.forward(from: 0);
      return;
    }
    ref
        .read(topicPublishControllerProvider)
        .publish(
          content: content,
          atUserIds: _textController.findAtUserIds(),
          mediaList: List<TopicSubmitMediaModel>.from(_mediaList),
          audioFile: _audioFile,
          audioSeconds: _audioSeconds,
          showCoinBuyer: _mediaList.any((mediaModel) => mediaModel.isCoinPhoto)
              ? _showCoinBuyer
              : null,
        );
    _panelHelper.hidePanel();
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final coinPhotoModel = _coinPhotoModel;
    return Scaffold(
      backgroundColor: palette.bodyBackground,
      resizeToAvoidBottomInset: false,
      appBar: CommonAppBar(
        title: '发布动态',
        onLeadingPressed: () {
          _panelHelper.hidePanel();
          context.pop();
        },
      ),
      body: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _hidePanelOnPageDrag,
              child: ListView(
                children: [
                  ColoredBox(
                    color: palette.card,
                    child: Column(
                      children: [
                        AnimatedBuilder(
                          animation: _shakeController,
                          builder: (context, child) {
                            final dx =
                                math.sin(_shakeController.value * math.pi * 8) *
                                8 *
                                (1 - _shakeController.value);
                            return Transform.translate(
                              offset: Offset(dx, 0),
                              child: child,
                            );
                          },
                          child: Listener(
                            onPointerUp: (_) =>
                                _panelHelper.handleInputViewOnPointerUp(),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                ExtendedTextField(
                                  controller: _textController,
                                  focusNode: _focusNode,
                                  readOnly:
                                      _panelHelper.readOnly ||
                                      _voiceRecorder.isRecording,
                                  showCursor: !_voiceRecorder.isRecording,
                                  specialTextSpanBuilder: _emojiSpanBuilder,
                                  scrollPhysics:
                                      const NeverScrollableScrollPhysics(),
                                  maxLines: null,
                                  minLines: 6,
                                  cursorColor: palette.ink,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: _voiceRecorder.isRecording
                                        ? palette.bodyText.withValues(
                                            alpha: 0.2,
                                          )
                                        : palette.bodyText,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: _voiceRecorder.isRecording
                                        ? ''
                                        : '输入动态内容',
                                    hintStyle: TextStyle(
                                      color: palette.secondaryText,
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.fromLTRB(
                                      8,
                                      14,
                                      8,
                                      14,
                                    ),
                                  ),
                                ),
                                if (_voiceRecorder.isRecording)
                                  IgnorePointer(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.mic_rounded,
                                          size: 28,
                                          color: AppColors.link.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        RecordingAmplitudeBars(
                                          amplitude: _voiceRecorder.amplitude,
                                          barColor: AppColors.link,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${_voiceRecorder.seconds}"',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: palette.secondaryText,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        TopicSubmitToolbar(
                          onAtTap: () =>
                              unawaited(_openUserSelect(byInput: false)),
                          onEmojiTap: _toggleEmoji,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: _audioFile == null
                              ? _RecordHoldButton(
                                  recording: _voiceRecorder.isRecording,
                                  seconds: _voiceRecorder.seconds,
                                  onPointerDown: () =>
                                      unawaited(_startRecord()),
                                  onPointerUp: () => unawaited(_stopRecord()),
                                  onPointerCancel: () =>
                                      unawaited(_voiceRecorder.cancel()),
                                )
                              : TopicSubmitAudioPreview(
                                  file: _audioFile!,
                                  durationSeconds: _audioSeconds,
                                  onDelete: () {
                                    setState(() {
                                      _audioFile = null;
                                      _audioSeconds = 0;
                                    });
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 0.5, color: palette.divider),
                  const SizedBox(height: 12),
                  Divider(height: 0.5, color: palette.divider),
                  ColoredBox(
                    color: palette.card,
                    child: TopicSubmitMediaGrid(
                      mediaList: _mediaList,
                      canAddMore: _mediaPickHelper.canAddMore(_mediaList),
                      onAddTap: () => unawaited(_onAddMedia()),
                      onItemTap: (index) {
                        final mediaModel = _mediaList[index];
                        unawaited(
                          TopicSubmitLocalPreviewPage.open(
                            context: context,
                            file: mediaModel.file,
                            isVideo: mediaModel.isVideo,
                          ),
                        );
                      },
                      onDeleteTap: (index) {
                        setState(() => _mediaList.removeAt(index));
                      },
                    ),
                  ),
                  Divider(height: 0.5, color: palette.divider),
                  if (coinPhotoModel != null) ...[
                    const SizedBox(height: 12),
                    Divider(height: 0.5, color: palette.divider),
                    TopicSubmitCoinPriceSection(
                      coin: coinPhotoModel.coin,
                      showBuyer: _showCoinBuyer,
                      onShowBuyerChanged: (value) {
                        setState(() => _showCoinBuyer = value);
                      },
                      onTap: () => unawaited(_pickCoinPrice()),
                    ),
                    Divider(height: 0.5, color: palette.divider),
                  ],
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(40, 30, 40, 24),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _onSubmit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.link,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                          textStyle: const TextStyle(fontSize: 16),
                        ),
                        child: const Text('提交'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ChatBottomPanelContainer<ChatPanelType>(
            controller: _panelHelper.controller,
            inputFocusNode: _focusNode,
            panelBgColor: QInputBarColors.extendBackground(context.palette),
            onPanelTypeChange: _panelHelper.onPanelTypeChange,
            otherPanelWidget: (type) {
              if (type != ChatPanelType.emoji) {
                return const SizedBox.shrink();
              }
              final keyboardHeight = _panelHelper.controller.keyboardHeight;
              return ChatEmojiPanel(
                height: keyboardHeight > 0 ? keyboardHeight : 280,
                onEmojiTap: _insertEmoji,
                onDelete: _deleteEmoji,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 按住录音按钮。
class _RecordHoldButton extends StatelessWidget {
  const _RecordHoldButton({
    required this.recording,
    required this.seconds,
    required this.onPointerDown,
    required this.onPointerUp,
    required this.onPointerCancel,
  });

  final bool recording;
  final int seconds;
  final VoidCallback onPointerDown;
  final VoidCallback onPointerUp;
  final VoidCallback onPointerCancel;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onPointerDown(),
      onPointerUp: (_) => onPointerUp(),
      onPointerCancel: (_) => onPointerCancel(),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: recording
              ? context.palette.pressed
              : context.palette.inputExtendBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          recording ? '松开结束 $seconds"' : '按住录音',
          style: TextStyle(fontSize: 15, color: context.palette.titleText),
        ),
      ),
    );
  }
}
