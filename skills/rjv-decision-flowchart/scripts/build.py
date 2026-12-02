"""Render a decision flowchart spec (JSON) as a one-page A4 PDF: optional gate, a row of steps, a key bar,
then one branch per key value; a branch either ends in an outcome or splits again by a sub-key into
labelled groups of values, each group ending in one outcome box.

Usage: python3 -I build.py spec.json out.pdf
Needs Google Chrome (headless print) and, for the check image, poppler's pdftoppm (optional)."""
import html, json, pathlib, subprocess, sys

E = html.escape
SANS = 'font-family="Helvetica Neue,Helvetica,Arial,sans-serif"'
MONO = 'font-family="Menlo,monospace"'
TONES = {  # fill, stroke/text
    'good': ('#dff1e4', '#1e7a3c'), 'blue': ('#e3ebfa', '#1d4ea8'), 'violet': ('#efe7fa', '#5b3a9a'),
    'amber': ('#fbefd9', '#b7791f'), 'grey': ('#eeeeee', '#444444'), 'bad': ('#fdf0ef', '#c0392b'),
    'ghost': ('#ffffff', '#888888'), 'plain': ('#ffffff', '#1a1a1a'),
}
W = 690  # drawing width in user units


class Svg:
    def __init__(self):
        self.o = []

    def box(self, x, y, w, h, fill, stroke, rx=8, dashed=False):
        d = ' stroke-dasharray="4 3"' if dashed else ''
        self.o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="1.4"{d}/>')

    def text(self, x, y, t, size=12, weight=400, fill='#1a1a1a', anchor='middle', mono=False):
        f = MONO if mono else SANS
        self.o.append(f'<text x="{x}" y="{y}" {f} font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{E(t)}</text>')

    def line(self, d, color='#1a1a1a', dashed=False, arrow=True):
        dd = ' stroke-dasharray="4 3"' if dashed else ''
        m = ' marker-end="url(#ah)"' if arrow else ''
        self.o.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="1.4"{dd}{m}/>')

    def render(self, height):
        defs = ('<defs><marker id="ah" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto">'
                '<path d="M0,0 L10,5 L0,10 z" fill="context-stroke"/></marker></defs>')
        return f'<svg viewBox="0 -10 {W} {height + 10}" width="100%" xmlns="http://www.w3.org/2000/svg">{defs}{"".join(self.o)}</svg>'


