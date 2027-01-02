// Browser side of screen-measure.mjs. Runs in the page, reads it, changes nothing
// except the scroll position (put back at the end). Returns a JSON string.
// Options come from window.__screenReviewOpts: { primary, title, scrolls, form, expect }.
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
    // 24 desktop (WCAG 2.5.8). Below 768 wide a page counts as touch.
    tapTouch: 44,
    tapDesktop: 24, // WCAG 2.2 SC 2.5.8 (AA), target size minimum, for a pointer. emil-ui-polish asks 40: shown as LOOK.
    tapDesktopLook: 40,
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

  // Jump, never glide: a page with scroll-behavior:smooth is still moving 2 frames after scrollTo.
  // Then wait until the position stops changing.
  const jump = async (y, sc) => {
    const get = () => (sc ? sc.scrollTop : window.scrollY);
    if (sc) sc.scrollTo({ top: y, behavior: 'instant' }); else window.scrollTo({ top: y, behavior: 'instant' });
    let last = -1, same = 0;
    for (let i = 0; i < 90 && same < 3; i++) { await new Promise(r => requestAnimationFrame(r)); const c = get(); same = c === last ? same + 1 : 0; last = c; }
  };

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
  // A control drawn 1 px big or clipped away (sr-only radio of a tab control, hidden checkbox):
  // the person taps something else, so it is not measured. proxyOf finds that something.
  const visuallyHidden = el => {
    const b = el.getBoundingClientRect(), cs = styleOf(el);
    return (b.width <= 2 && b.height <= 2) || /rect\(\s*0(px)?[ ,]+0(px)?[ ,]+0(px)?[ ,]+0(px)?\s*\)/.test(cs.clip) || /inset\(\s*(50%|100%)/.test(cs.clipPath);
  };
  // An input that draws nothing (an overlay over boxes that are drawn by other elements): the person
  // sees and taps the boxes, so the input itself is not measured.
  const clear = c => /^rgba\(.*,\s*0\)$/.test(c) || c === 'transparent';
  const unseen = el => {
    if (!el.matches('input, textarea')) return false;
    const cs = styleOf(el);
    const noBorder = ['Top', 'Right', 'Bottom', 'Left'].every(k => parseFloat(cs['border' + k + 'Width']) === 0 || cs['border' + k + 'Style'] === 'none');
    return parseFloat(cs.opacity) < 0.05 || (clear(cs.color) && clear(cs.backgroundColor) && noBorder && cs.boxShadow === 'none');
  };
  // Text in a screen-reader-only element (1 px, clipped) is not on the screen.
  const srOnly = el => { for (let a = el; a && a !== document.body && a !== de; a = a.parentElement) if (visuallyHidden(a)) return true; return false; };
  const proxyOf = el => {
    const cands = [...(el.labels || []), el.nextElementSibling, el.previousElementSibling, el.closest('[role=tab], [role=radio], [role=checkbox]')]
      .filter(c => c && c !== el && shown(c) && !visuallyHidden(c));
    let best = null, area = 0;
    for (const c of cands) { const b = c.getBoundingClientRect(); if (b.width * b.height > area) { area = b.width * b.height; best = c; } }
    return best;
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
      if (!p || SKIP.has(p.tagName) || !n.textContent.trim() || !shown(p) || srOnly(p)) continue;
      const r = document.createRange(); r.selectNodeContents(n);
      const rs = [...r.getClientRects()].filter(x => x.width > 0 && x.height > 0);
      if (!rs.length) continue;
      if (!textByEl.has(p)) textByEl.set(p, []);
      textByEl.get(p).push(...rs);
    } else if (n.matches && (n.matches(CONTROL) || n.matches(MEDIA)) && !SKIP.has(n.tagName) && !seenEl.has(n) && shown(n) && !(n.matches(CONTROL) && (visuallyHidden(n) || unseen(n)))) {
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

  await jump(0); if (scroller) await jump(0, scroller);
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

  // ---------- the top of the page can be reached ----------
  // Content that starts above the window at scroll 0 can never be scrolled to (a column centred
  // with flex or grid and taller than the window). The bottom check cannot see it.
  const scrollerTop = scroller ? scroller.getBoundingClientRect().top : 0;
  let worstTop = Infinity, worstEl = null;
  for (const it of items) {
    if (it.fixed) continue;
    const floor = scroller && scroller.contains(it.el) ? scrollerTop : 0;
    const t = top(it) - floor;
    if (t < worstTop) { worstTop = t; worstEl = it.el; }
  }
  add('topReach', 'top of the page reachable', round(worstTop), '>= 0', worstTop >= -1,
    worstTop >= -1 ? 'highest: ' + describe(worstEl) + ' at ' + round(worstTop) : describe(worstEl) + ' starts ' + round(-worstTop) + ' px above the window at scroll 0: no scroll brings it back');

  // ---------- fonts, styles and pictures loaded ----------
  // Fonts or styles from another host that did not load give wrong heights everywhere else.
  const failedAssets = [];
  try { for (const f of document.fonts) if (f.status === 'error') failedAssets.push('font ' + f.family); } catch (e) {}
  for (const l of document.querySelectorAll('link[rel~=stylesheet]')) if (!l.disabled && !l.sheet && l.href) failedAssets.push('stylesheet ' + l.href.slice(-40));
  for (const im of document.images) if (im.complete && im.naturalWidth === 0 && im.currentSrc && !/\.svg(\?|#|$)/i.test(im.currentSrc) && shown(im)) failedAssets.push('picture ' + im.currentSrc.slice(-40));
  add('assets', 'fonts, styles, pictures loaded', failedAssets.length, 0, failedAssets.length === 0, [...new Set(failedAssets)].slice(0, 3).join('; ') || 'none failed', ' failed');

  // ---------- the capture shows the state meant ----------
  if (o.expect) {
    const seen = document.body.innerText.includes(o.expect);
    add('state', 'the state meant is shown', seen ? 'found' : 'NOT FOUND', 'text "' + o.expect.slice(0, 40) + '"', seen, seen ? '' : 'this text is not visible: wrong state, or still loading');
  } else looks.push('no --expect: the script cannot tell if this is the state you meant. Pass a phrase only that state shows.');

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
  // A control with no frame of its own (a "Back" button drawn as plain text) is measured by its words:
  // its padding is not something the person sees.
  const framed = el => { const cs = styleOf(el); return ['Top', 'Right', 'Bottom', 'Left'].some(k => parseFloat(cs['border' + k + 'Width']) > 0 && cs['border' + k + 'Style'] !== 'none') || !clear(cs.backgroundColor) || cs.boxShadow !== 'none'; };
  const ghost = i => i.kind === 'control' && !i.el.matches('input, select, textarea') && i.el.textContent.trim() && !framed(i.el);
  const gutterItems = items.filter(i => i.kind !== 'media' && !ghost(i));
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
  const small = [], belowLook = [];
  let tapCount = 0;
  for (const el of document.body.querySelectorAll(TAP)) {
    if (!shown(el) || el.disabled) continue;
    let b = el.getBoundingClientRect(), target = el;
    if (b.width === 0 || b.height === 0 || visuallyHidden(el) || unseen(el)) { // hidden native control: the person taps its label or its look-alike
      target = proxyOf(el);
      if (!target) continue;
      b = target.getBoundingClientRect();
    } else if (el.labels && el.labels.length) {
      for (const l of el.labels) { const lb = l.getBoundingClientRect(); if (shown(l) && lb.width * lb.height > b.width * b.height) b = lb; }
    }
    if (el.tagName === 'A' && styleOf(el).display === 'inline') { // a link inside a sentence is exempt (WCAG 2.5.8)
      const own = [...el.parentElement.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent).join('').trim();
      if (own.length > 0) continue;
    }
    tapCount++;
    const side = Math.min(b.width, b.height);
    if (side >= tapLimit - 0.01) { if (!touch && side < LIMITS.tapDesktopLook - 0.01) belowLook.push(describe(target) + ' ' + round(side)); continue; }
    // a pseudo-element can extend the hit area: probe the corners of a limit-sized box around the centre
    const cx = b.left + b.width / 2, cy = b.top + b.height / 2, h = tapLimit / 2 - 1;
    const hit = (x, y) => { const t = document.elementFromPoint(x, y); return t && (t === target || target.contains(t) || t === el || el.contains(t)); }; // a parent that holds the control is not its hit area
    if ([[-h, -h], [h, -h], [-h, h], [h, h]].every(([dx, dy]) => hit(cx + dx, cy + dy))) continue;
    small.push({ el: target, side });
  }
  add('tapSize', 'tap size (smallest side)', small.length ? round(Math.min(...small.map(s => s.side))) : 'all ok', '>= ' + tapLimit, small.length === 0,
    small.length ? small.length + ' of ' + tapCount + ' too small: ' + small.slice(0, 3).map(s => describe(s.el) + ' ' + round(s.side)).join('; ') : tapCount + ' checked');

  if (belowLook.length) looks.push(belowLook.length + ' controls are under ' + LIMITS.tapDesktopLook + ' px (emil-ui-polish asks 40 for a pointer; WCAG asks 24, which they meet): ' + belowLook.slice(0, 3).join('; '));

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
    // A disabled button often has pointer-events:none, and then the hit test sees what is under it.
    // Turn that off for the test, and put it back after.
    const peOld = primary.style.getPropertyValue('pointer-events'), pePrio = primary.style.getPropertyPriority('pointer-events');
    primary.style.setProperty('pointer-events', 'auto', 'important');
    for (const fx of [0.1, 0.5, 0.9]) for (const fy of [0.1, 0.5, 0.9]) {
      const t = document.elementFromPoint(Math.min(Math.max(b.left + b.width * fx, 0), vw - 1), Math.min(Math.max(b.top + b.height * fy, 0), vh - 1));
      if (!(t && (t === primary || primary.contains(t)))) covered++;
    }
    if (peOld) primary.style.setProperty('pointer-events', peOld, pePrio); else primary.style.removeProperty('pointer-events');
    add('primaryVisible', 'main button in first view', inside && !covered ? 'visible' : (inside ? covered + ' of 9 points covered' : 'bottom ' + round(b.bottom) + ' of ' + vh), 'fully inside, nothing over it', inside && !covered,
      describe(primary) + ' (found by ' + primaryBy + ')' + (primary.disabled || primary.getAttribute('aria-disabled') === 'true' ? ', disabled' : ''), '');
  }

  // ---------- same edges for title, fields, button ----------
  const titleEl = (o.title && shownEls(o.title)[0]) || shownEls('h1')[0] || shownEls('h2')[0];
  const FIELD = 'input:not([type=hidden]):not([type=checkbox]):not([type=radio]):not([type=submit]):not([type=button]), select, textarea';
  const fieldEls = shownEls(FIELD).filter(e => !visuallyHidden(e));
  // What the person sees as the field: the widest ancestor (3 levels) that holds this one field and neither
  // the title nor the main button. A "+91" in front or an eye button behind sits inside it.
  const frameOf = f => {
    let best = f;
    for (let a = f.parentElement, n = 0; a && a !== document.body && n < 3; a = a.parentElement, n++) {
      if ((titleEl && a.contains(titleEl)) || (primary && a.contains(primary)) || a.querySelectorAll(FIELD).length !== 1) break;
      best = a;
    }
    return best;
  };
  const edgeSet = [['title', titleEl], ...fieldEls.filter(e => !unseen(e)).map(e => ['field', e]), ['button', primary]].filter(([, e]) => e);
  const kinds = new Set(edgeSet.map(([k]) => k));
  if (kinds.size < 2) add('edges', 'same edges: title, fields, button', 'skipped', '', true, 'needs at least two of the three on the page', '');
  else {
    const boxes = edgeSet.map(([k, e]) => {
      const b = (k === 'field' ? frameOf(e) : e).getBoundingClientRect();
      // a title whose words are centred is compared by where its words sit, not by its box
      if (k === 'title' && styleOf(e).textAlign === 'center') { const r = document.createRange(); r.selectNodeContents(e); const t = r.getBoundingClientRect(); if (t.width > 0) return { k, e, b: { left: b.left, width: b.width, centre: t.left + t.width / 2 } }; }
      return { k, e, b: { left: b.left, width: b.width, centre: b.left + b.width / 2 } };
    });
    const spread = f => { const v = boxes.map(f); return Math.max(...v) - Math.min(...v); };
    const sl = spread(x => x.b.left), sc = spread(x => x.b.centre);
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

  // ---------- a toast or message laid over the content ----------
  const toasts = [...document.querySelectorAll('[role=status], [role=alert], [aria-live]:not([aria-live=off]), [data-sonner-toast], [class*=toast i]')]
    .filter(el => shown(el) && (isFixed(el) || /(absolute|fixed|sticky)/.test(styleOf(el).position)));
  for (const t of toasts.slice(0, 5)) {
    const tb = t.getBoundingClientRect();
    const under = items.find(i => !i.fixed && !t.contains(i.el) && !i.el.contains(t) && i.rects.some(r => Math.min(r.right, tb.right) - Math.max(r.left, tb.left) > LIMITS.overlapTol && Math.min(r.bottom, tb.bottom) - Math.max(r.top, tb.top) > LIMITS.overlapTol));
    if (under) looks.push('a message or toast ' + describe(t) + ' lies over ' + describe(under.el) + ': wait until it is gone (about 5 s) and measure again; if it covers a field or the button for as long as it shows, that is a finding');
  }

  // ---------- a block centred between what is above and what is below ----------
  // --form SEL names the block the design centres (title, fields, error) between a top part (logo)
  // and a bottom part (button, legal line). The content group cannot check this: it holds the logo and the foot too.
  if (o.form) {
    const fel = shownEls(o.form)[0];
    if (!fel) add('formCentred', 'block centred between neighbours', 'not found', '', false, '--form ' + o.form + ' matches nothing visible', '');
    else {
      const fb = fel.getBoundingClientRect();
      const others = items.filter(i => !fel.contains(i.el) && !i.el.contains(fel));
      const above = others.filter(i => bottom(i) <= fb.top + 1).reduce((m, i) => Math.max(m, bottom(i)), 0);
      const below = others.filter(i => top(i) >= fb.bottom - 1).reduce((m, i) => Math.min(m, top(i)), vh);
      const spaceAbove = fb.top - above, spaceBelow = below - fb.bottom, diff = Math.abs(spaceAbove - spaceBelow), lim = LIMITS.moveShare * vh;
      add('formCentred', 'block centred between neighbours', round(diff), '<= ' + round(lim), diff <= lim + 0.01,
        'space above ' + round(spaceAbove) + ' (to ' + (above ? 'the thing over it' : 'the window top') + '), below ' + round(spaceBelow) + ' (to ' + (below < vh ? 'the thing under it' : 'the window bottom') + ') for ' + describe(fel));
    }
  }

  // ---------- safe area ----------
  const cover = /viewport-fit\s*=\s*cover/.test(metaContent || '');
  let usesEnv = false, unreadable = 0;
  for (const ss of document.styleSheets) { try { for (const r of ss.cssRules) if (/env\(\s*safe-area-inset-bottom/.test(r.cssText)) usesEnv = true; } catch (e) { unreadable++; } }
  if (cover && !usesEnv) looks.push('viewport-fit=cover is set but no rule pads with env(safe-area-inset-bottom)' + (unreadable ? ' (' + unreadable + ' stylesheets unreadable)' : '') + ': check the last thing against the home bar on an emulator');
  group.safeAreaCover = cover; group.safeAreaPadding = usesEnv;

  // ---------- room under the last thing, at the end of the page ----------
  if (scroller) await jump(scroller.scrollHeight, scroller); else await jump(de.scrollHeight);
  items.forEach(refresh);
  const flow = items.filter(i => !i.fixed && (!scroller || scroller.contains(i.el)));
  const last = flow.reduce((m, i) => (bottom(i) > bottom(m) ? i : m), flow[0]);
  let endEdge = scroller ? scroller.getBoundingClientRect().bottom : vh;
  let coveredBy = '';
  for (const el of document.body.querySelectorAll('*')) {
    const cs = styleOf(el);
    if (cs.position !== 'fixed') continue; // a sticky bar sits in the flow at the end of the page: nothing hides under it
    if (!shown(el)) continue;
    const b = el.getBoundingClientRect();
    if (b.width < vw * 0.4 || b.height === 0 || b.bottom < vh - 2 || b.top <= vh * 0.3) continue; // a bar along the bottom edge
    if (b.top < endEdge) { endEdge = b.top; coveredBy = describe(el); }
  }
  const gap = endEdge - bottom(last);
  add('bottomGap', 'space under the last thing', round(gap), '>= ' + LIMITS.bottomGap, gap >= LIMITS.bottomGap - 0.01,
    'last: ' + describe(last.el) + (coveredBy ? '; a fixed bar ' + coveredBy + ' starts at ' + round(endEdge) : '') + (scrolls ? '; measured at the end of the scroll' : '; the page does not scroll'));

  await jump(0); if (scroller) await jump(0, scroller);

  return JSON.stringify({
    empty: false, url: location.href, title: document.title,
    size: { vw, vh, clientWidth: de.clientWidth }, scrollbarWidth, scrolls, scrollsPage, innerScroller: scroller ? describe(scroller) : null,
    touch, items: items.length, checks, looks, group, limits: LIMITS,
  });
})()
