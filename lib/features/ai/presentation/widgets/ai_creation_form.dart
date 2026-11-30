import 'dart:async';

import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/audio/app_audio_playback_coordinator.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/features/ai/data/ai_creation_repository.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

/// 自定义 AI 表单提交值。
class AiCreationFormValue {
  const AiCreationFormValue({
    required this.name,
    required this.gender,
    required this.personality,
    required this.outfit,
    required this.career,
    required this.personaInput,
    this.voice = 'random',
  });

  final String name;
  final int gender;
  final String personality;
  final String outfit;
  final String career;
  final String personaInput;
  final String voice;
}

/// 自定义 AI 的固定选项表单。
class AiCreationForm extends StatefulWidget {
  const AiCreationForm({super.key, required this.onSubmit, this.initialValue});

  final ValueChanged<AiCreationFormValue> onSubmit;
  final AiCreationFormValue? initialValue;

  @override
  State<AiCreationForm> createState() => _AiCreationFormState();
}

class _AiCreationFormState extends State<AiCreationForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _personaController = TextEditingController();
  final AiCreationRepository _repository = const AiCreationRepository();
  final AudioPlayer _player = AudioPlayer();
  final Object _playbackOwner = Object();

  int _gender = 2;
  String _personality = 'random';
  String _outfit = 'random';
  String _voice = 'random';
  bool _personalityExpanded = false;
  bool _outfitExpanded = false;
  bool _voiceExpanded = false;
  String? _loadingVoiceId;
  int _previewTicket = 0;

  static const int _previewCount = 4;
  static const List<_Option<String>> _personalityOptionList = [
    _Option(value: 'random', label: '随机'),
    _Option(value: 'gentle', label: '温柔'),
    _Option(value: 'cheerful', label: '元气'),
    _Option(value: 'cool', label: '清冷'),
    _Option(value: 'mature', label: '成熟'),
    _Option(value: 'tsundere', label: '傲娇'),
    _Option(value: 'sweet', label: '甜美'),
    _Option(value: 'humorous', label: '幽默'),
    _Option(value: 'slow_warm', label: '慢热'),
  ];
  static const List<_Option<String>> _outfitOptionList = [
    _Option(value: 'random', label: '随机'),
    _Option(value: 'casual', label: '清新休闲'),
    _Option(value: 'business', label: '都市通勤'),
    _Option(value: 'sporty', label: '活力运动'),
    _Option(value: 'elegant', label: '优雅精致'),
    _Option(value: 'sweet', label: '甜美清新'),
    _Option(value: 'street', label: '潮流街头'),
    _Option(value: 'vintage', label: '复古文艺'),
    _Option(value: 'home', label: '简约居家'),
    _Option(value: 'luxury', label: '轻奢时尚'),
    _Option(value: 'androgynous', label: '酷飒中性'),
    _Option(value: 'romantic', label: '浪漫约会'),
  ];
  static const List<_Option<String>> _femaleVoiceOptionList = [
    _Option(value: 'random', label: '随机'),
    _Option(value: 'female-tianmei', label: '甜美女性'),
    _Option(value: 'female-shaonv', label: '少女'),
    _Option(value: 'female-yujie', label: '御姐'),
    _Option(value: 'female-chengshu', label: '成熟女性'),
    _Option(value: 'tianxin_xiaoling', label: '甜心小玲'),
    _Option(value: 'qiaopi_mengmei', label: '俏皮萌妹'),
    _Option(value: 'wumei_yujie', label: '妩媚御姐'),
    _Option(value: 'diadia_xuemei', label: '嗲嗲学妹'),
    _Option(value: 'danya_xuejie', label: '淡雅学姐'),
    _Option(value: 'Chinese (Mandarin)_Sweet_Lady', label: '甜美女声'),
    _Option(value: 'Chinese (Mandarin)_Warm_Girl', label: '温暖少女'),
    _Option(value: 'Chinese (Mandarin)_Soft_Girl', label: '柔和少女'),
    _Option(value: 'Chinese (Mandarin)_Crisp_Girl', label: '清脆少女'),
    _Option(value: 'Chinese (Mandarin)_Mature_Woman', label: '傲娇御姐'),
    _Option(value: 'Arrogant_Miss', label: '嚣张小姐'),
    _Option(value: 'Chinese (Mandarin)_HK_Flight_Attendant', label: '港普空姐'),
    _Option(value: 'Chinese (Mandarin)_Warm_Bestie', label: '温暖闺蜜'),
    _Option(value: 'Chinese (Mandarin)_Gentle_Senior', label: '温柔学姐'),
    _Option(value: 'Chinese (Mandarin)_Wise_Women', label: '阅历姐姐'),
    _Option(value: 'Chinese (Mandarin)_News_Anchor', label: '新闻女声'),
    _Option(value: 'Chinese (Mandarin)_Kind-hearted_Antie', label: '热心大婶'),
    _Option(value: 'Chinese (Mandarin)_Kind-hearted_Elder', label: '花甲奶奶'),
  ];
  static const List<_Option<String>> _maleVoiceOptionList = [
    _Option(value: 'random', label: '随机'),
    _Option(value: 'male-qn-qingse', label: '青涩青年'),
    _Option(value: 'male-qn-jingying', label: '精英青年'),
    _Option(value: 'male-qn-badao', label: '霸道青年'),
    _Option(value: 'male-qn-daxuesheng', label: '青年大学生'),
    _Option(value: 'junlang_nanyou', label: '俊朗男友'),
    _Option(value: 'chunzhen_xuedi', label: '纯真学弟'),
    _Option(value: 'lengdan_xiongzhang', label: '冷淡学长'),
    _Option(value: 'badao_shaoye', label: '霸道少爷'),
    _Option(value: 'bingjiao_didi', label: '病娇弟弟'),
    _Option(value: 'Chinese (Mandarin)_Gentle_Youth', label: '温润青年'),
    _Option(value: 'Chinese (Mandarin)_Unrestrained_Young_Man', label: '不羁青年'),
    _Option(value: 'Chinese (Mandarin)_Southern_Young_Man', label: '南方小哥'),
    _Option(value: 'Chinese (Mandarin)_Stubborn_Friend', label: '嘴硬竹马'),
    _Option(value: 'Chinese (Mandarin)_Pure-hearted_Boy', label: '邻家弟弟'),
    _Option(value: 'Chinese (Mandarin)_Straightforward_Boy', label: '率真弟弟'),
    _Option(value: 'Chinese (Mandarin)_Lyrical_Voice', label: '抒情男声'),
    _Option(value: 'Chinese (Mandarin)_Radio_Host', label: '电台男主播'),
    _Option(value: 'Chinese (Mandarin)_Gentleman', label: '温润男声'),
    _Option(value: 'Chinese (Mandarin)_Male_Announcer', label: '播报男声'),
    _Option(value: 'Chinese (Mandarin)_Humorous_Elder', label: '搞笑大爷'),
  ];

  @override
  void initState() {
    super.initState();
    final initialValue = widget.initialValue;
    if (initialValue == null) return;
    _nameController.text = initialValue.name;
    _personaController.text = initialValue.personaInput;
    _gender = initialValue.gender;
    _personality = initialValue.personality;
    _outfit = initialValue.outfit;
    _voice = initialValue.voice;
    _personalityExpanded = _isBeyondPreview(
      _personality,
      _personalityOptionList,
    );
    _outfitExpanded = _isBeyondPreview(_outfit, _outfitOptionList);
    if (!_voiceOptionList.any((option) => option.value == _voice)) {
      _voice = 'random';
    }
    _voiceExpanded = _isBeyondPreview(_voice, _voiceOptionList);
  }

  List<_Option<String>> get _voiceOptionList =>
      _gender == 1 ? _maleVoiceOptionList : _femaleVoiceOptionList;

  @override
  void dispose() {
    _previewTicket++;
    AppAudioPlaybackCoordinator.instance.release(_playbackOwner);
    _player.dispose();
    _nameController.dispose();
    _personaController.dispose();
    super.dispose();
  }

  void _changeGender(int gender) {
    if (_gender == gender) return;
    _previewTicket++;
    final nextVoices = gender == 1
        ? _maleVoiceOptionList
        : _femaleVoiceOptionList;
    final voiceStillValid = nextVoices.any((option) => option.value == _voice);
    setState(() {
      _gender = gender;
      if (!voiceStillValid) {
        _voice = 'random';
        _voiceExpanded = false;
      }
      _loadingVoiceId = null;
    });
    unawaited(_stopPreview());
  }

  Future<void> _selectVoice(String voiceId) async {
    final ticket = ++_previewTicket;
    setState(() {
      _voice = voiceId;
      _loadingVoiceId = voiceId == 'random' ? null : voiceId;
    });
    if (voiceId == 'random') {
      await _stopPreview();
      return;
    }
    try {
      final path = await _repository.previewVoice(voiceId);
      if (!mounted || ticket != _previewTicket || _voice != voiceId) return;
      await _playPreview(path);
    } catch (error) {
      if (!mounted || ticket != _previewTicket) return;
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && ticket == _previewTicket && _loadingVoiceId == voiceId) {
        setState(() => _loadingVoiceId = null);
      }
    }
  }

  Future<void> _playPreview(String path) async {
    await _player.stop();
    await _player.setFilePath(path);
    await AppAudioPlaybackCoordinator.instance.start(
      owner: _playbackOwner,
      stop: _stopPreview,
      start: () => _player.play(),
    );
  }

  Future<void> _stopPreview() async {
    try {
      await _player.stop();
    } catch (_) {}
    AppAudioPlaybackCoordinator.instance.release(_playbackOwner);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit(
      AiCreationFormValue(
        name: _nameController.text.trim(),
        gender: _gender,
        personality: _personality,
        outfit: _outfit,
        career: 'random',
        personaInput: _personaController.text.trim(),
        voice: _voice,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Form(
      key: _formKey,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
        children: [
          Text(
            '创造专属于你的 AI 伙伴',
            style: TextStyle(
              color: palette.titleText,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '选择角色设定后，我们会依次生成头像和生活照。',
            style: TextStyle(color: palette.secondaryText, fontSize: 14),
          ),
          const SizedBox(height: 24),
          const _SectionTitle(title: '名字'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _nameController,
            maxLength: 12,
            style: TextStyle(color: palette.titleText),
            cursorColor: palette.ink,
            decoration: InputDecoration(
              hintText: '输入 2～12 个字',
              counterText: '',
              filled: true,
              fillColor: palette.card,
              hintStyle: TextStyle(color: palette.secondaryText),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            validator: (value) {
              final name = value?.trim() ?? '';
              if (!RegExp(
                r'^[\u4e00-\u9fa5A-Za-z0-9_]{2,12}$',
              ).hasMatch(name)) {
                return '请输入 2～12 个中文、字母或数字';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          const _SectionTitle(title: '性别'),
          const SizedBox(height: 9),
          _choiceWrap<int>(
            optionList: const [
              _Option(value: 2, label: '女生'),
              _Option(value: 1, label: '男生'),
            ],
            selected: _gender,
            onSelected: _changeGender,
          ),
          const SizedBox(height: 22),
          const _SectionTitle(title: '性格'),
          const SizedBox(height: 9),
          _expandableChoices(
            optionList: _personalityOptionList,
            selected: _personality,
            expanded: _personalityExpanded,
            onSelected: (value) => setState(() => _personality = value),
            onToggle: () =>
                setState(() => _personalityExpanded = !_personalityExpanded),
          ),
          const SizedBox(height: 22),
          const _SectionTitle(title: '穿搭'),
          const SizedBox(height: 9),
          _expandableChoices(
            optionList: _outfitOptionList,
            selected: _outfit,
            expanded: _outfitExpanded,
            onSelected: (value) => setState(() => _outfit = value),
            onToggle: () => setState(() => _outfitExpanded = !_outfitExpanded),
          ),
          const SizedBox(height: 22),
          const _SectionTitle(title: '声音'),
          const SizedBox(height: 7),
          Text(
            '随机会在创建时分配一个该性别的声音，不单独试听。点具体声音可以先听。',
            style: TextStyle(
              color: palette.secondaryText,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 9),
          _expandableChoices(
            optionList: _voiceOptionList,
            selected: _voice,
            expanded: _voiceExpanded,
            loadingValue: _loadingVoiceId,
            onSelected: (value) => unawaited(_selectVoice(value)),
            onToggle: () => setState(() => _voiceExpanded = !_voiceExpanded),
          ),
          const SizedBox(height: 22),
          const _SectionTitle(title: '补充人设（选填）'),
          const SizedBox(height: 7),
          Text(
            '可以补充性格、爱好、经历和说话方式。若写了衣服、鞋子、配饰或发型，会用于生成头像和生活照。内容会经过 AI 自动审核与整理。',
            style: TextStyle(
              color: palette.secondaryText,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 9),
          TextFormField(
            controller: _personaController,
            maxLength: 300,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            style: TextStyle(color: palette.titleText),
            cursorColor: palette.ink,
            decoration: InputDecoration(
              hintText:
                  '例如：喜欢摄影，刚认识时有点高冷，熟悉后会变得很健谈。\n穿搭提示：白衬衫、牛仔裤和白色运动鞋。\n禁止出现未成年或其他违法词汇',
              filled: true,
              fillColor: palette.card,
              hintStyle: TextStyle(color: palette.secondaryText),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (AppConfig.instance.aiCreationCoinCost > 0) ...[
            Text(
              '创建成功将消耗 ${AppConfig.instance.aiCreationCoinCost} 金币',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('开始创造'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '生成过程可能需要 1～3 分钟，请保持页面开启。',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// 默认露出前 4 个标签。点「更多」展开全部，再点「收起」回到预览。
  Widget _expandableChoices({
    required List<_Option<String>> optionList,
    required String selected,
    required bool expanded,
    required ValueChanged<String> onSelected,
    required VoidCallback onToggle,
    String? loadingValue,
  }) {
    final canExpand = optionList.length > _previewCount;
    final visibleOptionList = !canExpand || expanded
        ? optionList
        : _previewOptionList(optionList, selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _choiceWrap<String>(
          optionList: visibleOptionList,
          selected: selected,
          loadingValue: loadingValue,
          onSelected: onSelected,
        ),
        if (canExpand)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    expanded ? '收起' : '更多',
                    style: TextStyle(
                      color: context.palette.secondaryText,
                      fontSize: 13,
                      height: 1,
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.arrow_drop_up_rounded
                        : Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: context.palette.secondaryText,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  List<_Option<String>> _previewOptionList(
    List<_Option<String>> optionList,
    String selected,
  ) {
    final previewList = optionList.take(_previewCount).toList();
    final selectedIndex = optionList.indexWhere(
      (option) => option.value == selected,
    );
    if (selectedIndex < _previewCount) return previewList;
    previewList.add(optionList[selectedIndex]);
    return previewList;
  }

  bool _isBeyondPreview(String value, List<_Option<String>> optionList) {
    final index = optionList.indexWhere((option) => option.value == value);
    return index >= _previewCount;
  }

  Widget _choiceWrap<T>({
    required List<_Option<T>> optionList,
    required T selected,
    required ValueChanged<T> onSelected,
    T? loadingValue,
  }) {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: optionList.map((option) {
        final isSelected = option.value == selected;
        final isLoading = loadingValue != null && option.value == loadingValue;
        return ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isSelected
                        ? AppColors.primary
                        : context.palette.secondaryText,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(option.label),
            ],
          ),
          selected: isSelected,
          showCheckmark: false,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide.none,
          backgroundColor: context.palette.card,
          selectedColor: AppColors.primary.withValues(alpha: 0.14),
          labelStyle: TextStyle(
            color: isSelected ? AppColors.primary : context.palette.titleText,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
          onSelected: (_) => onSelected(option.value),
        );
      }).toList(),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text(
      title,
      style: TextStyle(
        color: palette.titleText,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _Option<T> {
  const _Option({required this.value, required this.label});

  final T value;
  final String label;
}
