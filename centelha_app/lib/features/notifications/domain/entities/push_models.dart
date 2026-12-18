enum PushPermissionStatus {
  granted,
  denied,
  prompt,
  unsupported;

  static PushPermissionStatus fromBrowser(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'granted':
        return PushPermissionStatus.granted;
      case 'denied':
        return PushPermissionStatus.denied;
      case 'default':
        return PushPermissionStatus.prompt;
      default:
        return PushPermissionStatus.unsupported;
    }
  }
}

class WebPushBrowserState {
  const WebPushBrowserState({
    required this.supported,
    required this.permission,
    required this.isIos,
    required this.isAndroid,
    required this.isStandalone,
    required this.needsIosInstall,
    required this.subscribed,
    required this.platform,
    this.endpoint,
    this.userAgent,
  });

  const WebPushBrowserState.unsupported()
      : supported = false,
        permission = PushPermissionStatus.unsupported,
        isIos = false,
        isAndroid = false,
        isStandalone = false,
        needsIosInstall = false,
        subscribed = false,
        platform = 'web',
        endpoint = null,
        userAgent = null;

  final bool supported;
  final PushPermissionStatus permission;
  final bool isIos;
  final bool isAndroid;
  final bool isStandalone;
  final bool needsIosInstall;
  final bool subscribed;
  final String platform;
  final String? endpoint;
  final String? userAgent;

  bool get isEnabled =>
      subscribed && permission == PushPermissionStatus.granted;

  bool get isBlocked => permission == PushPermissionStatus.denied;

  factory WebPushBrowserState.fromMap(Map<String, dynamic> map) {
    return WebPushBrowserState(
      supported: map['supported'] == true,
      permission: PushPermissionStatus.fromBrowser(map['permission']?.toString()),
      isIos: map['isIos'] == true,
      isAndroid: map['isAndroid'] == true,
      isStandalone: map['isStandalone'] == true,
      needsIosInstall: map['needsIosInstall'] == true,
      subscribed: map['subscribed'] == true,
      platform: (map['platform'] ?? 'web').toString(),
      endpoint: map['endpoint']?.toString(),
      userAgent: map['userAgent']?.toString(),
    );
  }
}

class WebPushSubscribeResult {
  const WebPushSubscribeResult({
    required this.ok,
    this.endpoint,
    this.p256dh,
    this.auth,
    this.platform = 'web',
    this.userAgent,
    this.error,
  });

  final bool ok;
  final String? endpoint;
  final String? p256dh;
  final String? auth;
  final String platform;
  final String? userAgent;
  final String? error;

  factory WebPushSubscribeResult.fromMap(Map<String, dynamic> map) {
    return WebPushSubscribeResult(
      ok: map['ok'] == true,
      endpoint: map['endpoint']?.toString(),
      p256dh: map['p256dh']?.toString(),
      auth: map['auth']?.toString(),
      platform: (map['platform'] ?? 'web').toString(),
      userAgent: map['userAgent']?.toString(),
      error: map['error']?.toString(),
    );
  }
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.route,
    required this.category,
    required this.targetType,
    required this.sentCount,
    required this.createdAt,
    this.targetValue,
  });

  final String id;
  final String title;
  final String body;
  final String route;
  final String category;
  final String targetType;
  final String? targetValue;
  final int sentCount;
  final DateTime createdAt;

  factory AppNotificationItem.fromMap(Map<String, dynamic> map) {
    final createdRaw = map['created_at']?.toString();
    final parsedDate =
        createdRaw != null ? DateTime.tryParse(createdRaw)?.toLocal() : null;

    return AppNotificationItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Comunicado').toString(),
      body: (map['body'] ?? '').toString(),
      route: (map['route'] ?? '/notifications').toString(),
      category: (map['category'] ?? 'aviso').toString(),
      targetType: (map['target_type'] ?? 'all').toString(),
      targetValue: map['target_value']?.toString(),
      sentCount: (map['sent_count'] is num)
          ? (map['sent_count'] as num).toInt()
          : 0,
      createdAt: parsedDate ?? DateTime.now(),
    );
  }
}

class PushAdminStats {
  const PushAdminStats({
    required this.totalDevices,
    required this.iosPwa,
    required this.android,
    required this.desktop,
  });

  final int totalDevices;
  final int iosPwa;
  final int android;
  final int desktop;

  factory PushAdminStats.fromMap(Map<String, dynamic> map) {
    int asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return PushAdminStats(
      totalDevices: asInt(map['total_devices']),
      iosPwa: asInt(map['ios_pwa']),
      android: asInt(map['android']),
      desktop: asInt(map['desktop']),
    );
  }
}

class PushDispatchResult {
  const PushDispatchResult({
    required this.totalTargets,
    required this.sentCount,
    required this.failedCount,
    required this.cleanedStale,
  });

  final int totalTargets;
  final int sentCount;
  final int failedCount;
  final int cleanedStale;

  factory PushDispatchResult.fromMap(Map<String, dynamic> map) {
    int asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return PushDispatchResult(
      totalTargets: asInt(map['total_targets']),
      sentCount: asInt(map['sent_count']),
      failedCount: asInt(map['failed_count']),
      cleanedStale: asInt(map['cleaned_stale']),
    );
  }
}
