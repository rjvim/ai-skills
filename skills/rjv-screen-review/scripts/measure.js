// Browser side of screen-measure.mjs. Runs in the page, reads it, changes nothing
// except the scroll position (put back at the end). Returns a JSON string.
// Options come from window.__screenReviewOpts: { primary, title, scrolls }.
//
// Every limit is a number in LIMITS, with its reason. Change a limit here only
// with a source; the reviewer's report quotes these numbers.
(async () => {
  const o = window.__screenReviewOpts || {};
  const LIMITS = {
    // Room under the last visible thing at the end of the page, CSS px.
    // 16 = one line of body text. A page measured on 2 Jan 2027 had 4 px and read as cut off.
    bottomGap: 16,
    // Room between text or a control and the left or right page edge, CSS px.
    // 16 = Material 3 compact-window margin.
    sideGap: 16,
    // Smallest side of a tap target, CSS px. 44 touch (Apple HIG; emil-touch-and-accessibility),
    // 40 desktop (emil-ui-polish). Below 768 wide a page counts as touch.
    tapTouch: 44,
    tapDesktop: 40,
    touchMaxWidth: 768,
    // Title, fields and button share a left edge or a centre, CSS px of play.
    edgeTol: 1,
    // Text may poke out of its clipping box by this much (sub-pixel rounding), CSS px.
    clipTol: 1,
    // Two text lines may overlap by this much in both directions (line-height rounding), CSS px.
    overlapTol: 2,
    // The content group may move this share of the viewport height against today's page.
    moveShare: 0.05,
    // Centre band: the group counts as centred when its middle is within this share of the viewport middle.
    centreBand: 0.08,
    // A classic (non overlay) scrollbar takes this much width on Windows. From the
    // rjv-viewport-targets matrix: a 1366 window gives a 1351 page.
    scrollbar: 15,
  };

  await document.fonts.ready;
  await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));

  const de = document.documentElement;
  const vw = innerWidth, vh = innerHeight;
  const round = n => Math.round(n * 10) / 10;

  // ---------- helpers ----------
  const describe = el => {
    if (!el || !el.tagName) return '(none)';
    const txt = (el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 32);
    const id = el.id ? '#' + el.id : '';
    const cls = typeof el.className === 'string' && el.className.trim() ? '.' + el.className.trim().split(/\s+/)[0] : '';
    return el.tagName.toLowerCase() + id + cls + (txt ? ' "' + txt + '"' : '');
  };
  const styleOf = el => getComputedStyle(el);
  const isFixed = el => { for (let a = el; a && a !== de; a = a.parentElement) if (styleOf(a).position === 'fixed') return true; return false; };
  const shown = el => {
    for (let a = el; a && a !== de; a = a.parentElement) {
      const cs = styleOf(a);
      if (cs.display === 'none' || cs.visibility === 'hidden' || cs.visibility === 'collapse' || parseFloat(cs.opacity) === 0) return false;
    }
    return true;
  };
  const SKIP = new Set(['SCRIPT', 'STYLE', 'NOSCRIPT', 'TEMPLATE', 'HEAD', 'META', 'LINK', 'TITLE']);
  const CONTROL = 'input:not([type=hidden]), select, textarea, button, [role=button]';
  const MEDIA = 'img, svg, video, canvas, picture, [role=img]';

  // ---------- gather what is visible ----------
  const items = []; // {el, kind, rects[], fixed}
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_ELEMENT | NodeFilter.SHOW_TEXT);
  const seenEl = new Set();
  const textByEl = new Map();
  for (let n = walker.nextNode(); n; n = walker.nextNode()) {
    if (n.nodeType === 3) {
      const p = n.parentElement;
      if (!p || SKIP.has(p.tagName) || !n.textContent.trim() || !shown(p)) continue;
      const r = document.createRange(); r.selectNodeContents(n);
      const rs = [...r.getClientRects()].filter(x => x.width > 0 && x.height > 0);
      if (!rs.length) continue;
      if (!textByEl.has(p)) textByEl.set(p, []);
      textByEl.get(p).push(...rs);
    } else if (n.matches && (n.matches(CONTROL) || n.matches(MEDIA)) && !SKIP.has(n.tagName) && !seenEl.has(n) && shown(n)) {
      const b = n.getBoundingClientRect();
      if (b.width > 0 && b.height > 0) { seenEl.add(n); items.push({ el: n, kind: n.matches(CONTROL) ? 'control' : 'media', rects: [b], fixed: isFixed(n) }); }
    }
  }
  for (const [el, rects] of textByEl) items.push({ el, kind: 'text', rects, fixed: isFixed(el) });

  if (!items.length) return JSON.stringify({ empty: true, size: { vw, vh }, url: location.href });

  const inChrome = el => !!el.closest('header, nav, footer, [role=banner], [role=navigation], [role=contentinfo]');
  const top = it => Math.min(...it.rects.map(r => r.top));
  const bottom = it => Math.max(...it.rects.map(r => r.bottom));
  const left = it => Math.min(...it.rects.map(r => r.left));
  const right = it => Math.max(...it.rects.map(r => r.right));

  // ---------- scroll state ----------
  const scrollsPage = de.scrollHeight > vh + 1;
  const scrollbarWidth = vw - de.clientWidth;
  // an inner scroller that carries the page (page itself does not scroll)
  let scroller = null;
  if (!scrollsPage) {
    let best = 0;
    for (const el of document.body.querySelectorAll('*')) {
      const cs = styleOf(el);
      if (!/(auto|scroll)/.test(cs.overflowY) || el.scrollHeight <= el.clientHeight + 1) continue;
      const a = el.clientWidth * el.clientHeight;
      if (el.clientHeight >= vh * 0.5 && el.clientWidth >= vw * 0.5 && a > best) { best = a; scroller = el; }
    }
  }
  const scrolls = scrollsPage || !!scroller;

  window.scrollTo(0, 0); if (scroller) scroller.scrollTop = 0;
  await new Promise(r => requestAnimationFrame(r));
  // re-read rects at scroll 0
  const refresh = it => { if (it.kind === 'text') { it.rects = []; for (const n of it.el.childNodes) if (n.nodeType === 3 && n.textContent.trim()) { const r = document.createRange(); r.selectNodeContents(n); it.rects.push(...[...r.getClientRects()].filter(x => x.width > 0 && x.height > 0)); } } else it.rects = [it.el.getBoundingClientRect()]; };
  items.forEach(refresh);

  const checks = {};
  const looks = [];
  const add = (key, label, value, limit, ok, detail, unit = 'px') => { checks[key] = { label, value, limit, ok, detail: detail || '', unit }; };

  // ---------- meta viewport ----------
  const meta = document.querySelector('meta[name=viewport]');
  const metaContent = meta ? meta.getAttribute('content') : null;
  const metaBad = !metaContent || !/width\s*=\s*device-width/.test(metaContent) || /user-scalable\s*=\s*(no|0)|maximum-scale\s*=\s*1(\.0)?\b/.test(metaContent);
  add('metaViewport', 'meta viewport', metaBad ? (metaContent ? 'wrong' : 'missing') : 'ok', 'device-width, zoom allowed', !metaBad, metaBad ? (metaContent || 'no tag') + ': phones lay the page out at 980 px without width=device-width; a zoom lock fails low-vision users' : metaContent, '');

  // ---------- sideways scroll ----------
  const overshoot = de.scrollWidth - de.clientWidth;
  let offenders = [];
  if (overshoot > 1) {
    for (const el of document.body.querySelectorAll('*')) {
      if (SKIP.has(el.tagName) || !shown(el)) continue;
      const b = el.getBoundingClientRect();
      if (b.width === 0 || b.right <= de.clientWidth + 1) continue;
      let clipped = false;
      for (let a = el.parentElement; a && a !== document.body; a = a.parentElement) if (/(hidden|clip|auto|scroll)/.test(styleOf(a).overflowX)) { clipped = true; break; }
      if (!clipped) offenders.push({ el, over: b.right - de.clientWidth });
    }
    offenders.sort((a, b) => b.over - a.over);
  }
  add('sideScroll', 'sideways scroll', Math.max(0, overshoot), 0, overshoot <= 1, offenders.slice(0, 3).map(x => describe(x.el) + ' +' + round(x.over)).join('; '));

  // ---------- gutters: text and controls against the page edges ----------
  const gutterItems = items.filter(i => i.kind !== 'media');
  let minL = Infinity, minR = Infinity, elL = null, elR = null;
  for (const it of gutterItems) {
    const l = left(it), r = de.clientWidth - right(it);
    if (l < minL) { minL = l; elL = it.el; }
    if (r < minR) { minR = r; elR = it.el; }
  }
  add('sideGap', 'space at the sides', round(Math.min(minL, minR)), '>= ' + LIMITS.sideGap, minL >= LIMITS.sideGap - 0.01 && minR >= LIMITS.sideGap - 0.01,
    'left ' + round(minL) + ' (' + describe(elL) + '), right ' + round(minR) + ' (' + describe(elR) + ')');

  // ---------- text cut off, off screen, overlapping ----------
  const textItems = items.filter(i => i.kind === 'text');
  const cut = [], truncated = [];
  for (const it of textItems) {
    const rs = it.rects;
    const tl = Math.min(...rs.map(r => r.left)), tr = Math.max(...rs.map(r => r.right));
    const tt = Math.min(...rs.map(r => r.top)), tb = Math.max(...rs.map(r => r.bottom));
    let why = '';
    for (let a = it.el; a && a !== document.body && a !== de && !why; a = a.parentElement) {
      const cs = styleOf(a);
      const clipX = /(hidden|clip)/.test(cs.overflowX), clipY = /(hidden|clip)/.test(cs.overflowY);
      if (!clipX && !clipY) continue;
      const b = a.getBoundingClientRect();
      if (clipX && (tl < b.left - LIMITS.clipTol || tr > b.right + LIMITS.clipTol)) why = 'cut by ' + describe(a) + ' (sideways)';
      else if (clipY && (tt < b.top - LIMITS.clipTol || tb > b.bottom + LIMITS.clipTol)) why = 'cut by ' + describe(a) + ' (vertical)';
      if (!why && cs.textOverflow === 'ellipsis' && a.scrollWidth > a.clientWidth + 1) truncated.push(describe(a));
    }
    if (!why && (tl < -LIMITS.clipTol || tr > de.clientWidth + LIMITS.clipTol)) {
      let scrollX = false;
      for (let a = it.el.parentElement; a && a !== de; a = a.parentElement) if (/(auto|scroll)/.test(styleOf(a).overflowX) && a !== document.body) { scrollX = true; break; }
      if (!scrollX) why = 'outside the page edge (left ' + round(tl) + ', right ' + round(tr) + ')';
    }
    if (why) cut.push(describe(it.el) + ': ' + why);
  }
  add('textCut', 'text cut off', cut.length, 0, cut.length === 0, cut.slice(0, 3).join('; '), ' items');
  if (truncated.length) looks.push('text ends in an ellipsis (content hidden, is the full text reachable?): ' + [...new Set(truncated)].slice(0, 3).join('; '));

  const lines = [];
  for (const it of textItems) if (!it.fixed) for (const r of it.rects) lines.push({ el: it.el, r });
  const overlaps = [];
  for (let i = 0; i < lines.length && overlaps.length < 10; i++) for (let j = i + 1; j < lines.length; j++) {
    const a = lines[i], b = lines[j];
    if (a.el === b.el || a.el.contains(b.el) || b.el.contains(a.el)) continue;
    const w = Math.min(a.r.right, b.r.right) - Math.max(a.r.left, b.r.left);
    const h = Math.min(a.r.bottom, b.r.bottom) - Math.max(a.r.top, b.r.top);
    if (w > LIMITS.overlapTol && h > LIMITS.overlapTol) { overlaps.push(describe(a.el) + ' over ' + describe(b.el) + ' (' + round(w) + ' x ' + round(h) + ')'); break; }
  }
  add('textOverlap', 'text overlapping', overlaps.length, 0, overlaps.length === 0, overlaps.slice(0, 3).join('; '), ' pairs');

  // ---------- tap size ----------
  const touch = vw < LIMITS.touchMaxWidth;
  const tapLimit = touch ? LIMITS.tapTouch : LIMITS.tapDesktop;
  const TAP = 'a[href], button, input:not([type=hidden]), select, textarea, summary, [role=button], [role=link], [role=checkbox], [role=radio], [role=tab], [role=switch], [tabindex]:not([tabindex="-1"])';
  const small = [];
  let tapCount = 0;
  for (const el of document.body.querySelectorAll(TAP)) {
    if (!shown(el) || el.disabled) continue;
    let b = el.getBoundingClientRect();
    if (b.width === 0 || b.height === 0) {
      const lab = el.labels && [...el.labels].find(l => shown(l)); // hidden native checkbox, styled label
      if (!lab) continue; b = lab.getBoundingClientRect();
    } else if (el.labels && el.labels.length) {
      for (const l of el.labels) { const lb = l.getBoundingClientRect(); if (shown(l) && lb.width * lb.height > b.width * b.height) b = lb; }
    }
    if (el.tagName === 'A' && styleOf(el).display === 'inline') { // a link inside a sentence is exempt (WCAG 2.5.8)
      const own = [...el.parentElement.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent).join('').trim();
      if (own.length > 0) continue;
    }
    tapCount++;
    const side = Math.min(b.width, b.height);
    if (side >= tapLimit - 0.01) continue;
    // a pseudo-element can extend the hit area: probe the corners of a limit-sized box around the centre
    const cx = b.left + b.width / 2, cy = b.top + b.height / 2, h = tapLimit / 2 - 1;
    const hit = (x, y) => { const t = document.elementFromPoint(x, y); return t && (t === el || el.contains(t) || t.contains(el)); };
    if ([[-h, -h], [h, -h], [-h, h], [h, h]].every(([dx, dy]) => hit(cx + dx, cy + dy))) continue;
    small.push({ el, side });
  }
  add('tapSize', 'tap size (smallest side)', small.length ? round(Math.min(...small.map(s => s.side))) : 'all ok', '>= ' + tapLimit, small.length === 0,
    small.length ? small.length + ' of ' + tapCount + ' too small: ' + small.slice(0, 3).map(s => describe(s.el) + ' ' + round(s.side)).join('; ') : tapCount + ' checked');

  // ---------- main button visible without scrolling ----------
  const shownEls = sel => [...document.querySelectorAll(sel)].filter(shown);
  let primary = null, primaryBy = '';
  for (const [sel, by] of [[o.primary, '--primary'], ['[data-primary]', 'data-primary'], ['button[type=submit], input[type=submit]', 'submit button']]) {
    if (!sel) continue; const f = shownEls(sel); if (f.length) { primary = f[0]; primaryBy = by; break; }
  }
  if (!primary) {
    const f = shownEls('button, [role=button]').sort((a, b) => { const ra = a.getBoundingClientRect(), rb = b.getBoundingClientRect(); return rb.width * rb.height - ra.width * ra.height; });
    if (f.length) { primary = f[0]; primaryBy = 'largest button'; }
  }
  if (o.scrolls) add('primaryVisible', 'main button in first view', 'skipped', '', true, '--scrolls: a long page scrolls by design', '');
  else if (!primary) add('primaryVisible', 'main button in first view', 'no button', '', false, 'no visible button found; pass --primary <selector>', '');
  else {
    const b = primary.getBoundingClientRect();
    const inside = b.top >= -0.5 && b.bottom <= vh + 0.5 && b.left >= -0.5 && b.right <= de.clientWidth + 0.5;
    let covered = 0;
    for (const fx of [0.1, 0.5, 0.9]) for (const fy of [0.1, 0.5, 0.9]) {
      const t = document.elementFromPoint(Math.min(Math.max(b.left + b.width * fx, 0), vw - 1), Math.min(Math.max(b.top + b.height * fy, 0), vh - 1));
      if (!(t && (t === primary || primary.contains(t)))) covered++;
    }
    add('primaryVisible', 'main button in first view', inside && !covered ? 'visible' : (inside ? covered + ' of 9 points covered' : 'bottom ' + round(b.bottom) + ' of ' + vh), 'fully inside, nothing over it', inside && !covered,
      describe(primary) + ' (found by ' + primaryBy + ')', '');
  }

  // ---------- same edges for title, fields, button ----------
  const titleEl = (o.title && shownEls(o.title)[0]) || shownEls('h1')[0] || shownEls('h2')[0];
  const fieldEls = shownEls('input:not([type=hidden]):not([type=checkbox]):not([type=radio]):not([type=submit]):not([type=button]), select, textarea');
  const edgeSet = [['title', titleEl], ...fieldEls.map(e => ['field', e]), ['button', primary]].filter(([, e]) => e);
  const kinds = new Set(edgeSet.map(([k]) => k));
  if (kinds.size < 2) add('edges', 'same edges: title, fields, button', 'skipped', '', true, 'needs at least two of the three on the page', '');
  else {
    const boxes = edgeSet.map(([k, e]) => ({ k, e, b: e.getBoundingClientRect() }));
    const spread = f => { const v = boxes.map(f); return Math.max(...v) - Math.min(...v); };
    const sl = spread(x => x.b.left), sc = spread(x => x.b.left + x.b.width / 2);
    const best = Math.min(sl, sc);
    add('edges', 'same edges: title, fields, button', round(best), '<= ' + LIMITS.edgeTol, best <= LIMITS.edgeTol + 0.01,
      'left edges differ by ' + round(sl) + ', centres by ' + round(sc) + ' across ' + boxes.length + ' boxes: ' + boxes.slice(0, 4).map(x => x.k + ' ' + round(x.b.left)).join(', '));
  }

  // ---------- where the content group sits ----------
  const groupItems = items.filter(i => !i.fixed && !inChrome(i.el));
  const gi = groupItems.length ? groupItems : items.filter(i => !i.fixed);
  const gTop = Math.min(...gi.map(top)), gBottom = Math.max(...gi.map(bottom));
  const fills = scrolls || (gTop + (vh - gBottom)) / vh < 0.1;
  const offset = (gTop + gBottom) / 2 / vh - 0.5;
  const placement = fills ? 'fills' : Math.abs(offset) <= LIMITS.centreBand ? 'centre' : offset < 0 ? 'top' : 'bottom';
  const group = { top: round(gTop), bottom: round(gBottom), topGap: round(gTop), bottomGap: round(vh - gBottom), centreOffset: round(offset * 1000) / 1000, placement, width: round(Math.max(...gi.map(right)) - Math.min(...gi.map(left))) };

  // ---------- safe area ----------
  const cover = /viewport-fit\s*=\s*cover/.test(metaContent || '');
  let usesEnv = false, unreadable = 0;
  for (const ss of document.styleSheets) { try { for (const r of ss.cssRules) if (/env\(\s*safe-area-inset-bottom/.test(r.cssText)) usesEnv = true; } catch (e) { unreadable++; } }
  if (cover && !usesEnv) looks.push('viewport-fit=cover is set but no rule pads with env(safe-area-inset-bottom)' + (unreadable ? ' (' + unreadable + ' stylesheets unreadable)' : '') + ': check the last thing against the home bar on an emulator');
  group.safeAreaCover = cover; group.safeAreaPadding = usesEnv;

  // ---------- room under the last thing, at the end of the page ----------
  if (scroller) scroller.scrollTop = scroller.scrollHeight; else window.scrollTo(0, de.scrollHeight);
  await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
  items.forEach(refresh);
  const flow = items.filter(i => !i.fixed && (!scroller || scroller.contains(i.el)));
  const last = flow.reduce((m, i) => (bottom(i) > bottom(m) ? i : m), flow[0]);
  let endEdge = scroller ? scroller.getBoundingClientRect().bottom : vh;
  let coveredBy = '';
  for (const el of document.body.querySelectorAll('*')) {
    const cs = styleOf(el);
    if (cs.position !== 'fixed' && cs.position !== 'sticky') continue;
    if (!shown(el)) continue;
    const b = el.getBoundingClientRect();
    if (b.width < vw * 0.4 || b.height === 0 || b.bottom < vh - 2 || b.top <= vh * 0.3) continue; // a bar along the bottom edge
    if (b.top < endEdge) { endEdge = b.top; coveredBy = describe(el); }
  }
  const gap = endEdge - bottom(last);
  add('bottomGap', 'space under the last thing', round(gap), '>= ' + LIMITS.bottomGap, gap >= LIMITS.bottomGap - 0.01,
    'last: ' + describe(last.el) + (coveredBy ? '; a fixed bar ' + coveredBy + ' starts at ' + round(endEdge) : '') + (scrolls ? '; measured at the end of the scroll' : '; the page does not scroll'));

  window.scrollTo(0, 0); if (scroller) scroller.scrollTop = 0;

  return JSON.stringify({
    empty: false, url: location.href, title: document.title,
    size: { vw, vh, clientWidth: de.clientWidth }, scrollbarWidth, scrolls, scrollsPage, innerScroller: scroller ? describe(scroller) : null,
    touch, items: items.length, checks, looks, group, limits: LIMITS,
  });
})()
