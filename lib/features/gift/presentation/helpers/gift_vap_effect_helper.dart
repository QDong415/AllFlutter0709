import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:all_flutter0709/core/network/app_env.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _maxPendingCount = 5;
const _maxConcurrentDownloads = 2;
const _maxCacheBytes = 100 * 1024 * 1024;

/// 一条可从七牛下载并播放的 VAP 礼物资源。
class GiftVapEffectItem {
  const GiftVapEffectItem({
    required this.id,
    required this.name,
    required this.bytes,
    required this.md5,
  });

  final int id;
  final String name;

  /// 七牛对象的字节数，用于拒绝不完整的缓存文件。
  final int bytes;

  /// 七牛对象的 MD5，用于拒绝内容错误的缓存文件。
  final String md5;

  /// 七牛上的资源地址。
  String get url => '${AppEnv.qiniuBaseUrl}gift/vap/$id.mp4';

  /// 转为下载缓存层使用的资源描述。
  GiftVapEffectResource get resource => GiftVapEffectResource(
    effectFile: 'gift/vap/$id.mp4',
    name: name,
    bytes: bytes,
    md5: md5,
  );
}

/// 一份可校验、缓存并交给 VAP 播放器的动效资源。
class GiftVapEffectResource {
  const GiftVapEffectResource({
    required this.effectFile,
    required this.name,
    required this.bytes,
    required this.md5,
  });

  final String effectFile;
  final String name;
  final int bytes;
  final String md5;

  /// 七牛上的完整资源地址。
  String get url {
    final base = AppEnv.qiniuBaseUrl.endsWith('/')
        ? AppEnv.qiniuBaseUrl
        : '${AppEnv.qiniuBaseUrl}/';
    final path = effectFile.startsWith('/')
        ? effectFile.substring(1)
        : effectFile;
    return '$base$path';
  }

  /// 下载中的同一资源共用一个 Future。
  String get cacheKey => effectFile;
}

/// 缓存检查结果：已经就绪，或已经进入共享下载任务。
class GiftVapPrepareResult {
  const GiftVapPrepareResult.ready(this.file) : downloadFuture = null;

  const GiftVapPrepareResult.downloading(this.downloadFuture) : file = null;

  final File? file;
  final Future<File>? downloadFuture;
}

/// 已上传到七牛的 9 个钻石礼物，供「我的」页临时按钮测试。
const List<GiftVapEffectItem> giftVapTestItemList = [
  GiftVapEffectItem(
    id: 5149,
    name: '邮轮',
    bytes: 1871284,
    md5: 'fe6c6028ffe1f8657251586c08f0766b',
  ),
  GiftVapEffectItem(
    id: 5148,
    name: '飞机',
    bytes: 1703490,
    md5: 'bdc63f8335c23e20f6d607e659b5c953',
  ),
  GiftVapEffectItem(
    id: 5147,
    name: '跑车',
    bytes: 1814229,
    md5: '4d192a88e0b813702e931c8b6606652d',
  ),
  GiftVapEffectItem(
    id: 5146,
    name: '热气球',
    bytes: 1177339,
    md5: 'c63107a628118b89547b29287e0cd293',
  ),
  GiftVapEffectItem(
    id: 5145,
    name: '秘境',
    bytes: 5050880,
    md5: '86f9ff52790010b3b7b533a59bb7f13b',
  ),
  GiftVapEffectItem(
    id: 5144,
    name: '嘉年华',
    bytes: 4923396,
    md5: '4b555cf76336b79872bcdbae09c061ae',
  ),
  GiftVapEffectItem(
    id: 5143,
    name: '火箭',
    bytes: 2580370,
    md5: 'a9dfa88fef3f289170542585e7d51884',
  ),
  GiftVapEffectItem(
    id: 5142,
    name: '飞艇',
    bytes: 5136655,
    md5: 'e9bdf1af81e42b0822ccfb870bf2e739',
  ),
  GiftVapEffectItem(
    id: 5141,
    name: '兔兔',
    bytes: 1448727,
    md5: '4281f2c74a5be91b75c20e33274a7640',
  ),
];

/// 名称对得上现有礼物、并且已经传到七牛的特效。
const List<GiftVapEffectItem> giftVapMatchedTestItemList = [
  GiftVapEffectItem(
    id: 5187,
    name: '金火箭',
    bytes: 3669773,
    md5: '00c088aae47627c40db4c9cc1af2eaea',
  ),
  GiftVapEffectItem(
    id: 3971,
    name: '豪华邮轮',
    bytes: 2031225,
    md5: '5c8ff353b13fef64d03597a20b8ef352',
  ),
  GiftVapEffectItem(
    id: 3996,
    name: '金色邮轮',
    bytes: 2255555,
    md5: 'a93c9ce33ff233126f19e6c511634963',
  ),
  GiftVapEffectItem(
    id: 6879,
    name: '七夕邮轮',
    bytes: 4164073,
    md5: '96561e51e787ca72426e63d9e6215829',
  ),
  GiftVapEffectItem(
    id: 9255,
    name: '毛绒邮轮',
    bytes: 5522212,
    md5: 'f152148f7cdc4e70eed50ed3f99f5086',
  ),
  GiftVapEffectItem(
    id: 3908,
    name: '玫瑰小熊',
    bytes: 284663,
    md5: 'ebc5aca59dfa9898e8f15f5d33875f15',
  ),
  GiftVapEffectItem(
    id: 9046,
    name: '天降熊熊',
    bytes: 619344,
    md5: 'cbbfd45c527677b3d937852ab17ba506',
  ),
  GiftVapEffectItem(
    id: 3680,
    name: '真爱玫瑰',
    bytes: 636824,
    md5: '013a11cdcef0150c59f01e1c0e046dff',
  ),
  GiftVapEffectItem(
    id: 5428,
    name: '鎏金玫瑰',
    bytes: 3624823,
    md5: 'e20374ec5bf3caf702c89a46f19000ad',
  ),
  GiftVapEffectItem(
    id: 6633,
    name: '星光玫瑰',
    bytes: 3665983,
    md5: '3ce7b986a257e073c86018152398d841',
  ),
  GiftVapEffectItem(
    id: 5847,
    name: '白天鹅蛋糕',
    bytes: 189174,
    md5: '7b5ff063ff9d54e3867d0c3dc23097bf',
  ),
  GiftVapEffectItem(
    id: 1002295,
    name: '水晶戒指',
    bytes: 1324122,
    md5: '4ce1bf9e51c198dfa9055a006b26c942',
  ),
];

/// 花海、瀑布、明珠、城堡、烟花、游艇这一组已经传到七牛的特效。
const List<GiftVapEffectItem> giftVapSceneryTestItemList = [
  GiftVapEffectItem(
    id: 1001040,
    name: '爱意花海',
    bytes: 507074,
    md5: 'd5ce5b2d7d1c8219ca1045b9304e8a2e',
  ),
  GiftVapEffectItem(
    id: 9328,
    name: '月光花海',
    bytes: 4897809,
    md5: 'e4048003c48c83d66d4a02c70b55298f',
  ),
  GiftVapEffectItem(
    id: 8970,
    name: '七夕烟花',
    bytes: 3690921,
    md5: '0de62cef0b8499d6bfce3a6c0e587e24',
  ),
  GiftVapEffectItem(
    id: 8544,
    name: '城堡告白',
    bytes: 4906146,
    md5: '712d0d5b52509601c5a4ad8a953fee7c',
  ),
  GiftVapEffectItem(
    id: 8072,
    name: '浪漫花海',
    bytes: 5019610,
    md5: 'c037808fd659ba4927d56a257b058134',
  ),
  GiftVapEffectItem(
    id: 7746,
    name: '冰雪城堡',
    bytes: 3751412,
    md5: 'd7cdc5b8fc3073bedf9e8ab0d362d101',
  ),
  GiftVapEffectItem(
    id: 7279,
    name: '暮光瀑布',
    bytes: 4296805,
    md5: 'a94e660a2731ce5405ffb631f5b1ca29',
  ),
  GiftVapEffectItem(
    id: 7278,
    name: '暮光花海',
    bytes: 5228100,
    md5: 'a6df29b4295885f507053cb9b0a81855',
  ),
  GiftVapEffectItem(
    id: 7276,
    name: '暮光明珠',
    bytes: 5155075,
    md5: '2499af6be374d4e243aae6c47879df7f',
  ),
  GiftVapEffectItem(
    id: 6275,
    name: '星光明珠',
    bytes: 2216463,
    md5: 'd502ee323eb0f79aee8ba0f3c6862922',
  ),
  GiftVapEffectItem(
    id: 6270,
    name: '星光瀑布',
    bytes: 3896971,
    md5: '37aa48aa1270f995c164482837443fab',
  ),
  GiftVapEffectItem(
    id: 6010,
    name: '地区烟花秀',
    bytes: 3972006,
    md5: 'd589aec6e2638768a6bfa3c2e7e19ba0',
  ),
  GiftVapEffectItem(
    id: 4463,
    name: '烟花棒',
    bytes: 2472202,
    md5: 'ee202dfd0770bc9a04c63293bc2a1aea',
  ),
  GiftVapEffectItem(
    id: 3584,
    name: '花海泛舟蓝紫',
    bytes: 3118763,
    md5: 'c96d04c8ff155869078b99aead9777d8',
  ),
  GiftVapEffectItem(
    id: 3512,
    name: '花海泛舟',
    bytes: 1981041,
    md5: 'f1ce0881b6f52d23a88ca6b8aba45119',
  ),
  GiftVapEffectItem(
    id: 3511,
    name: '烟花星夜',
    bytes: 1346948,
    md5: '386c8d8acbf19144243268e1a6686281',
  ),
  GiftVapEffectItem(
    id: 3296,
    name: '满天星',
    bytes: 1181990,
    md5: '0056a47cdd3a037d1ec001d9eb583cef',
  ),
  GiftVapEffectItem(
    id: 3269,
    name: '情人节烟花',
    bytes: 2078139,
    md5: '974d5d23ee5bb2a8a3d015de8d568e94',
  ),
  GiftVapEffectItem(
    id: 1918,
    name: '月下瀑布',
    bytes: 4076787,
    md5: '68f803de866b753b3a21e599a6f79133',
  ),
  GiftVapEffectItem(
    id: 1458,
    name: '旭日明珠',
    bytes: 1105575,
    md5: '89f904470622daa385c04508967ba61b',
  ),
  GiftVapEffectItem(
    id: 1457,
    name: '挚爱明珠',
    bytes: 1092918,
    md5: 'c4d6da46443e21a6865f73b3760e51cc',
  ),
  GiftVapEffectItem(
    id: 1456,
    name: '深海明珠',
    bytes: 1089681,
    md5: '62ca14c8bbbc5e7d6dedf4845c863ba1',
  ),
  GiftVapEffectItem(
    id: 1423,
    name: '掌上明珠',
    bytes: 1098824,
    md5: 'ec50a1518760e4b7d7c2158e4d85837c',
  ),
  GiftVapEffectItem(
    id: 1322,
    name: '梦幻城堡',
    bytes: 2478827,
    md5: '161005fa215b33c1a38cc02a00633029',
  ),
  GiftVapEffectItem(
    id: 1050,
    name: '游艇派对',
    bytes: 5103793,
    md5: '4c641afd4c08407d7a829cce92a12f01',
  ),
];