def diagram(spec):
    s = Svg()
    y = 0
    gate = spec.get('gate')
    steps = spec.get('steps', [])
    n = max(len(steps), 1)
    sw = (W - 20 - (n - 1) * 50) / n  # step width, 50 between steps for the arrow
    xs = [10 + i * (sw + 50) for i in range(n)]
    if gate:
        s.box(10, y, sw, 50, '#fff', '#1a1a1a')
        s.text(10 + sw / 2, y + 21, gate['question'], 12.5, 700)
        s.text(10 + sw / 2, y + 38, gate.get('sub', ''), 10.5, 400, '#777')
        nx = 10 + sw + 46
        s.line(f'M{10 + sw},{y + 25} L{nx - 4},{y + 25}', TONES['bad'][1])
        s.box(nx, y + 7, W - 10 - nx, 36, *TONES['bad'], rx=6)
        s.text(nx + 12, y + 22, gate['no'], 11, 700, TONES['bad'][1], 'start', mono=True)
        s.text(nx + 12, y + 36, gate.get('no_sub', ''), 10, 400, TONES['bad'][1], 'start')
        s.line(f'M{10 + sw / 2},{y + 50} L{10 + sw / 2},{y + 89}')
        s.text(10 + sw / 2 + 7, y + 72, gate.get('yes', 'yes'), 10, 700, TONES['good'][1], 'start')
        y += 92
    h = 52
    for i, (st, x) in enumerate(zip(steps, xs)):
        dark = st.get('dark', False)
        s.box(x, y, sw, h, '#1a1a1a' if dark else '#fff', '#1a1a1a')
        s.text(x + sw / 2, y + 23, st['title'], 12.5, 700, '#fff' if dark else '#1a1a1a', mono=st.get('mono', False))
        s.text(x + sw / 2, y + 40, st.get('sub', ''), 10.5, 400, '#bbb' if dark else '#777')
        if st.get('loop'):
            lx = x + sw / 2
            s.line(f'M{lx + 30},{y} C{lx + 30},{y - 18} {lx - 30},{y - 18} {lx - 30},{y - 3}', TONES['amber'][1], dashed=True)
            s.text(lx, y - 20, st['loop'], 9.5, 400, TONES['amber'][1])
        if i < len(steps) - 1:
            s.line(f'M{x + sw},{y + h / 2} L{xs[i + 1] - 4},{y + h / 2}')
    if steps:
        cx = xs[-1] + sw / 2
        s.line(f'M{cx},{y + h} L{cx},{y + h + 22}')
        y += h + 26
    key = spec['key']
    s.box(10, y, W - 20, 34, '#f4f4f2', '#ccc', rx=6)
    s.text(26, y + 22, key['name'], 12, 700, anchor='start', mono=True)
    s.text(26 + 7.3 * len(key['name']) + 20, y + 22, key.get('sub', ''), 11.5, 400, '#555', 'start')
    top = y + 34
    spine = 30
    rh, ggap = spec.get('row_height', 31), spec.get('group_gap', 13)
    ox, ow = W - 198, 188
    by = top + 26
    prev_bottom = top
    for br in spec['branches']:
        fill, col = TONES[br.get('tone', 'plain')]
        s.line(f'M{spine},{prev_bottom} L{spine},{by - 11}', arrow=False)
        pw = max(70, 7.0 * len(br['value']) + 24)
        s.box(spine - 22, by - 11, pw, 22, '#fff', col, rx=11)
        s.text(spine - 22 + pw / 2, by + 4, br['value'], 10.5, 700, col, mono=True)
        if 'outcome' in br:
            ofill, ocol = TONES[br['outcome'].get('tone', 'plain')]
            s.line(f'M{spine - 22 + pw},{by} L{ox - 4},{by}')
            s.box(ox, by - 12, ow, 24, ofill, ocol, rx=6)
            s.text(ox + ow / 2, by + 4, br['outcome']['text'], 11.5, 700, ocol)
            prev_bottom = by + 11
            by += 40
            continue
        # sub-key: pill -> sub-key box -> sub-spine -> groups
        kx = spine - 22 + pw + 24
        kw = 7.0 * len(br['subkey']) + 28
        s.line(f'M{spine - 22 + pw},{by} L{kx - 4},{by}')
        s.box(kx, by - 12, kw, 24, '#f4f4f2', '#1a1a1a', rx=6)
        s.text(kx + kw / 2, by + 4, br['subkey'], 11, 700, mono=True)
        sub = kx + kw / 2
        cb_x = sub + 24
        cb_w = ox - 16 - cb_x
        gy0 = by + 22
        last = None
        for g in br['groups']:
            gfill, gcol = TONES[g.get('tone', 'plain')]
            dashed = g.get('dashed', False)
            if g.get('label'):
                s.text(cb_x + 2, gy0 + 9, g['label'].upper(), 7.5, 700, '#999', 'start')
            gy = gy0 + 14
            for j, v in enumerate(g['values']):
                val, gloss = (v, '') if isinstance(v, str) else (v[0], v[1])
                cy = gy + j * rh + rh / 2
                last = cy
                s.line(f'M{sub},{cy} L{cb_x - 4},{cy}')
                s.box(cb_x, cy - rh / 2 + 3, cb_w, rh - 6, '#fff', '#1a1a1a', rx=6, dashed=dashed)
                s.text(cb_x + 12, cy + 4, val, 10.5, 700, anchor='start', mono=True)
                if gloss:
                    s.text(cb_x + cb_w - 10, cy + 4, gloss, 9, 400, '#777', 'end')
                s.line(f'M{cb_x + cb_w},{cy} L{ox - 4},{cy}', '#999' if dashed else '#1a1a1a')
            oh = len(g['values']) * rh - 6
            s.box(ox, gy + 3, ow, oh, gfill, gcol, rx=6, dashed=dashed)
            s.text(ox + ow / 2, gy + 3 + oh / 2 + 4, g['outcome'], 11.5, 700, gcol)
            gy0 = gy + len(g['values']) * rh + ggap - 4
        s.line(f'M{sub},{by + 12} L{sub},{last}', arrow=False)
        prev_bottom = by + 11
        by = gy0 + 26
    return s.render(by - 20)


CSS = """@page{size:A4;margin:0}*{box-sizing:border-box}
body{margin:0;font-family:"Helvetica Neue",Helvetica,Arial,sans-serif;color:#1a1a1a;-webkit-print-color-adjust:exact;print-color-adjust:exact}
.page{width:210mm;height:296mm;padding:12mm 12mm 10mm;overflow:hidden}
.eyebrow{font-size:7pt;letter-spacing:.16em;color:#777;text-transform:uppercase}
h1{font-size:19pt;font-weight:700;margin:2mm 0 2.5mm;letter-spacing:-.01em}
.intro{font-family:Charter,Georgia,serif;font-size:9.5pt;line-height:1.4;color:#333;margin:0 0 4mm}
hr{border:0;border-top:.4mm solid #1a1a1a;margin:0 0 4mm}
h4{font-size:7pt;letter-spacing:.16em;margin:0 0 3mm;text-transform:uppercase}
.src{font-family:Charter,Georgia,serif;font-size:8.5pt;color:#777;margin:2mm 0 0}"""


def main(spec_path, pdf_path):
    spec = json.loads(pathlib.Path(spec_path).read_text())
    doc = (f'<!doctype html><html><head><meta charset="utf-8"><title>{E(spec["title"])}</title><style>{CSS}</style></head><body>'
           f'<div class="page"><div class="eyebrow">{E(spec.get("eyebrow", ""))}</div><h1>{E(spec["title"])}</h1>'
           f'<p class="intro">{E(spec.get("intro", ""))}</p><hr><h4>The flow</h4>{diagram(spec)}'
           f'<p class="src">{E(spec.get("source", ""))}</p></div></body></html>')
    pdf = pathlib.Path(pdf_path).expanduser().resolve()
    html_path = pdf.with_suffix('.html')
    html_path.write_text(doc)
    subprocess.run(['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '--headless=new', '--disable-gpu',
                    '--no-pdf-header-footer', f'--print-to-pdf={pdf}', f'file://{html_path}'],
                   stderr=subprocess.DEVNULL, check=True)
    print(pdf)


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('usage: build.py spec.json out.pdf')
    main(sys.argv[1], sys.argv[2])
