// Procedural placeholder backdrops: painted wash + ink outlines, then pixelated (see pixelate()). Real art in public/art/ replaces these.
// Placeholder-quality by design; the art direction is what we're testing here.
const W = 780, H = 1688;

function rng(seed) { let s = seed % 2147483647; if (s <= 0) s += 2147483646; return () => (s = (s * 16807) % 2147483647) / 2147483647; }

const SKY = [
  ['#f7dcae', '#eaa98a'],   // morning
  ['#cfe3cf', '#f2e5b5'],   // afternoon
  ['#f0a77a', '#7a5a8e'],   // evening
  ['#1f2142', '#4d3f73'],   // night
];
const INK = '#2f2236';

function wash(ctx, tod) {
  const g = ctx.createLinearGradient(0, 0, 0, H);
  g.addColorStop(0, SKY[tod][0]); g.addColorStop(1, SKY[tod][1]);
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
}

function blotches(ctx, r, n, colors, alpha) {
  for (let i = 0; i < n; i++) {
    const x = r() * W, y = r() * H, rad = 60 + r() * 220;
    const g = ctx.createRadialGradient(x, y, 0, x, y, rad);
    const c = colors[Math.floor(r() * colors.length)];
    g.addColorStop(0, c + Math.floor(alpha * 255).toString(16).padStart(2, '0'));
    g.addColorStop(1, c + '00');
    ctx.fillStyle = g; ctx.fillRect(x - rad, y - rad, rad * 2, rad * 2);
  }
}

function inkLine(ctx, r, pts, close = false, fill = null, lw = 5) {
  lw *= 1.7;
  ctx.beginPath();
  pts.forEach(([x, y], i) => {
    const jx = x + (r() - 0.5) * 4, jy = y + (r() - 0.5) * 4;
    i ? ctx.lineTo(jx, jy) : ctx.moveTo(jx, jy);
  });
  if (close) ctx.closePath();
  if (fill) { ctx.fillStyle = fill; ctx.fill(); }
  ctx.strokeStyle = INK; ctx.lineWidth = lw; ctx.lineJoin = 'round'; ctx.lineCap = 'round'; ctx.stroke();
}

function arch(ctx, r, x, y, w, h, fill) {
  const pts = [[x, y + h], [x, y + w / 2]];
  for (let a = Math.PI; a <= Math.PI * 2 + 0.01; a += Math.PI / 12) pts.push([x + w / 2 + Math.cos(a) * w / 2, y + w / 2 + Math.sin(a) * w / 2]);
  pts.push([x + w, y + h]);
  inkLine(ctx, r, pts, true, fill);
}

function stars(ctx, r, n) {
  ctx.fillStyle = '#fff6d0';
  for (let i = 0; i < n; i++) { ctx.globalAlpha = 0.4 + r() * 0.6; ctx.beginPath(); ctx.arc(r() * W, r() * H * 0.55, 1.5 + r() * 3.5, 0, 7); ctx.fill(); }
  ctx.globalAlpha = 1;
}

function orb(ctx, x, y, rad, color) {
  const g = ctx.createRadialGradient(x, y, 0, x, y, rad);
  g.addColorStop(0, color + 'ff'); g.addColorStop(0.35, color + '88'); g.addColorStop(1, color + '00');
  ctx.fillStyle = g; ctx.fillRect(x - rad, y - rad, rad * 2, rad * 2);
}

