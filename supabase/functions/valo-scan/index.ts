// CollectX authenticated Valo.Vision proxy.
// Deploy with Supabase Edge Functions; keep VALO_API_KEY in Supabase function secrets.
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const VALO_SCAN_URL = "https://api.valotcg.com/vision/v1/scans";
const MAX_IMAGE_BYTES = 8 * 1024 * 1024;
const ALLOWED_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const ALLOWED_GAMES = new Set([
  "pokemon", "onepiece", "yugioh", "magic", "lorcana", "vanguard",
  "flesh_and_blood", "dragonball_super", "digimon", "star_wars_unlimited", "riftbound",
]);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const apiKey = Deno.env.get("VALO_API_KEY");
  if (!apiKey) return json({ error: "scanner_not_configured" }, 503);

  const contentType = req.headers.get("content-type") ?? "";
  if (!contentType.toLowerCase().startsWith("multipart/form-data")) {
    return json({ error: "multipart_form_data_required" }, 415);
  }

  let form: FormData;
  try {
    form = await req.formData();
  } catch {
    return json({ error: "invalid_form_data" }, 400);
  }

  const image = form.get("image");
  const game = String(form.get("game") ?? "").trim().toLowerCase();
  const language = String(form.get("language") ?? "").trim().toLowerCase();

  if (!(image instanceof File)) return json({ error: "image_required" }, 400);
  if (!ALLOWED_TYPES.has(image.type)) return json({ error: "unsupported_image_type" }, 415);
  if (image.size < 1 || image.size > MAX_IMAGE_BYTES) {
    return json({ error: "image_size_invalid", max_bytes: MAX_IMAGE_BYTES }, 413);
  }
  if (!ALLOWED_GAMES.has(game)) return json({ error: "unsupported_game" }, 400);

  const upstream = new FormData();
  upstream.append("image", image, image.name || "collectx-upload");
  upstream.append("game", game);
  if (language) upstream.append("language", language);

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 35_000);
  try {
    const response = await fetch(VALO_SCAN_URL, {
      method: "POST",
      headers: { Authorization: `Bearer ${apiKey}` },
      body: upstream,
      signal: controller.signal,
    });

    const raw = await response.text();
    let data: unknown;
    try {
      data = raw ? JSON.parse(raw) : {};
    } catch {
      return json({ error: "provider_invalid_response" }, 502);
    }

    if (!response.ok) {
      // Do not forward provider headers or credentials. Keep a safe status and payload.
      const safeStatus = [400, 403, 413, 415, 422, 429, 503].includes(response.status)
        ? response.status
        : 502;
      return json({
        error: "vision_provider_error",
        provider_status: response.status,
        details: data,
      }, safeStatus);
    }
    return json({ provider: "valo_vision", result: data }, 200);
  } catch (error) {
    const timedOut = error instanceof DOMException && error.name === "AbortError";
    return json({ error: timedOut ? "provider_timeout" : "provider_unavailable" }, timedOut ? 504 : 502);
  } finally {
    clearTimeout(timeout);
  }
});

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}
