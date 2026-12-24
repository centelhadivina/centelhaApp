-- =============================================================================
-- Módulo de Escalas & Solicitação de Troca de Escala — App A Centelha Divina
-- =============================================================================
-- Pré-requisitos:
--   1) `supabase/app_access_policies.sql` (`normalizar_cadastro`, `get_my_numero_cadastro`)
--   2) `supabase/push_notifications.sql` (`app_notifications`, `app_push_subscriptions`)
-- =============================================================================

-- 0. Garante a função utilitária `normalizar_cadastro` (torna este script autossuficiente)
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

-- 1. Atualiza categoria em `app_notifications` para aceitar `'escala'` e
--    melhora a política SELECT para comparar nº de cadastro normalizado (02284 = 2284)
ALTER TABLE public.app_notifications
  DROP CONSTRAINT IF EXISTS app_notifications_category_check;

ALTER TABLE public.app_notifications
  ADD CONSTRAINT app_notifications_category_check
  CHECK (category IN ('aviso', 'festa', 'curso', 'advertencia', 'escala', 'geral'));

DROP POLICY IF EXISTS "app_notifications_select_visible" ON public.app_notifications;
CREATE POLICY "app_notifications_select_visible"
ON public.app_notifications
FOR SELECT
TO authenticated
USING (
  target_type = 'all'
  OR (
    target_type = 'cadastro'
    AND public.normalizar_cadastro(target_value) IS NOT NULL
    AND public.normalizar_cadastro(target_value) = public.normalizar_cadastro(public.get_my_numero_cadastro())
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

-- 2. Tabela de Escalas (para Minhas Escalas e Escalas Gerais)
CREATE TABLE IF NOT EXISTS public.escalas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  data_escala date NOT NULL,
  nucleo text,
  horario text,
  atividade text NOT NULL,
  funcao text,
  numero_cadastro text NOT NULL,
  nome_membro text NOT NULL,
  observacoes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_escalas_data ON public.escalas (data_escala ASC);
CREATE INDEX IF NOT EXISTS idx_escalas_cadastro ON public.escalas (numero_cadastro);

ALTER TABLE public.escalas ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.escalas FROM anon;
GRANT SELECT ON TABLE public.escalas TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.escalas TO authenticated;

DROP POLICY IF EXISTS "escalas_select_authenticated" ON public.escalas;
CREATE POLICY "escalas_select_authenticated"
ON public.escalas
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "escalas_manage_admin" ON public.escalas;
CREATE POLICY "escalas_manage_admin"
ON public.escalas
FOR ALL
TO authenticated
USING (public.get_user_nivel_permissao() >= 2)
WITH CHECK (public.get_user_nivel_permissao() >= 2);

-- 3. Tabela de Destinatários Fixos de Papéis (Secretaria e Cambona Líder)
--    Opcional: cadastre aqui o nº de cadastro exato da Secretaria e da Cambona Líder.
--    Mesmo sem cadastrar aqui, o sistema também identifica automaticamente:
--      - Secretaria: usuários ativos em `usuarios_sistema` (nível >= 2)
--      - Cambona Líder: membros em `membros_historico` cujo cargo/função cite Cambono(a) Líder
CREATE TABLE IF NOT EXISTS public.app_notificacao_destinatarios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  papel text NOT NULL CHECK (papel IN ('secretaria', 'cambona_lider')),
  numero_cadastro text NOT NULL,
  nome text,
  ativo boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_app_notif_dest_papel_cad
  ON public.app_notificacao_destinatarios (papel, numero_cadastro);

ALTER TABLE public.app_notificacao_destinatarios ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.app_notificacao_destinatarios FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.app_notificacao_destinatarios TO authenticated;

DROP POLICY IF EXISTS "app_notif_dest_admin" ON public.app_notificacao_destinatarios;
CREATE POLICY "app_notif_dest_admin"
ON public.app_notificacao_destinatarios
FOR ALL
TO authenticated
USING (public.get_user_nivel_permissao() >= 2)
WITH CHECK (public.get_user_nivel_permissao() >= 2);

-- 4. Tabela de Solicitações de Troca de Escala
CREATE TABLE IF NOT EXISTS public.trocas_escala (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  solicitante_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  solicitante_cadastro text NOT NULL,
  solicitante_nome text NOT NULL,
  substituto_cadastro text NOT NULL,
  substituto_nome text NOT NULL,
  data_escala date NOT NULL,
  nucleo text,
  observacao text,
  status text NOT NULL DEFAULT 'pendente'
    CHECK (status IN ('pendente', 'aceita', 'rejeitada', 'cancelada')),
  motivo_rejeicao text,
  respondido_em timestamptz,
  respondido_por uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_trocas_escala_solicitante
  ON public.trocas_escala (solicitante_cadastro, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_trocas_escala_substituto
  ON public.trocas_escala (substituto_cadastro, status, created_at DESC);

ALTER TABLE public.trocas_escala ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.trocas_escala FROM anon;
GRANT SELECT ON TABLE public.trocas_escala TO authenticated;

DROP POLICY IF EXISTS "trocas_escala_select_envolvidos" ON public.trocas_escala;
CREATE POLICY "trocas_escala_select_envolvidos"
ON public.trocas_escala
FOR SELECT
TO authenticated
USING (
  solicitante_user_id = (SELECT auth.uid())
  OR public.normalizar_cadastro(solicitante_cadastro) = public.normalizar_cadastro(public.get_my_numero_cadastro())
  OR public.normalizar_cadastro(substituto_cadastro) = public.normalizar_cadastro(public.get_my_numero_cadastro())
  OR public.get_user_nivel_permissao() >= 2
);

-- 5. RPC para Autocomplete de Médiuns Ativos/Estagiários na tela de Troca de Escala
--    Retorna apenas dados públicos internos (cadastro, nome, núcleo, dia), sem CPF/endereço.
CREATE OR REPLACE FUNCTION public.buscar_mediuns_troca_escala(p_termo text DEFAULT '')
RETURNS TABLE (
  numero_cadastro text,
  nome text,
  nucleo text,
  dia_sessao text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_termo text := lower(btrim(COALESCE(p_termo, '')));
  v_meu_cad text := public.normalizar_cadastro(public.get_my_numero_cadastro());
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH candidatos AS (
    SELECT DISTINCT ON (public.normalizar_cadastro(mh.cadastro::text))
      btrim(mh.cadastro::text) AS numero_cadastro,
      btrim(mh.nome::text) AS nome,
      NULLIF(btrim(COALESCE(mh.nucleo::text, '')), '') AS nucleo,
      NULLIF(btrim(COALESCE(mh.dia_sessao::text, '')), '') AS dia_sessao,
      translate(upper(btrim(COALESCE(mh.status::text, ''))), 'ÁÀÃÂÉÊÍÓÔÕÚÇ', 'AAAAEEIOOOUC') AS norm_status
    FROM public.membros_historico mh
    WHERE NULLIF(btrim(COALESCE(mh.cadastro::text, '')), '') IS NOT NULL
      AND NULLIF(btrim(COALESCE(mh.nome::text, '')), '') IS NOT NULL
    ORDER BY public.normalizar_cadastro(mh.cadastro::text), mh.updated_at DESC NULLS LAST
  )
  SELECT
    c.numero_cadastro,
    c.nome,
    c.nucleo,
    c.dia_sessao
  FROM candidatos c
  WHERE c.norm_status NOT LIKE '%DESLIG%'
    AND c.norm_status NOT LIKE '%DESIST%'
    AND c.norm_status NOT LIKE '%INATIV%'
    AND c.norm_status NOT LIKE '%AFASTAD%'
    AND (
      c.norm_status = 'MEMBRO ATIVO'
      OR c.norm_status = 'ATIVO'
      OR c.norm_status LIKE '%ESTAGI%'
    )
    AND (v_meu_cad IS NULL OR public.normalizar_cadastro(c.numero_cadastro) <> v_meu_cad)
    AND (
      v_termo = ''
      OR lower(c.nome) LIKE '%' || v_termo || '%'
      OR lower(c.numero_cadastro) LIKE '%' || v_termo || '%'
    )
  ORDER BY c.nome ASC
  LIMIT 25;
END;
$$;

REVOKE ALL ON FUNCTION public.buscar_mediuns_troca_escala(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.buscar_mediuns_troca_escala(text) TO authenticated;

-- 6. Helper interno: resolve os nºs de cadastro da Secretaria e da Cambona Líder
CREATE OR REPLACE FUNCTION public.listar_destinatarios_confirmacao_troca(
  p_solicitante_cadastro text,
  p_substituto_cadastro text
)
RETURNS TABLE (
  numero_cadastro text,
  papel text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  WITH todos AS (
    -- 1. Quem originou a solicitação
    SELECT btrim(p_solicitante_cadastro) AS numero_cadastro, 'solicitante'::text AS papel
    UNION ALL
    -- 2. Quem aceitou a troca
    SELECT btrim(p_substituto_cadastro), 'substituto'::text
    UNION ALL
    -- 3. Secretaria configurada explicitamente
    SELECT btrim(d.numero_cadastro), d.papel
    FROM public.app_notificacao_destinatarios d
    WHERE d.ativo = true AND d.papel IN ('secretaria', 'cambona_lider')
    UNION ALL
    -- 4. Secretaria via `usuarios_sistema` (nível >= 2 ativo com nº de cadastro)
    SELECT btrim(us.numero_cadastro::text), 'secretaria'::text
    FROM public.usuarios_sistema us
    WHERE COALESCE(us.ativo, false) = true
      AND COALESCE(us.nivel_permissao, 0) >= 2
      AND NULLIF(btrim(COALESCE(us.numero_cadastro::text, '')), '') IS NOT NULL
    UNION ALL
    -- 5. Cambona Líder identificada em `membros_historico`
    SELECT btrim(mh.cadastro::text), 'cambona_lider'::text
    FROM public.membros_historico mh
    WHERE NULLIF(btrim(COALESCE(mh.cadastro::text, '')), '') IS NOT NULL
      AND (
        translate(upper(COALESCE(mh.cargo_lideranca::text, '') || ' ' || COALESCE(mh.funcao::text, '') || ' ' || COALESCE(mh.grupo_trabalho_espiritual::text, '')), 'ÁÀÃÂÉÊÍÓÔÕÚÇ', 'AAAAEEIOOOUC') LIKE '%CAMBON%LIDER%'
        OR translate(upper(COALESCE(mh.cargo_lideranca::text, '') || ' ' || COALESCE(mh.funcao::text, '')), 'ÁÀÃÂÉÊÍÓÔÕÚÇ', 'AAAAEEIOOOUC') LIKE '%LIDER%CAMBON%'
        OR translate(upper(COALESCE(mh.cargo_lideranca::text, '')), 'ÁÀÃÂÉÊÍÓÔÕÚÇ', 'AAAAEEIOOOUC') LIKE '%CAMBON%'
      )
  )
  SELECT DISTINCT ON (public.normalizar_cadastro(t.numero_cadastro))
    t.numero_cadastro,
    t.papel
  FROM todos t
  WHERE public.normalizar_cadastro(t.numero_cadastro) IS NOT NULL
  ORDER BY public.normalizar_cadastro(t.numero_cadastro), t.papel;
$$;

REVOKE ALL ON FUNCTION public.listar_destinatarios_confirmacao_troca(text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.listar_destinatarios_confirmacao_troca(text, text) TO authenticated;

-- 7. RPC: Criar solicitação de troca de escala + notificar o médium escolhido
CREATE OR REPLACE FUNCTION public.criar_solicitacao_troca_escala(
  p_data_escala date,
  p_substituto_cadastro text,
  p_substituto_nome text,
  p_observacao text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_sol_cad text;
  v_sol_nome text;
  v_nucleo text;
  v_sub_cad text := btrim(COALESCE(p_substituto_cadastro, ''));
  v_sub_nome text := btrim(COALESCE(p_substituto_nome, ''));
  v_obs text := NULLIF(btrim(COALESCE(p_observacao, '')), '');
  v_troca_id uuid;
  v_data_br text;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_sol_cad := public.get_my_numero_cadastro();
  IF public.normalizar_cadastro(v_sol_cad) IS NULL THEN
    RAISE EXCEPTION 'Cadastro do solicitante não localizado.' USING ERRCODE = '42501';
  END IF;

  IF p_data_escala IS NULL THEN
    RAISE EXCEPTION 'Informe a data da escala.' USING ERRCODE = '22023';
  END IF;

  IF public.normalizar_cadastro(v_sub_cad) IS NULL OR v_sub_nome = '' THEN
    RAISE EXCEPTION 'Selecione o médium para a troca.' USING ERRCODE = '22023';
  END IF;

  IF public.normalizar_cadastro(v_sub_cad) = public.normalizar_cadastro(v_sol_cad) THEN
    RAISE EXCEPTION 'Você não pode solicitar troca de escala consigo mesmo.' USING ERRCODE = '22023';
  END IF;

  -- Resolve nome e núcleo do solicitante
  SELECT
    COALESCE(
      (SELECT btrim(c."NOME") FROM public.cadastro c
       WHERE public.normalizar_cadastro(c."CADASTRO") = public.normalizar_cadastro(v_sol_cad)
       LIMIT 1),
      (SELECT btrim(mh.nome::text) FROM public.membros_historico mh
       WHERE public.normalizar_cadastro(mh.cadastro::text) = public.normalizar_cadastro(v_sol_cad)
       ORDER BY mh.updated_at DESC NULLS LAST LIMIT 1),
      'Médium'
    ),
    public.get_my_nucleo()
  INTO v_sol_nome, v_nucleo;

  INSERT INTO public.trocas_escala (
    solicitante_user_id,
    solicitante_cadastro,
    solicitante_nome,
    substituto_cadastro,
    substituto_nome,
    data_escala,
    nucleo,
    observacao,
    status
  )
  VALUES (
    v_uid,
    btrim(v_sol_cad),
    v_sol_nome,
    v_sub_cad,
    v_sub_nome,
    p_data_escala,
    v_nucleo,
    v_obs,
    'pendente'
  )
  RETURNING id INTO v_troca_id;

  v_data_br := to_char(p_data_escala, 'DD/MM/YYYY');

  -- Registra notificação in-app para o médium escolhido
  INSERT INTO public.app_notifications (
    title,
    body,
    route,
    category,
    target_type,
    target_value,
    sent_by
  )
  VALUES (
    'Solicitação de Troca de Escala',
    v_sol_nome || ' solicitou troca de escala com você para o dia ' || v_data_br || '. Abra para aceitar ou rejeitar.',
    '/escalas/status',
    'escala',
    'cadastro',
    v_sub_cad,
    v_uid
  );

  RETURN jsonb_build_object(
    'id', v_troca_id,
    'solicitante_cadastro', btrim(v_sol_cad),
    'solicitante_nome', v_sol_nome,
    'substituto_cadastro', v_sub_cad,
    'substituto_nome', v_sub_nome,
    'data_escala', to_char(p_data_escala, 'YYYY-MM-DD'),
    'status', 'pendente'
  );
END;
$$;

REVOKE ALL ON FUNCTION public.criar_solicitacao_troca_escala(date, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.criar_solicitacao_troca_escala(date, text, text, text) TO authenticated;

-- 8. RPC: Aceitar ou Rejeitar solicitação de troca de escala
--    - Aceita: notifica solicitante, substituto, Secretaria e Cambona Líder!
--    - Rejeita: notifica solicitante!
CREATE OR REPLACE FUNCTION public.responder_solicitacao_troca_escala(
  p_troca_id uuid,
  p_acao text,
  p_motivo text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_meu_cad text;
  v_troca public.trocas_escala%ROWTYPE;
  v_acao text := lower(btrim(COALESCE(p_acao, '')));
  v_motivo text := NULLIF(btrim(COALESCE(p_motivo, '')), '');
  v_data_br text;
  v_dest record;
  v_notified text[] := ARRAY[]::text[];
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF v_acao NOT IN ('aceita', 'rejeitada') THEN
    RAISE EXCEPTION 'Ação inválida. Use "aceita" ou "rejeitada".' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_troca
  FROM public.trocas_escala
  WHERE id = p_troca_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Solicitação de troca não encontrada.' USING ERRCODE = 'P0002';
  END IF;

  IF v_troca.status <> 'pendente' THEN
    RAISE EXCEPTION 'Esta solicitação já foi respondida (status: %).', v_troca.status USING ERRCODE = '22023';
  END IF;

  v_meu_cad := public.get_my_numero_cadastro();
  IF public.normalizar_cadastro(v_meu_cad) IS DISTINCT FROM public.normalizar_cadastro(v_troca.substituto_cadastro) THEN
    RAISE EXCEPTION 'Somente o médium convidado para a troca pode aceitar ou rejeitar.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.trocas_escala
  SET
    status = v_acao,
    motivo_rejeicao = CASE WHEN v_acao = 'rejeitada' THEN v_motivo ELSE NULL END,
    respondido_em = now(),
    respondido_por = v_uid,
    updated_at = now()
  WHERE id = p_troca_id;

  v_data_br := to_char(v_troca.data_escala, 'DD/MM/YYYY');

  IF v_acao = 'aceita' THEN
    -- Notifica: quem originou, quem trocou, Secretaria e Cambona Líder
    FOR v_dest IN
      SELECT numero_cadastro, papel
      FROM public.listar_destinatarios_confirmacao_troca(
        v_troca.solicitante_cadastro,
        v_troca.substituto_cadastro
      )
    LOOP
      INSERT INTO public.app_notifications (
        title,
        body,
        route,
        category,
        target_type,
        target_value,
        sent_by
      )
      VALUES (
        'Troca de Escala Confirmada',
        v_troca.substituto_nome || ' aceitou a troca de escala com ' || v_troca.solicitante_nome || ' para o dia ' || v_data_br || '.',
        '/escalas/status',
        'escala',
        'cadastro',
        v_dest.numero_cadastro,
        v_uid
      );
      v_notified := array_append(v_notified, v_dest.numero_cadastro);
    END LOOP;
  ELSE
    -- Rejeitada: notifica quem originou a solicitação
    INSERT INTO public.app_notifications (
      title,
      body,
      route,
      category,
      target_type,
      target_value,
      sent_by
    )
    VALUES (
      'Troca de Escala Recusada',
      v_troca.substituto_nome || ' não pôde aceitar sua troca de escala do dia ' || v_data_br ||
        CASE WHEN v_motivo IS NOT NULL THEN '. Motivo: ' || v_motivo ELSE '.' END,
      '/escalas/status',
      'escala',
      'cadastro',
      v_troca.solicitante_cadastro,
      v_uid
    );
    v_notified := array_append(v_notified, v_troca.solicitante_cadastro);
  END IF;

  RETURN jsonb_build_object(
    'id', v_troca.id,
    'status', v_acao,
    'notified_cadastros', to_jsonb(v_notified)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.responder_solicitacao_troca_escala(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.responder_solicitacao_troca_escala(uuid, text, text) TO authenticated;
