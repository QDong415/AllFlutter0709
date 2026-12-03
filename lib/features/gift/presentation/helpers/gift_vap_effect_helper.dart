import 'dart:async';
import 'dart:io';

import 'package:all_flutter0709/core/network/app_env.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _maxPendingCount = 5;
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

/// 已下载完成、等待根播放层消费的一次播放请求。
class GiftVapPlaybackRequest {
  const GiftVapPlaybackRequest({
    required this.token,
    required this.item,
    required this.file,
  });

  final int token;
  final GiftVapEffectItem item;
  final File file;
}

/// 全局 VAP 礼物调度器：串行下载、缓存并把播放请求交给根播放层。
///
/// 下载期间不会挂载任何全屏 Widget；同一时间只准备或播放一条，队列最多保留
/// 5 条，避免连续礼物同时创建解码器。
class GiftVapEffectHelper {
  GiftVapEffectHelper._();

  static final GiftVapEffectHelper instance = GiftVapEffectHelper._();

  final _GiftVapCache _cache = _GiftVapCache();
  final List<GiftVapEffectItem> _pendingItemList = [];
  final ValueNotifier<GiftVapPlaybackRequest?> _playbackRequestNotifier =
      ValueNotifier<GiftVapPlaybackRequest?>(null);

  GiftVapEffectItem? _activeItem;
  CancelToken? _downloadCancelToken;
  bool _preparing = false;
  int _operationToken = 0;

  ValueListenable<GiftVapPlaybackRequest?> get playbackRequestListenable =>
      _playbackRequestNotifier;

  GiftVapPlaybackRequest? get currentRequest => _playbackRequestNotifier.value;

  /// 静默准备并播放礼物。同一礼物已在准备、播放或排队时忽略重复请求。
  void play(GiftVapEffectItem item) {
    if (_activeItem?.id == item.id ||
        _pendingItemList.any((pendingItem) => pendingItem.id == item.id)) {
      return;
    }
    if (_pendingItemList.length >= _maxPendingCount) {
      debugPrint('[GiftVap] 队列已满，丢弃 ${item.id} ${item.name}');
      return;
    }
    _pendingItemList.add(item);
    unawaited(_pump());
  }

  /// 根播放层在完成、失败或超时后调用，随后继续下一条。
  void complete(int token) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return;
    }
    _playbackRequestNotifier.value = null;
    _activeItem = null;
    scheduleMicrotask(() => unawaited(_pump()));
  }

  /// 取消下载、清空队列和当前请求。App 进入后台时调用。
  void cancelAll() {
    _operationToken++;
    _downloadCancelToken?.cancel('app inactive');
    _downloadCancelToken = null;
    _pendingItemList.clear();
    _preparing = false;
    _activeItem = null;
    _playbackRequestNotifier.value = null;
  }

  Future<void> _pump() async {
    if (_preparing ||
        _playbackRequestNotifier.value != null ||
        _pendingItemList.isEmpty) {
      return;
    }
    final item = _pendingItemList.removeAt(0);
    final operationToken = ++_operationToken;
    final cancelToken = CancelToken();
    _activeItem = item;
    _preparing = true;
    _downloadCancelToken = cancelToken;
    try {
      final file = await _cache.ensureCached(item, cancelToken: cancelToken);
      if (operationToken != _operationToken) {
        return;
      }
      _playbackRequestNotifier.value = GiftVapPlaybackRequest(
        token: operationToken,
        item: item,
        file: file,
      );
    } catch (error) {
      if (error is! DioException || !CancelToken.isCancel(error)) {
        debugPrint('[GiftVap] 下载失败 ${item.id} ${item.name}: $error');
      }
    } finally {
      if (operationToken == _operationToken) {
        _preparing = false;
        _downloadCancelToken = null;
        if (_playbackRequestNotifier.value == null) {
          _activeItem = null;
          scheduleMicrotask(() => unawaited(_pump()));
        }
      }
    }
  }
}

/// VAP 临时缓存：校验完整性、原子替换并限制总容量。
class _GiftVapCache {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      followRedirects: true,
    ),
  );

  Future<File> ensureCached(
    GiftVapEffectItem item, {
    required CancelToken cancelToken,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final cacheDir = Directory(p.join(tempDir.path, 'gift_vap'));
    await cacheDir.create(recursive: true);
    final file = File(p.join(cacheDir.path, '${item.id}-${item.md5}.mp4'));
    if (await _isValid(file, item)) {
      await file.setLastModified(DateTime.now());
      return file;
    }
    if (await file.exists()) {
      await file.delete();
    }

    final partFile = File('${file.path}.part');
    if (await partFile.exists()) {
      await partFile.delete();
    }
    try {
      await _dio.download(
        item.url,
        partFile.path,
        cancelToken: cancelToken,
        deleteOnError: true,
      );
      if (!await _isValid(partFile, item)) {
        throw const FormatException('VAP 文件大小或 MD5 校验失败');
      }
      final cachedFile = await partFile.rename(file.path);
      await _trimCache(cacheDir, keepFile: cachedFile);
      return cachedFile;
    } catch (_) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    }
  }

  Future<bool> _isValid(File file, GiftVapEffectItem item) async {
    if (!await file.exists() || await file.length() != item.bytes) {
      return false;
    }
    final digest = await md5.bind(file.openRead()).first;
    return digest.toString() == item.md5;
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
