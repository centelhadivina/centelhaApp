import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/push_config.dart';
import '../../domain/entities/push_models.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<void> upsertSubscription({
    required String endpoint,
    required String p256dh,
    required String auth,
    required String platform,
    String? userAgent,
    String? numeroCadastro,
    String? nucleo,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final cleanCadastro = (numeroCadastro ?? '').trim();
    final cleanNucleo = (nucleo ?? '').trim();

    await _client.from('app_push_subscriptions').upsert(
      {
        'user_id': user.id,
        'numero_cadastro': cleanCadastro.isEmpty ? null : cleanCadastro,
        'nucleo': cleanNucleo.isEmpty ? null : cleanNucleo,
        'endpoint': endpoint,
        'p256dh': p256dh,
        'auth': auth,
        'platform': platform,
        'user_agent': userAgent,
        'active': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'endpoint',
    );
  }

  Future<void> deleteSubscriptionByEndpoint(String endpoint) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client
        .from('app_push_subscriptions')
        .delete()
        .eq('user_id', user.id)
        .eq('endpoint', endpoint);
  }

  Future<List<AppNotificationItem>> fetchNotifications() async {
    try {
      final rows = await _client
          .from('app_notifications')
          .select(
            'id, title, body, route, category, target_type, target_value, sent_count, created_at',
          )
          .order('created_at', ascending: false)
          .limit(40);

      return rows
          .map((row) => AppNotificationItem.fromMap(row))
          .toList(growable: false);
    } on PostgrestException catch (e) {
      // Se a tabela ainda não foi criada no Supabase, retorna lista vazia
      if (e.code == '42P01' || e.code == 'PGRST205') {
        return const [];
      }
      rethrow;
    }
  }

  Future<bool> checkIsPushAdmin() async {
    try {
      final result = await _client.rpc('is_push_admin');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<PushAdminStats?> fetchAdminStats() async {
    try {
      final result = await _client.rpc('app_push_stats');
      if (result is Map<String, dynamic>) {
        return PushAdminStats.fromMap(result);
      }
      if (result is Map) {
        return PushAdminStats.fromMap(Map<String, dynamic>.from(result));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<PushDispatchResult> sendPushNotification({
    required String title,
    required String body,
    String route = '/notifications',
    String category = 'aviso',
    String targetType = 'all',
    String? targetValue,
  }) async {
    final response = await _client.functions.invoke(
      PushConfig.sendPushFunctionName,
      body: {
        'title': title.trim(),
        'body': body.trim(),
        'route': route.trim().isEmpty ? '/notifications' : route.trim(),
        'category': category,
        'target_type': targetType,
        if (targetValue != null && targetValue.trim().isNotEmpty)
          'target_value': targetValue.trim(),
      },
    );

    final data = response.data;
    if (response.status >= 400) {
      final errMsg = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Erro HTTP ${response.status} ao enviar notificação.';
      throw Exception(errMsg);
    }

    if (data is Map<String, dynamic>) {
      if (data['error'] != null) {
        throw Exception(data['error'].toString());
      }
      return PushDispatchResult.fromMap(data);
    }
    if (data is Map) {
      return PushDispatchResult.fromMap(Map<String, dynamic>.from(data));
    }

    return const PushDispatchResult(
      totalTargets: 0,
      sentCount: 0,
      failedCount: 0,
      cleanedStale: 0,
    );
  }
}
