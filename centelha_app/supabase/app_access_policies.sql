-- =============================================================================
-- Políticas completas de acesso: App Centelha x Sistema Cláudia
-- =============================================================================
-- Regras garantidas:
-- 1) Quem tem login na Cláudia (`usuarios_sistema` ativo) acessa seus próprios
--    dados no App normalmente (e mantém acesso total conforme seu nível na Cláudia).
-- 2) Quem cria login pelo App fica apenas em `auth.users` + `public.app_usuarios`,
--    NÃO entra em `usuarios_sistema` e NÃO consegue acessar a Cláudia.
-- 3) Corrige referências antigas de `cadastro_old`, restaura políticas de
--    `membros_historico` e libera leitura/edição segura do PRÓPRIO registro
--    em `cadastro`, `membros_historico`, `batismos`, `jogos_orixa`,
--    `advertencias` e `consultas`.
-- =============================================================================

-- 0. Função utilitária para normalizar nº de cadastro (ignora espaços e zeros à esquerda)
CREATE OR REPLACE FUNCTION public.normalizar_cadastro(p_valor text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN NULLIF(regexp_replace(COALESCE(p_valor, ''), '[^0-9]', '', 'g'), '') IS NULL
      THEN NULL
    ELSE COALESCE(
      NULLIF(ltrim(regexp_replace(COALESCE(p_valor, ''), '[^0-9]', '', 'g'), '0'), ''),
      '0'
    )
  END;
$$;

-- 1. RPC segura para busca de CPF na tela "Criar Usuário" (antes do login)
--    Retorna também o `status` atual para permitir cadastro apenas de
--    MEMBRO ATIVO e ESTAGIÁRIO.
DROP FUNCTION IF EXISTS public.buscar_membro_por_cpf(text);
CREATE OR REPLACE FUNCTION public.buscar_membro_por_cpf(p_cpf text)
RETURNS TABLE (
  cadastro_id uuid,
  numero_cadastro text,
  nome text,
  nucleo text,
  email text,
  status text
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

  -- Busca na tabela `public.cadastro` ATUAL + status em `membros_historico`/`usuarios`
  RETURN QUERY
  SELECT
    c.id AS cadastro_id,
    btrim(COALESCE(c."CADASTRO", '')) AS numero_cadastro,
    btrim(COALESCE(c."NOME", '')) AS nome,
    NULLIF(btrim(COALESCE(c."NUCLEO", '')), '') AS nucleo,
    NULLIF(btrim(COALESCE(c."E-MAIL", '')), '') AS email,
    COALESCE(
      (SELECT NULLIF(btrim(mh.status::text), '')
       FROM public.membros_historico mh
       WHERE public.normalizar_cadastro(mh.cadastro::text) = public.normalizar_cadastro(c."CADASTRO")
       ORDER BY mh.updated_at DESC NULLS LAST
       LIMIT 1),
      (SELECT NULLIF(btrim(u.status_atual::text), '')
       FROM public.usuarios u
       WHERE public.normalizar_cadastro(u.numero_cadastro::text) = public.normalizar_cadastro(c."CADASTRO")
       LIMIT 1)
    ) AS status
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

  -- Fallback na tabela `public.usuarios`
  RETURN QUERY
  SELECT
    u.id AS cadastro_id,
    btrim(COALESCE(u.numero_cadastro::text, '')) AS numero_cadastro,
    btrim(COALESCE(u.nome::text, '')) AS nome,
    NULLIF(btrim(COALESCE(u.nucleo_pertence::text, '')), '') AS nucleo,
    NULLIF(btrim(COALESCE(u.email::text, '')), '') AS email,
    COALESCE(
      (SELECT NULLIF(btrim(mh.status::text), '')
       FROM public.membros_historico mh
       WHERE public.normalizar_cadastro(mh.cadastro::text) = public.normalizar_cadastro(u.numero_cadastro::text)
       ORDER BY mh.updated_at DESC NULLS LAST
       LIMIT 1),
      NULLIF(btrim(u.status_atual::text), '')
    ) AS status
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

-- 1.5 RPC para validar no login se o membro autenticado é MEMBRO ATIVO ou ESTAGIÁRIO
CREATE OR REPLACE FUNCTION public.verificar_status_acesso_app()
RETURNS TABLE (
  permitido boolean,
  status text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_norm_cad text;
  v_status text;
  v_norm_status text;
  v_ok boolean := false;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_norm_cad := public.normalizar_cadastro(public.get_my_numero_cadastro());
  IF v_norm_cad IS NULL THEN
    RETURN QUERY SELECT false, NULL::text;
    RETURN;
  END IF;

  SELECT COALESCE(
    (SELECT NULLIF(btrim(mh.status::text), '')
     FROM public.membros_historico mh
     WHERE public.normalizar_cadastro(mh.cadastro::text) = v_norm_cad
     ORDER BY mh.updated_at DESC NULLS LAST
     LIMIT 1),
    (SELECT NULLIF(btrim(u.status_atual::text), '')
     FROM public.usuarios u
     WHERE public.normalizar_cadastro(u.numero_cadastro::text) = v_norm_cad
     LIMIT 1)
  ) INTO v_status;

  v_norm_status := translate(
    upper(btrim(COALESCE(v_status, ''))),
    'ÁÀÃÂÉÊÍÓÔÕÚÇ',
    'AAAAEEIOOOUC'
  );

  IF v_norm_status <> ''
     AND v_norm_status NOT LIKE '%DESLIG%'
     AND v_norm_status NOT LIKE '%DESIST%'
     AND v_norm_status NOT LIKE '%INATIV%'
     AND v_norm_status NOT LIKE '%AFASTAD%'
     AND v_norm_status NOT LIKE '%EXCLU%'
     AND (
       v_norm_status = 'MEMBRO ATIVO'
       OR v_norm_status = 'ATIVO'
       OR v_norm_status LIKE '%ESTAGI%'
     ) THEN
    v_ok := true;
  END IF;

  RETURN QUERY SELECT v_ok, v_status;
END;
$$;

REVOKE ALL ON FUNCTION public.verificar_status_acesso_app() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.verificar_status_acesso_app() TO authenticated;

-- 2. Tabela dedicada de vínculo do App (corrige FK antiga de `cadastro_old`)
CREATE TABLE IF NOT EXISTS public.app_usuarios (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  cadastro_id uuid,
  numero_cadastro text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Remove eventual FK antiga que ficou presa em `cadastro_old`
ALTER TABLE public.app_usuarios
  DROP CONSTRAINT IF EXISTS app_usuarios_cadastro_id_fkey;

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
    WHERE public.normalizar_cadastro(c."CADASTRO") = public.normalizar_cadastro(numero_cadastro)
      AND lower(COALESCE(c."E-MAIL", '')) = lower(auth.jwt() ->> 'email')
  )
);

-- Sem UPDATE em `app_usuarios` para evitar reatribuição de cadastro (anti-IDOR)
DROP POLICY IF EXISTS "app_usuarios_update_own" ON public.app_usuarios;

-- 3. RPC segura para vincular o usuário autenticado do App ao seu CPF
--    (funciona mesmo quando o e-mail precisou ser confirmado antes do 1º login
--    ou quando `cadastro."E-MAIL"` ainda estava vazio no banco)
CREATE OR REPLACE FUNCTION public.vincular_usuario_app(p_cpf text)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_email text := lower(btrim(COALESCE(auth.jwt() ->> 'email', '')));
  v_digits text := regexp_replace(COALESCE(p_cpf, ''), '\D', '', 'g');
  v_trimmed text := ltrim(v_digits, '0');
  v_existing text;
  v_cad_id uuid;
  v_num_cad text;
  v_cad_email text;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Se já existe vínculo para este usuário, apenas retorna
  SELECT au.numero_cadastro
  INTO v_existing
  FROM public.app_usuarios au
  WHERE au.user_id = v_uid
  LIMIT 1;

  IF v_existing IS NOT NULL THEN
    RETURN v_existing;
  END IF;

  IF length(v_digits) <> 11 THEN
    RETURN NULL;
  END IF;

  -- Localiza o cadastro atual pelo CPF
  SELECT c.id, btrim(COALESCE(c."CADASTRO", '')), lower(btrim(COALESCE(c."E-MAIL", '')))
  INTO v_cad_id, v_num_cad, v_cad_email
  FROM public.cadastro c
  WHERE regexp_replace(COALESCE(c."CPF", ''), '\D', '', 'g') = v_digits
     OR (
       v_trimmed <> ''
       AND ltrim(regexp_replace(COALESCE(c."CPF", ''), '\D', '', 'g'), '0') = v_trimmed
     )
  LIMIT 1;

  IF v_num_cad IS NULL OR v_num_cad = '' THEN
    RETURN NULL;
  END IF;

  -- Impede vincular um cadastro já vinculado a outro usuário do app
  IF EXISTS (
    SELECT 1
    FROM public.app_usuarios au
    WHERE public.normalizar_cadastro(au.numero_cadastro) = public.normalizar_cadastro(v_num_cad)
      AND au.user_id <> v_uid
  ) THEN
    RAISE EXCEPTION 'Este cadastro já está vinculado a outra conta.' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.app_usuarios (user_id, cadastro_id, numero_cadastro)
  VALUES (v_uid, v_cad_id, v_num_cad)
  ON CONFLICT (user_id) DO NOTHING;

  -- Preenche o e-mail em `cadastro` se ainda estiver vazio
  IF v_email <> '' AND (v_cad_email IS NULL OR v_cad_email = '') THEN
    UPDATE public.cadastro
    SET "E-MAIL" = v_email
    WHERE id = v_cad_id;
  END IF;

  RETURN v_num_cad;
END;
$$;

REVOKE ALL ON FUNCTION public.vincular_usuario_app(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.vincular_usuario_app(text) TO authenticated;

-- 4. Função auxiliar que resolve o número de cadastro do usuário autenticado
--    (Cláudia OU App) apontando para a `public.cadastro` ATUAL.
--    NÃO altera `get_user_nivel_permissao()` nem `get_user_numero_cadastro()`.
CREATE OR REPLACE FUNCTION public.get_my_numero_cadastro()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT COALESCE(
    -- Prioridade 1: login direto na Cláudia (`usuarios_sistema` ativo)
    (SELECT btrim(us.numero_cadastro::text)
     FROM public.usuarios_sistema us
     WHERE lower(btrim(us.email)) = lower(btrim(auth.jwt() ->> 'email'))
       AND COALESCE(us.ativo, false)
     LIMIT 1),
    -- Prioridade 2: vínculo dedicado do App (`app_usuarios`)
    (SELECT btrim(au.numero_cadastro::text)
     FROM public.app_usuarios au
     WHERE au.user_id = (SELECT auth.uid())
     LIMIT 1),
    -- Prioridade 3: e-mail do usuário autenticado batendo com `public.cadastro` atual
    (SELECT btrim(c."CADASTRO"::text)
     FROM public.cadastro c
     WHERE lower(btrim(COALESCE(c."E-MAIL", ''))) = lower(btrim(auth.jwt() ->> 'email'))
     LIMIT 1)
  );
$$;

REVOKE ALL ON FUNCTION public.get_my_numero_cadastro() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_numero_cadastro() TO authenticated;

-- 5. Políticas RLS para o próprio médium (Cláudia ou App) em `cadastro`
DROP POLICY IF EXISTS "cadastro_select_proprio_app" ON public.cadastro;
CREATE POLICY "cadastro_select_proprio_app"
ON public.cadastro
FOR SELECT
TO authenticated
USING (
  public.normalizar_cadastro("CADASTRO") IS NOT NULL
  AND public.normalizar_cadastro("CADASTRO") = public.normalizar_cadastro(public.get_my_numero_cadastro())
);

DROP POLICY IF EXISTS "cadastro_update_proprio_app" ON public.cadastro;
CREATE POLICY "cadastro_update_proprio_app"
ON public.cadastro
FOR UPDATE
TO authenticated
USING (
  public.get_user_nivel_permissao() >= 2
  OR (
    public.normalizar_cadastro("CADASTRO") IS NOT NULL
    AND public.normalizar_cadastro("CADASTRO") = public.normalizar_cadastro(public.get_my_numero_cadastro())
  )
)
WITH CHECK (
  public.get_user_nivel_permissao() >= 2
  OR (
    public.normalizar_cadastro("CADASTRO") IS NOT NULL
    AND public.normalizar_cadastro("CADASTRO") = public.normalizar_cadastro(public.get_my_numero_cadastro())
  )
);

-- 6. Políticas RLS em `membros_historico` (estava sem políticas!)
--    Permite: equipe Cláudia (nível >= 2) + próprio médium (Cláudia ou App)
DROP POLICY IF EXISTS "membros_historico_select_app_e_claudia" ON public.membros_historico;
CREATE POLICY "membros_historico_select_app_e_claudia"
ON public.membros_historico
FOR SELECT
TO authenticated
USING (
  public.get_user_nivel_permissao() >= 2
  OR (
    public.normalizar_cadastro(cadastro::text) IS NOT NULL
    AND public.normalizar_cadastro(cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
  )
);

DROP POLICY IF EXISTS "membros_historico_update_app_e_claudia" ON public.membros_historico;
CREATE POLICY "membros_historico_update_app_e_claudia"
ON public.membros_historico
FOR UPDATE
TO authenticated
USING (
  public.get_user_nivel_permissao() >= 2
  OR (
    public.normalizar_cadastro(cadastro::text) IS NOT NULL
    AND public.normalizar_cadastro(cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
  )
)
WITH CHECK (
  public.get_user_nivel_permissao() >= 2
  OR (
    public.normalizar_cadastro(cadastro::text) IS NOT NULL
    AND public.normalizar_cadastro(cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
  )
);

DROP POLICY IF EXISTS "membros_historico_insert_claudia" ON public.membros_historico;
CREATE POLICY "membros_historico_insert_claudia"
ON public.membros_historico
FOR INSERT
TO authenticated
WITH CHECK (public.get_user_nivel_permissao() >= 2);

DROP POLICY IF EXISTS "membros_historico_delete_claudia" ON public.membros_historico;
CREATE POLICY "membros_historico_delete_claudia"
ON public.membros_historico
FOR DELETE
TO authenticated
USING (public.get_user_nivel_permissao() >= 3);

-- 7. Políticas SELECT do próprio médium em `batismos`, `jogos_orixa`, `advertencias` e `consultas`
DROP POLICY IF EXISTS "batismos_select_proprio_app" ON public.batismos;
CREATE POLICY "batismos_select_proprio_app"
ON public.batismos
FOR SELECT
TO authenticated
USING (
  public.normalizar_cadastro(numero_cadastro::text) IS NOT NULL
  AND public.normalizar_cadastro(numero_cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
);

DROP POLICY IF EXISTS "jogos_orixa_select_proprio_app" ON public.jogos_orixa;
CREATE POLICY "jogos_orixa_select_proprio_app"
ON public.jogos_orixa
FOR SELECT
TO authenticated
USING (
  public.normalizar_cadastro(numero_cadastro::text) IS NOT NULL
  AND public.normalizar_cadastro(numero_cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
);

DROP POLICY IF EXISTS "advertencias_ler_proprias_app" ON public.advertencias;
CREATE POLICY "advertencias_ler_proprias_app"
ON public.advertencias
FOR SELECT
TO authenticated
USING (
  public.normalizar_cadastro(cadastro::text) IS NOT NULL
  AND public.normalizar_cadastro(cadastro::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
);

DROP POLICY IF EXISTS "consultas_select_proprias_app" ON public.consultas;
CREATE POLICY "consultas_select_proprias_app"
ON public.consultas
FOR SELECT
TO authenticated
USING (
  public.normalizar_cadastro(cadastro_consulente::text) IS NOT NULL
  AND public.normalizar_cadastro(cadastro_consulente::text) = public.normalizar_cadastro(public.get_my_numero_cadastro())
);

-- 7.5 RPC segura para o próprio médium atualizar o nome de um de seus 7 guias
--     em `membros_historico` (e sincronizar `dados_mediunicos`), permitindo
--     apenas as 7 colunas de guia sem risco de alterar outros campos.
CREATE OR REPLACE FUNCTION public.atualizar_guia_proprio(
  p_coluna text,
  p_nome_guia text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_num_cad text;
  v_norm_cad text;
  v_clean text := btrim(COALESCE(p_nome_guia, ''));
  v_count integer := 0;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_coluna NOT IN (
    'nome_pr', 'nome_bai', 'nome_cab', 'nome_mar', 'nome_mal', 'nome_cig', 'nome_pv'
  ) THEN
    RAISE EXCEPTION 'Coluna de guia inválida: %', p_coluna USING ERRCODE = '22023';
  END IF;

  v_num_cad := public.get_my_numero_cadastro();
  v_norm_cad := public.normalizar_cadastro(v_num_cad);

  IF v_norm_cad IS NULL THEN
    RAISE EXCEPTION 'Cadastro do usuário autenticado não encontrado.' USING ERRCODE = '42501';
  END IF;

  EXECUTE format(
    'UPDATE public.membros_historico SET %I = $1, updated_at = now() WHERE public.normalizar_cadastro(cadastro::text) = $2',
    p_coluna
  )
  USING v_clean, v_norm_cad;

  GET DIAGNOSTICS v_count = ROW_COUNT;

  -- Sincroniza também em `dados_mediunicos` se existir registro
  EXECUTE format(
    'UPDATE public.dados_mediunicos SET %I = $1, updated_at = now() WHERE public.normalizar_cadastro(membro_id::text) = $2',
    p_coluna
  )
  USING v_clean, v_norm_cad;

  RETURN v_count > 0;
END;
$$;

REVOKE ALL ON FUNCTION public.atualizar_guia_proprio(text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.atualizar_guia_proprio(text, text) TO authenticated;

-- 8. Blindagem extra na RPC `claudia_registrar_uso_assistente`:
--    exige usuário ativo em `usuarios_sistema` (nível 1..4)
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
