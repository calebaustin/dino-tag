// The meeting place for online play: a Cloudflare Worker with one small object per room.
// It passes messages between the people in a room and keeps nothing. A room lives only while its host is connected.
const LETTERS = "BCDFGHJKLMNPQRSTVWXZ";
const MOST = 6;             // people in a room
const BIGGEST = 131072;     // bytes in one message
const PER_SECOND = 262144;  // bytes from one person each second, on average

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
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

export class Room {
  constructor() { this.people = new Map(); this.next = 2; this.version = ""; }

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
    if (id === 1) { this.version = v; this.next = 2; }
    const others = [...this.people.keys()], me = { ws, id, spare: PER_SECOND * 3, at: Date.now() };
    this.people.set(id, me);
    this.send(ws, 0, new Uint8Array([1, id, others.length, ...others, ...new TextEncoder().encode(code)]));
    for (const o of others) this.send(this.people.get(o).ws, 0, new Uint8Array([2, id]));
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
      if (who === 0) { if (me.id === 1 && n === 1 && b[i + 3] !== 1) { const out = this.people.get(b[i + 3]); if (out) this.leave(out, 4000); } }
      else if (this.people.has(who)) { if (!to.has(who)) to.set(who, []); b[i] = me.id; to.get(who).push(b.subarray(i, i + 3 + n)); }
      i += 3 + n;
    }
    for (const [who, parts] of to) {
      const all = new Uint8Array(parts.reduce((s, p) => s + p.length, 0)); let at = 0;
      for (const p of parts) { all.set(p, at); at += p.length; }
      try { this.people.get(who)?.ws.send(all); } catch { }
    }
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
  }
}
