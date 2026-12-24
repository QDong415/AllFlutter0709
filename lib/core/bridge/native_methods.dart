/// 原生 Bridge 通道名与 method / api / event 常量（双端必须对齐）。
abstract final class NativeChannels {
  /// 主 MethodChannel：双向指令与同步 Result。
  static const bridge = 'com.dq.allflutter0709/bridge';

  /// EventChannel：Native → Flutter 可订阅事件流（适合持续推送）。
  static const events = 'com.dq.allflutter0709/events';
}

/// MethodChannel 上的 method 名分区。
abstract final class NativeMethods {
  /// Flutter → Native：通用能力调用。
  static const call = 'call';

  /// Native → Flutter：低频事件推送（走 MethodChannel）。
  static const emit = 'emit';
}

/// [NativeMethods.call] 的 `api` 字段取值。
abstract final class NativeApis {
  /// 连通性探测，期望返回 `"pong"`。
  static const ping = 'ping';

  /// 返回平台 / 型号等设备信息 Map。
  static const getDeviceInfo = 'getDeviceInfo';

  /// 学习用：让原生同时通过 MethodChannel.emit 与 EventChannel 推一条事件。
  static const emitDemo = 'emitDemo';

  /// 个推在线透传到达后台时，展示本地通知。
  static const showGetuiOnlineNotification = 'showGetuiOnlineNotification';

  /// Android：取出并清空用户点击本地通知时留下的 payload。
  static const consumeGetuiLocalNotificationClick =
      'consumeGetuiLocalNotificationClick';

  /// iOS App Store 店面国家/地区码（如 CHN、USA）。
  static const getAppStoreCountryCode = 'getAppStoreCountryCode';

  /// Android 系统状态栏图标和导航栏底色。小米回到前台时会重刷，需要原生记住。
  static const setSystemBars = 'setSystemBars';
}

/// Native → Flutter 事件名。
abstract final class NativeEventNames {
  /// 学习示例事件。
  static const demoTick = 'demo.tick';

  /// Android 用户点击了个推在线透传补出来的本地通知。
  static const getuiLocalNotificationClick = 'push.localNotificationClick';
}
