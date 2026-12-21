// POST /ghost  {a ghost: DraftRace.ghost()}  -> {code}
// GET  /ghost/ABC234                         -> the ghost, or 404
// POST /run    {run: "ELM1:..."}             -> {code}   History's runs (RunCode), for the balance work
// GET  /run/ABC234                           -> {run}, or 404
// Stores only the fields a ghost has; nicknames only in the game's "Word Word" form (no typed text).
// The game still checks every card name it loads (a client could send anything in them).
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // no I, L, O, 0, 1: easy to read out
const MAX = 64 * 1024;
const MAX_RUN = 256 * 1024; // all of a History together
const RUN = /^ELM1:[A-Za-z0-9+/]+=*$/;
const NICK = /^[A-Z][a-z]{1,11} [A-Z][a-z]{1,11}$/;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
};

const reply = (body, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

// The ghost's own fields, checked; null if it isn't one.
function ghost(g) {
  if (!g || typeof g !== "object" || Array.isArray(g)) return null;
  if (typeof g.nick !== "string" || !NICK.test(g.nick)) return null;
  if (!Array.isArray(g.rounds) || g.rounds.length < 1 || g.rounds.length > 200) return null;
  if (!Number.isInteger(g.seed) || typeof g.cap !== "string" || g.cap.length > 40) return null;
  return {
    nick: g.nick, cap: g.cap, seed: g.seed, rounds: g.rounds,
    n: Number(g.n) || g.rounds.length, quarks: Number(g.quarks) || 0,
    stations: Array.isArray(g.stations) ? g.stations : [],
    deck: Array.isArray(g.deck) ? g.deck : [],
    ups: g.ups && typeof g.ups === "object" && !Array.isArray(g.ups) ? g.ups : {},
    date: typeof g.date === "string" ? g.date.slice(0, 30) : "",
    v: Number(g.v) || 1,
    quick: g.quick === true, // Quick Draft's (MECHANICS.md "F13"): raced at its own length
  };
}

function newCode() {
  const b = crypto.getRandomValues(new Uint8Array(6));
  return [...b].map((x) => ALPHABET[x % ALPHABET.length]).join("");
}

// Kept under a new code (runs' keys start "run:", so a run's code never opens as a ghost).
async function keep(env, prefix, value) {
  for (let i = 0; i < 5; i++) {
    const code = newCode();
    if ((await env.GHOSTS.get(prefix + code)) === null) {
      await env.GHOSTS.put(prefix + code, value);
      return reply({ code });
    }
  }
  return reply({ error: "busy" }, 503);
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
    if (req.method === "POST" && url.pathname === "/ghost") {
      const text = await req.text();
      if (text.length > MAX) return reply({ error: "too big" }, 413);
      let g;
      try { g = ghost(JSON.parse(text)); } catch { g = null; }
      if (!g) return reply({ error: "not a ghost" }, 400);
      return keep(env, "", JSON.stringify(g));
    }
    if (req.method === "POST" && url.pathname === "/run") {
      const text = await req.text();
      if (text.length > MAX_RUN) return reply({ error: "too big" }, 413);
      let run;
      try { run = JSON.parse(text).run; } catch { run = null; }
      if (typeof run !== "string" || !RUN.test(run)) return reply({ error: "not a run" }, 400);
      return keep(env, "run:", run);
    }
    const r = url.pathname.match(/^\/run\/([A-Za-z0-9]{6})$/);
    if (req.method === "GET" && r) {
      const run = await env.GHOSTS.get("run:" + r[1].toUpperCase());
      return run === null ? reply({ error: "no such run" }, 404) : reply({ run });
    }
    const m = url.pathname.match(/^\/ghost\/([A-Za-z0-9]{6})$/);
    if (req.method === "GET" && m) {
      const v = await env.GHOSTS.get(m[1].toUpperCase());
      return v === null ? reply({ error: "no such ghost" }, 404)
        : new Response(v, { headers: { ...CORS, "Content-Type": "application/json" } });
    }
    return reply({ error: "not found" }, 404);
  },
};
