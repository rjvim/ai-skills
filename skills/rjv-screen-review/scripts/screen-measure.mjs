#!/usr/bin/env node
// Measure one screen at one size, in a browser that agent-browser already drives.
// Reads the page and changes nothing in the app. Needs node and agent-browser.
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HELP = `screen-measure.mjs: measure a screen at one size.

Usage:
  screen-measure.mjs --session NAME --size WxH [options]

Options:
  --session NAME     agent-browser session (or AGENT_BROWSER_SESSION). Required.
  --size WxH         viewport in CSS px, from the rjv-viewport-targets matrix. Required, unless --no-resize.
  --no-resize        measure the page at the size the browser already has (a phone or emulator reached
                     over CDP, a keyboard that is open). Nothing sets the viewport.
  --url URL          open this first. Without it, the page already open is measured
                     (open it, sign in and put it in the state to review first).
  --label TEXT       name for the report, e.g. "sign-in error"
  --primary SEL      CSS selector of the main button (default: [data-primary], the submit button, the largest button)
  --title SEL        CSS selector of the title (default: first h1, then h2)
  --expect TEXT      a phrase only the state you mean shows (e.g. "attempts remaining"). The check fails when it is not
                     visible, so a busy or half-loaded page is never measured as the wrong state.
  --form SEL         the block the design centres between a top part and a bottom part (title, fields, error).
                     Checks its space above against its space below (at most 5% of the height apart).
  --scrolls          the page is meant to scroll (a list, an article): skip the "main button in first view" check
  --windows          a Windows row: when the page scrolls, a classic scrollbar takes 15 px of width.
                     Worst case: the size you give is taken as the width with no scrollbar.
  --baseline FILE    JSON saved with --out from today's page at the same size: compare where the content sits
  --out FILE         save the result as JSON
  -h, --help         this text

Exit: 0 every check passes; 1 at least one check fails; 2 wrong use or browser problem;
      3 nothing to measure (blank page).
Lines marked LOOK are not failures: a person must decide after looking at the picture.`;

const argv = process.argv.slice(2);
const opt = {};
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === '-h' || a === '--help') { console.log(HELP); process.exit(0); }
  if (['--scrolls', '--windows', '--no-resize'].includes(a)) { opt[a.slice(2)] = true; continue; }
  if (a.startsWith('--') && i + 1 < argv.length) { opt[a.slice(2)] = argv[++i]; continue; }
  die(`unknown or incomplete argument: ${a}\n\n${HELP}`, 2);
}
function die(msg, code) { console.error(msg); process.exit(code); }

const session = opt.session || process.env.AGENT_BROWSER_SESSION;
if (!session) die('missing --session (or AGENT_BROWSER_SESSION). Run with --help.', 2);
const noResize = !!opt['no-resize'];
const m = /^(\d+)x(\d+)$/.exec(opt.size || '');
if (!m && !noResize) die('missing or bad --size, expected WxH such as 390x844. Run with --help.', 2);
const [W, H] = m ? [Number(m[1]), Number(m[2])] : [0, 0];
if (m && (W < 200 || H < 200)) die('--size is under 200 px on a side: check the numbers.', 2);
if (noResize && opt.windows) die('--windows needs a size to take the scrollbar off: drop --no-resize.', 2);

const here = dirname(fileURLToPath(import.meta.url));
const script = readFileSync(join(here, 'measure.js'), 'utf8');

function ab(args, input) {
  const r = spawnSync('agent-browser', ['--session', session, ...args], { encoding: 'utf8', input, maxBuffer: 64 * 1024 * 1024, timeout: 60000 });
  if (r.error && r.error.code === 'ETIMEDOUT') die('agent-browser did not answer in 60 s. Close your own session and run again.', 2);
  if (r.error) die(`cannot run agent-browser (${r.error.code}). Install it (npm i -g agent-browser) and run again.`, 2);
  return r;
}
function measure(width) {
  let r;
  if (!noResize) {
    r = ab(['set', 'viewport', String(width), String(H)]);
    if (r.status !== 0) die(`agent-browser could not set the viewport: ${r.stderr || r.stdout}`.trim(), 2);
  }
  const opts = { primary: opt.primary || null, title: opt.title || null, scrolls: !!opt.scrolls, form: opt.form || null, expect: opt.expect || null };
  r = ab(['eval', '--stdin', '--json'], `window.__screenReviewOpts = ${JSON.stringify(opts)};\n${script}`);
  let out;
  try { out = JSON.parse(r.stdout); } catch { die(`no answer from the page. Is session "${session}" open? ${r.stderr || r.stdout}`.trim(), 2); }
  if (!out.success) die(`the page script failed: ${out.error}`, 2);
  return JSON.parse(out.data.result);
}

