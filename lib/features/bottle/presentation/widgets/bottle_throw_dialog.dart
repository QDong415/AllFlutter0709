import 'dart:async';
import 'dart:typed_data';

import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_submit_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_throw_media_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_editor.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_media_bar.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_toolbar.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_album_pick_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_voice_record_helper.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_sheet.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 打开扔瓶弹框。成功扔出返回 true，点遮罩或关闭返回 false。
Future<bool> showBottleThrowDialog(BuildContext context) async {
  final thrown = await showGeneralDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0xB3142C48),
    transitionDuration: BottleThrowHelper.dialogCloseDuration,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return const BottleThrowDialog();
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.18, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
  return thrown == true;
}

/// 扔瓶弹框：文字、图片/视频或语音，可选表态和匿名。
class BottleThrowDialog extends StatefulWidget {
  const BottleThrowDialog({super.key});

  @override
  State<BottleThrowDialog> createState() => _BottleThrowDialogState();
}

class _BottleThrowDialogState extends State<BottleThrowDialog> {
  final TextEditingController _textController = TextEditingController();
  final BottleThrowSubmitHelper _submitHelper = BottleThrowSubmitHelper();
  ChatVoiceRecordHelper? _voiceRecordHelper;
  ReactionEmojiModel? _moodEmojiModel;
  BottleThrowMediaModel? _mediaModel;
  var _anonymous = false;
  var _submitting = false;

  static const _cardColor = Color(0xFFE0F4FF);
  static const _throwReadyColor = Color(0xFF3DB8FF);
  static const _throwIdleColor = Color(0xFFBEE7FF);

  ChatVoiceRecordHelper get _voiceHelper {
    return _voiceRecordHelper ??= ChatVoiceRecordHelper(
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
      onSend: _onVoiceRecorded,
      onTip: (message) {
        if (mounted) {
          AppToast.show(context, message);
        }
      },
      onHidePanel: () => FocusScope.of(context).unfocus(),
      isBusy: () => _submitting,
    );
  }

  @override
  void dispose() {
    final helper = _voiceRecordHelper;
    if (helper != null) {
      unawaited(helper.dispose());
    }
    _textController.dispose();
    super.dispose();
  }

  bool get _canThrow => BottleThrowHelper.canThrow(
    text: _textController.text,
  );

  Future<void> _pickMood() async {
    final emojiModel = await showTopicFeelingSheet(context);
    if (!mounted || emojiModel == null) {
      return;
    }
    setState(() {
      _moodEmojiModel = emojiModel;
    });
  }

  Future<void> _pickMedia() async {
    if (_submitting) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final picked = await const ChatAlbumPickHelper().pick(context);
    if (!mounted || picked == null) {
      return;
    }
    switch (picked) {
      case ChatAlbumImage(:final file):
        setState(() {
          _mediaModel = BottleThrowMediaModel.image(file);
        });
      case ChatAlbumLiveImage(:final asset):
        final file = await const ChatAlbumPickHelper().imageFileOf(asset);
        if (!mounted || file == null) {
          return;
        }
        setState(() {
          _mediaModel = BottleThrowMediaModel.image(file);
        });
      case ChatAlbumVideo(:final asset):
        final previewBytes = await _videoPreviewBytes(asset);
        if (!mounted) {
          return;
        }
        setState(() {
          _mediaModel = BottleThrowMediaModel.video(
            asset: asset,
            previewBytes: previewBytes,
          );
        });
    }
  }

  Future<Uint8List?> _videoPreviewBytes(AssetEntity asset) async {
    try {
      return await asset.thumbnailDataWithSize(const ThumbnailSize(160, 160));
    } catch (_) {
      return null;
    }
  }

  Future<void> _onVoiceRecorded(ChatVoiceStopResult result) async {
    final file = result.file;
    if (file == null) {
      return;
    }
    setState(() {
      _mediaModel = BottleThrowMediaModel.voice(
        file: file,
        filename: result.filename,
        durationSeconds: result.durationSeconds,
      );
    });
  }

  Future<void> _onVoicePointerDown(Offset position) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    await _voiceHelper.handlePointerDown(position);
  }

  Future<void> _onThrowTap() async {
    if (_submitting) {
      return;
    }
    if (!_canThrow) {
      AppToast.show(context, BottleThrowHelper.minCharacterTip);
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final userId = context.currentUserId;
    if (userId.isEmpty) {
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      await _submitHelper.submit(
        userId: userId,
        content: _textController.text,
        anonymous: _anonymous,
        fid: int.tryParse(_moodEmojiModel?.id ?? '') ?? 0,
        mediaModel: _mediaModel,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        AppToast.show(context, HttpClient.instance.describeError(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  String get _dateLabel {
    final now = DateTime.now();
    final weekdayList = <String>[
      '星期一',
      '星期二',
      '星期三',
      '星期四',
      '星期五',
      '星期六',
      '星期日',
    ];
    return '${DateFormat('yyyy.MM.dd').format(now)} ${weekdayList[now.weekday - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final overlay = _voiceRecordHelper?.buildOverlay();
    // Dialog 自己会避开键盘，这里不再叠加 viewInsets，否则弹框会被截断。
    return PopScope(
      canPop: !_submitting,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BottleThrowEditor(
                            controller: _textController,
                            moodEmojiModel: _moodEmojiModel,
                            mediaModel: _mediaModel,
                            dateLabel: _dateLabel,
                            submitting: _submitting,
                            onChanged: (_) => setState(() {}),
                            onPickMood: _pickMood,
                            onClearMedia: () {
                              setState(() {
                                _mediaModel = null;
                              });
                            },
                            onClose: () => Navigator.of(context).pop(false),
                          ),
                          const SizedBox(height: 10),
                          AbsorbPointer(
                            absorbing: _submitting,
                            child: BottleThrowMediaBar(
                              isRecording:
                                  _voiceRecordHelper?.isRecording ?? false,
                              willCancelRecording:
                                  _voiceRecordHelper?.willCancel ?? false,
                              onPickMedia: _pickMedia,
                              onVoicePointerDown: _onVoicePointerDown,
                              onVoicePointerMove: (position) {
                                _voiceHelper.handlePointerMove(position);
                              },
                              onVoicePointerUp: () {
                                _voiceHelper.handlePointerUp();
                              },
                              onVoicePointerCancel: () {
                                _voiceHelper.handlePointerCancel();
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          AbsorbPointer(
                            absorbing: _submitting,
                            child: BottleThrowToolbar(
                              anonymous: _anonymous,
                              onAnonymousChanged: (value) {
                                setState(() {
                                  _anonymous = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: Material(
                      color: _canThrow ? _throwReadyColor : _throwIdleColor,
                      borderRadius: BorderRadius.circular(23),
                      child: InkWell(
                        key: const Key('bottle-throw-submit'),
                        onTap: _submitting ? null : _onThrowTap,
                        borderRadius: BorderRadius.circular(23),
                        child: const Center(
                          child: Text(
                            '扔到海里',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ?overlay,
          ],
        ),
      ),
    );
  }
}
