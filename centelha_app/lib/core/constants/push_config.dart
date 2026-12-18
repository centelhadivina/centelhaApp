class PushConfig {
  const PushConfig._();

  /// Chave pública VAPID (ECDSA P-256 uncompressed, Base64URL).
  /// A chave privada correspondente NUNCA deve ficar no app — apenas nos Secrets
  /// da Edge Function `send-push-notification` no Supabase.
  static const String vapidPublicKey = String.fromEnvironment(
    'VAPID_PUBLIC_KEY',
    defaultValue:
        'BOCif_emN0R_yqS45UL9eXJLChId_08KvPtr89Msf4NIjBO8rb99rmoOJW_9WaVXWlxdv1QsI6S744_W9niSXaY',
  );

  static const String sendPushFunctionName = 'send-push-notification';
}
