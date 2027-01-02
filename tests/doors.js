// Who the meeting place lets in: a room takes six, a seventh is refused, and so is a different version. Then the list of open games.  node doors.js ws://...
const at = process.argv[2], open = (p) => new Promise(ok => { const w = new WebSocket(at + p); w.binaryType = "arraybuffer"; w.onmessage = e => { const b = new Uint8Array(e.data); if (b[0] === 0 && b[3] === 1) ok({ w, id: b[4], code: new TextDecoder().decode(b.slice(6 + b[5])) }); }; w.onclose = e => ok({ refused: e.code }); });
const V = 990 + Math.floor(Math.random() * 9000), wait = ms => new Promise(ok => setTimeout(ok, ms));
(async () => {
  const host = await open(`/host?v=${V}`), all = [host], odd = await open(`/join/${host.code}?v=1`);
  for (let i = 0; i < 5; i++) all.push(await open(`/join/${host.code}?v=${V}`));
  const seventh = await open(`/join/${host.code}?v=${V}`), ids = all.map(p => p.id);
  const list = async v => (await (await fetch(at.replace("ws", "http") + "/rooms?v=" + v)).json()), say = (p, ...b) => p.w.send(new Uint8Array([0, 5, 0, 2, ...b]));
  const two = await open(`/host?v=${V}`);
  say(two, 1, 4, 3, 2); say(host, 1, 6, 1, 0); say(all[3], 1, 6, 1, 0); await wait(2200);
  const seen = await list(V), other = await list(1);
  two.w.close(); await wait(2200);
  const gone = !(await list(V)).length;
  const listed = JSON.stringify(seen) === JSON.stringify([[two.code, 1, 4, 3, 2]]) && !other.length;      // the full one isn't offered
  console.log(listed && gone ? "LIST PASS" : "LIST FAIL", JSON.stringify(seen), gone);
  const good = ids.join() === "1,2,3,4,5,6" && seventh.refused === 4000 && odd.refused === 4003;
  console.log(good ? "DOORS PASS" : "DOORS FAIL", ids.join(), "seventh", seventh.refused, "other version", odd.refused); process.exit(good && listed && gone ? 0 : 1);
})();
