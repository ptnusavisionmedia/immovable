/* The turret is a fixed set of meshes. Its instrument faces share a single drawn atlas. */
(() => {
  "use strict";
  const TAU = Math.PI * 2;
  const UP = [0, 1, 0];
  const add = (a, b) => a.map((v, i) => v + b[i]);
  const sub = (a, b) => a.map((v, i) => v - b[i]);
  const mul = (a, s) => a.map(v => v * s);
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const unit = a => mul(a, 1 / (Math.hypot(...a) || 1));
  const clamp = (v, min, max) => Math.max(min, Math.min(max, v));
  const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
  const rgb = hex => [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16) / 255);
  const metallic = ["#55594f", "#5b5e52", "#51564c", "#5e6155", "#525950"];
  const leverPivot = [1.23, .94, .24];
  const leverGrip = [1.23, 1.44, .14];
  const gripHalfWidth = .15;
  const gripRadius = .065;
  const leverTravel = 1.38;

  function rotateAboutX(vector, c, s) {
    return [vector[0], c * vector[1] - s * vector[2], s * vector[1] + c * vector[2]];
  }
  function leverPoint(point, c, s) {
    return add(leverPivot, rotateAboutX(sub(point, leverPivot), c, s));
  }

  function turnPoint(point, pivot, axis, c, s) {
    const d = sub(point, pivot);
    return add(pivot, axis === "x" ? rotateAboutX(d, c, s) : [c * d[0] - s * d[1], s * d[0] + c * d[1], d[2]]);
  }

  function randomStream(seed) {
    return () => {
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      return seed / 4294967296;
    };
  }
  function instrumentAtlas() {
    const canvas = document.createElement("canvas");
    canvas.width = 2048; canvas.height = 1024;
    const ctx = canvas.getContext("2d");
    const regions = {};
    const rand = randomStream(1929);
    function sheet(name, x, y, w, h, draw) {
      regions[name] = [x, y, w, h];
      ctx.save(); ctx.translate(x, y); ctx.beginPath(); ctx.rect(0, 0, w, h); ctx.clip();
      draw(w, h); ctx.restore();
    }
    function rect(x, y, w, h, color) { ctx.fillStyle = color; ctx.fillRect(x, y, w, h); }
    function line(points, color, width = 1) {
      ctx.strokeStyle = color; ctx.lineWidth = width; ctx.beginPath();
      points.forEach(([x, y], i) => i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.stroke();
    }
    function circle(x, y, r, fill, stroke, width = 1) {
      ctx.beginPath(); ctx.arc(x, y, r, 0, TAU);
      if (fill) { ctx.fillStyle = fill; ctx.fill(); }
      if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = width; ctx.stroke(); }
    }
    function type(txt, x, y, size, color, align = "left", font = "monospace") {
      ctx.fillStyle = color; ctx.font = "bold " + size + "px " + font; ctx.textAlign = align; ctx.fillText(txt, x, y);
    }
    function scuff(w, h, count, light, dark) {
      for (let i = 0; i < count; i++) {
        rect(rand() * w, rand() * h, 0.5 + rand() ** 3 * 11, .4 + rand() * 1.4, i % 3 ? light : dark);
      }
    }
    function screw(x, y, radius = 5) {
      circle(x, y, radius + 1, "#171a16"); circle(x, y - 1, radius, "#818276");
      line([[x - radius * .6, y + radius * .4], [x + radius * .6, y - radius * .4]], "#353930", 2);
    }
    function dial(x, y, r, angle) {
      circle(x, y + 5, r + 2, "#292b24"); circle(x, y, r + 1, "#898878");
      circle(x, y, r - 3, "#222821"); circle(x, y, r - 8, "#40463a");
      for (let i = 0; i < 20; i++) {
        const a = i * TAU / 20;
        line([[x + Math.cos(a) * (r - 8), y + Math.sin(a) * (r - 8)],
          [x + Math.cos(a) * (r - 3), y + Math.sin(a) * (r - 3)]], "#191c18", 2);
      }
      line([[x + Math.cos(angle) * r * .48, y + Math.sin(angle) * r * .48],
        [x + Math.cos(angle) * r * .82, y + Math.sin(angle) * r * .82]], "#d1c7a0", 3);
    }
    function gauge(x, y, r, a, caption) {
      circle(x, y + 4, r + 4, "#232720"); circle(x, y, r + 3, "#a49c7d");
      circle(x, y, r, "#3c423a"); circle(x, y, r - 5, "#cdc6a4");
      for (let j = 0; j <= 24; j++) {
        const theta = Math.PI * (.79 + j * 1.42 / 24), end = r - 9;
        const inner = end - (j % 4 ? r * .08 : r * .16);
        line([[x + Math.cos(theta) * inner, y + Math.sin(theta) * inner],
          [x + Math.cos(theta) * end, y + Math.sin(theta) * end]], "#4a4c3e", j % 4 ? 1.2 : 1.8);
      }
      type(caption, x, y + r * .27, Math.max(7, r * .15), "#5d604f", "center");
      line([[x - Math.cos(a) * 7, y - Math.sin(a) * 7], [x + Math.cos(a) * (r - 12), y + Math.sin(a) * (r - 12)]], "#913f2b", 2.5);
      circle(x, y, 4, "#4a4e43");
    }
    sheet("radio", 1, 1, 720, 390, (w, h) => {
      rect(0, 0, w, h, "#667060"); rect(7, 7, w - 14, h - 14, "#505a49");
      rect(15, 16, w - 30, h - 32, "#58604d"); scuff(w, h, 5500, "#ffffff17", "#1b201c38");
      rect(40, 41, 244, 253, "#272d25"); rect(45, 46, 234, 244, "#3c4236");
      for (let y = 59; y < 282; y += 10) {
        rect(56, y, 213, 4.8, "#1d241e"); rect(56, y + 4.8, 213, 1.1, "#747864");
      }
      rect(318, 39, 360, 116, "#2a3028"); rect(325, 46, 346, 102, "#aaa27c");
      rect(333, 53, 330, 88, "#e0cd8e");
      for (let i = 0; i <= 62; i++) {
        const dx = 340 + i * 5.07;
        rect(dx, 70, 1, i % 5 ? 11 : 20, "#5a5943");
        if (!(i % 10)) type(String(4 + i / 10), dx, 104, 12, "#4a4a37", "center");
      }
      rect(334, 110, 329, 2, "#8a7650"); rect(500, 55, 3, 82, "#ad5437");
      type("RECEIVER   •   FIELD SET", 498, 132, 11, "#5a5740", "center");
      dial(381, 226, 36, 4.2); dial(499, 226, 43, 5.1); dial(617, 226, 33, 3.6);
      [["GAIN", 381], ["TUNING", 499], ["BAND", 617]].forEach(([t, x]) => type(t, x, 293, 12, "#d7cfad", "center"));
      rect(44, 317, 235, 42, "#383d32"); type("U.S.  •  SIGNAL CORPS", 161, 340, 13, "#c9c4a0", "center");
      for (let x = 317; x < 670; x += 12) rect(x, 331, 7, 10, "#2e362b");
      [[22, 25], [698, 25], [22, 366], [698, 366]].forEach(p => screw(...p));
    });
    sheet("panel", 724, 1, 710, 390, (w, h) => {
      rect(0, 0, w, h, "#858573"); rect(6, 6, w - 12, h - 12, "#5e6653"); scuff(w, h, 4900, "#ffffff18", "#1a1a1930");
      rect(30, 30, 648, 20, "#414736"); type("GREYFORD    /    SIGNAL CONTROL", 43, 45, 13, "#d5cfaa");
      gauge(144, 142, 68, 4.1, "LINE"); gauge(355, 142, 68, 5.15, "FEED"); gauge(565, 142, 68, 3.76, "DRIVE");
      line([[40, 233], [670, 233]], "#ada78b", 2);
      type("TYPE", 127, 263, 13, "#e2dbb8", "center"); dial(126, 302, 24, 4);
      type("INDEX", 342, 264, 13, "#e2dbb8", "center"); dial(344, 305, 31, 4.9);
      type("I     II     III", 344, 358, 13, "#d8cfa9", "center");
      rect(521, 274, 100, 66, "#2d3229"); rect(530, 281, 82, 52, "#414a3e");
      circle(553, 307, 10, "#9a7241", "#2a3128", 4); circle(590, 307, 10, "#687254", "#2a3128", 4);
      [[18, 20], [692, 20], [18, 368], [692, 368]].forEach(p => screw(...p));
    });
    sheet("map", 2, 397, 825, 580, (w, h) => {
      rect(0, 0, w, h, "#d1c9a7");
      for (let j = 0; j < 100; j++) {
        const cx = rand() * w, cy = rand() * h, size = 10 + rand() * 70;
        const count = 2 + Math.floor(rand() * 3);
        for (let k = 0; k < count; k++) {
          const rr = size * (1 - k * .16);
          ctx.beginPath();
          for (let n = 0; n <= 32; n++) {
            const a = n / 32 * TAU, r = rr * (1 + .16 * Math.sin(a * 3 + j) + .1 * Math.sin(a * 5 + j * 2));
            const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r * .6;
            if (!n) ctx.moveTo(x, y); else ctx.lineTo(x, y);
          }
          ctx.strokeStyle = "#89907588"; ctx.lineWidth = 1; ctx.stroke();
        }
      }
      const river = [[-10, 110], [80, 121], [144, 151], [226, 148], [277, 181], [355, 191], [402, 223], [510, 222], [612, 311], [716, 365], [840, 345]];
      line(river, "#788f87", 11); line(river, "#a6b6a6", 7);
      for (const road of [[[80, 580], [173, 451], [230, 420], [373, 384], [476, 300], [543, 204], [710, 104], [770, -10]], [[220, -10], [270, 100], [324, 160], [356, 266], [476, 300], [593, 327], [758, 295], [840, 254]]]) {
        line(road, "#736e58", 6); line(road, "#e0d5ae", 3.5);
      }
      for (let x = 26; x < w; x += 75) line([[x, 16], [x, h - 14]], "#6f766b78");
      for (let y = 26; y < h; y += 75) line([[16, y], [w - 16, y]], "#6f766b78");
      line([[14, 14], [w - 14, 14], [w - 14, h - 14], [14, h - 14], [14, 14]], "#5c6456", 2);
      rect(31, 27, 225, 41, "#d0c7a5"); type("GREYFORD", 40, 57, 30, "#4b5448");
      type("N", w - 56, 62, 16, "#4b5448");
      line([[w - 51, 84], [w - 51, 118]], "#4b5448", 3);
      line([[w - 58, 95], [w - 51, 81], [w - 44, 95]], "#4b5448", 3);
      type("D4", 475, 283, 17, "#6f514d"); type("DEPOT", 308, 251, 12, "#5a584a"); type("WATER TOWER", 514, 335, 12, "#5a584a");
      scuff(w, h, 5500, "#fff7dc29", "#675d4525");
      rect(w * .5, 0, 2, h, "#5e594824"); rect(0, h * .5, w, 2, "#5e594824");
    });
    sheet("plaque", 1438, 1, 600, 130, (w, h) => {
      rect(0, 0, w, h, "#3c4439"); rect(5, 5, w - 10, h - 10, "#73755e");
      rect(8, 8, w - 16, h - 16, "#41483b");
      type("TURRET  No. 04", w / 2, 74, 54, "#d4cdae", "center");
      type("FIELD  SIGNAL  SECTION    •    GREYFORD", w / 2, 108, 17, "#b5b394", "center");
      screw(19, 19); screw(w - 19, h - 19);
    });
    sheet("hazard", 1438, 135, 514, 83, (w, h) => {
      rect(0, 0, w, h, "#79774b");
      for (let i = -h; i < w; i += 85) {
        ctx.fillStyle = "#343a30"; ctx.beginPath(); ctx.moveTo(i, h); ctx.lineTo(i + 49, h); ctx.lineTo(i + 49 + h, 0); ctx.lineTo(i + h, 0); ctx.fill();
      }
      scuff(w, h, 1600, "#978c5d88", "#3b403955");
    });
    sheet("stencil", 850, 422, 530, 126, (w,h) => {
      type("04  /  AFT", 6, 70, 68, "#c8c2a07f");
      type("SERVICE ACCESS", 9, 106, 23, "#c8c2a088");
      ctx.globalCompositeOperation="destination-out";
      scuff(w,h,3000,"#00000090","#00000060");
    });
    sheet("glow", 1480, 282, 256, 256, (w, h) => {
      const g = ctx.createRadialGradient(128, 128, 0, 128, 128, 127);
      g.addColorStop(0, "rgba(255,208,125,.55)"); g.addColorStop(.15, "rgba(255,183,81,.27)");
      g.addColorStop(.47, "rgba(244,149,54,.10)"); g.addColorStop(1, "rgba(248,135,40,0)");
      ctx.fillStyle = g; ctx.fillRect(0, 0, w, h);
    });
    return { canvas, regions };
  }

  class Mesh {
    constructor(atlas) { this.atlas = atlas; this.vertices = []; this.faces = []; this.groups = []; }
    // Semua muka sesudah panggilan ini (sampai grup berikutnya) berputar pada satu poros.
    beginGroup(name, axis, pivot) { this.groups.push({name, axis, pivot, vertex: this.vertices.length / 12, face: this.faces.length}); }
    face(points, color, image, emission = 0) {
      const normal = unit(cross(sub(points[1], points[0]), sub(points[2], points[0])));
      const tint = rgb(color);
      const region = image && this.atlas.regions[image];
      const uv = region ? [[0, 1], [1, 1], [1, 0], [0, 0]].map(([u, v]) =>
        [(region[0] + 1 + u * (region[2] - 2)) / 2048, (region[1] + 1 + v * (region[3] - 2)) / 1024]) : null;
      const order = points.length === 3 ? [0, 1, 2] : [0, 1, 2, 0, 2, 3];
      for (const i of order) this.vertices.push(...points[i], ...normal, ...tint, ...(uv ? uv[i] : [-1, -1]), emission);
      this.faces.push({ points, normal, tint, image, emission });
    }
    box(x, y, z, w, h, d, color) {
      const x0 = x - w / 2, x1 = x + w / 2, y0 = y - h / 2, y1 = y + h / 2, z0 = z - d / 2, z1 = z + d / 2;
      const corners = [[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0],[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]];
      for (const indices of [[4,5,6,7],[1,0,3,2],[0,4,7,3],[5,1,2,6],[7,6,2,3],[0,1,5,4]]) this.face(indices.map(i => corners[i]), color);
    }
    pipe(a, b, radius, color, segments = 8, radiusB = radius, emission = 0) {
      const axis = unit(sub(b, a)), u = unit(cross(axis, Math.abs(axis[1]) > .9 ? [1, 0, 0] : UP)), v = cross(axis, u);
      const ring = n => add(mul(u, Math.cos(n * TAU / segments)), mul(v, Math.sin(n * TAU / segments)));
      for (let i = 0; i < segments; i++) {
        const ra = ring(i), rb = ring(i + 1);
        const a0 = add(a, mul(ra, radius)), a1 = add(a, mul(rb, radius));
        const b0 = add(b, mul(ra, radiusB)), b1 = add(b, mul(rb, radiusB));
        this.face([a0, a1, b1, b0], color, null, emission);
        this.face([a, a1, a0], color, null, emission); this.face([b, b0, b1], color, null, emission);
      }
    }
    front(x, y, z, w, h, image, color = "#ffffff", emission = .17) {
      this.face([[x - w/2, y - h/2, z], [x + w/2, y - h/2, z], [x + w/2, y + h/2, z], [x - w/2, y + h/2, z]], color, image, emission);
    }
  }

  function buildRoom(m) {
    const rand = randomStream(1944);
    const box = (...args) => m.box(...args), pipe = (...args) => m.pipe(...args);
    const pin = (x,y,z,r=.047) => pipe([x,y,z-.012],[x,y,z+.025],r,"#858574",6);
    box(0, 2.2, -4.22, 12.4, 5.5, .17, "#42473e");
    box(0, -.18, -.7, 12, .25, 8.0, "#484a3b");
    box(0, 4.81, -.7, 12, .25, 8, "#43483f");
    for (const side of [-1, 1]) {
      box(5.64 * side, 2.1, -.5, .18, 5.4, 8.0, "#565b4d");
      for (let i = 0; i < 6; i++) box(side * 5.49, 2.22, -3.7 + i * 1.22, .18, 4.9, .13, "#30372e");
    }
    for (let i = 0; i < 8; i++) {
      const x = -5.18 + i * 1.49;
      for (let j = 0; j < 3; j++) {
        const y = .67 + j * 1.54;
        box(x,y,-4.08,1.465,1.51,.20,metallic[(i + j * 2) % metallic.length]);
        for (const edge of [-.63,.63]) for (const h of [-.63,.63]) pin(x+edge,y+h,-3.966,.035);
        for (let k=0;k<5;k++) box(x+(rand()-.5)*1.1,y+(rand()-.5)*1.25,-3.973,.045+rand()*.15,.006,.012,"#717363");
      }
      box(x-.72,2.28,-3.89,.11,4.9,.20,"#383f35");
      box(x-.75,2.28,-3.76,.038,4.85,.024,"#727567");
    }
    for (let t=0;t<6;t++) {
      const z=-3.7+t*1.34;
      box(0,4.52,z,11.3,.30,.17,"#363d34"); box(0,4.36,z,11.3,.09,.38,"#555b4c");
      box(0,-.034,z,11.7,.035,.05,"#676957");
    }
    for (const height of [3.92,4.13]) {
      pipe([-5.5,height,-3.48],[5.45,height,-3.48],.095,"#758074",10);
      for(let x=-4.8;x<5.4;x+=1.34) pipe([x,height,-3.48],[x+.075,height,-3.48],.115,"#3b4137",10);
    }
    // Recessed wall vent and the two lengths of conduit on the port bulkhead.
    box(-3.63,2.73,-3.76,1.68,1.36,.31,"#333c34"); box(-3.63,2.73,-3.57,1.49,1.17,.11,"#242c26");
    for(let i=0;i<10;i++) box(-3.63,2.23+i*.108,-3.43,1.41,.053,.14,"#657062");
    m.front(-3.57,1.69,-3.95,1.19,.34,"stencil","#d7d9c6",.12);
    // Two cloth-bound cables sag along the bulkhead and drop behind the radio.
    for(let c=0;c<2;c++){
      const z=-3.24+c*.08, h=.075*c;
      const cable=[[-5.23,3.93+h,z],[-4.73,3.68+h,z],[-4.32,3.61+h,z],[-3.87,3.66+h,z],
        [-3.44,3.79+h,z],[-3.12,3.83+h,z],[-2.88,3.74+h,z],[-2.74,3.45+h,z],
        [-2.70,2.73+h,z],[-2.64,1.83+h,z],[-2.45,.73,z]];
      for(let i=0;i<cable.length-1;i++)pipe(cable[i],cable[i+1],.029,"#323a31",6);
    }
    for(const x of [-4.96,-4.72]) {
      pipe([x,.1,-3.35],[x,3.68,-3.35],.10,"#657063",10);
      for(let y=.32;y<3.7;y+=.73) pipe([x,y,-3.35],[x,y+.078,-3.35],.126,"#414b40",10);
    }
    // Enclosed drive housing, flanges and central handwheel.
    box(.62,2.42,-3.32,3.8,2.43,.98,"#474c40"); box(.62,2.42,-2.79,3.44,2.21,.16,"#656a55");
    box(.62,2.42,-2.66,3.24,1.98,.14,"#505842");
    for(const x of [-.83,2.05]) for(const y of [1.59,3.23]) pin(x,y,-2.56,.065);
    pipe([-.33,2.44,-2.58],[-.33,2.44,-1.95],.68,"#3d453b",20);
    pipe([-.33,2.44,-2.0],[-.33,2.44,-1.81],.49,"#7c7a62",16);
    const cx=-.33, cy=2.44, cz=-1.70, radius=.83;
    for(let i=0;i<8;i++){
      const a=i*TAU/8+.1, x=cx+Math.cos(a)*.598, y=cy+Math.sin(a)*.598;
      pin(x,y,-1.934,.036);
    }
    m.front(1.27,3.22,-2.55,1.17,.28,"plaque","#ffffff",.22);
    m.front(1.24,1.74,-2.57,.99,.12,"hazard");
    // Busur elevasi: pelat gading bertanda, jarumnya bagian bergerak.
    box(1.22,2.46,-2.555,1.04,1.04,.05,"#2f362c"); box(1.22,2.46,-2.52,.96,.96,.03,"#c9c1a0");
    for(let i=0;i<=6;i++){
      const a=i*Math.PI/12, long=i%2?.09:.15;
      pipe([.86+Math.cos(a)*(.74-long),2.1+Math.sin(a)*(.74-long),-2.495],[.86+Math.cos(a)*.74,2.1+Math.sin(a)*.74,-2.495],i%3?.009:.016,"#3d4136",5);
    }
    // Cast housing on the starboard side, with collars and a toothed lifting rail.
    box(3.54,2.27,-3.43,1.69,2.82,.82,"#4b5142");
    for(const x of [2.77,4.18]) {
      pipe([x,.35,-2.81],[x,3.55,-2.81],.17,"#66705f",10);
      for(let y=.66;y<3.5;y+=.74) pipe([x,y,-2.81],[x,y+.11,-2.81],.20,"#41493e",10);
    }
    box(3.49,2.4,-2.87,.68,1.75,.49,"#333d32");
    for(let y=1.57;y<3.32;y+=.124) box(3.49,y,-2.53,.53,.045,.19,"#7c8069");
    // Practical lamps with metal guards and a soft halo.
    function lamp(x,y,z,size=1) {
      box(x,y+.28*size,z,.62*size,.17*size,.38*size,"#393d30");
      pipe([x,y+.18*size,z],[x,y-.20*size,z],.144*size,"#e6ab5a",10,.137*size,.96);
      box(x,y-.25*size,z,.46*size,.09*size,.30*size,"#535543");
      for(const dx of [-.135,0,.135]) box(x+dx*size,y,z+.143*size,.019*size,.42*size,.026*size,"#4e503f");
      for(const h of [-.12,.03,.15]) box(x,y+h*size,z+.15*size,.34*size,.017*size,.025*size,"#57553f");
    }
    lamp(-2.6,3.27,-2.51,1.08); lamp(2.6,3.12,-2.34,.84);
    // Single continuous workbench and its different instrument stations.
    box(0,.66,-.07,7.15,.18,1.69,"#515746");
    box(0,.57,.78,7.19,.19,.17,"#3c4337"); box(0,.66,.871,7.05,.045,.035,"#8c8970");
    for(const x of [-3.22,-1.18,1.17,3.22]) box(x,.21,.43,.15,.78,.27,"#4a5242");
    box(-2.27,1.11,-.45,1.83,.87,.80,"#424b3e");
    box(-2.27,1.13,-.017,1.94,1.01,.11,"#30382f");
    m.front(-2.27,1.13,.046,1.84,.92,"radio","#ffffff",.39);
    for(const x of [-3.26,-1.28]) {
      pipe([x,.86,.06],[x,.86,.18],.034,"#85836e",8);
      pipe([x,.86,.18],[x,1.37,.18],.033,"#9a9781",8); pipe([x,1.37,.18],[x,1.37,.06],.034,"#85836e",8);
    }
    for(let i=0;i<12;i++) box(-3.02+i*.135,1.596,-.43,.071,.025,.59,"#68705b");
    // Curled cord, chunky handset and a gooseneck microphone.
    box(-2.52,.804,.52,.75,.13,.23,"#282f28");
    for(const x of [-2.85,-2.19]) box(x,.85,.52,.20,.16,.26,"#343c30");
    for(let i=0;i<27;i++) {
      const t=i/26;
      const p=n=>[-2.04+n*.75,.82+Math.sin(n*TAU*7)*.034,.49+Math.cos(n*TAU*7)*.046];
      if(i<26) pipe(p(t),p((i+1)/26),.016,"#262e27",5);
    }
    box(.01,1.02,-.49,1.95,.63,.85,"#4b5344");
    const panelFace=[[-1.03,.80,.51],[1.03,.80,.51],[1.03,1.42,-.15],[-1.03,1.42,-.15]];
    m.face(panelFace,"#ffffff","panel",.34);
    m.face([[-1.03,.78,-.71],[-1.03,.80,.51],[-1.03,1.42,-.15],[-1.03,1.42,-.71]],"#46503f");
    m.face([[1.03,.80,.51],[1.03,.78,-.71],[1.03,1.42,-.71],[1.03,1.42,-.15]],"#46503f");
    box(.01,1.40,-.43,2.07,.08,.56,"#606a54");
    for(const x of [-1.055,1.055]) pipe([x,.80,.50],[x,1.43,-.16],.045,"#777d63",6);
    box(1.23,.81,.25,.30,.12,.49,"#394033");
    for (const x of [1.12,1.34]) {
      box(x,.89,.24,.035,.13,.18,"#636856");
      pipe([x-.024,.94,.24],[x+.024,.94,.24],.085,"#555c4e",10);
    }
    pipe([1.076,.94,.24],[1.385,.94,.24],.037,"#969583",8);
    // Raised drawing board, its clip, and a pencil held in its groove.
    const mapQuad=[[1.57,.865,.67],[3.39,.865,.67],[3.39,1.246,-.66],[1.57,1.246,-.66]];
    m.face([[1.47,.82,.76],[3.48,.82,.76],[3.48,1.26,-.78],[1.47,1.26,-.78]],"#725d40");
    m.face(mapQuad,"#ffffff","map",.32);
    box(2.47,1.241,-.68,.40,.045,.13,"#555c4c"); box(2.47,1.27,-.68,.25,.038,.10,"#aaa58b");
    pipe([2.05,.82,.78],[2.63,.82,.78],.019,"#bd965c",6);
    pipe([2.63,.82,.78],[2.70,.82,.78],.019,"#ddd2ae",6,.003);
    // Task lamp over the drawing table.
    pipe([3.53,.75,-.64],[3.53,1.86,-.64],.039,"#7b7c67",8);
    pipe([3.53,1.86,-.64],[3.06,2.01,-.58],.053,"#5b6250",8);
    pipe([3.05,2.02,-.56],[3.05,1.82,-.56],.12,"#62694e",12,.29);
    pipe([3.05,1.822,-.56],[3.05,1.809,-.56],.251,"#f0c77a",12,.25,.9);
    // A few foreground signs of use: chipped worktop and the operator's foot rail.
    for(let i=0;i<70;i++) box((rand()-.5)*6.8,.754,.58+rand()*.17,.018+rand()*.11,.003,.006,"#8a8c74");
    pipe([-3.24,.26,1.08],[3.36,.26,1.08],.055,"#6c705c",10);
    m.front(-2.6,3.27,-2.25,1.47,1.47,"glow","#ffffff",1);
    m.front(2.6,3.12,-2.13,1.17,1.17,"glow","#ffffff",1);
    // The moving assembly occupies a contiguous range of the same static vertex buffer.
    // Stasiun pemuat di sisi kiri: pangkal laras, baki muat, rak peluru, peti mesiu.
    const bx=-4.2, by=1.55;
    pipe([bx,by,-4.0],[bx,by,-2.45],.46,"#4a5043",16);
    pipe([bx,by,-2.62],[bx,by,-2.45],.55,"#3a4137",16);
    pipe([bx,by,-2.45],[bx,by,-2.435],.215,"#0f120d",14);
    for(let i=0;i<8;i++){const a=i*TAU/8+.2;pin(bx+Math.cos(a)*.42,by+Math.sin(a)*.42,-2.45,.04);}
    box(bx+.3,by+.47,-2.37,1.5,.07,.11,"#555b4b"); box(bx+.3,by-.47,-2.37,1.5,.07,.11,"#555b4b");
    box(bx,1.3,-1.72,.48,.06,1.4,"#5d6352");
    for(const side of [-1,1]) box(bx+side*.25,1.37,-1.72,.04,.14,1.4,"#707562");
    for(const z of [-2.25,-1.15]) box(bx,.62,z,.1,1.32,.1,"#454c3f");
    box(bx,1.42,.62,.3,.36,.1,"#454c3f"); box(bx,.62,.62,.1,1.32,.1,"#454c3f");
    box(-5.27,1.05,-.3,.46,2.1,2.5,"#39402f");
    for(const y of [.22,1.42]) box(-5.07,y,-.3,.5,.06,2.5,"#555b49");
    const shellColors={Lentera:"#d9a441",Tirai:"#c9cdbf",Godam:"#a8402e"};
    Object.values(shellColors).forEach((color,i)=>{
      for(const dz of [-.19,.19]){
        const z=-1.1+i*.78+dz;
        pipe([-5.02,.25,z],[-5.02,.86,z],.15,"#5a5f4a",10);
        pipe([-5.02,.6,z],[-5.02,.7,z],.156,color,10);
        pipe([-5.02,.86,z],[-5.02,1.12,z],.15,color,10,.035);
      }
    });
    box(-4.95,.2,1.25,.75,.5,.6,"#5b4f37");
    for(let i=0;i<3;i++) pipe([-5.2+i*.25,.52,1.1],[-5.2+i*.25,.52,1.4],.115,"#b8a57a",8);
    m.beginGroup("lever","x",leverPivot);
    pipe(leverPivot,leverGrip,.039,"#b0ad94",10,.029);
    pipe([1.18,.94,.24],[1.28,.94,.24],.075,"#777b65",10);
    for (const side of [-1,1]) {
      const end=add(leverGrip,[side*gripHalfWidth,0,0]);
      pipe(leverGrip,end,gripRadius,"#b8543d",12);
      pipe(end,add(end,[side*.015,0,0]),gripRadius,"#8e402e",12,.052);
    }
    // Roda traverse berputar mengikuti azimut.
    m.beginGroup("traverse","z",[-.33,2.44,-1.7]);
    {
    const cx=-.33, cy=2.44, cz=-1.70, radius=.83;
    for(let i=0;i<32;i++) {
      const a=i*TAU/32, b=(i+1)*TAU/32;
      pipe([cx+Math.cos(a)*radius,cy+Math.sin(a)*radius,cz],[cx+Math.cos(b)*radius,cy+Math.sin(b)*radius,cz],.067,"#77795e",6);
    }
    for(let i=0;i<6;i++) {
      const a=i*TAU/6+.14;
      pipe([cx,cy,cz-.06],[cx+Math.cos(a)*radius,cy+Math.sin(a)*radius,cz],.071,"#677059",7,.052);
    }
    pipe([cx,cy,cz-.14],[cx,cy,cz+.11],.17,"#939077",10);
    pipe([cx,cy,cz+.10],[cx,cy,cz+.14],.092,"#454e42",6);
    pipe([cx+.52,cy-.60,cz],[cx+.52,cy-.60,cz+.24],.052,"#313b31",8);
    }
    m.beginGroup("elevation","z",[.86,2.1,-2.46]);
    pipe([.86,2.1,-2.455],[1.54,2.1,-2.455],.032,"#a4432f",8,.006);
    pipe([.86,2.1,-2.49],[.86,2.1,-2.42],.075,"#4a4e43",10);
    // Bagian pemuat yang bergeser: tiga peluru di baki, kantong mesiu, pendorong, dan blok sungsang.
    for(const [name,color] of Object.entries(shellColors)){
      m.beginGroup("shell"+name,"slide",[0,0,0]);
      pipe([bx,1.5,-1.27],[bx,1.5,-1.74],.17,"#5a5f4a",12);
      pipe([bx,1.5,-1.4],[bx,1.5,-1.52],.176,color,12);
      pipe([bx,1.5,-1.74],[bx,1.5,-2.0],.17,color,12,.04);
    }
    m.beginGroup("bag","slide",[0,0,0]);
    pipe([bx,1.47,-1.3],[bx,1.47,-1.62],.14,"#b8a57a",10);
    pipe([bx,1.47,-1.44],[bx,1.47,-1.48],.146,"#6c5b3c",10);
    m.beginGroup("rammer","slide",[0,0,0]);
    pipe([bx,1.5,-1.04],[bx,1.5,-1.1],.16,"#8a8b76",10);
    pipe([bx,1.5,-1.04],[bx,1.5,.72],.035,"#9a9781",8);
    pipe([bx-.16,1.5,.72],[bx+.16,1.5,.72],.045,"#b8543d",8);
    m.beginGroup("block","slide",[0,0,0]);
    box(bx+.62,by,-2.36,.62,.8,.13,"#6a6f5a");
    box(bx+.62,by,-2.28,.07,.4,.05,"#b8543d");
    return {
      radio: [[-3.29,.70,.28],[-1.22,.70,.28],[-1.22,1.68,.17],[-3.29,1.68,.17]],
      panel: [[-1.17,.68,.79],[1.46,.68,.79],[1.46,1.52,-.23],[-1.17,1.52,-.23]],
      map: [[1.45,.78,.80],[3.53,.78,.80],[3.53,1.34,-.81],[1.45,1.34,-.81]],
      loader: [[-5.5,.1,1.5],[-3.75,.1,1.5],[-3.75,2.2,-2.45],[-5.5,2.2,-2.45]]
    };
  }

  const vertexShader = `
    attribute vec3 aPosition;
    attribute vec3 aNormal;
    attribute vec3 aColor;
    attribute vec2 aUv;
    attribute float aEmission;
    uniform vec3 uEye;
    uniform vec3 uRight;
    uniform vec3 uUp;
    uniform vec3 uFront;
    uniform vec2 uProjection;
    uniform float uRecoil;
    uniform vec2 uRotation;
    uniform vec3 uPivot;
    uniform float uAxis;
    uniform vec3 uShift;
    varying vec3 vWorld;
    varying vec3 vNormal;
    varying vec3 vColor;
    varying vec2 vUv;
    varying float vEmission;
    void main() {
      vec3 p = aPosition;
      vec3 n = aNormal;
      if (uRotation.y != 0.) {
        float c = uRotation.x, s = uRotation.y;
        mat2 hinge = mat2(c,s,-s,c);
        if (uAxis < .5) {
          p.yz = uPivot.yz + hinge*(p.yz - uPivot.yz);
          n.yz = hinge*n.yz;
        } else {
          p.xy = uPivot.xy + hinge*(p.xy - uPivot.xy);
          n.xy = hinge*n.xy;
        }
      }
      p += uShift;
      if (p.x > 2.0 && p.x < 2.73 && p.z > .75 && p.z < .81 && p.y > .78 && p.y < .85) {
        p.x += uRecoil * .035;
      }
      vec3 relative = p - uEye;
      float depth = dot(relative, uFront);
      gl_Position = vec4(dot(relative, uRight)*uProjection.x, dot(relative, uUp)*uProjection.y,
        depth*1.004 - .12, depth);
      vWorld=p; vNormal=n; vUv=aUv; vColor=aColor; vEmission=aEmission;
    }`;
  const fragmentShader = `
    precision mediump float;
    varying vec3 vWorld;
    varying vec3 vNormal;
    varying vec3 vColor;
    varying vec2 vUv;
    varying float vEmission;
    uniform sampler2D uAtlas;
    vec3 lamp(vec3 position, vec3 normal, vec3 lampPos, vec3 color, float power) {
      vec3 d=lampPos-position;
      float l=max(dot(d,d),.01);
      return color*power*(.16+.84*max(dot(normal,d*inversesqrt(l)),0.0))/(.65+l);
    }
    void main() {
      vec3 n=normalize(vNormal);
      vec4 sampleColor=vec4(1.);
      if(vUv.x>=0.) sampleColor=texture2D(uAtlas,vUv);
      if(sampleColor.a<.018) discard;
      vec3 base=vColor*sampleColor.rgb;
      vec3 light=vec3(.31,.345,.335) + vec3(.10,.115,.10)*max(n.y,0.);
      light+=lamp(vWorld,n,vec3(-2.6,3.27,-2.05),vec3(1.,.76,.42),3.2);
      light+=lamp(vWorld,n,vec3(2.6,3.12,-1.9),vec3(1.,.73,.4),2.9);
      light+=lamp(vWorld,n,vec3(3.05,1.86,-.55),vec3(1.,.83,.55),1.55);
      light+=lamp(vWorld,n,vec3(-1.8,2.28,1.62),vec3(.87,.86,.70),2.4);
      light+=lamp(vWorld,n,vec3(.25,2.35,.85),vec3(1.,.87,.63),1.25);
      float grain=fract(sin(dot(gl_FragCoord.xy,vec2(12.2,8.6)))*1375.1);
      vec3 col=mix(base*light,base,vEmission) + (grain-.5)*.011;
      col*=1.-.14*smoothstep(3.,5.8,abs(vWorld.x));
      gl_FragColor=vec4(col,sampleColor.a);
    }`;

  function initWebGL(gl, mesh) {
    function compile(type, source) {
      const shader = gl.createShader(type); gl.shaderSource(shader, source); gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
      return shader;
    }
    const program = gl.createProgram();
    for (const [type, source] of [[gl.VERTEX_SHADER, vertexShader],[gl.FRAGMENT_SHADER, fragmentShader]]) {
      const shader = compile(type, source); gl.attachShader(program, shader); gl.deleteShader(shader);
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    const buffer = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
    const total = mesh.vertices.length / 12;
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(mesh.vertices), gl.STATIC_DRAW);
    for (const [name, size, offset] of [["aPosition",3,0],["aNormal",3,3],["aColor",3,6],["aUv",2,9],["aEmission",1,11]]) {
      const id = gl.getAttribLocation(program, name); gl.enableVertexAttribArray(id);
      gl.vertexAttribPointer(id, size, gl.FLOAT, false, 48, offset * 4);
    }
    const texture=gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D,texture);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,mesh.atlas.canvas);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
    gl.generateMipmap(gl.TEXTURE_2D);
    gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL);
    gl.enable(gl.BLEND); gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);
    gl.clearColor(.122,.143,.124,1);
    const uniform = name => gl.getUniformLocation(program, name);
    const uniforms = Object.fromEntries(["uEye","uRight","uUp","uFront","uProjection","uRecoil","uRotation","uPivot","uAxis","uShift"].map(name => [name,uniform(name)]));
    return (camera, width, height, recoil, angles) => {
      gl.viewport(0,0,width,height); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      gl.uniform3fv(uniforms.uEye,camera.eye); gl.uniform3fv(uniforms.uRight,camera.right);
      gl.uniform3fv(uniforms.uUp,camera.up); gl.uniform3fv(uniforms.uFront,camera.front);
      gl.uniform2f(uniforms.uProjection, camera.focal * height / width, camera.focal);
      gl.uniform1f(uniforms.uRecoil,recoil);
      gl.uniform2f(uniforms.uRotation,1,0);
      gl.uniform3f(uniforms.uShift,0,0,0);
      gl.drawArrays(gl.TRIANGLES,0,mesh.groups[0].vertex);
      mesh.groups.forEach((group,i) => {
        const value=angles[group.name], end=mesh.groups[i+1]?.vertex ?? total;
        const slide=group.axis === "slide", angle=slide ? 0 : value || 0;
        gl.uniform2f(uniforms.uRotation,Math.cos(angle),Math.sin(angle));
        gl.uniform3fv(uniforms.uPivot,group.pivot);
        gl.uniform1f(uniforms.uAxis,group.axis === "x" ? 0 : 1);
        gl.uniform3fv(uniforms.uShift,slide && value ? value : [0,0,0]);
        gl.drawArrays(gl.TRIANGLES,group.vertex,end-group.vertex);
      });
    };
  }

  const cameraViews = {
    seat:  { eye: [0,1.82,3.93], target: [0,1.69,-1.75], fov: 56 },
    radio: { eye: [-1.05,1.68,2.12], target: [-2.24,1.19,-.1], fov: 48 },
    panel: { eye: [2.15,2.3,3.15], target: [2.2,1.5,-.55], fov: 50 },
    map:   { eye: [1.68,2.16,2.08], target: [2.48,1.03,-.10], fov: 48 },
    loader:{ eye: [-2.75,2.5,.75], target: [-4.0,1.38,-1.75], fov: 58 }
  };
  function cameraAxes(eye,target,fov) {
    const front=unit(sub(target,eye)),right=unit(cross(front,UP)),up=cross(right,front);
    return {eye,front,right,up,focal:1/Math.tan(fov*Math.PI/360)};
  }
  function project(p, camera, width, height) {
    const d=sub(p,camera.eye), z=dot(d,camera.front);
    return [width*.5+dot(d,camera.right)*height*camera.focal/(2*z),
      height*.5-dot(d,camera.up)*height*camera.focal/(2*z),z];
  }
  // Canvas-only fallback uses the same perspective, geometry and face artwork.
  function softwareRenderer(ctx,mesh) {
    const lights=[
      [[-2.6,3.27,-2.05],[1,.76,.42],3.2],[[2.6,3.12,-1.9],[1,.73,.4],2.9],
      [[3.05,1.86,-.55],[1,.83,.55],1.55],[[-1.8,2.28,1.62],[.87,.86,.70],2.4],[[.25,2.35,.85],[1,.87,.63],1.25]
    ];
    function shade(face,center,normal) {
      const illum=[.36,.405,.385];
      for(const [pos,col,power] of lights) {
        const dir=sub(pos,center),d2=Math.max(.01,dot(dir,dir));
        const value=power*(.16+.84*Math.max(0,dot(normal,dir)/Math.sqrt(d2)))/(.65+d2);
        for(let i=0;i<3;i++) illum[i]+=col[i]*value;
      }
      const color=face.tint.map((c,i)=>clamp(Math.round(255*c*((1-face.emission)*illum[i]+face.emission)),0,255));
      return "rgb("+color.join(",")+")";
    }
    const faces=mesh.faces.map((f,index)=>{
      const center=mul(f.points.reduce(add,[0,0,0]),1/f.points.length);
      const depths=f.points.map(p=>p[2]);
      const roomShell=Math.max(...depths)-Math.min(...depths)>4;
      const group=mesh.groups.findLast(g=>index>=g.face);
      return {...f,center,roomShell,group,color:shade(f,center,f.normal)};
    });
    const tileCache={};
    for (const [key,[x,y,w,h]] of Object.entries(mesh.atlas.regions)) {
      const tile=document.createElement("canvas"); tile.width=w;tile.height=h;
      tile.getContext("2d").drawImage(mesh.atlas.canvas,x,y,w,h,0,0,w,h);tileCache[key]=tile;
    }
    function textureTriangle(tile,source,points) {
      const [[x0,y0],[x1,y1],[x2,y2]]=points,[[u0,v0],[u1,v1],[u2,v2]]=source;
      const det=(u1-u0)*(v2-v0)-(u2-u0)*(v1-v0);
      if (!det) return;
      const a=((x1-x0)*(v2-v0)-(x2-x0)*(v1-v0))/det;
      const b=((y1-y0)*(v2-v0)-(y2-y0)*(v1-v0))/det;
      const c=((u1-u0)*(x2-x0)-(u2-u0)*(x1-x0))/det;
      const d=((u1-u0)*(y2-y0)-(u2-u0)*(y1-y0))/det;
      ctx.save();ctx.beginPath();ctx.moveTo(x0,y0);ctx.lineTo(x1,y1);ctx.lineTo(x2,y2);ctx.closePath();ctx.clip();
      ctx.setTransform(a,b,c,d,x0-a*u0-c*v0,y0-b*u0-d*v0);
      ctx.drawImage(tile,0,0);ctx.restore();
    }
    return (camera,width,height,recoil,angles)=>{
      ctx.fillStyle="#292e28";ctx.fillRect(0,0,width,height);
      const draw=[];
      for(const f of faces) {
        const value=f.group ? angles[f.group.name] : 0;
        const slide=f.group?.axis==="slide", angle=slide ? 0 : value || 0;
        const turning=slide ? !!value && value.some(Boolean) : angle!==0, c=Math.cos(angle), s=Math.sin(angle);
        const turn=slide ? p=>add(p,value) : p=>turnPoint(p,f.group.pivot,f.group.axis,c,s);
        const center=turning?turn(f.center):f.center;
        const normal=turning&&!slide?turnPoint(f.normal,[0,0,0],f.group.axis,c,s):f.normal;
        if(dot(normal,sub(camera.eye,center))<=0) continue;
        const pts=f.points.map(p=>project(turning?turn(p):p,camera,width,height));
        if(pts.some(p=>p[2]<.08)||pts.every(p=>p[0]<0)||pts.every(p=>p[0]>width)||pts.every(p=>p[1]<0)||pts.every(p=>p[1]>height)) continue;
        draw.push([(f.roomShell?100:0)+dot(sub(center,camera.eye),camera.front),f,pts,turning?shade(f,center,normal):f.color]);
      }
      draw.sort((a,b)=>b[0]-a[0]);
      for(const [,f,pts,color] of draw) {
        if(f.image) {
          const tile=tileCache[f.image],w=tile.width,h=tile.height;
          textureTriangle(tile,[[0,h],[w,h],[w,0]],pts.slice(0,3));
          textureTriangle(tile,[[0,h],[w,0],[0,0]],[pts[0],pts[2],pts[3]]);
        } else {
          ctx.fillStyle=color;ctx.beginPath();ctx.moveTo(pts[0][0],pts[0][1]);
          for(let i=1;i<pts.length;i++)ctx.lineTo(pts[i][0],pts[i][1]);
          ctx.closePath();ctx.fill();
        }
      }
    };
  }

  class TurretScene {
    constructor(canvas) {
      this.canvas=canvas;
      const mesh=new Mesh(instrumentAtlas());
      this.areas=buildRoom(mesh);
      this.gl=canvas.getContext("webgl",{alpha:false,antialias:true,stencil:false,preserveDrawingBuffer:false,powerPreference:"low-power"});
      if(this.gl) {
        this.render=initWebGL(this.gl,mesh);
        canvas.addEventListener("webglcontextlost",event=>{event.preventDefault();this.contextLost=true;});
        canvas.addEventListener("webglcontextrestored",()=>{
          this.render=initWebGL(this.gl,mesh);this.contextLost=false;this.invalidate();
        });
        mesh.faces.length=0;
      } else {
        const ctx=canvas.getContext("2d",{alpha:false});
        this.render=ctx?softwareRenderer(ctx,mesh):()=>{};
        mesh.vertices.length=0;
      }
      this.name="seat";this.eye=[...cameraViews.seat.eye];this.target=[...cameraViews.seat.target];
      this.fov=cameraViews.seat.fov;this.mouse=[0,0];this.motion=0;this.handle=0;this.lastTime=0;
      this.leverProgress=0;this.azimuth=0;this.elevation=15;this.driving=0;this.jolt=0;this.loader={};
      this.quality=1;this.limit=1;this.frameAvg=0;this.frameCount=0;
      this.paused=false;this.reduced=window.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches || false;
      this.axes=cameraAxes(this.eye,this.target,this.fov);
      this.resize();this.onResize=()=>{
        // Defer resizing until styles and the canvas's containing view settle.
        this.resize();
      };
      if(typeof ResizeObserver==="function"){
        this.observer=new ResizeObserver(this.onResize);this.observer.observe(canvas);
      } else {window.addEventListener("resize",this.onResize);}
    }
    resize() {
      const rect=this.canvas.getBoundingClientRect();
      if(rect.width<2 || rect.height<2) return;
      const scale=Math.min(window.devicePixelRatio||1,1.35,1920/rect.width,1080/rect.height)*(this.quality||1);
      const width=Math.max(1,Math.round(rect.width*scale)),height=Math.max(1,Math.round(rect.height*scale));
      if(this.canvas.width!==width||this.canvas.height!==height){this.canvas.width=width;this.canvas.height=height;}
      this.invalidate();
    }
    view(name) {
      if(!Object.hasOwn(cameraViews,name))return;
      this.name=name;this.mouse=[0,0];this.invalidate();
    }
    look(x,y) {
      if(this.name!=="seat")return;
      this.mouse=[clamp(x||0,-1,1),clamp(y||0,-1,1)];this.invalidate();
    }
    shot(reducedMotion=false) {
      if(!reducedMotion&&!this.reduced)this.motion=1;
      this.invalidate();
    }
    setLever(progress) {
      if(!Number.isFinite(progress))return;
      const next=clamp(progress,0,1);
      if(next!==this.leverProgress){this.leverProgress=next;this.invalidate();}
    }
    // Geseran bagian pemuat (peluru, kantong, pendorong, blok), per nama grup.
    setLoader(shifts){this.loader=shifts;this.invalidate();}
    // Roda traverse dan jarum elevasi mengikuti posisi meriam; getaran halus saat penggerak bekerja.
    setGun(azimuth,elevation,driving) {
      if(azimuth===this.azimuth&&elevation===this.elevation&&driving===this.driving)return;
      // Hentakan singkat saat penggerak mulai dan berhenti.
      if(!!driving!==!!this.driving)this.jolt=1;
      this.azimuth=azimuth;this.elevation=elevation;this.driving=driving;this.invalidate();
    }
    leverScreen(progress=this.leverProgress) {
      const rect=this.canvas.getBoundingClientRect(),angle=clamp(progress,0,1)*leverTravel;
      const grip=leverPoint(leverGrip,Math.cos(angle),Math.sin(angle));
      const [x,y]=project(grip,this.axes,rect.width,rect.height);
      return {x:x+rect.left,y:y+rect.top};
    }
    onLever(clientX,clientY) {
      const rect=this.canvas.getBoundingClientRect();
      if(clientX<rect.left||clientX>rect.right||clientY<rect.top||clientY>rect.bottom)return false;
      const a=this.leverProgress*leverTravel,grip=leverPoint(leverGrip,Math.cos(a),Math.sin(a));
      const toScreen=p=>project(p,this.axes,rect.width,rect.height);
      const start=toScreen(add(grip,[-gripHalfWidth,0,0])),end=toScreen(add(grip,[gripHalfWidth,0,0]));
      if(start[2]<=0||end[2]<=0)return false;
      const dx=end[0]-start[0],dy=end[1]-start[1];
      const x=clientX-rect.left-start[0],y=clientY-rect.top-start[1];
      const t=clamp((x*dx+y*dy)/(dx*dx+dy*dy||1),0,1);
      const depth=start[2]+(end[2]-start[2])*t;
      const radius=rect.height*this.axes.focal*gripRadius/(2*depth)+5;
      return Math.hypot(x-t*dx,y-t*dy)<=radius;
    }
    setReducedMotion(enabled){this.reduced=!!enabled;if(this.reduced){this.mouse=[0,0];this.motion=0;}this.invalidate();}
    setPaused(enabled) {
      this.paused=!!enabled;
      if(this.paused){if(this.handle)cancelAnimationFrame(this.handle);this.handle=0;}
      else{this.lastTime=0;this.resize();}
    }
    // Resolusi turun bila bingkai berturut-turut lambat, naik pelan bila lancar. Tidak pernah naik ke tingkat yang pernah lambat.
    adapt(t) {
      const gap=this.lastTime?t-this.lastTime:0;
      if(!gap||gap>1500){this.frameCount=0;this.frameAvg=0;return;}
      this.frameAvg=this.frameCount?this.frameAvg*.9+Math.min(gap,120)*.1:Math.min(gap,120);
      if(++this.frameCount<40)return;
      const floor=this.gl?.6:.4;
      if(this.frameAvg>27&&this.quality>floor){
        this.limit=this.quality;this.quality=Math.max(floor,+(this.quality-.15).toFixed(2));this.frameCount=0;this.resize();
      } else if(this.frameAvg<15&&this.quality<this.limit-.05&&this.frameCount>=120){
        this.quality=Math.min(1,+(this.quality+.1).toFixed(2));this.frameCount=0;this.resize();
      }
    }
    invalidate() {
      if(!this.paused&&!this.handle&&!this.contextLost)this.handle=requestAnimationFrame(t=>this.frame(t));
    }
    frame(t) {
      this.handle=0;if(this.paused||this.contextLost)return;
      this.adapt(t);
      const dt=this.lastTime?clamp((t-this.lastTime)/1000,.002,.055):1/60;
      this.lastTime=t;
      const view=cameraViews[this.name],desired=add(view.target,[this.mouse[0]*1.30,-this.mouse[1]*.75,0]);
      const easing=this.reduced?1:1-Math.exp(-dt*8.5);
      this.eye=mix(this.eye,view.eye,easing);this.target=mix(this.target,desired,easing);this.fov+=(view.fov-this.fov)*easing;
      this.motion=Math.max(0,this.motion-dt*1.46);
      const amp=this.motion*this.motion;
      this.jolt=Math.max(0,this.jolt-dt*3.4);
      // Guncangan penggerak: getar cepat gigi di atas ayunan lambat massa turret.
      const r=this.reduced?0:.0065*((this.driving||0)+this.jolt*this.jolt*1.8);
      const recoil=[Math.sin(t*.046)*amp*.035+(Math.sin(t*.071)+.6*Math.sin(t*.173)+.8*Math.sin(t*.0127))*r,
        Math.sin(t*.069)*amp*.031+(Math.sin(t*.093)+.5*Math.sin(t*.211))*r*.85,amp*.08+Math.sin(t*.057)*r*.6];
      this.axes=cameraAxes(add(this.eye,recoil),this.target,this.fov);
      this.render(this.axes,this.canvas.width,this.canvas.height,amp,{lever:this.leverProgress*leverTravel,
        traverse:-this.azimuth*Math.PI/180*6,elevation:(this.elevation-15)/30*Math.PI/2,...this.loader});
      if(Math.hypot(...sub(this.eye,view.eye))>.001 || Math.hypot(...sub(this.target,desired))>.002 ||
        Math.abs(this.fov-view.fov)>.02 || this.motion>0 || ((this.driving||this.jolt>0)&&!this.reduced))this.invalidate();
      else this.lastTime=0;
    }
    pick(clientX,clientY) {
      const rect=this.canvas.getBoundingClientRect();
      const px=clientX-rect.left, py=clientY-rect.top;
      if(px<0||py<0||px>rect.width||py>rect.height)return null;
      for(const [key,area] of Object.entries(this.areas)) {
        const pts=area.map(p=>project(p,this.axes,rect.width,rect.height));if(pts.some(p=>p[2]<=0))continue;
        let inside=false;
        for(let i=0,j=pts.length-1;i<pts.length;j=i++) {
          const [ax,ay]=pts[i],[bx,by]=pts[j];
          if((ay>py)!==(by>py)&&px<(bx-ax)*(py-ay)/(by-ay)+ax)inside=!inside;
        }
        if(inside)return key;
      }
      return null;
    }
  }
  window.TurretScene=TurretScene;
})();