/// 常见通用大礼，已经传到七牛，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapCommonTestItemList = [
  GiftVapEffectItem(
    id: 1960,
    name: '嘉年华',
    bytes: 4043795,
    md5: '3ae774d67eb63606a82e3c525e7f1dad',
  ),
  GiftVapEffectItem(
    id: 3248,
    name: '浪漫嘉年华',
    bytes: 2621570,
    md5: 'f56ff139521fb0a85c1e3f94bd25f5ab',
  ),
  GiftVapEffectItem(
    id: 8593,
    name: '跑车',
    bytes: 4687541,
    md5: 'c0d9417244b9fc5aabde954286dede70',
  ),
  GiftVapEffectItem(
    id: 3840,
    name: '保时捷',
    bytes: 4508397,
    md5: '96024a1bb5b2e9fa52d6bf122c424b89',
  ),
  GiftVapEffectItem(
    id: 8597,
    name: '飞机',
    bytes: 4990190,
    md5: '4d03551c229535d61d18c2faf5fcd3bf',
  ),
  GiftVapEffectItem(
    id: 1460,
    name: '告白飞机',
    bytes: 1277593,
    md5: '50596597c9f991cedee5419d6fda481e',
  ),
  GiftVapEffectItem(
    id: 322,
    name: '直升机',
    bytes: 1060079,
    md5: '4e116555946dd40d39ed201fa86f2e44',
  ),
  GiftVapEffectItem(
    id: 1393,
    name: '热气球',
    bytes: 806630,
    md5: 'eff29e9057c66687f65afc31b47a5871',
  ),
  GiftVapEffectItem(
    id: 4117,
    name: '金飞艇',
    bytes: 5076377,
    md5: '5b9b26807a02a0568462bd0ff4beadb2',
  ),
  GiftVapEffectItem(
    id: 1323,
    name: '马车',
    bytes: 2545990,
    md5: '24af425d9dc90e141eadaf5fba4921ba',
  ),
  GiftVapEffectItem(
    id: 8981,
    name: '钻戒',
    bytes: 3338913,
    md5: '528c75023f7519ab15b9ceeb65a642f5',
  ),
  GiftVapEffectItem(
    id: 1002294,
    name: '花束',
    bytes: 893154,
    md5: '8ba2d6ab7842d9d8691c5ec6950a24ac',
  ),
  GiftVapEffectItem(
    id: 287,
    name: '比心',
    bytes: 653419,
    md5: 'bba9387207260a6add24c5e29fd0f322',
  ),
  GiftVapEffectItem(
    id: 6429,
    name: '气球雨',
    bytes: 4942775,
    md5: '81004da7d8c0ec73e48e26ca92b7f481',
  ),
  GiftVapEffectItem(
    id: 5463,
    name: '永恒钻',
    bytes: 4631458,
    md5: 'a78fd848ede5fbdb4bef073babcc398c',
  ),
  GiftVapEffectItem(
    id: 1000825,
    name: '木马',
    bytes: 775390,
    md5: '704e589bec69ec975dabd8449c454956',
  ),
];

/// 第二组常见通用大礼，已经传到七牛，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapCommonTestItemList2 = [
  GiftVapEffectItem(
    id: 3844,
    name: '黑金嘉年华',
    bytes: 4748334,
    md5: 'a94176e7db316e6db4f1afc00e743814',
  ),
  GiftVapEffectItem(
    id: 7705,
    name: '跑车GT',
    bytes: 5598799,
    md5: '388cdaf29dbe9507e3fa33a0938dcd4f',
  ),
  GiftVapEffectItem(
    id: 3843,
    name: '黑金飞机',
    bytes: 2864863,
    md5: 'a0fd12bc8d64cd9c2a99648036689aa9',
  ),
  GiftVapEffectItem(
    id: 1643,
    name: '摩天楼',
    bytes: 7480341,
    md5: '53d2cb01c23f02123e4dd279078e8032',
  ),
  GiftVapEffectItem(
    id: 2823,
    name: '玫瑰庄园',
    bytes: 2506846,
    md5: 'aa9c90208e869a2f54c8de832c8e11a9',
  ),
  GiftVapEffectItem(
    id: 4617,
    name: '玫瑰之约',
    bytes: 5064052,
    md5: 'c80031379b5dbb3eb4f28101a164de7e',
  ),
  GiftVapEffectItem(
    id: 1466,
    name: '欢乐礼花',
    bytes: 1504407,
    md5: '5f5e919b877771d817b67a07bdbcecfc',
  ),
  GiftVapEffectItem(
    id: 1465,
    name: '爱心礼花',
    bytes: 1499279,
    md5: 'e20ea969f614959fdc5461238c5868b1',
  ),
  GiftVapEffectItem(
    id: 1719,
    name: '单车',
    bytes: 1593607,
    md5: '167fda1edac90814ffbac50610a0ae37',
  ),
  GiftVapEffectItem(
    id: 2171,
    name: '启程',
    bytes: 3521388,
    md5: '570c77b7d8fe13586f7a10842ae951f3',
  ),
  GiftVapEffectItem(
    id: 4026,
    name: '一路有你',
    bytes: 4308551,
    md5: 'c90ae16e0cd5d0446dd0a7a1d3ccd408',
  ),
  GiftVapEffectItem(
    id: 5110,
    name: '环游世界',
    bytes: 3571520,
    md5: '7b169fb4b2df7b8f4f03a5541fb09be9',
  ),
  GiftVapEffectItem(
    id: 9007,
    name: '天灯',
    bytes: 4926302,
    md5: '8f4e85d1f3e7616f78dd712a6dae794b',
  ),
  GiftVapEffectItem(
    id: 8954,
    name: '纸飞机',
    bytes: 1518827,
    md5: 'cc33c72ee8ec4ad2318e3aafaaee406d',
  ),
  GiftVapEffectItem(
    id: 8802,
    name: '人鱼',
    bytes: 2824827,
    md5: '8cae828da2c407828e9f766387b9aa5e',
  ),
  GiftVapEffectItem(
    id: 1001039,
    name: '樱花',
    bytes: 1243417,
    md5: '6ae07ae52acb7d97877f9e8f54186354',
  ),
];

/// 第三组常见通用大礼，已经传到七牛，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapCommonTestItemList3 = [
  GiftVapEffectItem(
    id: 9395,
    name: '甜心跑车',
    bytes: 4804438,
    md5: '972a793b34549b9cf4fd1cf7faf5d4f1',
  ),
  GiftVapEffectItem(
    id: 1467,
    name: '奇幻礼花',
    bytes: 1495468,
    md5: 'a448da24adb0c05979b3cd4d770bcf70',
  ),
  GiftVapEffectItem(
    id: 2112,
    name: '天鹅',
    bytes: 2407916,
    md5: 'a4cbee7ed20dde2dd8db0df30061d265',
  ),
  GiftVapEffectItem(
    id: 3851,
    name: '云中秘境',
    bytes: 2782459,
    md5: '2806e93d90b07934eca0be9b819ca7f1',
  ),
  GiftVapEffectItem(
    id: 5898,
    name: '水晶球',
    bytes: 1218575,
    md5: 'e409e569ba6a87ad9a1d2e1fc4f81abb',
  ),
  GiftVapEffectItem(
    id: 8077,
    name: '花雨',
    bytes: 1967982,
    md5: '64639d7580a23363531a2c716d0ccd33',
  ),
  GiftVapEffectItem(
    id: 8806,
    name: '人鱼传说',
    bytes: 5137802,
    md5: 'c704031b96ad5cf2db1f68fabc3e1768',
  ),
  GiftVapEffectItem(
    id: 9504,
    name: '树屋',
    bytes: 1939931,
    md5: '41cb656073de16cbda3d8dd50b7e563a',
  ),
  GiftVapEffectItem(
    id: 1001670,
    name: '深海告白',
    bytes: 5176922,
    md5: '5078c6359268725d40ffb6b72e309b6c',
  ),
  GiftVapEffectItem(
    id: 1002172,
    name: '为你比心',
    bytes: 1072030,
    md5: '5c5ff342e293b95887c35b063800638d',
  ),
  GiftVapEffectItem(
    id: 3250,
    name: '真爱永恒',
    bytes: 4229359,
    md5: 'fa46222d525de5f8992794a0d3acaeba',
  ),
  GiftVapEffectItem(
    id: 5518,
    name: '樱花雨',
    bytes: 4651164,
    md5: 'b94038e6513cd7359cba8caca2a36629',
  ),
  GiftVapEffectItem(
    id: 8843,
    name: '绣球',
    bytes: 1271972,
    md5: '16d8487b12eb06f2123abc4accfc565e',
  ),
  GiftVapEffectItem(
    id: 8986,
    name: '真爱至上',
    bytes: 5297265,
    md5: '7de0479dfa3b0fb0c3e0d104f1435d4d',
  ),
  GiftVapEffectItem(
    id: 8375,
    name: '只此心动',
    bytes: 3071926,
    md5: '95083e92c35813babd3bcb9413ff2021',
  ),
  GiftVapEffectItem(
    id: 6273,
    name: '星光庄园',
    bytes: 3515581,
    md5: '2b7910f4010f5d09140d19eb77bdc0f5',
  ),
];

