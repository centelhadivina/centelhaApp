-- =============================================================================
-- Separação de acesso: App Centelha x Sistema Cláudia
-- =============================================================================
-- Regra:
-- 1) Quem tem login na Cláudia (`usuarios_sistema` ativo) consegue acessar seus
--    próprios dados no App normalmente.
-- 2) Quem cria login pelo App fica apenas em `auth.users` + `public.app_usuarios`
--    e NÃO entra em `usuarios_sistema`, portanto NÃO acessa a Cláudia.
-- =============================================================================

-- =============================================================================
-- 0. RPC segura para busca de CPF na tela "Criar Usuário" (antes do login)
--    Mantém a tabela `cadastro` protegida contra leitura anônima direta,
--    retornando apenas os dados mínimos para confirmar o cadastro.
-- =============================================================================
CREATE OR REPLACE FUNCTION public.buscar_membro_por_cpf(p_cpf text)
RETURNS TABLE (
  cadastro_id uuid,
  numero_cadastro text,
  nome text,
  nucleo text,
  email text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_digits text := regexp_replace(COALESCE(p_cpf, ''), '\D', '', 'g');
  v_trimmed text := ltrim(v_digits, '0');
BEGIN
  IF length(v_digits) <> 11 THEN
    RETURN;
  END IF;

  -- 1. Busca principal na tabela `public.cadastro`
  RETURN QUERY
  SELECT
    c.id AS cadastro_id,
    btrim(COALESCE(c."CADASTRO", '')) AS numero_cadastro,
    btrim(COALESCE(c."NOME", '')) AS nome,
    NULLIF(btrim(COALESCE(c."NUCLEO", '')), '') AS nucleo,
    NULLIF(btrim(COALESCE(c."E-MAIL", '')), '') AS email
  FROM public.cadastro c
  WHERE regexp_replace(COALESCE(c."CPF", ''), '\D', '', 'g') = v_digits
     OR (
       v_trimmed <> ''
       AND ltrim(regexp_replace(COALESCE(c."CPF", ''), '\D', '', 'g'), '0') = v_trimmed
     )
  LIMIT 1;

  IF FOUND THEN
    RETURN;
  END IF;

  -- 2. Fallback na tabela `public.usuarios`
  RETURN QUERY
  SELECT
    u.id AS cadastro_id,
    btrim(COALESCE(u.numero_cadastro::text, '')) AS numero_cadastro,
    btrim(COALESCE(u.nome::text, '')) AS nome,
    NULLIF(btrim(COALESCE(u.nucleo_pertence::text, '')), '') AS nucleo,
    NULLIF(btrim(COALESCE(u.email::text, '')), '') AS email
  FROM public.usuarios u
  WHERE regexp_replace(COALESCE(u.cpf::text, ''), '\D', '', 'g') = v_digits
     OR (
       v_trimmed <> ''
       AND ltrim(regexp_replace(COALESCE(u.cpf::text, ''), '\D', '', 'g'), '0') = v_trimmed
     )
  LIMIT 1;
END;
$$;

REVOKE ALL ON FUNCTION public.buscar_membro_por_cpf(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.buscar_membro_por_cpf(text) TO anon, authenticated;

-- =============================================================================
-- 1. Tabela dedicada de vínculo do App (completamente isolada da Cláudia)
CREATE TABLE IF NOT EXISTS public.app_usuarios (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  cadastro_id uuid REFERENCES public.cadastro(id) ON DELETE SET NULL,
  numero_cadastro text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.app_usuarios ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "app_usuarios_select_own" ON public.app_usuarios;
CREATE POLICY "app_usuarios_select_own"
ON public.app_usuarios
FOR SELECT
TO authenticated
USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "app_usuarios_insert_own" ON public.app_usuarios;
CREATE POLICY "app_usuarios_insert_own"
ON public.app_usuarios
FOR INSERT
TO authenticated
WITH CHECK (
  (SELECT auth.uid()) = user_id
  AND EXISTS (
    SELECT 1
    FROM public.cadastro c
    WHERE c."CADASTRO" = numero_cadastro
      AND lower(c."E-MAIL") = lower(auth.jwt() ->> 'email')
  )
);

-- Sem política de UPDATE para `authenticated` em `app_usuarios`:
-- impede que um usuário altere seu próprio `numero_cadastro` para acessar
-- advertências ou consultas de outro membro (proteção contra IDOR/BOLA).
DROP POLICY IF EXISTS "app_usuarios_update_own" ON public.app_usuarios;

-- 2. Função auxiliar para o App resolver o número de cadastro do próprio usuário
--    SEM alterar `get_user_nivel_permissao()` nem `get_user_numero_cadastro()`
--    (que continuam exclusivos da Cláudia via `usuarios_sistema`).
CREATE OR REPLACE FUNCTION public.get_my_numero_cadastro()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT COALESCE(
    -- Prioridade 1: usuário com login direto na Cláudia
    (SELECT us.numero_cadastro::text
     FROM public.usuarios_sistema us
     WHERE lower(us.email) = lower(auth.jwt() ->> 'email')
       AND COALESCE(us.ativo, false)
     LIMIT 1),
    -- Prioridade 2: usuário cadastrado pelo App
    (SELECT au.numero_cadastro::text
     FROM public.app_usuarios au
     WHERE au.user_id = (SELECT auth.uid())
     LIMIT 1),
    -- Prioridade 3: e-mail do usuário autenticado presente na tabela cadastro
    (SELECT c."CADASTRO"::text
     FROM public.cadastro c
     WHERE lower(c."E-MAIL") = lower(auth.jwt() ->> 'email')
     LIMIT 1)
  );
$$;

REVOKE ALL ON FUNCTION public.get_my_numero_cadastro() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_numero_cadastro() TO authenticated;

-- 3. Permitir que o próprio médium (seja login Cláudia ou login App) leia
--    SUAS próprias advertências e consultas no App, sem ver dados de terceiros.
DROP POLICY IF EXISTS "advertencias_ler_proprias_app" ON public.advertencias;
CREATE POLICY "advertencias_ler_proprias_app"
ON public.advertencias
FOR SELECT
TO authenticated
USING (cadastro = public.get_my_numero_cadastro());

DROP POLICY IF EXISTS "consultas_select_proprias_app" ON public.consultas;
CREATE POLICY "consultas_select_proprias_app"
ON public.consultas
FOR SELECT
TO authenticated
USING (cadastro_consulente::text = public.get_my_numero_cadastro());

-- 4. Blindagem extra na RPC `claudia_registrar_uso_assistente`:
--    exige que o usuário exista e esteja ativo em `usuarios_sistema` (nível 1..4),
--    impedindo que contas criadas só pelo App acionem a assistente Cláudia.
CREATE OR REPLACE FUNCTION public.claudia_registrar_uso_assistente()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_email text := auth.jwt() ->> 'email';
  v_nivel integer;
  v_usos integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT us.nivel_permissao
  INTO v_nivel
  FROM public.usuarios_sistema AS us
  WHERE lower(us.email) = lower(v_email)
    AND COALESCE(us.ativo, false)
  LIMIT 1;

  IF v_nivel IS NULL OR v_nivel NOT BETWEEN 1 AND 4 THEN
    RAISE EXCEPTION 'User is not authorized for Claudia' USING ERRCODE = '42501';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_user_id::text, 0)
  );

  SELECT count(*)::integer
  INTO v_usos
  FROM public.claudia_assistant_usage
  WHERE user_id = v_user_id
    AND created_at > now() - interval '15 minutes';

  IF v_usos >= 30 THEN
    RETURN false;
  END IF;

  INSERT INTO public.claudia_assistant_usage(user_id) VALUES (v_user_id);
  DELETE FROM public.claudia_assistant_usage
  WHERE user_id = v_user_id
    AND created_at < now() - interval '2 days';

  RETURN true;
END;
$function$;
