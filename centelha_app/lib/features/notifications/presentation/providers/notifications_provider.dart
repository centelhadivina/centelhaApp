import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/push_config.dart';
import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../data/bridge/web_push_bridge.dart';
import '../../data/datasources/notifications_remote_datasource.dart';
import '../../domain/entities/push_models.dart';

const _kPushBannerDismissedKey = 'centelha_push_banner_dismissed_v1';

final notificationsDataSourceProvider =
    Provider<NotificationsRemoteDataSource>((ref) {
  return NotificationsRemoteDataSource(ref.watch(supabaseClientProvider));
});

final isPushAdminProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return false;
  return ref.watch(notificationsDataSourceProvider).checkIsPushAdmin();
});

final pushAdminStatsProvider = FutureProvider<PushAdminStats?>((ref) async {
  final isAdmin = await ref.watch(isPushAdminProvider.future);
  if (!isAdmin) return null;
  return ref.watch(notificationsDataSourceProvider).fetchAdminStats();
});

final appNotificationsListProvider =
    FutureProvider<List<AppNotificationItem>>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const [];
  return ref.watch(notificationsDataSourceProvider).fetchNotifications();
});

class PushBannerDismissedNotifier extends StateNotifier<bool> {
  PushBannerDismissedNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getBool(_kPushBannerDismissedKey) ?? false;
    } catch (_) {}
  }

  Future<void> dismiss() async {
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPushBannerDismissedKey, true);
    } catch (_) {}
  }
}

final pushBannerDismissedProvider =
    StateNotifierProvider<PushBannerDismissedNotifier, bool>((ref) {
  return PushBannerDismissedNotifier();
});

class PushController extends AsyncNotifier<WebPushBrowserState> {
  @override
  Future<WebPushBrowserState> build() async {
    final user = ref.watch(authStateProvider).valueOrNull;
    final browserState = await WebPushBridge.getState();

    // Se o navegador já possui permissão + subscription ativa, mantém sincronizado
    // silenciosamente (sem abrir prompt!) com os dados atuais do médium no Supabase.
    if (user != null && browserState.isEnabled) {
      Future.microtask(_syncExistingSubscriptionQuietly);
    }

    return browserState;
  }

  Future<void> _syncExistingSubscriptionQuietly() async {
    try {
      final sub = await WebPushBridge.subscribe(PushConfig.vapidPublicKey);
      if (!sub.ok ||
          sub.endpoint == null ||
          sub.p256dh == null ||
          sub.auth == null) {
        return;
      }
      final member = ref.read(memberBundleProvider).valueOrNull;
      await ref.read(notificationsDataSourceProvider).upsertSubscription(
            endpoint: sub.endpoint!,
            p256dh: sub.p256dh!,
            auth: sub.auth!,
            platform: sub.platform,
            userAgent: sub.userAgent,
            numeroCadastro: member?.profile.numeroCadastro,
            nucleo: member?.profile.nucleo,
          );
    } catch (_) {}
  }

  Future<void> refreshState() async {
    state = AsyncData(await WebPushBridge.getState());
  }