/// 第四组常见通用大礼，已经传到七牛，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapCommonTestItemList4 = [
  GiftVapEffectItem(
    id: 4218,
    name: '宇宙之心',
    bytes: 2272161,
    md5: '5eb1d7acf5ed5a0763b3211305a2da73',
  ),
  GiftVapEffectItem(
    id: 9334,
    name: '蔷薇骑士',
    bytes: 5420154,
    md5: '79414a6aef80d559760245154b66c864',
  ),
  GiftVapEffectItem(
    id: 9333,
    name: '千金归来',
    bytes: 4716918,
    md5: 'b157e7ea21c3e36cd140d613d0305037',
  ),
  GiftVapEffectItem(
    id: 9176,
    name: '夜色倾心',
    bytes: 5131170,
    md5: 'bcd5aab337c794a474bfbfeb6ac60367',
  ),
  GiftVapEffectItem(
    id: 2256,
    name: '情定三生',
    bytes: 2949528,
    md5: '098d751c420cc932240cf660f51df46c',
  ),
  GiftVapEffectItem(
    id: 2310,
    name: '海上明月',
    bytes: 2730057,
    md5: '75315781db4aa82715f0c3f0368753e5',
  ),
  GiftVapEffectItem(
    id: 3587,
    name: '天空之镜',
    bytes: 2214305,
    md5: 'b292192c799398e2e3528569262a46d9',
  ),
  GiftVapEffectItem(
    id: 9811,
    name: '携手登顶',
    bytes: 3655590,
    md5: 'ed3c9e62a78f22393e76e76669f23cba',
  ),
  GiftVapEffectItem(
    id: 8848,
    name: '华灯相赴',
    bytes: 4401466,
    md5: 'e1689134996d013ed841d31312e9d0f3',
  ),
  GiftVapEffectItem(
    id: 8983,
    name: '浪漫恋人',
    bytes: 3071064,
    md5: '3b366556af2d0bfebf8c8fecd7506ce0',
  ),
  GiftVapEffectItem(
    id: 8368,
    name: '一眼万年',
    bytes: 3296076,
    md5: '3cc320dd86e41294766f59d73836087d',
  ),
  GiftVapEffectItem(
    id: 8255,
    name: '倾心于你',
    bytes: 835319,
    md5: '42de0276a5de2ef78af9ea6875376cc2',
  ),
  GiftVapEffectItem(
    id: 8069,
    name: '春日秘境',
    bytes: 4733447,
    md5: 'bc0f1ec36270d8dd6eb55a82965bc574',
  ),
  GiftVapEffectItem(
    id: 8071,
    name: '梦游仙境',
    bytes: 4576122,
    md5: 'db5e1273ea866b2b03967d4d57cd0c86',
  ),
  GiftVapEffectItem(
    id: 1001298,
    name: '许愿树',
    bytes: 1515213,
    md5: 'eade7f52e362fde8d809fbb31c4fc3c3',
  ),
  GiftVapEffectItem(
    id: 449,
    name: '动次打次',
    bytes: 5057061,
    md5: '4f31855f86edd5531c144f7c796d7225',
  ),
];

/// 和现有小礼物接近的特效，已经传到七牛，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapSnackTestItemList = [
  GiftVapEffectItem(
    id: 5668,
    name: '么么哒',
    bytes: 966347,
    md5: '4aa828132b15468da3f45e8028584c0a',
  ),
  GiftVapEffectItem(
    id: 9746,
    name: '棒棒糖',
    bytes: 7179408,
    md5: 'f2439d44d32279cac993d83a7278d34d',
  ),
  GiftVapEffectItem(
    id: 9822,
    name: '棒棒糖2',
    bytes: 5062744,
    md5: '69aab76ae06d464bd5ac51bbce3dcaa5',
  ),
  GiftVapEffectItem(
    id: 9823,
    name: '棒棒糖3',
    bytes: 5600157,
    md5: 'b010c1262903f9ea53ab7cd990a29867',
  ),
  GiftVapEffectItem(
    id: 9496,
    name: '送你糖果',
    bytes: 3525945,
    md5: '8b8943a6bd633951fe8d9f7f93d8664c',
  ),
  GiftVapEffectItem(
    id: 9557,
    name: '爱的抱抱',
    bytes: 679451,
    md5: '6d0c1c4078cba6897e9fe26923fae022',
  ),
  GiftVapEffectItem(
    id: 1001329,
    name: '抱抱宝宝',
    bytes: 907434,
    md5: 'dd66aa418b66b4f1018fac89dc6a4948',
  ),
  GiftVapEffectItem(
    id: 1001669,
    name: '栗子奶茶',
    bytes: 885407,
    md5: 'f41e896caf8c863c0f28128a3bc34c1b',
  ),
];

/// 女王、加冕、凤冠这一类，已经传到七牛和 S3，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapCrownTestItemList = [
  GiftVapEffectItem(
    id: 8955,
    name: '玫瑰女王',
    bytes: 2479706,
    md5: '378ead3948ba0e7478b84adb86c2198d',
  ),
  GiftVapEffectItem(
    id: 8953,
    name: '玫瑰女王飞麦',
    bytes: 2068996,
    md5: '055d4bfa243acb0ba0d6907c8a40f018',
  ),
  GiftVapEffectItem(
    id: 9851,
    name: '加冕紫',
    bytes: 4533491,
    md5: '1b6c4d5850f35b977f62bbb82dd1b882',
  ),
  GiftVapEffectItem(
    id: 9292,
    name: '为你加冕',
    bytes: 1757352,
    md5: '6f22865fc9950813ca442727b5548fe5',
  ),
  GiftVapEffectItem(
    id: 8898,
    name: '为你加冕2',
    bytes: 3977042,
    md5: 'feca19658d4f250f5eae7bd70c4d5632',
  ),
  GiftVapEffectItem(
    id: 8681,
    name: '为你加冕3',
    bytes: 2817388,
    md5: '2521208d35dfff8af510065dc1dcad67',
  ),
  GiftVapEffectItem(
    id: 8583,
    name: '为你加冕4',
    bytes: 3175606,
    md5: '18fb1cf64ee9d4905cb59aafd758af44',
  ),
  GiftVapEffectItem(
    id: 8224,
    name: '加冕荣光',
    bytes: 3647498,
    md5: '8fe053d9c15ebc889b449c965135e6ca',
  ),
  GiftVapEffectItem(
    id: 7883,
    name: '加冕盛典',
    bytes: 6294377,
    md5: 'ad5dc70c01c310fabeb5b3d61dfd54e0',
  ),
  GiftVapEffectItem(
    id: 7879,
    name: '加冕花冠',
    bytes: 2445735,
    md5: 'a8365d118bb50ed0afbd2f74eec1c54c',
  ),
  GiftVapEffectItem(
    id: 5688,
    name: '荣耀凤冕',
    bytes: 4796083,
    md5: 'd63ace059460b73a4242d348f8899cd7',
  ),
];

/// 面包火锅墨镜雨伞情书这一类，已经传到七牛和 S3，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapDailyTestItemList = [
  GiftVapEffectItem(
    id: 9784,
    name: '墨镜潮女',
    bytes: 3315664,
    md5: 'e2825aaa13fffc50793d4eb48f79351a',
  ),
  GiftVapEffectItem(
    id: 9783,
    name: '墨镜潮男',
    bytes: 3361305,
    md5: '402e85cf3fcd07f69a0afde4bcfcf58a',
  ),
  GiftVapEffectItem(
    id: 6714,
    name: '香水百合',
    bytes: 5229577,
    md5: 'd426020e0928e71b18b1eda1f799496a',
  ),
  GiftVapEffectItem(
    id: 9422,
    name: '伞下初秋',
    bytes: 3812798,
    md5: '073125f9c5c6d79a7080095d393677db',
  ),
  GiftVapEffectItem(
    id: 8628,
    name: '岁月情书',
    bytes: 3898061,
    md5: '915162d58cd08cfd18e3dcd25e9e6708',
  ),
  GiftVapEffectItem(
    id: 9454,
    name: '月下家书',
    bytes: 1946646,
    md5: '5e774e219e5cc0e27b26a2c4db8c7a37',
  ),
];

/// 高度不足 1280 的小动画，用来试现有播放器能不能正常拼出来。
const List<GiftVapEffectItem> giftVapShortTestItemList = [
  GiftVapEffectItem(
    id: 1000823,
    name: '兔兔布丁',
    bytes: 109975,
    md5: '1a93f162296659ad753f7adbe716b64d',
  ),
  GiftVapEffectItem(
    id: 1000819,
    name: '桂花兔布丁',
    bytes: 194648,
    md5: 'b753b86334e0d3d47e7713381292f80a',
  ),
  GiftVapEffectItem(
    id: 1000678,
    name: '夏日冰淇淋',
    bytes: 225841,
    md5: 'ddfbe85734761e1fee02504ae9243b0c',
  ),
  GiftVapEffectItem(
    id: 1000716,
    name: '鼻尖冰淇淋',
    bytes: 112401,
    md5: '0f2db3d9263829a46c24aeb459885da4',
  ),
  GiftVapEffectItem(
    id: 1000698,
    name: '冰镇西瓜',
    bytes: 317624,
    md5: 'c4fa3e7a608762ef2beff3c4f533803d',
  ),
  GiftVapEffectItem(
    id: 1000677,
    name: '豪华西瓜冰',
    bytes: 224548,
    md5: '49e8536c500c01a738ef40f1a59ac25b',
  ),
];

