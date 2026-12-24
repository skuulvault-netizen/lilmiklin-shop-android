import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return reply({ error: "POST required" }, 405);

  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    const token = authHeader.replace(/^Bearer\s+/i, "");
    if (!token) return reply({ error: "Sign-in required" }, 401);

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const apiKey = Deno.env.get("MNOTIFY_API_KEY");
    const sender = Deno.env.get("MNOTIFY_SENDER_ID");
    if (!apiKey || !sender) return reply({ error: "mNotify is not configured. Add MNOTIFY_API_KEY and MNOTIFY_SENDER_ID secrets." }, 503);

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: "Bearer " + token } },
      auth: { persistSession: false },
    });
    const { data: authData, error: authError } = await userClient.auth.getUser(token);
    if (authError || !authData.user) return reply({ error: "Invalid sign-in session" }, 401);

    const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
    const { data: staff, error: staffError } = await admin.from("staff")
      .select("active").eq("user_id", authData.user.id).maybeSingle();
    if (staffError || !staff?.active) return reply({ error: "Active shop staff access required" }, 403);

    const body = await req.json();
    const action = String(body.action ?? "");

    if (action === "balance") {
      const response = await fetch("https://api.mnotify.com/api/balance/sms?key=" + encodeURIComponent(apiKey));
      const data = await response.json();
      if (!response.ok || data.status !== "success") return reply({ error: data.message ?? "Could not retrieve mNotify balance", details: data }, 502);
      return reply({ balance: data.balance, bonus: data.bonus });
    }

    if (action !== "send") return reply({ error: "Unknown action" }, 400);
    const recipient = String(body.recipient ?? "").trim();
    const message = String(body.message ?? "").trim();
    if (!/^0\d{9}$/.test(recipient)) return reply({ error: "Enter a valid Ghana phone number, e.g. 0241234567" }, 400);
    if (!message || message.length > 1000) return reply({ error: "Message must contain 1 to 1000 characters" }, 400);

    const logResult = await admin.from("sms_logs").insert({
      user_id: authData.user.id, recipient, message, status: "pending",
    }).select("id").single();
    if (logResult.error) return reply({ error: "Could not create SMS log", details: logResult.error.message }, 500);

    const response = await fetch("https://api.mnotify.com/api/sms/quick?key=" + encodeURIComponent(apiKey), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        recipient: [recipient], sender, message, is_schedule: false, schedule_date: "",
      }),
    });
    const data = await response.json();
    const success = response.ok && data.status === "success";
    await admin.from("sms_logs").update({
      status: success ? "sent" : "failed",
      provider_reference: data.summary?._id ?? null,
      error_message: success ? null : (data.message ?? JSON.stringify(data)),
    }).eq("id", logResult.data.id);

    if (!success) return reply({ error: data.message ?? "mNotify could not send the message", details: data }, 502);
    return reply({
      success: true, message: data.message ?? "SMS submitted successfully",
      campaign_id: data.summary?._id ?? null,
      credit_used: data.summary?.credit_used ?? null,
      credit_left: data.summary?.credit_left ?? null,
    });
  } catch (error) {
    return reply({ error: error instanceof Error ? error.message : "Unexpected server error" }, 500);
  }
});
