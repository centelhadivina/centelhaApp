import { createClient } from "npm:@supabase/supabase-js@2";
import { sendWebPush, type VapidConfig } from "./webpush.ts";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface SendPushRequest {
  title?: string;
  body?: string;
  route?: string;
  category?: "aviso" | "festa" | "curso" | "advertencia" | "escala" | "geral";
  target_type?: "all" | "nucleo" | "cadastro" | "self_test" | "scale_swap";
  target_value?: string | null;
  swap_id?: string | null;
}

interface SubscriptionRow {
  id: string;
  endpoint: string;
  p256dh: string;
  auth: string;
}

function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Método não permitido." }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const anonKey =
      Deno.env.get("SUPABASE_ANON_KEY") ?? Deno.env.get("SUPABASE_PUBLISHABLE_KEY");

    const vapidPublicKey = Deno.env.get("VAPID_PUBLIC_KEY");
    const vapidPrivateKey = Deno.env.get("VAPID_PRIVATE_KEY");
    const vapidSubject =
      Deno.env.get("VAPID_SUBJECT") ?? "mailto:secretaria@acentelhadivina.com.br";

    if (!supabaseUrl || !serviceRoleKey || !anonKey) {
      return jsonResponse(
        { error: "Variáveis internas do Supabase ausentes na Edge Function." },
        500,
      );
    }

    if (!vapidPublicKey || !vapidPrivateKey) {
      return jsonResponse(
        {
          error:
            "Segredos VAPID_PUBLIC_KEY e VAPID_PRIVATE_KEY não configurados na Edge Function.",
        },
        500,
      );
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader?.startsWith("Bearer ")) {
      return jsonResponse({ error: "Autenticação obrigatória." }, 401);
    }

    // Valida o JWT do chamador
    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser();

    if (userError || !user) {
      return jsonResponse({ error: "Sessão inválida ou expirada." }, 401);
    }

    const body = (await req.json()) as SendPushRequest;
    const title = (body.title ?? "").trim();
    const message = (body.body ?? "").trim();
    const route = (body.route ?? "/notifications").trim() || "/notifications";
    const category = body.category ?? "aviso";
    const targetType = body.target_type ?? "all";
    const rawTargetValue = (body.target_value ?? "").trim();
    const swapId = (body.swap_id ?? "").trim();

    if (targetType !== "scale_swap" && (!title || !message)) {
      return jsonResponse(
        { error: "Informe título e mensagem para enviar a notificação." },
        400,
      );
    }

    if (title.length > 120 || message.length > 500) {
      return jsonResponse(
        { error: "Título (máx. 120) ou mensagem (máx. 500) muito longos." },
        400,
      );
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    // Modo dedicado para Web Push de troca de escala (validado pelos participantes da troca)
    if (targetType === "scale_swap") {
      if (!swapId) {
        return jsonResponse({ error: "swap_id obrigatório." }, 400);
      }

      const { data: swapRow, error: swapErr } = await adminClient
        .from("trocas_escala")
        .select("*")
        .eq("id", swapId)
        .maybeSingle();

      if (swapErr || !swapRow) {
        return jsonResponse({ error: "Troca de escala não encontrada." }, 404);
      }

      const { data: myCadData } = await userClient.rpc("get_my_numero_cadastro");
      const myNorm = String(myCadData ?? "").replace(/\D/g, "").replace(/^0+/, "");
      const solNorm = String(swapRow.solicitante_cadastro ?? "").replace(/\D/g, "").replace(/^0+/, "");
      const subNorm = String(swapRow.substituto_cadastro ?? "").replace(/\D/g, "").replace(/^0+/, "");

      const isParticipant =
        swapRow.solicitante_user_id === user.id ||
        swapRow.respondido_por === user.id ||
        (myNorm !== "" && (myNorm === solNorm || myNorm === subNorm));

      if (!isParticipant) {
        return jsonResponse(
          { error: "Apenas participantes da troca podem disparar este aviso." },
          403,
        );
      }

      const dataParts = String(swapRow.data_escala ?? "").split("-");
      const dataBr = dataParts.length === 3
        ? `${dataParts[2]}/${dataParts[1]}/${dataParts[0]}`
        : String(swapRow.data_escala ?? "");

      let pushTitle = "Solicitação de Troca de Escala";
      let pushBody =
        `${swapRow.solicitante_nome} solicitou troca de escala com você para o dia ${dataBr}. Toque para aceitar ou rejeitar.`;
      let targetCadastros: string[] = [String(swapRow.substituto_cadastro ?? "")];

      if (swapRow.status === "aceita") {
        pushTitle = "Troca de Escala Confirmada";
        pushBody =
          `${swapRow.substituto_nome} aceitou a troca de escala com ${swapRow.solicitante_nome} para o dia ${dataBr}.`;
        const { data: destRows } = await adminClient.rpc(
          "listar_destinatarios_confirmacao_troca",
          {
            p_solicitante_cadastro: swapRow.solicitante_cadastro,
            p_substituto_cadastro: swapRow.substituto_cadastro,
          },
        );
        targetCadastros = (destRows ?? []).map((r: { numero_cadastro: string }) =>
          String(r.numero_cadastro ?? "")
        );
      } else if (swapRow.status === "rejeitada") {
        pushTitle = "Troca de Escala Recusada";
        pushBody =
          `${swapRow.substituto_nome} não pôde aceitar sua troca de escala do dia ${dataBr}.`;
        targetCadastros = [String(swapRow.solicitante_cadastro ?? "")];
      }

      const targetNormSet = new Set(
        targetCadastros
          .map((c) => c.replace(/\D/g, "").replace(/^0+/, ""))
          .filter((c) => c.length > 0),
      );

      const { data: allSubs } = await adminClient
        .from("app_push_subscriptions")
        .select("id, endpoint, p256dh, auth, numero_cadastro")
        .eq("active", true);

      const matchedSubs = (allSubs ?? []).filter((s: { numero_cadastro: string | null }) => {
        const norm = String(s.numero_cadastro ?? "").replace(/\D/g, "").replace(/^0+/, "");
        return norm.length > 0 && targetNormSet.has(norm);
      }) as SubscriptionRow[];

      const vapid: VapidConfig = {
        subject: vapidSubject,
        publicKey: vapidPublicKey,
        privateKey: vapidPrivateKey,
      };
      const payloadJson = JSON.stringify({
        title: pushTitle,
        body: pushBody,
        route: "/escalas/status",
        category: "escala",
        tag: `centelha-escala-${swapId}-${swapRow.status}`,
      });

      let sentCount = 0;
      let failedCount = 0;
      const staleIds: string[] = [];

      for (const sub of matchedSubs) {
        try {
          const res = await sendWebPush(
            {
              endpoint: sub.endpoint,
              keys: { p256dh: sub.p256dh, auth: sub.auth },
            },
            payloadJson,
            vapid,
          );
          if (res.ok) {
            sentCount++;
          } else {
            failedCount++;
            if (res.gone) staleIds.push(sub.id);
          }
        } catch {
          failedCount++;
        }
      }

      if (staleIds.length > 0) {
        await adminClient
          .from("app_push_subscriptions")
          .delete()
          .in("id", staleIds);
      }

      return jsonResponse({
        success: true,
        total_targets: matchedSubs.length,
        sent_count: sentCount,
        failed_count: failedCount,
        cleaned_stale: staleIds.length,
      });
    }

    // Qualquer médium autenticado pode disparar `self_test` para seus próprios dispositivos;
    // envios em massa exigem usuário ativo em `usuarios_sistema` que seja Admin (nível 4)
    // ou habilitado explicitamente na Cláudia (`enviar_push = true`).
    if (targetType !== "self_test") {
      const email = (user.email ?? "").trim().toLowerCase();
      const { data: sysUser } = await adminClient
        .from("usuarios_sistema")
        .select("nivel_permissao, ativo, enviar_push")
        .ilike("email", email)
        .eq("ativo", true)
        .limit(1)
        .maybeSingle();

      const nivel = Number(sysUser?.nivel_permissao ?? 0);
      const isAllowed = Boolean(sysUser) && (nivel === 4 || sysUser?.enviar_push === true);
      if (!isAllowed) {
        return jsonResponse(
          {
            error:
              "Apenas administradores ou usuários habilitados na Cláudia podem enviar notificações.",
          },
          403,
        );
      }
    }

    if (
      (targetType === "nucleo" || targetType === "cadastro") &&
      !rawTargetValue
    ) {
      return jsonResponse(
        { error: "Informe o núcleo ou número de cadastro de destino." },
        400,
      );
    }

    // Seleciona as inscrições Web Push ativas do público-alvo
    let query = adminClient
      .from("app_push_subscriptions")
      .select("id, endpoint, p256dh, auth")
      .eq("active", true);

    if (targetType === "self_test") {
      query = query.eq("user_id", user.id);
    } else if (targetType === "cadastro") {
      query = query.eq("numero_cadastro", rawTargetValue);
    } else if (targetType === "nucleo") {
      query = query.ilike("nucleo", rawTargetValue);
    }

    const { data: subscriptions, error: subError } = await query;
    if (subError) {
      return jsonResponse(
        { error: `Erro ao consultar dispositivos inscritos: ${subError.message}` },
        500,
      );
    }

    const targets = (subscriptions ?? []) as SubscriptionRow[];
    const vapid: VapidConfig = {
      subject: vapidSubject,
      publicKey: vapidPublicKey,
      privateKey: vapidPrivateKey,
    };

    const payloadJson = JSON.stringify({
      title,
      body: message,
      route,
      category,
      tag: `centelha-${category}-${Date.now()}`,
    });

    let sentCount = 0;
    let failedCount = 0;
    const staleIds: string[] = [];

    // Dispara em lotes concorrentes de até 15 envios
    const batchSize = 15;
    for (let i = 0; i < targets.length; i += batchSize) {
      const batch = targets.slice(i, i + batchSize);
      const results = await Promise.all(
        batch.map(async (sub) => {
          try {
            const res = await sendWebPush(
              {
                endpoint: sub.endpoint,
                keys: { p256dh: sub.p256dh, auth: sub.auth },
              },
              payloadJson,
              vapid,
            );
            return { sub, res, error: null };
          } catch (err) {
            return { sub, res: null, error: err };
          }
        }),
      );

      for (const item of results) {
        if (item.res?.ok) {
          sentCount++;
        } else {
          failedCount++;
          if (item.res?.gone) {
            staleIds.push(item.sub.id);
          }
        }
      }
    }

    // Limpa automaticamente inscrições expiradas / revogadas (HTTP 404 ou 410)
    if (staleIds.length > 0) {
      await adminClient
        .from("app_push_subscriptions")
        .delete()
        .in("id", staleIds);
    }

    // Salva histórico na tabela `app_notifications`
    const targetValueToSave =
      targetType === "self_test"
        ? user.id
        : targetType === "all"
          ? null
          : rawTargetValue;

    await adminClient.from("app_notifications").insert({
      title,
      body: message,
      route,
      category,
      target_type: targetType,
      target_value: targetValueToSave,
      sent_by: user.id,
      sent_count: sentCount,
      failed_count: failedCount,
    });

    return jsonResponse({
      success: true,
      total_targets: targets.length,
      sent_count: sentCount,
      failed_count: failedCount,
      cleaned_stale: staleIds.length,
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return jsonResponse({ error: message }, 500);
  }
});