/// 高度不是 1280、但左右分区仍是 720 的吃喝动画。
const List<GiftVapEffectItem> giftVapShortFoodTestItemList = [
  GiftVapEffectItem(
    id: 1001285,
    name: '暖萌面包',
    bytes: 137655,
    md5: '179a9a4970b161eeb5fe837fb0694ecb',
  ),
  GiftVapEffectItem(
    id: 1001362,
    name: '甜甜糖葫芦',
    bytes: 101673,
    md5: 'ad6ba7a241c500fd7b3a17d9da0689eb',
  ),
  GiftVapEffectItem(
    id: 1000804,
    name: '爆米花',
    bytes: 230642,
    md5: '0501aaf90edbfa6533ba03be6d399c73',
  ),
  GiftVapEffectItem(
    id: 1000578,
    name: '爆米花机',
    bytes: 265431,
    md5: '4f8ef931da6fb9a97d7333ba31ebb4f0',
  ),
  GiftVapEffectItem(
    id: 1000509,
    name: '爱心煎蛋',
    bytes: 97220,
    md5: '513a055044bf0aad520692df2705e5a9',
  ),
  GiftVapEffectItem(
    id: 1001181,
    name: '来口饺子',
    bytes: 127400,
    md5: 'bb68adc5e0fc4f9bce576ac29fd7a1d3',
  ),
  GiftVapEffectItem(
    id: 1001211,
    name: '吃泡面',
    bytes: 135547,
    md5: 'b692716a585b1a0b3b4a5fc250bd69e4',
  ),
  GiftVapEffectItem(
    id: 1001960,
    name: '麻香暖面',
    bytes: 383453,
    md5: '029c96eab2eb3d5c30d9a25f1b90bf34',
  ),
  GiftVapEffectItem(
    id: 1002006,
    name: '螺蛳粉',
    bytes: 112531,
    md5: 'b494090a1d24f1f24989ac2e0b5de2bc',
  ),
  GiftVapEffectItem(
    id: 1000680,
    name: '长寿面',
    bytes: 716509,
    md5: '063ec100744466bb4023d71aa4416ef5',
  ),
  GiftVapEffectItem(
    id: 1001268,
    name: '一起恰火锅',
    bytes: 227487,
    md5: '9ea0d7efcb8f8f7a2ed86a16bde634a5',
  ),
  GiftVapEffectItem(
    id: 1001178,
    name: '火锅小聚',
    bytes: 199206,
    md5: '585a2ae2dea334e3a791cd93584a0059',
  ),
  GiftVapEffectItem(
    id: 1000675,
    name: '巴西烤鱼',
    bytes: 141535,
    md5: '0faa5b557f6850c98dd9459489961eab',
  ),
  GiftVapEffectItem(
    id: 1001130,
    name: '大闸蟹',
    bytes: 158260,
    md5: '7924cd51ad9edd66ff4a7ab58d1373dc',
  ),
  GiftVapEffectItem(
    id: 1001061,
    name: '大闸蟹2',
    bytes: 198495,
    md5: '9e5fdcb0af538ead7f5e8740d45993ac',
  ),
  GiftVapEffectItem(
    id: 1001069,
    name: '仲秋蟹意',
    bytes: 235317,
    md5: 'f8e942779139a953c2520daa7ca4a13c',
  ),
  GiftVapEffectItem(
    id: 1001263,
    name: '板栗抱抱桶',
    bytes: 143894,
    md5: '1079d5fa6955eec64360c0ddf651fb6a',
  ),
  GiftVapEffectItem(
    id: 1001187,
    name: '狗粮',
    bytes: 111053,
    md5: '2d7003de1753d9f890c2fc28b1d8bedb',
  ),
  GiftVapEffectItem(
    id: 1001216,
    name: '一起摸鱼',
    bytes: 124034,
    md5: '399101ba34ff7a94fecb4bc56f760de3',
  ),
  GiftVapEffectItem(
    id: 1000875,
    name: '浓情蜜果',
    bytes: 268989,
    md5: 'b7900a40c5e3762a55f6d5ff0efa5495',
  ),
  GiftVapEffectItem(
    id: 1000596,
    name: '来瓶冰饮',
    bytes: 491146,
    md5: 'baa0da738a6780f0d96d1bfc5f802c07',
  ),
  GiftVapEffectItem(
    id: 1001161,
    name: '甜蜜一杯',
    bytes: 588971,
    md5: 'c0bd4a3b3fdd64d4a86b3518586d619f',
  ),
  GiftVapEffectItem(
    id: 1001245,
    name: '烛光晚餐',
    bytes: 443196,
    md5: '2056d5ca4526c846fe67ed9739144e1b',
  ),
];

/// 高度不是 1280、但左右分区仍是 720 的小物动画。
const List<GiftVapEffectItem> giftVapShortDailyTestItemList = [
  GiftVapEffectItem(
    id: 1000700,
    name: '夏威夷草裙',
    bytes: 803547,
    md5: '128699c56c5870afd1a22557d8c38c4a',
  ),
  GiftVapEffectItem(
    id: 1000797,
    name: '熊猫照相机',
    bytes: 179304,
    md5: '82b8301a873b13bcbca08027287ebe25',
  ),
  GiftVapEffectItem(
    id: 1000586,
    name: '爱心照相机',
    bytes: 152829,
    md5: '27f66e874deca4f6db8be4a166309ff7',
  ),
  GiftVapEffectItem(
    id: 1001190,
    name: '初雪的伞',
    bytes: 281011,
    md5: '71da29d3a4bcd39ee514ff6f66b41489',
  ),
  GiftVapEffectItem(
    id: 1000926,
    name: '立秋的伞',
    bytes: 511535,
    md5: '48b44f3e80c84266775352afbb038387',
  ),
  GiftVapEffectItem(
    id: 1000974,
    name: '恋爱立体书',
    bytes: 256823,
    md5: 'f8a9cbb0ac06b9f569b2f4838b82e401',
  ),
  GiftVapEffectItem(
    id: 1001030,
    name: '妙笔生花',
    bytes: 226968,
    md5: 'f5ef67a695201620556d7954506fc6bc',
  ),
  GiftVapEffectItem(
    id: 1001291,
    name: '热恋笔记',
    bytes: 171415,
    md5: 'b9d0be933577f1d01028d93a32ce96f5',
  ),
];

/// 女鞋榜。上班、牛马、奴隶、主人、高跟鞋、水晶鞋在这批特效里没有。
const List<GiftVapEffectItem> giftVapShoeTestItemList = [
  GiftVapEffectItem(
    id: 8752,
    name: '女鞋榜',
    bytes: 589816,
    md5: 'b6746e5822a1a95f3fb3bf96b4d392c1',
  ),
];

/// 小狗相关。女王的两个全屏文件已经在「女王加冕凤冠」那一排。
const List<GiftVapEffectItem> giftVapDogTestItemList = [
  GiftVapEffectItem(
    id: 1001197,
    name: '狗狗帽子',
    bytes: 1062562,
    md5: '239006e3cbd950796536d4f461066887',
  ),
  GiftVapEffectItem(
    id: 1001524,
    name: '汪汪声波',
    bytes: 192059,
    md5: '7dbc11f8d903a2389f7aaea404c3365b',
  ),
];

/// 高度不是 1280、左右仍是 720 的好玩小动画。
const List<GiftVapEffectItem> giftVapShortFunTestItemList = [
  GiftVapEffectItem(
    id: 1000874,
    name: '荔枝',
    bytes: 183024,
    md5: 'a1f446c8c7bc6dd1fe885f022a562ebe',
  ),
  GiftVapEffectItem(
    id: 1000579,
    name: '夏日椰子水',
    bytes: 261053,
    md5: 'a7779b5b1a61aa88e0247e7ef963c574',
  ),
  GiftVapEffectItem(
    id: 1000603,
    name: '煮点乌冬',
    bytes: 221737,
    md5: '6651ece60b1b7ce15bb8f167076df653',
  ),
  GiftVapEffectItem(
    id: 1000583,
    name: '泡泡浴',
    bytes: 132884,
    md5: '525b2dd7cfed85ad2633a14fb3259edc',
  ),
  GiftVapEffectItem(
    id: 1000605,
    name: '冷气小风扇',
    bytes: 447936,
    md5: 'b8a48fb41c622fa7dcca6b9db0fb5d76',
  ),
  GiftVapEffectItem(
    id: 1000811,
    name: '蘑菇小屋',
    bytes: 233310,
    md5: 'e0dd5a8480c154ffc7757b3d25bf9677',
  ),
  GiftVapEffectItem(
    id: 1001280,
    name: '奇妙纸箱',
    bytes: 353270,
    md5: 'e0a89039b3ae825c2a62aed977dcf788',
  ),
  GiftVapEffectItem(
    id: 1001266,
    name: '一起堆雪人',
    bytes: 82374,
    md5: '25f791ba452fa83fa0c65781da1158b7',
  ),
  GiftVapEffectItem(
    id: 1001323,
    name: '星语沙漏',
    bytes: 428753,
    md5: '3d049d115ed34603537dcdcd2a9af86c',
  ),
  GiftVapEffectItem(
    id: 1001191,
    name: '荡秋千',
    bytes: 405695,
    md5: '8a27583246465d0f3867acc280071f22',
  ),
  GiftVapEffectItem(
    id: 1001385,
    name: '告白过山车',
    bytes: 285318,
    md5: '366e6b0b17018df77924025fd9e166b5',
  ),
  GiftVapEffectItem(
    id: 1000880,
    name: '手鼓演奏',
    bytes: 286501,
    md5: '0b3ae24783a5c834aaf5753362a7d087',
  ),
  GiftVapEffectItem(
    id: 1001032,
    name: '祈愿风铃',
    bytes: 89173,
    md5: 'c6aeccdcf61a780700a43e9443da248d',
  ),
  GiftVapEffectItem(
    id: 1000951,
    name: '荷花灯',
    bytes: 496186,
    md5: '612cb71f8cacdee466bd109bdc2c83a9',
  ),
  GiftVapEffectItem(
    id: 1001184,
    name: '马仔荧光棒',
    bytes: 379660,
    md5: '3a643f336fcfbf93292e4bcc3f5f8f2c',
  ),
  GiftVapEffectItem(
    id: 1001284,
    name: '许愿星',
    bytes: 86229,
    md5: '420883dec4ff799cfec8655789e14902',
  ),
];

