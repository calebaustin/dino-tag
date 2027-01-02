import { DurableObject } from "cloudflare:workers";
// The meeting place for online play: a Cloudflare Worker with one small object per room, and one board listing the open games.
// It passes messages between the people in a room and keeps none of them. A room lives only while its host is connected.
// The board holds codes and head counts of open games, never names, and forgets a game it hasn't heard about for a while.
const LETTERS = "BCDFGHJKLMNPQRSTVWXZ";
const MOST = 6;             // people in a room
const BIGGEST = 131072;     // bytes in one message
const PER_SECOND = 262144;  // bytes from one person each second, on average
const STALE = 40000;        // an open game not heard about for this long leaves the list
const RETELL = 12000;       // so each one says it is still there this often
const FRESH = 1500;         // everyone looking within this time shares one answer, which the free plan likes
const looks = new Map();    // version -> [when, answer]

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (url.pathname === "/rooms") return look(req, env, url.searchParams.get("v"));
    if (req.headers.get("Upgrade") !== "websocket") return new Response("Dino Tag meeting place", { status: 200 });
    if (env.LIMIT) {
      const { success } = await env.LIMIT.limit({ key: req.headers.get("CF-Connecting-IP") || "?" });
      if (!success) return new Response("Too many tries. Wait a minute.", { status: 429 });
    }
    const join = url.pathname.match(/^\/join\/([BCDFGHJKLMNPQRSTVWXZ]{5})$/);
    if (join) return env.ROOMS.get(env.ROOMS.idFromName(join[1])).fetch(new Request(`https://room/join?code=${join[1]}&v=${url.searchParams.get("v")}`, req));
    if (url.pathname !== "/host") return new Response("No such place", { status: 404 });
    for (let i = 0; i < 5; i++) {      // two games never share a code
      const code = [...crypto.getRandomValues(new Uint32Array(5))].map(n => LETTERS[n % 20]).join("");
      const res = await env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(new Request(`https://room/host?code=${code}&v=${url.searchParams.get("v")}`, req));
      if (res.status !== 409) return res;
    }
    return new Response("Busy", { status: 503 });
  },
};

async function look(req, env, v) {
  if (!/^\d{1,4}$/.test(v)) return new Response("Which version?", { status: 400 });
  const { success } = await env.LOOKS.limit({ key: req.headers.get("CF-Connecting-IP") || "?" });
  if (!success) return new Response("Too many looks. Wait a minute.", { status: 429 });
  let had = looks.get(v);
  if (!had || Date.now() - had[0] > FRESH) {
    had = [Date.now(), JSON.stringify(await env.BOARD.get(env.BOARD.idFromName("open")).list(v))];
    if (looks.size > 20) looks.clear();
    looks.set(v, had);
  }
  return new Response(had[1], { headers: { "Content-Type": "application/json", "Cache-Control": "no-store" } });
}

// The list of open games. Saved as well as remembered, because an object nobody is using gets put to sleep.
export class Board extends DurableObject {
  constructor(state, env) {
    super(state, env);
    state.blockConcurrencyWhile(async () => { this.runs = new Map(await state.storage.get("runs") || []); });
  }

  tell(code, run) {       // run is {v, people, size, mode, map}, or null to take it off
    const now = Date.now();
    for (const [c, r] of this.runs) if (now - r.seen > STALE) this.runs.delete(c);
    if (!run) this.runs.delete(code);
    else if (this.runs.has(code) || this.runs.size < 1000) this.runs.set(code, { ...run, seen: now });
    this.ctx.storage.put("runs", [...this.runs]);
  }

  list(v) {
    const now = Date.now();
    return [...this.runs].filter(([, r]) => r.v === v && now - r.seen < STALE && r.people < r.size)
      .map(([code, r]) => [code, r.people, r.size, r.mode, r.map])
      .sort((a, b) => (a[2] - a[1]) - (b[2] - b[1])).slice(0, 40);      // nearly full first, so games get going
  }
}

export class Room extends DurableObject {
  constructor(state, env) { super(state, env); this.open = null; this.told = ""; this.toldAt = 0; this.people = new Map(); this.next = 2; this.version = ""; }