if (opt.url) {
  const r = ab(opt.url.startsWith('file:') ? ['--allow-file-access', 'open', opt.url] : ['open', opt.url]);
  if (r.status !== 0) die(`could not open ${opt.url}: ${r.stderr || r.stdout}`.trim(), 2);
}
let res = measure(W);
let emulatedScrollbar = false;
if (!res.empty && opt.windows && res.scrolls && res.scrollbarWidth === 0) {
  res = measure(W - res.limits.scrollbar); // the scrollbar appears, and takes width
  emulatedScrollbar = true;
}
if (res.empty) {
  console.log(`size ${noResize ? 'as is' : W + 'x' + H}${opt.label ? '  ' + opt.label : ''}\nNOTHING TO MEASURE: no visible text, control or picture on ${res.url}. Blank page, wrong address or still loading. This is not a pass.`);
  process.exit(3);
}

const findings = [];
const rows = [];
const pad = (s, n) => String(s).padEnd(n);
for (const c of Object.values(res.checks)) {
  const value = typeof c.value === 'number' ? c.value + c.unit : c.value;
  const limit = c.limit === 0 ? '0' : c.limit;
  rows.push(` ${pad(c.label, 34)}${pad(value, 22)}${pad(limit, 32)}${c.ok ? 'pass' : 'FAIL'}${c.detail && (!c.ok || c.detail) ? '   ' + c.detail : ''}`);
  if (!c.ok) findings.push(c.label);
}
const g = res.group;
console.log(`size ${res.size.vw}x${res.size.vh} (page width ${res.size.clientWidth})${opt.label ? '  ' + opt.label : ''}   ${res.url}`);
console.log(` ${pad('CHECK', 34)}${pad('MEASURED', 22)}${pad('LIMIT', 32)}RESULT`);
rows.forEach(r => console.log(r));
console.log(` content group: ${g.placement}, ${g.topGap}px from the top, ${g.bottomGap}px from the bottom of the first view, ${g.width}px wide`);
if (res.scrolls) console.log(` the page scrolls${res.innerScroller ? ' inside ' + res.innerScroller : ''}: take two pictures, the first view and the end (name it -end). The table cell is the first view.`);
if (emulatedScrollbar) console.log(` Windows scrollbar: page scrolls, so ${res.limits.scrollbar}px were taken off the width`);
if (res.scrolls && res.scrollbarWidth === 0 && W >= 768 && !opt.windows) console.log(' LOOK: scrollbars are overlay here. On Windows a scrolling page is 15px narrower: run again with --windows.');
for (const l of res.looks) console.log(` LOOK: ${l}`);

if (opt.baseline) {
  let base;
  try { base = JSON.parse(readFileSync(opt.baseline, 'utf8')); } catch (e) { die(`cannot read --baseline ${opt.baseline}: ${e.message}`, 2); }
  if (base.size?.vw !== res.size.vw || base.size?.vh !== res.size.vh) die(`--baseline was measured at ${base.size?.vw}x${base.size?.vh}, this is ${res.size.vw}x${res.size.vh}: compare like with like.`, 2);
  const a = base.group, shift = g.centreOffset - a.centreOffset, lim = res.limits.moveShare;
  const moved = a.placement !== g.placement || Math.abs(shift) > lim;
  console.log(` ${pad('vs today: where the content sits', 34)}${pad(a.placement + ' -> ' + g.placement, 22)}${pad('shift <= ' + lim * 100 + '% of height', 32)}${moved ? 'FAIL' : 'pass'}   top gap ${a.topGap} -> ${g.topGap}px, centre moved ${(shift * 100).toFixed(1)}% of the height, width ${a.width} -> ${g.width}px`);
  if (moved) findings.push('content moved against today');
  res.baseline = { file: opt.baseline, placement: a.placement, shift, moved };
}

if (opt.out) {
  mkdirSync(dirname(opt.out), { recursive: true });
  writeFileSync(opt.out, JSON.stringify({ ...res, label: opt.label || null, findings, emulatedScrollbar }, null, 2));
  console.log(` saved ${opt.out}`);
}
console.log(findings.length ? `RESULT: ${findings.length} failing: ${findings.join(', ')}. Open the picture and write each as a finding.` : 'RESULT: every measured check passes. This says nothing about how it looks: open the picture.');
process.exit(findings.length ? 1 : 0);
