// CollectX PokéWallet catalogue proxy.
// Requires a real signed-in Supabase user and the server-side POKEWALLET_API_KEY secret.
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

const GAME_PREFIX: Record<string, string> = {
  pokemon: "",
  onepiece: "op",
  magic: "mtg",
  yugioh: "ygo",
  lorcana: "lor",
  flesh_and_blood: "fab",
  dragonball_super: "dbs",
  digimon: "dgm",
  star_wars_unlimited: "swu",
  vanguard: "cfv",
  riftbound: "rft",
  cyberpunk: "cpk",
};

const BASE = "https://api.pokewallet.io";
const MAX_RESPONSE_BYTES = 2 * 1024 * 1024;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "GET") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const apiKey = Deno.env.get("POKEWALLET_API_KEY");
  if (!supabaseUrl || !anonKey) return json({ error: "auth_not_configured" }, 503);
  if (!apiKey) return json({ error: "catalogue_not_configured" }, 503);

  const authorization = req.headers.get("authorization") ?? "";
  if (!authorization.startsWith("Bearer ")) return json({ error: "authentication_required" }, 401);

  // The gateway's JWT check also accepts anon keys; require an actual Auth user here.
  try {
    const userResponse = await fetch(`${supabaseUrl}/auth/v1/user`, {
      headers: { apikey: anonKey, Authorization: authorization },
    });
    if (!userResponse.ok) return json({ error: "authentication_required" }, 401);
    const user = await userResponse.json();
    if (typeof user?.id !== "string") return json({ error: "authentication_required" }, 401);
  } catch {
    return json({ error: "authentication_unavailable" }, 503);
  }

  const incoming = new URL(req.url);
  const game = (incoming.searchParams.get("game") ?? "pokemon").toLowerCase();
  const prefix = GAME_PREFIX[game];
  if (prefix === undefined) return json({ error: "unsupported_game" }, 400);

  const action = (incoming.searchParams.get("action") ?? "search").toLowerCase();
  const query = (incoming.searchParams.get("q") ?? "").trim();
  const id = (incoming.searchParams.get("id") ?? "").trim();
  const set = (incoming.searchParams.get("set") ?? "").trim();
  const page = boundedInt(incoming.searchParams.get("page"), 1, 1, 10000);
  const limit = boundedInt(incoming.searchParams.get("limit"), 20, 1, 50);
  const lang = (incoming.searchParams.get("lang") ?? "").toLowerCase();

  let path: string;
  const root = prefix ? `/${prefix}` : "";
  if (action === "search") {
    if (query.length < 2 || query.length > 120) return json({ error: "query_length_invalid" }, 400);
    path = `${root}/search`;
  } else if (action === "sets") {
    path = `${root}/sets`;
  } else if (action === "set") {
    if (!validSegment(set)) return json({ error: "invalid_set" }, 400);
    path = `${root}/sets/${encodeURIComponent(set)}`;
  } else if (action === "card") {
    if (!validSegment(id)) return json({ error: "invalid_card_id" }, 400);
    path = `${root}/cards/${encodeURIComponent(id)}`;
  } else {
    return json({ error: "unsupported_action" }, 400);
  }

  const upstreamUrl = new URL(path, BASE);
  if (action === "search") upstreamUrl.searchParams.set("q", query);
  if (action === "search" || action === "set") {
    upstreamUrl.searchParams.set("page", String(page));
    upstreamUrl.searchParams.set("limit", String(limit));
  }
  if (action === "search" || action === "card" || action === "set") {
    if (lang && lang !== "en" && lang !== "ja") {
      if (!["de", "es", "fr", "it", "pt", "ko", "zh-cn", "zh-tw", "th", "id"].includes(lang)) {
        return json({ error: "unsupported_language" }, 400);
      }
      if (game === "pokemon") upstreamUrl.searchParams.set("lang", lang);
    }
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 20_000);
  try {
    const response = await fetch(upstreamUrl, {
      method: "GET",
      headers: { "X-API-Key": apiKey, Accept: "application/json" },
      signal: controller.signal,
    });
    const body = await response.text();
    if (new TextEncoder().encode(body).byteLength > MAX_RESPONSE_BYTES) {
      return json({ error: "provider_response_too_large" }, 502);
    }
    let payload: unknown;
    try {
      payload = body ? JSON.parse(body) : {};
    } catch {
      return json({ error: "provider_invalid_response" }, 502);
    }
    if (!response.ok) {
      const status = [400, 403, 404, 429].includes(response.status) ? response.status : 502;
      return json({
        error: response.status === 429 ? "provider_rate_limit" : "provider_error",
        provider_status: response.status,
        details: payload,
      }, status);
    }
    return json({
      provider: "pokewallet",
      game,
      action,
      fetched_at: new Date().toISOString(),
      data: payload,
      rate_limit: {
        hour_remaining: response.headers.get("X-RateLimit-Remaining-Hour"),
        day_remaining: response.headers.get("X-RateLimit-Remaining-Day"),
      },
    }, 200);
  } catch (error) {
    const timeoutError = error instanceof DOMException && error.name === "AbortError";
    return json({ error: timeoutError ? "provider_timeout" : "provider_unavailable" }, timeoutError ? 504 : 502);
  } finally {
    clearTimeout(timeout);
  }
});

function boundedInt(value: string | null, fallback: number, min: number, max: number): number {
  const parsed = Number.parseInt(value ?? "", 10);
  return Number.isFinite(parsed) ? Math.min(max, Math.max(min, parsed)) : fallback;
}

function validSegment(value: string): boolean {
  return value.length > 0 && value.length <= 120 && /^[a-zA-Z0-9_-]+$/.test(value);
}

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}