  fetch(req) {
    const url = new URL(req.url), hosting = url.pathname === "/host", v = url.searchParams.get("v"), code = url.searchParams.get("code");
    if (hosting && this.people.size) return new Response("Taken", { status: 409 });
    const [client, ws] = Object.values(new WebSocketPair());
    ws.accept();
    ws.binaryType = "arraybuffer";
    const refuse = !hosting && (!this.people.has(1) ? 4001 : v !== this.version ? 4003 : this.people.size >= MOST || this.next > 250 ? 4000 : 0);
    if (refuse) ws.close(refuse);
    else this.enter(ws, hosting ? 1 : this.next++, v, code);
    return new Response(null, { status: 101, webSocket: client });
  }

  enter(ws, id, v, code) {
    if (id === 1) { this.version = v; this.next = 2; this.code = code; this.open = null; }
    const others = [...this.people.keys()], me = { ws, id, spare: PER_SECOND * 3, at: Date.now() };
    this.people.set(id, me);
    this.send(ws, 0, new Uint8Array([1, id, others.length, ...others, ...new TextEncoder().encode(code)]));
    for (const o of others) this.send(this.people.get(o).ws, 0, new Uint8Array([2, id]));
    this.post();
    ws.addEventListener("message", e => this.pass(me, e.data));
    ws.addEventListener("close", () => this.leave(me));
    ws.addEventListener("error", () => this.leave(me));
  }

  // One message is any number of [who it's for, length (2 bytes), bytes]. Each person gets theirs gathered into one.
  pass(me, data) {
    if (this.people.get(me.id) !== me) return;
    const now = Date.now();
    me.spare = Math.min(PER_SECOND * 3, me.spare + (now - me.at) / 1000 * PER_SECOND); me.at = now;
    if (typeof data === "string" || data.byteLength > BIGGEST || (me.spare -= data.byteLength) < 0) { this.leave(me); return; }
    const b = new Uint8Array(data), to = new Map();
    for (let i = 0; i + 3 <= b.length;) {
      const who = b[i], n = b[i + 1] | b[i + 2] << 8;
      if (i + 3 + n > b.length) break;
      if (who === 0) {        // the host talking to us
        if (me.id === 1 && n === 1 && b[i + 3] !== 1) { const out = this.people.get(b[i + 3]); if (out) this.leave(out, 4000); }      // show someone the door
        if (me.id === 1 && n === 5 && b[i + 3] === 2) { this.open = b[i + 4] === 1 ? { size: Math.max(2, Math.min(MOST, b[i + 5])), mode: Math.max(1, Math.min(3, b[i + 6])), map: Math.min(9, b[i + 7]) } : null; this.post(); }      // on or off the list
      }
      else if (this.people.has(who)) { if (!to.has(who)) to.set(who, []); b[i] = me.id; to.get(who).push(b.subarray(i, i + 3 + n)); }
      i += 3 + n;
    }
    for (const [who, parts] of to) {
      const all = new Uint8Array(parts.reduce((s, p) => s + p.length, 0)); let at = 0;
      for (const p of parts) { all.set(p, at); at += p.length; }
      try { this.people.get(who)?.ws.send(all); } catch { }
    }
  }

  // Tells the board about this game, but only when something changed or it's time to say it's still here.
  post() {
    const run = this.open && this.people.has(1) ? { v: this.version, people: this.people.size, ...this.open } : null, now = Date.now(), said = run ? JSON.stringify(run) : "";
    if (said === this.told && (!run || now - this.toldAt < RETELL)) return;
    this.told = said; this.toldAt = now;
    this.board ||= this.env.BOARD.get(this.env.BOARD.idFromName("open"));
    this.ctx.waitUntil(this.board.tell(this.code, run).catch(() => { this.told = "?"; this.board = null; }));      // the game itself carries on without the list
  }

  send(ws, from, body) {
    const f = new Uint8Array(3 + body.length); f[0] = from; f[1] = body.length & 255; f[2] = body.length >> 8; f.set(body, 3);
    try { ws.send(f); } catch { }
  }

  leave(me, why = 1000) {
    if (this.people.get(me.id) !== me) return;
    this.people.delete(me.id);
    try { me.ws.close(why); } catch { }
    if (me.id === 1) {        // no host, no game
      for (const p of this.people.values()) try { p.ws.close(4002); } catch { }
      this.people.clear();
    } else for (const p of this.people.values()) this.send(p.ws, 0, new Uint8Array([3, me.id]));
    this.post();
  }
}
