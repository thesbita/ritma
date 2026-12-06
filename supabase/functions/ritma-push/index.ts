// RITMA — envia as notificações push que estão na hora (chaves geradas e guardadas no próprio Supabase)
import webpush from "npm:web-push@3.6.7";
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, content-type, apikey", "Content-Type": "application/json" };

async function keys() {
  const { data } = await sb.from("push_config").select("k,v").in("k", ["vapid_pub", "vapid_priv"]);
  let pub = data?.find((r) => r.k === "vapid_pub")?.v, priv = data?.find((r) => r.k === "vapid_priv")?.v;
  if (!pub || !priv) {
    const g = webpush.generateVAPIDKeys();
    await sb.from("push_config").upsert([{ k: "vapid_pub", v: g.publicKey }, { k: "vapid_priv", v: g.privateKey }], { onConflict: "k", ignoreDuplicates: true });
    const { data: d2 } = await sb.from("push_config").select("k,v").in("k", ["vapid_pub", "vapid_priv"]);
    pub = d2!.find((r) => r.k === "vapid_pub")!.v; priv = d2!.find((r) => r.k === "vapid_priv")!.v;
  }
  return { pub, priv };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const { pub, priv } = await keys();
  if (new URL(req.url).searchParams.get("pub")) return new Response(JSON.stringify({ pub }), { headers: cors });
  webpush.setVapidDetails("https://ritma-diario.netlify.app", pub, priv);
  const now = Date.now();
  const { data: due, error } = await sb.from("push_queue").select("*")
    .eq("sent", false).lte("at", new Date(now).toISOString())
    .gte("at", new Date(now - 20 * 60e3).toISOString()).order("at").limit(200);
  if (error) return new Response(JSON.stringify({ error: error.message }), { status: 500, headers: cors });
  let sent = 0, failed = 0;
  const subsCache: Record<string, any[]> = {};
  for (const n of due ?? []) {
    if (!subsCache[n.user_id]) {
      const { data } = await sb.from("push_subs").select("endpoint,sub").eq("user_id", n.user_id);
      subsCache[n.user_id] = data ?? [];
    }
    const payload = JSON.stringify({ title: "★ RITMA", body: n.body, tag: n.id, url: "/" });
    for (const s of subsCache[n.user_id]) {
      try { await webpush.sendNotification(s.sub, payload, { TTL: 1800, urgency: "normal" }); sent++; }
      catch (e: any) {
        failed++;
        if (e?.statusCode === 404 || e?.statusCode === 410) await sb.from("push_subs").delete().eq("user_id", n.user_id).eq("endpoint", s.endpoint);
      }
    }
    await sb.from("push_queue").update({ sent: true }).eq("user_id", n.user_id).eq("id", n.id);
  }
  await sb.from("push_queue").delete().lt("at", new Date(now - 2 * 864e5).toISOString());
  return new Response(JSON.stringify({ due: due?.length ?? 0, sent, failed }), { headers: cors });
});
