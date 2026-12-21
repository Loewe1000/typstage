// The mechanics of the three devices, read by `model()`. `m` is its toolbox
// (turn, move, reshape and fade groups); camera, cross-fade, labels and the
// change of slide are the package's business.
// m.run carries what is in motion and travels along to the next slide.
var TAU = Math.PI * 2, RAD = Math.PI / 180, bubble = [];
var sin = Math.sin, cos = Math.cos, min = Math.min, max = Math.max, abs = Math.abs;
var clamp = m.clamp, ease = m.ease;
function mod(a, n) { return ((a % n) + n) % n; }
// Rounded rectangle
function rounded(x0, y0, x1, y1, r) {
  var p = [];
  [[x1 - r, y0 + r, -90], [x1 - r, y1 - r, 0], [x0 + r, y1 - r, 90], [x0 + r, y0 + r, 180]].forEach(function (e) {
    for (var i = 0; i <= 6; i++) { var a = (e[2] + i * 15) * RAD; p.push(e[0] + r * cos(a), e[1] + r * sin(a)); } });
  return p;
}
// Ridges of a gear seen edge-on: only its front is visible
function ridges(prefix, n, w, x0, x1, y, r) {
  for (var i = 0; i < n; i++) {
    var a = w + i * TAU / n, on = sin(a) > .04, h = y + r * cos(a);
    m.fade(prefix + i, on ? 1 : 0); if (on) m.outline(prefix + i, [x0, h, x1, h]);
  }
}

// A dash pattern that closes without a seam around the belt
var beltDash = null;
function beltPattern() {
  if (!beltDash) { var l = m.length("belt"), t = l / Math.round(l / .34); beltDash = [t * .41, t * .59]; }
  return beltDash;
}