/// 1280 全屏的生活、好玩特效。
const List<GiftVapEffectItem> giftVapFunFullTestItemList = [
  GiftVapEffectItem(
    id: 1000855,
    name: '萌趣风车',
    bytes: 955558,
    md5: '5c131332d0939b846c26b8201bde4141',
  ),
  GiftVapEffectItem(
    id: 1000517,
    name: '复古游戏机',
    bytes: 1255624,
    md5: '5f52766ccf5d3f82b90102baf192c75a',
  ),
  GiftVapEffectItem(
    id: 1000861,
    name: '玩具盆栽',
    bytes: 1085847,
    md5: '668d60246e98216ea393e5dfe9ea3bea',
  ),
  GiftVapEffectItem(
    id: 1001358,
    name: '冬日雪人',
    bytes: 943243,
    md5: '87c0cebf3734a8e61069bfe60ff23e39',
  ),
  GiftVapEffectItem(
    id: 1001532,
    name: '旅行漂流瓶',
    bytes: 141124,
    md5: '37bf2d9440862fcfcd4827ffc91f04f5',
  ),
  GiftVapEffectItem(
    id: 6202,
    name: '许愿瓶',
    bytes: 951226,
    md5: '98c8ed90b822b75e7b39546ee98492f1',
  ),
  GiftVapEffectItem(
    id: 6618,
    name: '扭蛋机',
    bytes: 5115057,
    md5: 'f106776e44f0f0a44badb2ce4e50c507',
  ),
  GiftVapEffectItem(
    id: 8790,
    name: '黑胶时刻',
    bytes: 1060966,
    md5: '5e6b56e432e04a9ff5166103638e534c',
  ),
  GiftVapEffectItem(
    id: 9324,
    name: '旋转木马',
    bytes: 4747419,
    md5: 'd56983fc469f3f0c83db8673294e3355',
  ),
];

/// 又一批生活吃喝，全屏和矮画面都有。
const List<GiftVapEffectItem> giftVapLifeFoodTestItemList = [
  GiftVapEffectItem(id: 1002299, name: '冰爽柠檬水', bytes: 218529, md5: '194c922fd74386bc3bdbae57affc2b7d'),
  GiftVapEffectItem(id: 1001668, name: '夏日干杯', bytes: 360610, md5: '6c5d76076eaf9067de0affa6217265ac'),
  GiftVapEffectItem(id: 9453, name: '举杯邀月', bytes: 1165592, md5: '71daa2573011a61bcf0c61d2a48497e6'),
  GiftVapEffectItem(id: 1001543, name: '花开饮春', bytes: 131324, md5: 'bd1ab13a736240ea7d91963f8c4a1a05'),
  GiftVapEffectItem(id: 1001153, name: '甜蜜一杯2', bytes: 5100267, md5: 'c92cda97accfd83634fdc8cf395d5ad0'),
  GiftVapEffectItem(id: 1000798, name: '绿舌头冰棍', bytes: 881188, md5: '9efc6d474767c5702a751ecb1a2fdab6'),
  GiftVapEffectItem(id: 1000715, name: '西瓜头盔', bytes: 123903, md5: 'f9d408f6a4c4acceff30c00739dda94f'),
  GiftVapEffectItem(id: 1001357, name: '饺子汤圆', bytes: 990376, md5: 'b03050815a164066d6a75ee853d3cd8e'),
  GiftVapEffectItem(id: 1001196, name: '蟹蟹', bytes: 889517, md5: '9bf26cb3cfa19ce633c8a3f06df6371c'),
  GiftVapEffectItem(id: 1000856, name: '莲香泛糕', bytes: 1381224, md5: '03cb3ccb2b95058efd128f4d576acefb'),
  GiftVapEffectItem(id: 9178, name: '橘包日记', bytes: 5000792, md5: 'c03ea27d45d5a1bfeddfa699b2389f37'),
];

/// 又一批生活小物和萌宠，全屏和矮画面都有。
const List<GiftVapEffectItem> giftVapLifeCuteTestItemList = [
  GiftVapEffectItem(id: 1001529, name: '美梦枕', bytes: 122200, md5: 'e07be68f39227502d6fcc497ac60eb48'),
  GiftVapEffectItem(id: 1001735, name: '捧花小熊', bytes: 9371100, md5: '408a1f117ff286b243f3a1ba6c2eced3'),
  GiftVapEffectItem(id: 1001729, name: '惊喜小熊', bytes: 1309813, md5: 'ca6c0633bb5e22290de8e93831ddd706'),
  GiftVapEffectItem(id: 1001372, name: '冬日小熊', bytes: 1248038, md5: '46e8d6cb50c666ea9418ff362677be6b'),
  GiftVapEffectItem(id: 1000902, name: '爱意小熊', bytes: 1050015, md5: 'c4df049d54842cc242d8854fb558028c'),
  GiftVapEffectItem(id: 8791, name: '暖熙猫咪', bytes: 2683762, md5: '1d484bfe8a63229cb93f06f168751e04'),
  GiftVapEffectItem(id: 1001711, name: '秋日小猫', bytes: 1316401, md5: '9837419faa69415edf8bb15fe950b10e'),
  GiftVapEffectItem(id: 1000877, name: '日光浴猫咪', bytes: 1245014, md5: '2120acf92cd9f2a363e6a8ce5bdb4550'),
  GiftVapEffectItem(id: 1000863, name: '晚安小猫', bytes: 1028341, md5: 'ee16e0d37569d5bffa8560eda2cb19b5'),
  GiftVapEffectItem(id: 1000822, name: '爱玩萌猫', bytes: 298582, md5: 'bf955d41d2f70a2a75e8f71c2490edf3'),
  GiftVapEffectItem(id: 1001215, name: '猫球贴贴', bytes: 862765, md5: 'f1045c0beb4319812a3a708e1e14775f'),
  GiftVapEffectItem(id: 1000786, name: '晚安', bytes: 954645, md5: '95d4630a49d2e750372a0243bd9a0fca'),
  GiftVapEffectItem(id: 6649, name: '甄选礼盒', bytes: 216251, md5: 'd6cf412020086efacba0faf73188d337'),
  GiftVapEffectItem(id: 6648, name: '心意礼盒', bytes: 193238, md5: '71af51dcb6b6eed16d2f4cfcaa6b6ad7'),
  GiftVapEffectItem(id: 8864, name: '夏日风铃', bytes: 4744607, md5: '46d48d4732fdb41da5786ca57163455c'),
  GiftVapEffectItem(id: 6203, name: '希望风铃', bytes: 182127, md5: '76f6c0f5e7225410df7e95534d22cf0f'),
  GiftVapEffectItem(id: 5304, name: '祈愿花灯', bytes: 847359, md5: 'cfd3d3208d570ba87aff260d40bf97e4'),
  GiftVapEffectItem(id: 1001058, name: '玉兔花灯', bytes: 130879, md5: '2103a178be136de50733c474076525e1'),
  GiftVapEffectItem(id: 5068, name: '国潮扇子', bytes: 939981, md5: '642c2614b7293ad78c7cb28e6d1568dc'),
  GiftVapEffectItem(id: 3807, name: '金牌', bytes: 1973304, md5: '7d82a10fd801bdd7bc42d9a8f8ef159d'),
  GiftVapEffectItem(id: 3173, name: '聚宝盆', bytes: 2459779, md5: '81e186c0a6ed14819066734b6da3a1a7'),
  GiftVapEffectItem(id: 1983, name: '元旦许愿瓶', bytes: 725861, md5: '0b641d6e25ee632c6509ba7a63249f48'),
  GiftVapEffectItem(id: 648, name: '爱的纸鹤', bytes: 714231, md5: '0951772ebf9498fc7abfcaf20bce5c0a'),
  GiftVapEffectItem(id: 1001544, name: '星语秋千', bytes: 191239, md5: '6023216308112a3c1b698b8a32913c32'),
  GiftVapEffectItem(id: 1001259, name: '生花妙笔', bytes: 1125212, md5: '843dee2f5c53e4dc97925b198fa14354'),
  GiftVapEffectItem(id: 1001248, name: '兔兔扭蛋机', bytes: 204526, md5: '58586e82f126f3617a5f4351ead7ac83'),
  GiftVapEffectItem(id: 1000909, name: '网球时刻', bytes: 1083406, md5: '5d86cc60f351d3ff52204aecbcc08052'),
];

/// 跑车。左右对半就能播，矮画面也收。
const List<GiftVapEffectItem> giftVapCarTestItemList = [
  GiftVapEffectItem(id: 9531, name: '西游跑车', bytes: 3390240, md5: '0c2d1a7670b6a83ae6b3b6bbb7ad34b4'),
  GiftVapEffectItem(id: 9257, name: '毛绒跑车', bytes: 4977469, md5: 'dada2e39b378288c57a0fefe3a6739f0'),
  GiftVapEffectItem(id: 8890, name: '七夕跑车', bytes: 3341872, md5: 'e0def420524dbf791f290efd24d4e259'),
  GiftVapEffectItem(id: 8596, name: '4阶跑车', bytes: 6768463, md5: '68ad3944e1ddaa095fc3eda9b603d49b'),
  GiftVapEffectItem(id: 8595, name: '3阶跑车', bytes: 7298129, md5: '0242b50f540efb40848bbe755529d273'),
  GiftVapEffectItem(id: 8594, name: '2阶跑车', bytes: 6760401, md5: 'e93f97d21398e1be4073f6e0a4753527'),
  GiftVapEffectItem(id: 8346, name: '520跑车', bytes: 3543340, md5: '2553ed22c173af2ed599cbf4a402077e'),
  GiftVapEffectItem(id: 7706, name: '糖霸跑车', bytes: 5604927, md5: 'd44d1895a342cd491fed580a5c2465d0'),
  GiftVapEffectItem(id: 7622, name: '圣诞跑车', bytes: 4589461, md5: '3af4c636eca256cf61363be77f2ea259'),
  GiftVapEffectItem(id: 7516, name: '战斗跑车', bytes: 3908533, md5: '3ca321d83c447b63fdf708260c0a5b4c'),
  GiftVapEffectItem(id: 7271, name: '万圣跑车', bytes: 4655492, md5: '2062afa4b31cdd1a13dc5e47ae892952'),
  GiftVapEffectItem(id: 7140, name: '甄爱跑车', bytes: 2524876, md5: 'c260834568e54c3d83d6508aa1f32547'),
  GiftVapEffectItem(id: 6882, name: '七夕跑车2', bytes: 3905350, md5: '15df48500b7f730098c28b2ee9cfa870'),
  GiftVapEffectItem(id: 6653, name: '跑车兜底', bytes: 1578228, md5: '56e1ffabdefb1adbd06ea6000779c2c3'),
  GiftVapEffectItem(id: 6573, name: '跑车+游轮', bytes: 808118, md5: 'd79d7175a72432cde6e1574840e5bdcf'),
  GiftVapEffectItem(id: 6572, name: '跑车+薰衣草', bytes: 695457, md5: '201c42bb1852210d03ffe2502953c8be'),
  GiftVapEffectItem(id: 6568, name: '跑车+飞机', bytes: 735961, md5: '1df3d7456551b3474d1154b514959906'),
  GiftVapEffectItem(id: 6564, name: '热气球+跑车', bytes: 648337, md5: 'ffd3d19659422cf79bd0794a1554837e'),
  GiftVapEffectItem(id: 6550, name: '玫瑰跑车', bytes: 685385, md5: '1b7f55f0f1fdb93a098d4ed40eba997e'),
  GiftVapEffectItem(id: 6448, name: '跑车520', bytes: 4267783, md5: '4f446c8e0c4d0089a59f30c1edb9f545'),
];

