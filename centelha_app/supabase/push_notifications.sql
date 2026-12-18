-- =============================================================================
-- Notificações Web Push (PWA Android, iOS 16.4+ e Desktop) — App A Centelha Divina
-- =============================================================================
-- Pré-requisito: já ter executado `supabase/app_access_policies.sql`
-- (fornece a função `public.get_my_numero_cadastro()`).
-- =============================================================================

-- 0. Flag de habilitação de envio de push por usuário na Cláudia
--    Por padrão `false`: apenas admins (nivel_permissao = 4) podem enviar,
--    ou usuários que um admin habilitar explicitamente (`enviar_push = true`).
ALTER TABLE public.usuarios_sistema
  ADD COLUMN IF NOT EXISTS enviar_push boolean NOT NULL DEFAULT false;

-- 1. Helper: verifica se o usuário autenticado é admin (nível 4) ou foi
--    habilitado na Cláudia (`enviar_push = true`) para disparar push.
CREATE OR REPLACE FUNCTION public.is_push_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT (SELECT auth.uid()) IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.usuarios_sistema us
      WHERE lower(us.email) = lower(auth.jwt() ->> 'email')
        AND COALESCE(us.ativo, false)
        AND (
          us.nivel_permissao = 4
          OR COALESCE(us.enviar_push, false) = true
        )
    );
$$;

REVOKE ALL ON FUNCTION public.is_push_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_push_admin() TO authenticated;

-- 2. Helper: resolve o núcleo do usuário autenticado (CCU / CPO)
CREATE OR REPLACE FUNCTION public.get_my_nucleo()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  WITH my_cad AS (
    SELECT public.get_my_numero_cadastro() AS numero
  )
  SELECT COALESCE(
    (SELECT mh.nucleo::text
     FROM public.membros_historico mh, my_cad
     WHERE my_cad.numero IS NOT NULL
       AND mh.cadastro = my_cad.numero
       AND mh.nucleo IS NOT NULL
     ORDER BY mh.updated_at DESC NULLS LAST
     LIMIT 1),
    (SELECT c."NUCLEO"::text
     FROM public.cadastro c, my_cad
     WHERE my_cad.numero IS NOT NULL
       AND c."CADASTRO" = my_cad.numero
       AND c."NUCLEO" IS NOT NULL
     LIMIT 1),
    (SELECT u.nucleo_pertence::text
     FROM public.usuarios u, my_cad
     WHERE my_cad.numero IS NOT NULL
       AND u.numero_cadastro = my_cad.numero
       AND u.nucleo_pertence IS NOT NULL
     LIMIT 1)
  );
$$;

REVOKE ALL ON FUNCTION public.get_my_nucleo() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_nucleo() TO authenticated;

-- 3. Tabela de inscrições Web Push (um usuário pode ter vários dispositivos:
--    celular Android/iOS, tablet, computador)
CREATE TABLE IF NOT EXISTS public.app_push_subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  numero_cadastro text,
  nucleo text,
  endpoint text NOT NULL UNIQUE,
  p256dh text NOT NULL,
  auth text NOT NULL,
  platform text NOT NULL DEFAULT 'web'
    CHECK (platform IN ('ios_pwa', 'android_pwa', 'android_web', 'desktop_web', 'web')),
  user_agent text,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_app_push_subscriptions_user_id
  ON public.app_push_subscriptions (user_id);

CREATE INDEX IF NOT EXISTS idx_app_push_subscriptions_active_cadastro
  ON public.app_push_subscriptions (numero_cadastro)
  WHERE active = true;

CREATE INDEX IF NOT EXISTS idx_app_push_subscriptions_active_nucleo
  ON public.app_push_subscriptions (upper(nucleo))
  WHERE active = true;

ALTER TABLE public.app_push_subscriptions ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.app_push_subscriptions FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.app_push_subscriptions TO authenticated;