function light(h) { m.fade("lit", h); }
return {
  generator: {
    start: function (state) { m.run = { w: state.running ? 1 : 0, v: state.running ? 1 : 0, bright: state.running ? 1 : 0 }; },
    step: function (dt, state) {
      var run = m.run;
      run.v += (state.running - run.v) * (1 - Math.exp(-dt / .7));
      if (!state.running && run.v < .01) { run.v = 0; }
      run.w += run.v * .5 * TAU * dt;
      run.bright += (ease((run.v - .35) / .55) - run.bright) * (1 - Math.exp(-dt / .25));
    },
    draw: function () {
      var run = m.run;
      var w = run.w, c = cos(w), front = sin(w) > 0, y = 1.82, r = .13;
      var a = -.24 * c, b = 2.5 * c;
      ["front", "behind"].forEach(function (s) {
        var on = (s === "front") === front ? 1 : 0;
        m.fade("arm-" + s, on); m.fade("grip-" + s, on);
        if (!on) return;
        m.outline("arm-" + s, rounded(.86, y + min(a, b) - r, 1.14, y + max(a, b) + r, r));
        m.move("grip-" + s, 0, 2.34 * (c - 1));
      });
      ridges("big", m.data.teeth[0], w, 2.47, 2.73, y, .575);
      var u = -w * m.data.teeth[0] / m.data.teeth[1];
      ridges("small", m.data.teeth[1], u, 2.42, 2.78, 1.07, .165);
      ridges("ring", 3, u, 5, 5.18, 1.07, .16);
      for (var i = 0; i < 6; i++) {
        var mi = mod(u + i * TAU / 6, TAU), lo = clamp(mi - .27, 0, Math.PI), hi = clamp(mi + .27, 0, Math.PI);
        if (mi > TAU - .27) { lo = 0; hi = mi + .27 - TAU; }
        if (hi - lo < .02) { m.fade("bar" + i, 0); continue; }
        m.fade("bar" + i, 1);
        var o = 1.07 + .39 * cos(lo), n = 1.07 + .39 * cos(hi);
        m.outline("bar" + i, [3.36, n, 4.68, n, 4.68, o, 3.36, o]);
      }
      m.fade("arrow", 1 - ease(run.v * 1.6)); light(run.bright);
    }
  },
  car: {
    // n = windings of the spring, w = wheel angle, x = distance
    start: function (state) {
      var wound = state.spring === "wound" || state.spring === "driving";
      m.run = { n: wound ? 5.2 : 3.2, w: 0, x: 0, v: 0, k: 0, engaged: wound ? 1 : 0, pr: 0, phase: state.spring === "loop" ? "winding" : state.spring, t: 0 };
    },
    change: function (state, old) {
      var run = m.run; if (state.spring === old.spring) return;
      run.phase = state.spring === "loop" ? "winding" : state.spring; run.t = 0;
      if (state.spring === "loop" && run.n > 4.2) run.phase = "driving";
      if (run.phase === "driving" && run.n < 4.8) run.n = 5.2;
    },
    step: function (dt, state) {
      var run = m.run;
      run.t += dt;
      var speed = 0, p = run.phase;
      if (p === "winding") {
        speed = run.n < 5.2 ? .31 * ease(run.t / .6) * min(1, (5.2 - run.n) * 6 + .08) : 0;
        if (run.n >= 5.19 && state.spring === "loop" && run.t > 7.6) { run.phase = "driving"; run.t = 0; }
      } else if (p === "driving") {
        // A wound spring pulls harder: the car slows down towards the end.
        var left = clamp((run.n - 3.2) / 2, 0, 1);
        speed = run.t < .35 ? 0 : -.36 * ease((run.t - .35) / .9) * min(1, (.3 + .7 * left) * min(1, left * 14 + .02));
        if (left <= .003) speed = 0;
        if (left <= .003 && state.spring === "loop" && run.t > 9.5) { run.phase = "winding"; run.t = 0; }
      } else if (p === "idle") run.n += (3.2 - run.n) * (1 - Math.exp(-dt / .35));
      else if (p === "wound") run.n += (5.2 - run.n) * (1 - Math.exp(-dt / .2));
      run.n = clamp(run.n + speed * dt, 3.2, 5.2);
      run.engaged += ((p === "driving" || p === "wound" ? 1 : 0) - run.engaged) * (1 - Math.exp(-dt / .09));
      run.v = p === "driving" ? -speed : run.v * Math.exp(-dt / .25);  // turns of the spring gear per second
      var dw = run.v * TAU * dt * 28 / 12; run.w -= dw; run.x += dw * m.data.r;
      run.k = p === "winding" ? ease(run.t / .5) * (run.n < 5.19 ? 1 : 0) : 0;
    },
    draw: function () {
      var run = m.run;
      var f = m.data.spring, A = [m.data.hx, m.data.ry], R0 = m.data.pinion, zs = 28, zr = 16, i;
      var ws = run.n * TAU;  // angle of the spring gear = outer end of the spring
      m.turn("spring-gear", ws, f[0], f[1]);
      var p = [], u = clamp((run.n - 3.2) / 2, 0, 1), e = .78 + .95 * u;
      for (i = 0; i <= 240; i++) { var t = i / 240, a = t * ws, q = .12 + .58 * Math.pow(t, e); if (t > .93) q += (.7 - q) * ease((t - .93) / .07); p.push(f[0] + q * cos(a), f[1] + q * sin(a)); }
      m.outline("spring", p); m.move("spring-end", .7 * cos(ws) - .7, .7 * sin(ws));
      // Swinging pinion: out of mesh while winding, in mesh while driving
      var arm = Math.hypot(R0[0] - A[0], R0[1] - A[1]), wa = Math.atan2(R0[1] - A[1], R0[0] - A[0]), wb = wa - .2 * (1 - run.engaged);
      var P = [A[0] + arm * cos(wb), A[1] + arm * sin(wb)];
      function mesh(al, wt, za, zb) { var ca = .25 * Math.PI / za, cb = .25 * Math.PI / zb, k = (al - wt - ca) * za / TAU; return al + Math.PI - cb - (.5 - k) * TAU / zb; }
      if (run.engaged > .5) run.pr = mesh(Math.atan2(P[1] - f[1], P[0] - f[0]), ws, zs, zr);
      m.place("pinion", m.shift(P[0] - R0[0], P[1] - R0[1]), m.rotate(run.pr, R0[0], R0[1]));
      m.turn("axle-gear", mesh(Math.atan2(A[1] - P[1], A[0] - P[0]), run.pr, zr, 12), A[0], A[1]);
      // The key is fixed to the shaft and turns with the spring gear.
      var ks = ws * 4.2, c = cos(ks); if (abs(c) < .07) c = c < 0 ? -.07 : .07;
      m.place("key", m.shift(0, 1.75), m.scale(1, c), m.shift(0, -1.75));
      m.aim("key", .72, 1.75 + .5 * abs(c));
      ridges("bevel", 8, ks, 3.92, 4.12, 1.75, .17);
      ["wheel-r", "wheel-f"].forEach(function (r, j) { m.turn(r, run.w, j ? m.data.vx : m.data.hx, m.data.ry); });
      m.move("floor", -mod(run.x, 2), 0); m.move("scenery", -mod(run.x, m.data.floor), 0); m.fade("scenery", .4, 1);
      m.fade("rear-wheel", .3, 1); m.fade("fender", .45, 1);
      m.fade("arrow", run.phase === "idle" ? 1 : run.phase === "winding" ? 1 - ease(run.t / .6) : 0);
    }
  },
  steam: {
    start: function (state) { var f = state.fire, d = state.steam; m.run = { w: .6, v: d, heat: f, glow: f, bright: d, s: 3, smoke: 5, flow: 0 }; },
    step: function (dt, state) {
      var run = m.run;
      run.glow += (state.fire - run.glow) * (1 - Math.exp(-dt / .45));
      run.heat += (state.fire - run.heat) * (1 - Math.exp(-dt / 1.5));
      // The flywheel is heavy and gathers speed slowly. The lamp follows the wheel.
      var target = state.steam * state.fire, d = target - run.v;
      run.v = clamp(run.v + clamp(d, -dt / 2.6, dt / 3.4), 0, 1);
      run.w -= run.v * .62 * TAU * dt;
      run.bright += (ease((run.v - .45) / .5) - run.bright) * (1 - Math.exp(-dt / .25));
      run.s += dt * (.25 + .75 * run.heat); run.smoke += dt; run.flow += dt * run.v;
    },
    draw: function () {
      var run = m.run;
      var R = m.data.wheel, r = m.data.crank, w = run.w, i, x, y, t;
      var zx = R[0] + r * cos(w), zy = R[1] + r * sin(w);
      var kx = zx - Math.sqrt(m.data.rod * m.data.rod - (zy - R[1]) * (zy - R[1]));
      m.turn("spokes", w, R[0], R[1]);
      m.move("crank-pin", zx - R[0], zy - R[1] - r); m.move("crosshead", kx - 8.7, 0);
      m.outline("slide-rod", [8.1, 1.92, kx, 1.92, kx, 2.08, 8.1, 2.08]);
      var dx = zx - kx, dy = zy - R[1], l = Math.hypot(dx, dy), nx = -dy / l * .09, ny = dx / l * .09;
      m.outline("rod", [kx + nx, R[1] + ny, zx + nx, zy + ny, zx - nx, zy - ny, kx - nx, R[1] - ny]);
      var pis = kx - m.data.piston;
      m.aim("piston", pis, 2.15); m.aim("rod", kx + .45 * dx, R[1] + .45 * dy);
      m.move("piston", pis - 7.4, 0); m.outline("piston-rod", [pis, 1.93, 8.05, 1.93, 8.05, 2.07, pis, 2.07]);
      m.outline("cylinder-steam", [6.6, 1.6, pis - .12, 1.6, pis - .12, 2.4, 6.6, 2.4]);
      // Power stroke (piston to the right): steam pushes. On the way back it escapes.
      run.pressure = (run.pressure == null ? .5 : run.pressure) + ((sin(w) > 0 ? 1 : .25) - (run.pressure == null ? .5 : run.pressure)) * .18;
      m.fade("cylinder-steam", run.v < .02 ? .25 * run.heat : run.pressure);
      m.dash("steam-flow", [.16, .26], -run.flow * 1.5); m.fade("steam-flow", ease(run.v * 3) * .8);
      var g = m.data.gen, wg = w * m.data.drive / m.data.pulley;
      m.turn("pulley", wg, g[0], g[1]); m.turn("rotor", wg, g[0], g[1]);
      // The path runs counterclockwise, the wheel clockwise: shift against the path.
      m.dash("belt", beltPattern(), -w * m.data.drive);
      // Flames
      [2.95, 3.7, 4.45].forEach(function (fx, j) {
        var h = run.glow * (1 + .09 * sin(m.time * 9 + j * 2.1) + .07 * sin(m.time * 15.7 + j * 4)), b = .25 + .75 * run.glow, n = 5 * RAD * sin(m.time * 6.3 + j * 1.7);
        m.place("flame" + j, m.shift(fx, .8), m.skew(-n), m.scale(b, max(.01, h)), m.shift(-fx, -.8));
        m.fade("flame" + j, clamp(run.glow * 3, 0, 1));
      });
      // Water: the hotter, the livelier
      var p = [], amp = .012 + .035 * run.heat, surface = function (x) { return 3.2 + amp * (sin(x * 3.1 + m.time * 3) + .7 * sin(x * 5.3 - m.time * 4.4)); };
      for (i = 0; i <= 40; i++) { x = 1.75 + 4 * i / 40; p.push(x, surface(x)); }
      for (i = 0; i <= 6; i++) { t = -i * 15 * RAD; p.push(5.25 + .5 * cos(t), 2.75 + .5 * sin(t)); }
      for (i = 0; i <= 6; i++) { t = (-90 - i * 15) * RAD; p.push(2.25 + .5 * cos(t), 2.75 + .5 * sin(t)); }
      m.outline("water", p);
      for (i = 0; m.has("bubble" + i); i++) {
        var b0 = bubble[i] || (bubble[i] = m.points("bubble" + i)), n2 = b0.length / 2, by = 0; for (var j = 1; j < b0.length; j += 2) by += b0[j] / n2;
        t = mod(run.s * (.42 + .09 * (i % 4)) + i * .37, 1); y = 2.36 + t * .78;
        m.move("bubble" + i, .05 * sin(m.time * 4 + i * 2), y - by);
        m.fade("bubble" + i, ease((run.heat - .35) / .4) * min(1, t * 6) * min(1, (1 - t) * 9));
      }
      for (i = 0; i < 6; i++) { t = mod(run.s * .33 + i * .39, 1); m.move("wisp" + i, .05 * sin(m.time * 1.7 + i), -.12 + t * .36); m.fade("wisp" + i, ease((run.heat - .5) / .4) * sin(t * Math.PI)); }
      // Smoke rises, grows and dissolves
      for (i = 0; i < 7; i++) {
        t = mod(run.smoke * .2 + i / 7, 1); var size = .45 + t * 1.05;
        x = .22 * sin(i * 2.3 + t * 4) * t + .35 * t * t; y = t * 1.75 - .12;
        m.place("smoke" + i, m.shift(1.06 + x, 6 + y), m.scale(size), m.shift(-1.06, -6));
        m.fade("smoke" + i, ease((run.glow - .2) / .6) * min(1, t * 7) * (1 - ease((t - .45) / .55)));
      }
      m.fade("arrow", 1 - ease(run.v * 2)); light(run.bright);
    }
  }
}[m.data.device];