  /// Ativa Web Push no navegador/PWA atual e salva a inscrição no Supabase.
  /// Retorna `null` em caso de sucesso ou uma mensagem de erro amigável.
  Future<String?> enablePush() async {
    final prev = state.valueOrNull ?? const WebPushBrowserState.unsupported();
    state = const AsyncLoading();

    try {
      var sub = await WebPushBridge.subscribe(PushConfig.vapidPublicKey);
      if (!sub.ok ||
          sub.endpoint == null ||
          sub.p256dh == null ||
          sub.auth == null) {
        final nextState = await WebPushBridge.getState();
        state = AsyncData(nextState);
        return sub.error ?? 'Não foi possível ativar as notificações.';
      }

      final member = ref.read(memberBundleProvider).valueOrNull;
      final ds = ref.read(notificationsDataSourceProvider);

      try {
        await ds.upsertSubscription(
          endpoint: sub.endpoint!,
          p256dh: sub.p256dh!,
          auth: sub.auth!,
          platform: sub.platform,
          userAgent: sub.userAgent,
          numeroCadastro: member?.profile.numeroCadastro,
          nucleo: member?.profile.nucleo,
        );
      } catch (_) {
        // Caso o endpoint pertença a outra conta que usou este mesmo navegador,
        // gera uma nova subscription limpa e tenta novamente.
        await WebPushBridge.unsubscribe();
        sub = await WebPushBridge.subscribe(PushConfig.vapidPublicKey);
        if (!sub.ok ||
            sub.endpoint == null ||
            sub.p256dh == null ||
            sub.auth == null) {
          rethrow;
        }
        await ds.upsertSubscription(
          endpoint: sub.endpoint!,
          p256dh: sub.p256dh!,
          auth: sub.auth!,
          platform: sub.platform,
          userAgent: sub.userAgent,
          numeroCadastro: member?.profile.numeroCadastro,
          nucleo: member?.profile.nucleo,
        );
      }

      final refreshed = await WebPushBridge.getState();
      state = AsyncData(refreshed);
      ref.invalidate(pushAdminStatsProvider);
      return null;
    } catch (e) {
      state = AsyncData(await WebPushBridge.getState().catchError((_) => prev));
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg.contains('app_push_subscriptions')) {
        return 'Permissão concedida no aparelho, mas falta executar o SQL `supabase/push_notifications.sql` no Supabase.';
      }
      return 'Não foi possível salvar a inscrição de notificações: $msg';
    }
  }

  /// Desativa Web Push neste aparelho e remove a inscrição do Supabase.
  Future<String?> disablePush() async {
    final prev = state.valueOrNull ?? const WebPushBrowserState.unsupported();
    state = const AsyncLoading();

    try {
      final endpoint = await WebPushBridge.unsubscribe() ?? prev.endpoint;
      if (endpoint != null && endpoint.isNotEmpty) {
        try {
          await ref
              .read(notificationsDataSourceProvider)
              .deleteSubscriptionByEndpoint(endpoint);
        } catch (_) {}
      }
      final refreshed = await WebPushBridge.getState();
      state = AsyncData(refreshed);
      ref.invalidate(pushAdminStatsProvider);
      return null;
    } catch (e) {
      state = AsyncData(prev);
      return 'Erro ao desativar notificações: ${e.toString().replaceFirst('Exception: ', '')}';
    }
  }

  Future<String?> sendLocalTestNotification() {
    return WebPushBridge.showLocalNotification(
      title: 'A Centelha Divina',
      body: 'Notificações ativadas com sucesso neste aparelho! Axé!',
      route: '/notifications',
    );
  }

  Future<PushDispatchResult> sendServerSelfTestPush() async {
    final result = await ref
        .read(notificationsDataSourceProvider)
        .sendPushNotification(
          title: 'Teste de Push • A Centelha Divina',
          body:
              'Seu aparelho está recebendo notificações push do servidor normalmente.',
          route: '/notifications',
          category: 'geral',
          targetType: 'self_test',
        );
    ref.invalidate(appNotificationsListProvider);
    return result;
  }

  Future<PushDispatchResult> sendAdminBroadcast({
    required String title,
    required String body,
    required String category,
    required String targetType,
    String? targetValue,
    String route = '/notifications',
  }) async {
    final result = await ref
        .read(notificationsDataSourceProvider)
        .sendPushNotification(
          title: title,
          body: body,
          route: route,
          category: category,
          targetType: targetType,
          targetValue: targetValue,
        );
    ref.invalidate(appNotificationsListProvider);
    ref.invalidate(pushAdminStatsProvider);
    return result;
  }
}

final pushControllerProvider =
    AsyncNotifierProvider<PushController, WebPushBrowserState>(
  PushController.new,
);