DROP POLICY IF EXISTS "app_push_sub_select_own" ON public.app_push_subscriptions;
CREATE POLICY "app_push_sub_select_own"
ON public.app_push_subscriptions
FOR SELECT
TO authenticated
USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "app_push_sub_insert_own" ON public.app_push_subscriptions;
CREATE POLICY "app_push_sub_insert_own"
ON public.app_push_subscriptions
FOR INSERT
TO authenticated
WITH CHECK (
  (SELECT auth.uid()) = user_id
  AND (
    numero_cadastro IS NULL
    OR numero_cadastro = ''
    OR numero_cadastro = public.get_my_numero_cadastro()
  )
);

DROP POLICY IF EXISTS "app_push_sub_update_own" ON public.app_push_subscriptions;
CREATE POLICY "app_push_sub_update_own"
ON public.app_push_subscriptions
FOR UPDATE
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK (
  (SELECT auth.uid()) = user_id
  AND (
    numero_cadastro IS NULL
    OR numero_cadastro = ''
    OR numero_cadastro = public.get_my_numero_cadastro()
  )
);

DROP POLICY IF EXISTS "app_push_sub_delete_own" ON public.app_push_subscriptions;
CREATE POLICY "app_push_sub_delete_own"
ON public.app_push_subscriptions
FOR DELETE
TO authenticated
USING ((SELECT auth.uid()) = user_id);

-- 4. Tabela de histórico de notificações enviadas pela Casa
CREATE TABLE IF NOT EXISTS public.app_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  body text NOT NULL,
  route text NOT NULL DEFAULT '/notifications',
  category text NOT NULL DEFAULT 'aviso'
    CHECK (category IN ('aviso', 'festa', 'curso', 'advertencia', 'geral')),
  target_type text NOT NULL DEFAULT 'all'
    CHECK (target_type IN ('all', 'nucleo', 'cadastro', 'self_test')),
  target_value text,
  sent_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  sent_count integer NOT NULL DEFAULT 0,
  failed_count integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_app_notifications_created_at
  ON public.app_notifications (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_app_notifications_target
  ON public.app_notifications (target_type, target_value);

ALTER TABLE public.app_notifications ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.app_notifications FROM anon;
GRANT SELECT ON TABLE public.app_notifications TO authenticated;

DROP POLICY IF EXISTS "app_notifications_select_visible" ON public.app_notifications;
CREATE POLICY "app_notifications_select_visible"
ON public.app_notifications
FOR SELECT
TO authenticated
USING (
  target_type = 'all'
  OR (
    target_type = 'cadastro'
    AND target_value = public.get_my_numero_cadastro()
  )
  OR (
    target_type = 'nucleo'
    AND upper(COALESCE(target_value, '')) = upper(COALESCE(public.get_my_nucleo(), ''))
    AND COALESCE(public.get_my_nucleo(), '') <> ''
  )
  OR (
    target_type = 'self_test'
    AND target_value = (SELECT auth.uid())::text
  )
  OR public.is_push_admin()
);

-- 5. RPC segura para admins consultarem estatísticas de dispositivos inscritos
CREATE OR REPLACE FUNCTION public.app_push_stats()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total integer;
  v_ios integer;
  v_android integer;
  v_desktop integer;
BEGIN
  IF NOT public.is_push_admin() THEN
    RAISE EXCEPTION 'Acesso restrito a administradores' USING ERRCODE = '42501';
  END IF;

  SELECT
    count(*)::integer,
    count(*) FILTER (WHERE platform = 'ios_pwa')::integer,
    count(*) FILTER (WHERE platform IN ('android_pwa', 'android_web'))::integer,
    count(*) FILTER (WHERE platform IN ('desktop_web', 'web'))::integer
  INTO v_total, v_ios, v_android, v_desktop
  FROM public.app_push_subscriptions
  WHERE active = true;

  RETURN jsonb_build_object(
    'total_devices', COALESCE(v_total, 0),
    'ios_pwa', COALESCE(v_ios, 0),
    'android', COALESCE(v_android, 0),
    'desktop', COALESCE(v_desktop, 0)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.app_push_stats() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_push_stats() TO authenticated;
