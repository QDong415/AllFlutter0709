import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';

/// 表态面板用的表情目录。
///
/// 常用的 7 个在第一行循环播放。表态表情宫格包含全部表情，平时只用静帧。
abstract final class ReactionEmojiCatalog {
  /// 常用表态。面板第一行，循环播放。
  static const List<ReactionEmojiModel>
  commonEmojiModelList = <ReactionEmojiModel>[
    ReactionEmojiModel(asset: 'assets/emoji/reaction/66_爱心.png', name: '爱心'),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction/478_对的对的.png',
      name: '对的对的',
    ),
    ReactionEmojiModel(asset: 'assets/emoji/reaction/484_比爱心.png', name: '比爱心'),
    ReactionEmojiModel(asset: 'assets/emoji/reaction/271_吃瓜.png', name: '吃瓜'),
    ReactionEmojiModel(asset: 'assets/emoji/reaction/299_牛啊.gif', name: '牛啊'),
    ReactionEmojiModel(asset: 'assets/emoji/reaction/341_打招呼.png', name: '打招呼'),
    ReactionEmojiModel(asset: 'assets/emoji/reaction/475_干饭.png', name: '干饭'),
  ];

  /// 全部表态表情，包含常用的 7 个。宫格只显示第一帧，长按气泡播放原图。
  static const List<ReactionEmojiModel> emojiModelList = <ReactionEmojiModel>[
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/1_撇嘴.png',
      name: '撇嘴',
      motionAsset: 'assets/emoji/reaction/1_撇嘴.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/2_色.png',
      name: '色',
      motionAsset: 'assets/emoji/reaction/2_色.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/3_发呆.png',
      name: '发呆',
      motionAsset: 'assets/emoji/reaction/3_发呆.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/4_得意.png',
      name: '得意',
      motionAsset: 'assets/emoji/reaction/4_得意.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/5_流泪.png',
      name: '流泪',
      motionAsset: 'assets/emoji/reaction/5_流泪.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/6_害羞.png',
      name: '害羞',
      motionAsset: 'assets/emoji/reaction/6_害羞.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/7_闭嘴.png',
      name: '闭嘴',
      motionAsset: 'assets/emoji/reaction/7_闭嘴.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/8_睡.png',
      name: '睡',
      motionAsset: 'assets/emoji/reaction/8_睡.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/9_大哭.png',
      name: '大哭',
      motionAsset: 'assets/emoji/reaction/9_大哭.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/10_尴尬.png',
      name: '尴尬',
      motionAsset: 'assets/emoji/reaction/10_尴尬.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/11_发怒.png',
      name: '发怒',
      motionAsset: 'assets/emoji/reaction/11_发怒.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/13_呲牙.png',
      name: '呲牙',
      motionAsset: 'assets/emoji/reaction/13_呲牙.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/14_微笑.png',
      name: '微笑',
      motionAsset: 'assets/emoji/reaction/14_微笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/15_难过.png',
      name: '难过',
      motionAsset: 'assets/emoji/reaction/15_难过.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/16_酷.png',
      name: '酷',
      motionAsset: 'assets/emoji/reaction/16_酷.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/18_抓狂.png',
      name: '抓狂',
      motionAsset: 'assets/emoji/reaction/18_抓狂.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/19_吐.png',
      name: '吐',
      motionAsset: 'assets/emoji/reaction/19_吐.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/20_偷笑.png',
      name: '偷笑',
      motionAsset: 'assets/emoji/reaction/20_偷笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/21_可爱.png',
      name: '可爱',
      motionAsset: 'assets/emoji/reaction/21_可爱.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/22_白眼.png',
      name: '白眼',
      motionAsset: 'assets/emoji/reaction/22_白眼.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/26_惊恐.png',
      name: '惊恐',
      motionAsset: 'assets/emoji/reaction/26_惊恐.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/27_流汗.png',
      name: '流汗',
      motionAsset: 'assets/emoji/reaction/27_流汗.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/28_憨笑.png',
      name: '憨笑',
      motionAsset: 'assets/emoji/reaction/28_憨笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/29_悠闲.png',
      name: '悠闲',
      motionAsset: 'assets/emoji/reaction/29_悠闲.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/30_奋斗.png',
      name: '奋斗',
      motionAsset: 'assets/emoji/reaction/30_奋斗.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/32_疑问.png',
      name: '疑问',
      motionAsset: 'assets/emoji/reaction/32_疑问.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/34_晕.png',
      name: '晕',
      motionAsset: 'assets/emoji/reaction/34_晕.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/35_折磨.png',
      name: '折磨',
      motionAsset: 'assets/emoji/reaction/35_折磨.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/39_再见.png',
      name: '再见',
      motionAsset: 'assets/emoji/reaction/39_再见.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/49_拥抱.png',
      name: '拥抱',
      motionAsset: 'assets/emoji/reaction/49_拥抱.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/53_蛋糕.png',
      name: '蛋糕',
      motionAsset: 'assets/emoji/reaction/53_蛋糕.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/59_便便.png',
      name: '便便',
      motionAsset: 'assets/emoji/reaction/59_便便.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/60_咖啡.png',
      name: '咖啡',
      motionAsset: 'assets/emoji/reaction/60_咖啡.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/63_玫瑰.png',
      name: '玫瑰',
      motionAsset: 'assets/emoji/reaction/63_玫瑰.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/64_凋谢.png',
      name: '凋谢',
      motionAsset: 'assets/emoji/reaction/64_凋谢.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/66_爱心.png',
      name: '爱心',
      motionAsset: 'assets/emoji/reaction/66_爱心.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/67_心碎.png',
      name: '心碎',
      motionAsset: 'assets/emoji/reaction/67_心碎.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/76_赞.png',
      name: '赞',
      motionAsset: 'assets/emoji/reaction/76_赞.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/77_踩.png',
      name: '踩',
      motionAsset: 'assets/emoji/reaction/77_踩.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/78_握手.png',
      name: '握手',
      motionAsset: 'assets/emoji/reaction/78_握手.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/79_胜利.png',
      name: '胜利',
      motionAsset: 'assets/emoji/reaction/79_胜利.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/98_抠鼻.png',
      name: '抠鼻',
      motionAsset: 'assets/emoji/reaction/98_抠鼻.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/101_坏笑.png',
      name: '坏笑',
      motionAsset: 'assets/emoji/reaction/101_坏笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/103_右哼哼.png',
      name: '右哼哼',
      motionAsset: 'assets/emoji/reaction/103_右哼哼.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/105_鄙视.png',
      name: '鄙视',
      motionAsset: 'assets/emoji/reaction/105_鄙视.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/106_委屈.png',
      name: '委屈',
      motionAsset: 'assets/emoji/reaction/106_委屈.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/109_左亲亲.png',
      name: '左亲亲',
      motionAsset: 'assets/emoji/reaction/109_左亲亲.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/110_吓.png',
      name: '吓',
      motionAsset: 'assets/emoji/reaction/110_吓.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/111_可怜.png',
      name: '可怜',
      motionAsset: 'assets/emoji/reaction/111_可怜.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/114_篮球.png',
      name: '篮球',
      motionAsset: 'assets/emoji/reaction/114_篮球.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/116_示爱.png',
      name: '示爱',
      motionAsset: 'assets/emoji/reaction/116_示爱.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/124_OK.png',
      name: 'OK',
      motionAsset: 'assets/emoji/reaction/124_OK.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/146_爆筋.png',
      name: '爆筋',
      motionAsset: 'assets/emoji/reaction/146_爆筋.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/171_茶.png',
      name: '茶',
      motionAsset: 'assets/emoji/reaction/171_茶.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/172_眨眼睛.png',
      name: '眨眼睛',
      motionAsset: 'assets/emoji/reaction/172_眨眼睛.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/173_泪奔.png',
      name: '泪奔',
      motionAsset: 'assets/emoji/reaction/173_泪奔.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/174_无奈.png',
      name: '无奈',
      motionAsset: 'assets/emoji/reaction/174_无奈.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/177_喷血.png',
      name: '喷血',
      motionAsset: 'assets/emoji/reaction/177_喷血.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/178_斜眼笑.png',
      name: '斜眼笑',
      motionAsset: 'assets/emoji/reaction/178_斜眼笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/180_惊喜.png',
      name: '惊喜',
      motionAsset: 'assets/emoji/reaction/180_惊喜.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/182_笑哭.png',
      name: '笑哭',
      motionAsset: 'assets/emoji/reaction/182_笑哭.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/262_脑阔疼.png',
      name: '脑阔疼',
      motionAsset: 'assets/emoji/reaction/262_脑阔疼.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/264_捂脸.png',
      name: '捂脸',
      motionAsset: 'assets/emoji/reaction/264_捂脸.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/265_辣眼睛.png',
      name: '辣眼睛',
      motionAsset: 'assets/emoji/reaction/265_辣眼睛.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/269_暗中观察.png',
      name: '暗中观察',
      motionAsset: 'assets/emoji/reaction/269_暗中观察.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/271_吃瓜.png',
      name: '吃瓜',
      motionAsset: 'assets/emoji/reaction/271_吃瓜.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/277_汪汪.png',
      name: '汪汪',
      motionAsset: 'assets/emoji/reaction/277_汪汪.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/282_敬礼.png',
      name: '敬礼',
      motionAsset: 'assets/emoji/reaction/282_敬礼.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/283_狂笑.png',
      name: '狂笑',
      motionAsset: 'assets/emoji/reaction/283_狂笑.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/285_摸鱼.png',
      name: '摸鱼',
      motionAsset: 'assets/emoji/reaction/285_摸鱼.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/299_牛啊.png',
      name: '牛啊',
      motionAsset: 'assets/emoji/reaction/299_牛啊.gif',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/311_打call.png',
      name: '打call',
      motionAsset: 'assets/emoji/reaction/311_打call.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/314_仔细分析.png',
      name: '仔细分析',
      motionAsset: 'assets/emoji/reaction/314_仔细分析.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/317_菜汪.png',
      name: '菜汪',
      motionAsset: 'assets/emoji/reaction/317_菜汪.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/319_比心.png',
      name: '比心',
      motionAsset: 'assets/emoji/reaction/319_比心.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/324_吃糖.png',
      name: '吃糖',
      motionAsset: 'assets/emoji/reaction/324_吃糖.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/325_惊吓.png',
      name: '惊吓',
      motionAsset: 'assets/emoji/reaction/325_惊吓.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/339_舔屏.png',
      name: '舔屏',
      motionAsset: 'assets/emoji/reaction/339_舔屏.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/341_打招呼.png',
      name: '打招呼',
      motionAsset: 'assets/emoji/reaction/341_打招呼.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/350_贴贴.png',
      name: '贴贴',
      motionAsset: 'assets/emoji/reaction/350_贴贴.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/354_尊嘟假嘟.png',
      name: '尊嘟假嘟',
      motionAsset: 'assets/emoji/reaction/354_尊嘟假嘟.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/443_戳一下.png',
      name: '戳一下',
      motionAsset: 'assets/emoji/reaction/443_戳一下.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/444_超级6.png',
      name: '超级6',
      motionAsset: 'assets/emoji/reaction/444_超级6.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/445_比个心.png',
      name: '比个心',
      motionAsset: 'assets/emoji/reaction/445_比个心.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/447_太赞了.png',
      name: '太赞了',
      motionAsset: 'assets/emoji/reaction/447_太赞了.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/448_放大招.png',
      name: '放大招',
      motionAsset: 'assets/emoji/reaction/448_放大招.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/449_+1.png',
      name: '+1',
      motionAsset: 'assets/emoji/reaction/449_+1.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/451_色.png',
      name: '色',
      motionAsset: 'assets/emoji/reaction/451_色.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/456_闭嘴.png',
      name: '闭嘴',
      motionAsset: 'assets/emoji/reaction/456_闭嘴.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/457_睡.png',
      name: '睡',
      motionAsset: 'assets/emoji/reaction/457_睡.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/459_优雅.png',
      name: '优雅',
      motionAsset: 'assets/emoji/reaction/459_优雅.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/467_摇花手.png',
      name: '摇花手',
      motionAsset: 'assets/emoji/reaction/467_摇花手.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/468_失眠.png',
      name: '失眠',
      motionAsset: 'assets/emoji/reaction/468_失眠.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/471_深情.png',
      name: '深情',
      motionAsset: 'assets/emoji/reaction/471_深情.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/472_心动.png',
      name: '心动',
      motionAsset: 'assets/emoji/reaction/472_心动.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/473_爱意.png',
      name: '爱意',
      motionAsset: 'assets/emoji/reaction/473_爱意.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/474_给你一拳.png',
      name: '给你一拳',
      motionAsset: 'assets/emoji/reaction/474_给你一拳.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/475_干饭.png',
      name: '干饭',
      motionAsset: 'assets/emoji/reaction/475_干饭.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/476_不是吧.png',
      name: '不是吧',
      motionAsset: 'assets/emoji/reaction/476_不是吧.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/478_对的对的.png',
      name: '对的对的',
      motionAsset: 'assets/emoji/reaction/478_对的对的.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/479_不对不对.png',
      name: '不对不对',
      motionAsset: 'assets/emoji/reaction/479_不对不对.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/480_散味儿.png',
      name: '散味儿',
      motionAsset: 'assets/emoji/reaction/480_散味儿.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/484_比爱心.png',
      name: '比爱心',
      motionAsset: 'assets/emoji/reaction/484_比爱心.png',
    ),
    ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/490_能送我吗.png',
      name: '能送我吗',
      motionAsset: 'assets/emoji/reaction/490_能送我吗.png',
    ),
  ];

  static final Map<String, ReactionEmojiModel> _emojiById =
      <String, ReactionEmojiModel>{
        for (final emoji in commonEmojiModelList) emoji.id: emoji,
        // 全量目录带 motionAsset，覆盖常用目录里的同 fid 项。
        for (final emoji in emojiModelList) emoji.id: emoji,
      };

  static ReactionEmojiModel? findById(String fid) {
    return _emojiById[fid.trim()];
  }
}