/// 飞机，不含纸飞机。
const List<GiftVapEffectItem> giftVapPlaneTestItemList = [
  GiftVapEffectItem(id: 9572, name: '西游飞机', bytes: 5169662, md5: '60d6c7562262d3058f366879a47564a5'),
  GiftVapEffectItem(id: 9256, name: '毛绒飞机', bytes: 5253342, md5: '743988ac0886d2c0d23e391bf1c516f1'),
  GiftVapEffectItem(id: 8892, name: '七夕飞机', bytes: 3548116, md5: '7bd49fb41e792573e2580bd136e87043'),
  GiftVapEffectItem(id: 8600, name: '4阶飞机', bytes: 7159848, md5: 'f87bf23187fe35a4259e3b0ff4a03f0f'),
  GiftVapEffectItem(id: 8599, name: '2阶飞机', bytes: 5220776, md5: 'e9728b0a74f3d0f30fb9c1c010614428'),
  GiftVapEffectItem(id: 8598, name: '3阶飞机', bytes: 5166218, md5: '8290430b2a94a33d8bcf993de6fd67d5'),
  GiftVapEffectItem(id: 8347, name: '520飞机', bytes: 3912251, md5: 'a22eb986994052eb6409f3fb9a439e43'),
  GiftVapEffectItem(id: 7548, name: '圣诞飞机', bytes: 4944759, md5: 'bf65afb57603a873787942ee3027937b'),
  GiftVapEffectItem(id: 7272, name: '万圣飞机', bytes: 4814880, md5: '923daf6c56536dce87dc8c2476e8f9ca'),
  GiftVapEffectItem(id: 7141, name: '甄爱飞机', bytes: 5159159, md5: 'f5f9fb0ff7a42b35e1548ea986e4928e'),
  GiftVapEffectItem(id: 6878, name: '七夕飞机2', bytes: 3106205, md5: '25a655d6f87945532fd985ab3dc3a94a'),
  GiftVapEffectItem(id: 6569, name: '玫瑰+飞机', bytes: 731843, md5: '0f5cb273e734a2b5c6f07509c4f699e1'),
  GiftVapEffectItem(id: 6565, name: '热气球+飞机', bytes: 731744, md5: 'f34bd904b630e01ee9285fe3ba75d09b'),
  GiftVapEffectItem(id: 6549, name: '飞机游轮', bytes: 803027, md5: 'e17d84507eece1d46e76f1ca6f0e5873'),
  GiftVapEffectItem(id: 6548, name: '飞机薰衣草', bytes: 801923, md5: 'c69b060eb01d4c0fd4779cd1c35fcb33'),
  GiftVapEffectItem(id: 1461, name: '神秘飞机', bytes: 1261906, md5: 'c24a1749d80c8f1eb1f93dac3a927496'),
  GiftVapEffectItem(id: 1459, name: '碧空飞机', bytes: 1305765, md5: 'd18f3a85a0e7eec9fd09ad9e7fc22dee'),
];

/// 热气球。
const List<GiftVapEffectItem> giftVapBalloonTestItemList = [
  GiftVapEffectItem(id: 9530, name: '西游热气球', bytes: 4414079, md5: '02175f8756f42dd905ee05b85342e767'),
  GiftVapEffectItem(id: 9325, name: '浪漫热气球', bytes: 4807274, md5: 'add14445956c133148ee1569b3ce98a4'),
  GiftVapEffectItem(id: 9258, name: '毛绒热气球', bytes: 2193070, md5: 'c333b50770749d3be2f66a685179a24b'),
  GiftVapEffectItem(id: 8891, name: '七夕热气球', bytes: 3705130, md5: '74e2cf8be493041623ff212e3d68c1b6'),
  GiftVapEffectItem(id: 8478, name: '青绿热气球', bytes: 3143204, md5: 'f374fab3a9a2e924f1dc495e5499b5f9'),
  GiftVapEffectItem(id: 8345, name: '520热气球', bytes: 2890578, md5: 'd73d235412ed0c3827124176a1e333e8'),
  GiftVapEffectItem(id: 7624, name: '圣诞热气球', bytes: 4400023, md5: '1999431cd111f6060e74f6794dbeab9c'),
  GiftVapEffectItem(id: 7592, name: '跨年热气球', bytes: 868815, md5: '10554ecadc298e30d49514a89fb49f1a'),
  GiftVapEffectItem(id: 7515, name: '战斗热气球', bytes: 3924628, md5: '8a7bcfb494cb18d2c22e3497c7c3b94e'),
  GiftVapEffectItem(id: 7308, name: '万圣热气球', bytes: 3949099, md5: '887e64f5b68ff77f5e0de428f7dbe200'),
  GiftVapEffectItem(id: 7139, name: '甄爱热气球', bytes: 2648444, md5: 'cc62ff2462c59197847d52c2249d5bca'),
  GiftVapEffectItem(id: 6876, name: '七夕热气球2', bytes: 2492987, md5: '260b1148762d1a16c19a11649c6805db'),
  GiftVapEffectItem(id: 6676, name: '热气球兜底', bytes: 806630, md5: 'eff29e9057c66687f65afc31b47a5871'),
  GiftVapEffectItem(id: 6567, name: '热气球+游轮', bytes: 837045, md5: '3915b2f0584325b71d6eda5b16521be1'),
  GiftVapEffectItem(id: 6566, name: '热气球+薰衣草', bytes: 717622, md5: 'f4fbefd22f28d845e723200ca624c049'),
  GiftVapEffectItem(id: 6551, name: '热气球玫瑰', bytes: 666718, md5: 'b416a54c47734e8a3184cb353524047d'),
  GiftVapEffectItem(id: 6449, name: '热气球520', bytes: 4454747, md5: '6eb27266785b810ede1458c9dee9f5b4'),
  GiftVapEffectItem(id: 3777, name: '热气球黄', bytes: 877955, md5: '153dd37756d38d179b2eca40d158fe90'),
  GiftVapEffectItem(id: 3773, name: '热气球蓝', bytes: 874909, md5: 'f96b218ba07e92fc01403b0feea6743b'),
  GiftVapEffectItem(id: 1001796, name: '热气球冒险', bytes: 627015, md5: '0ed3656d77fac023ff616d0fdbb4b783'),
];

/// 马年、白马、骏马这一类。
const List<GiftVapEffectItem> giftVapHorseTestItemList = [
  GiftVapEffectItem(id: 7811, name: '马上有好礼', bytes: 1228746, md5: '49b23cd0fbb435a2885cab40b5ae2a81'),
  GiftVapEffectItem(id: 7803, name: '马跃盛世', bytes: 4426266, md5: 'da5d96e26bbb8c41060fe1c288aee54c'),
  GiftVapEffectItem(id: 7802, name: '马到功成', bytes: 5232903, md5: '2dd621d658db2a56dd3f6a255f724f16'),
  GiftVapEffectItem(id: 7787, name: '马上心动', bytes: 3999674, md5: 'eefca24114100ae84a92bcad7a78ea3c'),
  GiftVapEffectItem(id: 7775, name: '金驹迎春', bytes: 2374953, md5: 'a39f61d9730b4c1a8c1ddced0d9de28d'),
  GiftVapEffectItem(id: 7774, name: '白马迎春', bytes: 3211501, md5: '71de9c44ceac1cbd84d809970a5d0836'),
  GiftVapEffectItem(id: 7773, name: '马上发财', bytes: 3497163, md5: 'cdb357a84623f6d029be0ba950340eaf'),
  GiftVapEffectItem(id: 7771, name: '幸福加马', bytes: 4296090, md5: '455c7d9201170ed658d414f8900c0988'),
  GiftVapEffectItem(id: 7770, name: '马上挺你', bytes: 4035096, md5: 'e138b39eaa0f9985e0698518e007fa3a'),
  GiftVapEffectItem(id: 7769, name: '马上甜蜜', bytes: 3963039, md5: '930565f6ff9c5c1fd24710fcffd0dbb9'),
  GiftVapEffectItem(id: 7768, name: '马踏青云', bytes: 5440343, md5: '00908be75d71397f6cefe703c2ad2fad'),
  GiftVapEffectItem(id: 7767, name: '马年大吉', bytes: 4054321, md5: 'd326718b5e982861db1e89e9bcda0582'),
  GiftVapEffectItem(id: 7766, name: '马力全开', bytes: 4642468, md5: '5be0c29f106edc9f6fc3e6bad561fc49'),
  GiftVapEffectItem(id: 7765, name: '马上放轻松', bytes: 3961042, md5: '41bc74164e4b75cfb4aeb277d2ca1811'),
  GiftVapEffectItem(id: 7764, name: '马上度假', bytes: 4115083, md5: 'adfaa9b295c3eeb68e6c69ba3b3a0e54'),
  GiftVapEffectItem(id: 7763, name: '马到成功', bytes: 4206332, md5: 'af331e255387764d6e2c50f4ae33221d'),
  GiftVapEffectItem(id: 7762, name: '骏马良缘', bytes: 5383895, md5: '237a9e4da19f0462ce327702f120419f'),
  GiftVapEffectItem(id: 7758, name: '马上凯旋', bytes: 5413314, md5: '6d91277752eda4e09e274c3c9d70562f'),
  GiftVapEffectItem(id: 7756, name: '龙马精神', bytes: 5358169, md5: '66ff1873d08d3111f491603e853b7325'),
  GiftVapEffectItem(id: 7754, name: '策马奔腾', bytes: 5393007, md5: '142d0f376ca77794e66e7526aee47235'),
  GiftVapEffectItem(id: 7752, name: '金马衔财', bytes: 5337975, md5: '42fa6647ec35455a19b62ef7c3ebf69c'),
  GiftVapEffectItem(id: 7742, name: '万马奔腾', bytes: 4476489, md5: '9c511d9009c8266e9c519b0568137e1d'),
  GiftVapEffectItem(id: 1001476, name: '白马王子', bytes: 892868, md5: 'c03eecccac02c3e3f0a5c76bf318342e'),
];

