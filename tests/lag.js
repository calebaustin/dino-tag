// A bad internet connection, for testing: node lag.js LISTEN TARGET. Every hop is 40-90 ms late, with a stall now and then.
const net = require("net"), [, , from, to] = process.argv;
const slow = (a, b) => {      // strictly first in, first out: late is realistic, out of order is not
  const line = []; let due = 0, busy = false;
  const next = () => { if (!line.length) { busy = false; return; } busy = true; setTimeout(() => { const [, d] = line.shift(); if (d === null) b.end(); else if (b.writable) b.write(d); next(); }, Math.max(0, line[0][0] - Date.now())); };
  const add = d => { due = Math.max(due, Date.now() + 40 + Math.random() * 50 + (Math.random() < .004 ? 350 : 0)); line.push([due, d]); if (!busy) next(); };
  a.on("data", add); a.on("end", () => add(null)); a.on("error", () => b.destroy());
};
net.createServer(c => { const s = net.connect(+to, "127.0.0.1"); c.setNoDelay(); s.setNoDelay(); slow(c, s); slow(s, c); }).listen(+from);
