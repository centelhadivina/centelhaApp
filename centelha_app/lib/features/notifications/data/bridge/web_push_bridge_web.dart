import 'dart:convert';
import 'dart:js_interop';

import '../../domain/entities/push_models.dart';

@JS('centelhaPush')
external _CentelhaPushJs? get _centelhaPush;

extension type _CentelhaPushJs._(JSObject _) implements JSObject {
  external JSPromise<JSString> getState();
  external JSPromise<JSString> subscribe(JSString vapidPublicKey);
  external JSPromise<JSString> unsubscribe();
  external JSPromise<JSString> showLocalNotification(
    JSString title,
    JSString body,
    JSString route,
  );
}

class WebPushBridge {
  const WebPushBridge._();

  static Future<WebPushBrowserState> getState() async {
    final bridge = _centelhaPush;
    if (bridge == null) {
      return const WebPushBrowserState.unsupported();
    }
    try {
      final raw = (await bridge.getState().toDart).toDart;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WebPushBrowserState.fromMap(decoded);
      }
    } catch (_) {}
    return const WebPushBrowserState.unsupported();
  }

  static Future<WebPushSubscribeResult> subscribe(String vapidPublicKey) async {
    final bridge = _centelhaPush;
    if (bridge == null) {
      return const WebPushSubscribeResult(
        ok: false,
        error: 'Bridge de notificações Web Push não carregado nesta página.',
      );
    }
    try {
      final raw = (await bridge.subscribe(vapidPublicKey.toJS).toDart).toDart;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WebPushSubscribeResult.fromMap(decoded);
      }
      return const WebPushSubscribeResult(
        ok: false,
        error: 'Resposta inesperada do navegador ao ativar notificações.',
      );
    } catch (e) {
      return WebPushSubscribeResult(
        ok: false,
        error: 'Erro ao ativar notificações: $e',
      );
    }
  }

  static Future<String?> unsubscribe() async {
    final bridge = _centelhaPush;
    if (bridge == null) return null;
    try {
      final raw = (await bridge.unsubscribe().toDart).toDart;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded['endpoint']?.toString();
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> showLocalNotification({
    required String title,
    required String body,
    String route = '/notifications',
  }) async {
    final bridge = _centelhaPush;
    if (bridge == null) {
      return 'Bridge de notificações não carregado.';
    }
    try {
      final raw = (await bridge
              .showLocalNotification(title.toJS, body.toJS, route.toJS)
              .toDart)
          .toDart;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        if (decoded['ok'] == true) return null;
        return decoded['error']?.toString() ??
            'Não foi possível exibir a notificação de teste.';
      }
    } catch (e) {
      return 'Erro ao exibir notificação local: $e';
    }
    return null;
  }
}