/// 舞台、歌舞。
const List<GiftVapEffectItem> giftVapStageTestItemList = [
  GiftVapEffectItem(id: 9927, name: '鼓力三阶', bytes: 6460689, md5: '8ddd330f00cc9ca3ac54ea35e2e4cc2f'),
  GiftVapEffectItem(id: 9925, name: '鼓力二阶', bytes: 5888040, md5: 'f2008e260050be298143c55a8a95f8f3'),
  GiftVapEffectItem(id: 9711, name: '鼓力一阶', bytes: 5144495, md5: 'e632aafa6821455fc8bd084f20ab24f9'),
  GiftVapEffectItem(id: 9692, name: '鼓力全开', bytes: 4311839, md5: 'c0ce5b8c29e4ae1d0ff91ec27ffc353d'),
  GiftVapEffectItem(id: 9424, name: '一舞定秋', bytes: 2957020, md5: '7bc793a69f099b899717ff389165879e'),
  GiftVapEffectItem(id: 9423, name: '红衣惊鸿', bytes: 2431564, md5: 'e43ee54be73b4c3ba6a44c24a2c28696'),
  GiftVapEffectItem(id: 9291, name: '鼓力全开2', bytes: 1150440, md5: 'f38d9f5672e79ebc8b1fd2493e774a45'),
  GiftVapEffectItem(id: 9264, name: '惊鸿一舞', bytes: 5052147, md5: 'c87ecb478314189ff96e2a0a66a4afd9'),
  GiftVapEffectItem(id: 9020, name: '一舞惊鸿', bytes: 4326494, md5: 'aa92b493e7aefddf65dacaaf53e0a513'),
  GiftVapEffectItem(id: 8897, name: '鼓力全开3', bytes: 4283710, md5: '5f642fdee8e63727c6191d7b253dc9d8'),
  GiftVapEffectItem(id: 8680, name: '鼓力全开4', bytes: 3221183, md5: 'b470b82b2fbe520dea5c4757a05f63b0'),
  GiftVapEffectItem(id: 6913, name: '闪光舞台', bytes: 862205, md5: 'fbaab02526cb812cd48202913da96176'),
  GiftVapEffectItem(id: 5065, name: '团舞TOP3', bytes: 616576, md5: 'ea8eae6c56390c0000f9583d60b1f632'),
  GiftVapEffectItem(id: 5064, name: '团舞TOP2', bytes: 616791, md5: '72574397d194575940d96bd43a78fee7'),
  GiftVapEffectItem(id: 5063, name: '团舞TOP1', bytes: 617912, md5: '1f907a5457dab17c9b8a78ec6b63e25c'),
  GiftVapEffectItem(id: 5062, name: '团舞晋级', bytes: 615489, md5: '79541782df24ff82e9cb398293bd8c71'),
  GiftVapEffectItem(id: 2812, name: '黄色舞台', bytes: 1087783, md5: '80495c4292fc4a4fe10a103c8b6f2412'),
  GiftVapEffectItem(id: 2028, name: '当代舞王', bytes: 1791476, md5: '7ef54dcb717a7bbeb33fd5f34836b9a8'),
  GiftVapEffectItem(id: 1974, name: '当代歌王', bytes: 1721631, md5: '06711edb5e1ac772cfd0cc86b525c99a'),
  GiftVapEffectItem(id: 1973, name: '邀你共舞', bytes: 1985291, md5: '2611fe203504c99bc64c58f8bfa34f80'),
  GiftVapEffectItem(id: 1002039, name: '跨年舞台', bytes: 628613, md5: '8c789610c06f5b99054aa55b3bd8869c'),
];

/// 浮夸的浪漫大场面，已经传到七牛和 S3，供「我的」页临时预览。
const List<GiftVapEffectItem> giftVapGrandTestItemList = [
  GiftVapEffectItem(id: 6174, name: '云端绮梦', bytes: 4541784, md5: 'eb9a6a2322d784a99a8d528578ecfc77'),
  GiftVapEffectItem(id: 6412, name: '光年之恋', bytes: 5135587, md5: 'd369502f5d186e13e730a294dd2aa378'),
  GiftVapEffectItem(id: 8262, name: '时空之恋', bytes: 5125677, md5: '801ff1649b396a19c5c20095e73a459d'),
  GiftVapEffectItem(id: 6872, name: '一生所爱', bytes: 5095584, md5: '633ed67c3e3e0734932932aead612c41'),
  GiftVapEffectItem(id: 2499, name: '海洋之心', bytes: 5198931, md5: '6971403f9a2bd54e023886efa169b9db'),
  GiftVapEffectItem(id: 6153, name: '臻爱降临', bytes: 4686075, md5: '104b54c45902478ef58b1471d9657e0e'),
  GiftVapEffectItem(id: 8854, name: '凤凰于飞', bytes: 6236740, md5: 'af86497e34bf52ce4e54363e2ed495e9'),
  GiftVapEffectItem(id: 3873, name: '海誓山盟', bytes: 5106183, md5: 'fb3b11d73d043acce56f8a81164af1db'),
  GiftVapEffectItem(id: 9755, name: '云中鲸', bytes: 6454072, md5: 'b2cfeb6bb43deaef73a42971b41793d4'),
  GiftVapEffectItem(id: 8849, name: '星河赴约', bytes: 5419316, md5: 'f0cfe0e982966afc0649db9dc31356b5'),
  GiftVapEffectItem(id: 6172, name: '极光之约', bytes: 4464990, md5: '1ad472b63253995dd8388294f520fbf6'),
  GiftVapEffectItem(id: 8261, name: '天际示爱', bytes: 5112255, md5: '4bf1e6223561ac4324afd1eb716d1fbf'),
  GiftVapEffectItem(id: 8074, name: '春和景明', bytes: 5342683, md5: 'd44a4642b192b524f3836ad76debfa5c'),
  GiftVapEffectItem(id: 7161, name: '山河秋意浓', bytes: 5281486, md5: '57b6aba3be7a8e6d651484516fcc67bb'),
  GiftVapEffectItem(id: 3107, name: '十里桃花', bytes: 4865567, md5: '505f8ff9a3b1f1bd29dfa58108e81b19'),
  GiftVapEffectItem(id: 1830, name: '天空之城', bytes: 2496729, md5: '669b6d8b2758b1e2138e7f7a6634266f'),
  GiftVapEffectItem(id: 9033, name: '月下泛舟', bytes: 4891217, md5: 'c09685fb699f56fc596d70ae4a87902d'),
];

/// VAP 播放来源。
enum GiftVapPlaybackSource { test, notify }

/// 已下载完成、等待根播放层消费的一次播放请求。
class GiftVapPlaybackRequest {
  const GiftVapPlaybackRequest({
    required this.token,
    required this.resource,
    required this.file,
    required this.source,
    this.onStarted,
    this.onCompleted,
    this.onFailed,
  });

  final int token;
  final GiftVapEffectResource resource;
  final File file;
  final GiftVapPlaybackSource source;
  final ValueChanged<Duration>? onStarted;
  final VoidCallback? onCompleted;
  final VoidCallback? onFailed;
}

/// 全局 VAP 调度器：共用缓存下载，并把唯一播放请求交给根播放层。
class GiftVapEffectHelper {
  GiftVapEffectHelper._();

  static final GiftVapEffectHelper instance = GiftVapEffectHelper._();

  final _GiftVapCache _cache = _GiftVapCache();
  final List<GiftVapEffectItem> _pendingItemList = [];
  final ValueNotifier<GiftVapPlaybackRequest?> _playbackRequestNotifier =
      ValueNotifier<GiftVapPlaybackRequest?>(null);

  GiftVapEffectItem? _activeTestItem;
  bool _testPreparing = false;
  int _testOperationToken = 0;
  int _nextPlaybackToken = 0;

  ValueListenable<GiftVapPlaybackRequest?> get playbackRequestListenable =>
      _playbackRequestNotifier;

  GiftVapPlaybackRequest? get currentRequest => _playbackRequestNotifier.value;

  /// 检查缓存；缺失时返回共享下载任务，最多同时下载两份。
  Future<GiftVapPrepareResult> prepare(GiftVapEffectResource resource) {
    return _cache.prepare(resource);
  }

  /// 「我的」页测试播放。正式飘窗准备或播放期间直接忽略。
  void play(GiftVapEffectItem item) {
    if (_playbackRequestNotifier.value?.source ==
        GiftVapPlaybackSource.notify) {
      return;
    }
    if (_activeTestItem?.id == item.id ||
        _pendingItemList.any((pendingItem) => pendingItem.id == item.id)) {
      return;
    }
    if (_pendingItemList.length >= _maxPendingCount) {
      debugPrint('[GiftVap] 测试队列已满，丢弃 ${item.id} ${item.name}');
      return;
    }
    _pendingItemList.add(item);
    unawaited(_pumpTest());
  }