const KINDS = {
  dorm(ctx, r, tod) {
    ctx.fillStyle = tod === 3 ? '#3a3158' : '#c9a98e'; ctx.fillRect(0, 760, W, H - 760);
    arch(ctx, r, 230, 400, 320, 360, tod === 3 ? '#2b2a5a' : '#bfe0ee');
    if (tod === 3) { stars(ctx, r, 30); orb(ctx, 390, 520, 200, '#fff2b0'); ctx.fillStyle = '#fff6c8'; ctx.beginPath(); ctx.arc(390, 520, 46, 0, 7); ctx.fill(); }
    inkLine(ctx, r, [[390, 400], [390, 760]], false, null, 4); inkLine(ctx, r, [[230, 600], [550, 600]], false, null, 4);
    inkLine(ctx, r, [[80, 1100], [80, 940], [700, 940], [700, 1100]], false, null, 6);
    inkLine(ctx, r, [[90, 1000], [690, 1000], [690, 1180], [90, 1180]], true, '#8f6aa8');
    inkLine(ctx, r, [[110, 960], [330, 960], [330, 1010], [110, 1010]], true, '#f1e4d0');
    orb(ctx, 640, 860, 200, '#ffd37a');
  },
  classroom(ctx, r, tod) {
    ctx.fillStyle = '#9d8aa0'; ctx.fillRect(0, 0, W, H);
    for (const x of [60, 470]) arch(ctx, r, x, 120, 250, 560, tod === 3 ? '#2b2a5a' : '#cfe8ee');
    for (let i = 0; i < 4; i++) inkLine(ctx, r, [[40, 760 + i * 0], [740, 760]], false, null, 4);
    ctx.fillStyle = '#7a5a46'; ctx.fillRect(0, 1000, W, H - 1000);
    // shelves of jars
    for (let row = 0; row < 2; row++) {
      inkLine(ctx, r, [[60, 740 + row * 130], [720, 740 + row * 130]], false, null, 6);
      for (let i = 0; i < 7; i++) {
        const x = 80 + i * 92, c = ['#8fd18a', '#d98fd1', '#8fb4d9', '#e3c873'][Math.floor(r() * 4)];
        inkLine(ctx, r, [[x, 740 + row * 130], [x, 690 + row * 130], [x + 54, 690 + row * 130], [x + 54, 740 + row * 130]], true, c, 4);
      }
    }
  },
  library(ctx, r, tod) {
    ctx.fillStyle = '#7d5f4f'; ctx.fillRect(0, 0, W, H);
    for (let col = 0; col < 3; col++) {
      const x = 40 + col * 235; inkLine(ctx, r, [[x, 140], [x + 200, 140], [x + 200, 1000], [x, 1000]], true, '#5d4338');
      for (let row = 0; row < 7; row++) {
        const y = 150 + row * 120; inkLine(ctx, r, [[x, y + 110], [x + 200, y + 110]], false, null, 4);
        let bx = x + 8; while (bx < x + 186) { const bw = 14 + r() * 22; inkLine(ctx, r, [[bx, y + 108], [bx, y + 20 + r() * 30], [bx + bw, y + 20 + r() * 30], [bx + bw, y + 108]], true, ['#b5565a', '#4f7d6a', '#c9a24a', '#5a6aa6'][Math.floor(r() * 4)], 3); bx += bw + 3; }
      }
    }
    ctx.fillStyle = '#e9d3a0'; ctx.fillRect(0, 1060, W, 8);
    orb(ctx, 390, 1230, 300, '#ffd98a');
    inkLine(ctx, r, [[190, 1160], [590, 1160], [610, 1260], [170, 1260]], true, '#a77c58');
  },
  grounds(ctx, r, tod) {
    if (tod === 3) stars(ctx, r, 40);
    ctx.fillStyle = tod === 3 ? '#26304a' : '#8fb27a';
    ctx.beginPath(); ctx.moveTo(0, 1000); ctx.bezierCurveTo(200, 860, 420, 1020, 780, 880); ctx.lineTo(780, H); ctx.lineTo(0, H); ctx.fill();
    ctx.strokeStyle = INK; ctx.lineWidth = 5; ctx.stroke();
    // castle tower
    inkLine(ctx, r, [[500, 880], [500, 380], [540, 340], [540, 300], [600, 300], [600, 340], [640, 380], [640, 880]], true, tod === 3 ? '#3f3a6a' : '#b9a7b5');
    inkLine(ctx, r, [[490, 380], [570, 180], [650, 380]], true, '#6d5a8a');
    ctx.fillStyle = '#ffd37a'; ctx.fillRect(555, 520, 30, 52); ctx.fillRect(555, 660, 30, 52);
    for (const [x, y, s] of [[150, 920, 1], [290, 980, 0.8], [60, 1060, 1.2]]) {
      inkLine(ctx, r, [[x, y], [x, y - 120 * s]], false, null, 10);
      ctx.fillStyle = '#5f8c4a'; ctx.beginPath(); ctx.arc(x, y - 150 * s, 80 * s, 0, 7); ctx.fill(); ctx.strokeStyle = INK; ctx.lineWidth = 5; ctx.stroke();
    }
    if (tod === 3) { orb(ctx, 200, 260, 160, '#fff2b0'); }
  },
  hall(ctx, r, tod) {
    ctx.fillStyle = '#4a3a5e'; ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < 3; i++) arch(ctx, r, 40 + i * 245, 120, 215, 600, '#2b2a5a');
    stars(ctx, r, 18);
    for (let i = 0; i < 26; i++) { const x = r() * W, y = 60 + r() * 600; orb(ctx, x, y, 38, '#ffd37a'); inkLine(ctx, r, [[x, y + 4], [x, y + 22]], false, null, 3); }
    inkLine(ctx, r, [[0, 1020], [780, 1020], [780, 1120], [0, 1120]], true, '#8a5f43');
    inkLine(ctx, r, [[0, 1120], [780, 1120], [780, 1688], [0, 1688]], true, '#6e4a36');
  },
  cauldronroom(ctx, r, tod) { KINDS.classroom(ctx, r, tod); },
  title(ctx, r) {
    stars(ctx, r, 60);
    ctx.fillStyle = '#26304a';
    ctx.beginPath(); ctx.moveTo(0, 1250); ctx.bezierCurveTo(250, 1150, 500, 1280, 780, 1180); ctx.lineTo(780, H); ctx.lineTo(0, H); ctx.fill();
    inkLine(ctx, r, [[300, 1210], [300, 760], [340, 720], [340, 680], [400, 680], [400, 720], [440, 760], [440, 1210]], true, '#3f3a6a');
    inkLine(ctx, r, [[290, 760], [370, 540], [450, 760]], true, '#6d5a8a');
    inkLine(ctx, r, [[420, 1210], [420, 900], [520, 860], [520, 1210]], true, '#463f78');
    ctx.fillStyle = '#ffd37a'; for (const [x, y] of [[360, 840], [360, 960], [470, 960], [470, 1060]]) ctx.fillRect(x, y, 22, 40);
    orb(ctx, 600, 470, 240, '#fff2b0'); ctx.fillStyle = '#fff6c8'; ctx.beginPath(); ctx.arc(600, 470, 58, 0, 7); ctx.fill();
  },
};

