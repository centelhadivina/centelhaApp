import '../../domain/entities/push_models.dart';

class WebPushBridge {
  const WebPushBridge._();

  static Future<WebPushBrowserState> getState() async {
    return const WebPushBrowserState.unsupported();
  }

  static Future<WebPushSubscribeResult> subscribe(String vapidPublicKey) async {
    return const WebPushSubscribeResult(
      ok: false,
      error: 'Notificações Web Push estão disponíveis na versão PWA (navegador).',
    );
  }

  static Future<String?> unsubscribe() async {
    return null;
  }

  static Future<String?> showLocalNotification({
    required String title,
    required String body,
    String route = '/notifications',
  }) async {
    return 'Notificações Web Push estão disponíveis na versão PWA (navegador).';
  }
}