  /// 播放一条正式飘窗动效；已有正式动效时返回 false。
  bool playNotify({
    required GiftVapEffectResource resource,
    required File file,
    required ValueChanged<Duration> onStarted,
    required VoidCallback onCompleted,
    required VoidCallback onFailed,
  }) {
    if (_playbackRequestNotifier.value?.source ==
        GiftVapPlaybackSource.notify) {
      return false;
    }

    // 正式飘窗优先：清掉测试等待队列，并使正在准备的测试请求失效。
    _testOperationToken++;
    _pendingItemList.clear();
    _activeTestItem = null;
    _testPreparing = false;
    _playbackRequestNotifier.value = GiftVapPlaybackRequest(
      token: ++_nextPlaybackToken,
      resource: resource,
      file: file,
      source: GiftVapPlaybackSource.notify,
      onStarted: onStarted,
      onCompleted: onCompleted,
      onFailed: onFailed,
    );
    return true;
  }

  /// 根播放层确认原生 VAP 已开始。
  void started(int token, Duration duration) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return;
    }
    request.onStarted?.call(duration);
  }

  /// 根播放层确认播放完成。
  void complete(int token) {
    final request = _takeRequest(token);
    if (request == null) {
      return;
    }
    request.onCompleted?.call();
    scheduleMicrotask(() => unawaited(_pumpTest()));
  }

  /// 根播放层确认初始化或播放失败。
  void fail(int token) {
    final request = _takeRequest(token);
    if (request == null) {
      return;
    }
    request.onFailed?.call();
    scheduleMicrotask(() => unawaited(_pumpTest()));
  }

  /// App 进入后台时只结束播放器；下载缓存任务继续。
  void cancelPlayback() {
    _testOperationToken++;
    _pendingItemList.clear();
    _testPreparing = false;
    _activeTestItem = null;
    _playbackRequestNotifier.value = null;
  }

  GiftVapPlaybackRequest? _takeRequest(int token) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return null;
    }
    _playbackRequestNotifier.value = null;
    if (request.source == GiftVapPlaybackSource.test) {
      _activeTestItem = null;
    }
    return request;
  }

  Future<void> _pumpTest() async {
    if (_testPreparing ||
        _playbackRequestNotifier.value != null ||
        _pendingItemList.isEmpty) {
      return;
    }
    final item = _pendingItemList.removeAt(0);
    final operationToken = ++_testOperationToken;
    _activeTestItem = item;
    _testPreparing = true;
    try {
      final file = await _cache.ensureCached(item.resource);
      if (operationToken != _testOperationToken ||
          _playbackRequestNotifier.value != null) {
        return;
      }
      _playbackRequestNotifier.value = GiftVapPlaybackRequest(
        token: ++_nextPlaybackToken,
        resource: item.resource,
        file: file,
        source: GiftVapPlaybackSource.test,
      );
    } catch (error) {
      debugPrint('[GiftVap] 下载失败 ${item.id} ${item.name}: $error');
    } finally {
      if (operationToken == _testOperationToken) {
        _testPreparing = false;
        if (_playbackRequestNotifier.value == null) {
          _activeTestItem = null;
          scheduleMicrotask(() => unawaited(_pumpTest()));
        }
      }
    }
  }
}

/// VAP 缓存：放在 Application Support，合并相同资源，限制下载并发，校验后原子替换。
class _GiftVapCache {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      followRedirects: true,
    ),
  );
  final Map<String, Future<File>> _inFlightFutureMap = <String, Future<File>>{};
  final Queue<_GiftVapDownloadJob> _downloadJobQueue =
      Queue<_GiftVapDownloadJob>();
  int _activeDownloadCount = 0;

  Future<GiftVapPrepareResult> prepare(
    GiftVapEffectResource resource,
  ) async {
    final existingFuture = _inFlightFutureMap[resource.cacheKey];
    if (existingFuture != null) {
      debugPrint('[GiftNotify] 动效下载复用 ${resource.effectFile}');
      return GiftVapPrepareResult.downloading(existingFuture);
    }

    final target = await _targetFor(resource);
    if (await _isValid(target.file, resource)) {
      await target.file.setLastModified(DateTime.now());
      debugPrint(
        '[GiftNotify] 动效命中缓存 ${resource.effectFile} '
        'bytes=${resource.bytes} file=${p.basename(target.file.path)}',
      );
      return GiftVapPrepareResult.ready(target.file);
    }
    if (await target.file.exists()) {
      final localBytes = await target.file.length();
      debugPrint(
        '[GiftNotify] 动效缓存无效 ${resource.effectFile} '
        'localBytes=$localBytes expect=${resource.bytes}',
      );
      await target.file.delete();
    }

    // 两个调用可能同时做缓存校验；入下载队列前再检查一次，确保只创建一份任务。
    final sharedFuture = _inFlightFutureMap[resource.cacheKey];
    if (sharedFuture != null) {
      debugPrint('[GiftNotify] 动效下载复用 ${resource.effectFile}');
      return GiftVapPrepareResult.downloading(sharedFuture);
    }

    final future = _enqueueDownload(resource, target.cacheDir, target.file);
    _inFlightFutureMap[resource.cacheKey] = future;
    future.then<void>(
      (_) => _removeInFlight(resource, future),
      onError: (Object _, StackTrace _) => _removeInFlight(resource, future),
    );
    return GiftVapPrepareResult.downloading(future);
  }

  Future<File> ensureCached(GiftVapEffectResource resource) async {
    final result = await prepare(resource);
    final file = result.file;
    if (file != null) {
      return file;
    }
    return result.downloadFuture!;
  }

  void _removeInFlight(
    GiftVapEffectResource resource,
    Future<File> future,
  ) {
    if (identical(_inFlightFutureMap[resource.cacheKey], future)) {
      _inFlightFutureMap.remove(resource.cacheKey);
    }
  }

  Future<({Directory cacheDir, File file})> _targetFor(
    GiftVapEffectResource resource,
  ) async {
    final supportDir = await getApplicationSupportDirectory();
    final cacheDir = Directory(p.join(supportDir.path, 'gift_vap'));
    await cacheDir.create(recursive: true);
    final effectId = p.basenameWithoutExtension(resource.effectFile);
    final safeEffectId = effectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      p.join(cacheDir.path, '$safeEffectId-${resource.md5}.mp4'),
    );
    return (cacheDir: cacheDir, file: file);
  }

  Future<File> _enqueueDownload(
    GiftVapEffectResource resource,
    Directory cacheDir,
    File file,
  ) {
    final completer = Completer<File>();
    _downloadJobQueue.add(
      _GiftVapDownloadJob(
        resource: resource,
        cacheDir: cacheDir,
        file: file,
        completer: completer,
      ),
    );
    debugPrint(
      '[GiftNotify] 动效排队下载 ${resource.effectFile} '
      'bytes=${resource.bytes} waiting=${_downloadJobQueue.length} '
      'active=$_activeDownloadCount',
    );
    _pumpDownloads();
    return completer.future;
  }

  void _pumpDownloads() {
    while (_activeDownloadCount < _maxConcurrentDownloads &&
        _downloadJobQueue.isNotEmpty) {
      final job = _downloadJobQueue.removeFirst();
      _activeDownloadCount++;
      unawaited(_runDownload(job));
    }
  }

  Future<void> _runDownload(_GiftVapDownloadJob job) async {
    final partFile = File('${job.file.path}.part');
    try {
      debugPrint(
        '[GiftVap] 开始下载 ${job.resource.effectFile} '
        'active=$_activeDownloadCount',
      );
      if (await partFile.exists()) {
        await partFile.delete();
      }
      await _dio.download(
        job.resource.url,
        partFile.path,
        deleteOnError: true,
      );
      if (!await _isValid(partFile, job.resource)) {
        throw const FormatException('VAP 文件大小或 MD5 校验失败');
      }
      final cachedFile = await partFile.rename(job.file.path);
      await _trimCache(job.cacheDir, keepFile: cachedFile);
      debugPrint('[GiftVap] 下载完成 ${job.resource.effectFile}');
      job.completer.complete(cachedFile);
    } catch (error, stackTrace) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      debugPrint('[GiftVap] 下载失败 ${job.resource.effectFile}: $error');
      job.completer.completeError(error, stackTrace);
    } finally {
      _activeDownloadCount--;
      _pumpDownloads();
    }
  }

  Future<bool> _isValid(
    File file,
    GiftVapEffectResource resource,
  ) async {
    if (!await file.exists() || await file.length() != resource.bytes) {
      return false;
    }
    final digest = await md5.bind(file.openRead()).first;
    return digest.toString() == resource.md5;
  }

  Future<void> _trimCache(Directory cacheDir, {required File keepFile}) async {
    try {
      final fileList = await cacheDir
          .list()
          .where((entity) => entity is File && entity.path.endsWith('.mp4'))
          .cast<File>()
          .toList();
      final entryList = <({File file, int bytes, DateTime modified})>[];
      var totalBytes = 0;
      for (final file in fileList) {
        final stat = await file.stat();
        totalBytes += stat.size;
        entryList.add((file: file, bytes: stat.size, modified: stat.modified));
      }
      entryList.sort((left, right) => left.modified.compareTo(right.modified));
      for (final entry in entryList) {
        if (totalBytes <= _maxCacheBytes || entry.file.path == keepFile.path) {
          continue;
        }
        await entry.file.delete();
        totalBytes -= entry.bytes;
      }
    } catch (error) {
      debugPrint('[GiftVap] 清理缓存失败: $error');
    }
  }
}

/// 一项等待并发下载器执行的任务。
class _GiftVapDownloadJob {
  const _GiftVapDownloadJob({
    required this.resource,
    required this.cacheDir,
    required this.file,
    required this.completer,
  });

  final GiftVapEffectResource resource;
  final Directory cacheDir;
  final File file;
  final Completer<File> completer;
}