// Placeholder look: shrink to a 130x281 grid, posterize with ordered (Bayer) dithering, scale back up with no smoothing.
const PW = 130, PH = 281, BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function pixelate(src) {
  const small = document.createElement('canvas'); small.width = PW; small.height = PH;
  const sc = small.getContext('2d'); sc.imageSmoothingQuality = 'high'; sc.drawImage(src, 0, 0, PW, PH);
  const img = sc.getImageData(0, 0, PW, PH), d = img.data, L = 10;
  for (let y = 0; y < PH; y++) for (let x = 0; x < PW; x++) {
    const i = (y * PW + x) * 4, t = (BAYER[(y % 4) * 4 + (x % 4)] / 16 - 0.5) * 0.55 * (255 / L);
    for (let k = 0; k < 3; k++) d[i + k] = Math.max(0, Math.min(255, Math.round((d[i + k] + t) / (255 / L)) * (255 / L)));
  }
  sc.putImageData(img, 0, 0);
  const out = document.createElement('canvas'); out.width = PW * 6; out.height = PH * 6;
  const oc = out.getContext('2d'); oc.imageSmoothingEnabled = false; oc.drawImage(small, 0, 0, out.width, out.height);
  return out;
}

export const TOD_NAMES = ['morning', 'afternoon', 'evening', 'night'];

// Cover-fit a real painted image into the 390x844 logical frame.
function cover(scene, key) {
  const img = scene.add.image(195, 422, key);
  const k = Math.max(390 / img.width, 844 / img.height);
  return img.setScale(k);
}

export function backdrop(scene, kind, tod) {
  // Real art wins: public/art/bg-<kind>-<morning|afternoon|evening|night>.png
  const real = `bg-${kind}-${TOD_NAMES[tod]}`;
  if (scene.textures.exists(real)) return cover(scene, real);
  const key = `bg-${kind}-${tod}`;
  if (!scene.textures.exists(key)) {
    const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
    const ctx = cv.getContext('2d'); const r = rng(1234 + kind.length * 17 + tod * 101);
    wash(ctx, tod);
    KINDS[kind](ctx, r, tod);
    blotches(ctx, r, 22, tod === 3 ? ['#6a5acd', '#2a4a7a', '#8a5a9a'] : ['#e8a07a', '#9fc8a8', '#c9b0e0', '#f5d78a'], 0.22);
    const px = pixelate(cv);
    scene.textures.addCanvas(key, px);

  }
  return scene.add.image(0, 0, key).setOrigin(0).setDisplaySize(390, 844);
}
