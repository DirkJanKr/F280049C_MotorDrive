# Inner loop of the asynchronous SAR logic: what is connected to what, and where each time is measured.
# Clock path gates: Wang 2026 Fig. 3.10a (p. 31). Times: Wang post-layout, Table 3.3 (p. 31) and 3.4 (p. 32).
# Writes sar_logic_inner_loop.svg next to this script.
import os

W, H = 1200, 1000
BLUE, ORANGE, GREY, INK, MUTED = '#2563eb', '#ea580c', '#475569', '#111827', '#6b7280'
o = []
def add(s): o.append(s)
def line(pts, col=INK, w=2, arrow=False):
    d = 'M' + ' L'.join(f'{x},{y}' for x, y in pts)
    add(f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}"' + (f' marker-end="url(#a{col[1:]})"' if arrow else '') + '/>')
def text(x, y, s, size=14, col=INK, anchor='middle', weight='normal', italic=False):
    add(f'<text x="{x}" y="{y}" font-size="{size}" fill="{col}" text-anchor="{anchor}" font-weight="{weight}"' + (' font-style="italic"' if italic else '') + f'>{s}</text>')
def box(x, y, w, h, col):
    add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="white" stroke="{col}" stroke-width="2"/>')
def dot(x, y, col=INK):
    add(f'<circle cx="{x}" cy="{y}" r="4" fill="{col}"/>')
def mark(x, y, n, col):
    add(f'<circle cx="{x}" cy="{y}" r="12" fill="{col}"/>')
    text(x, y + 5, str(n), 14, 'white', weight='bold')

add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica, Arial, sans-serif">')
add('<defs>' + ''.join(f'<marker id="a{c[1:]}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>' for c in (BLUE, ORANGE, INK)) + '</defs>')
add(f'<rect width="{W}" height="{H}" fill="white"/>')
text(30, 40, 'Inner loop of the SAR logic: one bit cycle', 22, anchor='start', weight='bold')
text(30, 66, 'Clock path gates from Wang Fig. 3.10a (p. 31). Times are Wang post-layout (Table 3.3 and 3.4, S). Our times: databook first, then Spectre.', 14, MUTED, anchor='start')

# summing nodes and comparator (analog)
box(40, 250, 150, 120, GREY); text(115, 298, 'summing nodes'); text(115, 318, 'VX+ and VX−'); text(115, 345, 'memory cells read in', 12, MUTED)
box(250, 250, 130, 120, GREY); text(315, 305, 'comparator'); text(315, 325, '(analog)', 12, MUTED)
line([(190, 285), (250, 285)]); line([(190, 335), (250, 335)]); text(238, 280, '+', 13); text(238, 330, '−', 13)
mark(292, 232, 1, GREY); mark(338, 232, 3, GREY)

# comparator outputs, branching up (logic path) and down (clock path)
line([(380, 285), (450, 285)]); line([(380, 335), (465, 335)])
text(388, 278, 'CPOUT+', 12, anchor='start'); text(388, 328, 'CPOUT−', 12, anchor='start')
line([(450, 175), (450, 525)]); line([(465, 205), (465, 555)]); dot(450, 285); dot(465, 335)

# logic path (blue): DFF pair, switch driver, CDAC switch, CDAC capacitor, back into the node
line([(450, 175), (520, 175)], BLUE, arrow=True); line([(465, 205), (520, 205)], BLUE, arrow=True)
box(520, 150, 160, 80, BLUE)
text(600, 178, 'DFF pair, stage i', 14, BLUE, weight='bold'); text(600, 198, 'stores the decision'); text(600, 217, 'gates: Wang Fig. 3.11', 12, MUTED, italic=True)
line([(560, 120), (560, 150)], BLUE, arrow=True); text(554, 132, 'EN in', 12, BLUE, anchor='end')
line([(650, 150), (650, 120)], BLUE, arrow=True); text(662, 132, 'EN out (last stage: READY)', 12, BLUE, anchor='start')
line([(680, 190), (720, 190)], BLUE)
add(f'<path d="M720,170 L720,210 L760,190 Z" fill="white" stroke="{BLUE}" stroke-width="2"/>'); text(740, 232, 'switch driver', 12, BLUE)
line([(760, 190), (822, 190)], BLUE); dot(822, 190, BLUE); line([(824, 189), (856, 174)], BLUE); dot(858, 190, BLUE)
text(840, 232, 'CDAC switch', 12, BLUE)
line([(858, 190), (905, 190)], BLUE); line([(905, 170), (905, 210)], BLUE, 3); line([(915, 170), (915, 210)], BLUE, 3)
text(912, 232, 'CDAC step i', 12, BLUE, anchor='start')
line([(915, 190), (930, 190), (930, 105), (115, 105), (115, 250)], BLUE, arrow=True)
text(520, 98, 'charge into the nodes', 12, BLUE)
mark(740, 150, 5, BLUE); mark(960, 150, 6, BLUE)

# clock path (orange): AND2, NAND3, buffer, inverter, CMP CLK back to the comparator
line([(450, 525), (520, 525)], ORANGE); line([(465, 555), (520, 555)], ORANGE)
add(f'<path d="M520,510 H545 A30,30 0 0 1 545,570 H520 Z" fill="white" stroke="{ORANGE}" stroke-width="2"/>'); text(548, 596, 'AND2', 12, ORANGE)
line([(575, 540), (640, 540)], ORANGE)
line([(625, 470), (625, 520), (640, 520)], ORANGE); text(625, 462, 'READY', 12, ORANGE)
line([(625, 612), (625, 560), (640, 560)], ORANGE); text(625, 628, 'START', 12, ORANGE)
add(f'<path d="M640,505 H665 A35,35 0 0 1 665,575 H640 Z" fill="white" stroke="{ORANGE}" stroke-width="2"/><circle cx="705" cy="540" r="5" fill="white" stroke="{ORANGE}" stroke-width="2"/>')
text(678, 596, 'NAND3', 12, ORANGE)
line([(710, 540), (740, 540)], ORANGE)
add(f'<path d="M740,522 L740,558 L772,540 Z" fill="white" stroke="{ORANGE}" stroke-width="2"/>'); text(756, 596, 'BUF', 12, ORANGE)
line([(772, 540), (800, 540)], ORANGE)
add(f'<path d="M800,522 L800,558 L830,540 Z" fill="white" stroke="{ORANGE}" stroke-width="2"/><circle cx="835" cy="540" r="5" fill="white" stroke="{ORANGE}" stroke-width="2"/>')
text(818, 596, 'INV', 12, ORANGE)
line([(840, 540), (880, 540), (880, 660), (315, 660), (315, 372)], ORANGE, arrow=True)
text(600, 652, 'CMP CLK', 14, ORANGE, weight='bold'); text(600, 680, 'load: the clock transistors of the comparator', 12, MUTED)
mark(770, 488, 2, ORANGE); mark(800, 488, 4, ORANGE)
text(900, 520, 'CMP CLK = CPOUT+ AND CPOUT−', 13, ORANGE, anchor='start', weight='bold')
text(900, 538, 'AND READY AND START', 13, ORANGE, anchor='start', weight='bold')
text(900, 562, 'both outputs high (reset):', 12, MUTED, anchor='start')
text(900, 578, 'CLK rises, comparison starts', 12, MUTED, anchor='start')
text(900, 600, 'one output low (decided):', 12, MUTED, anchor='start')
text(900, 616, 'CLK falls, comparator resets', 12, MUTED, anchor='start')

# table: what to check, how
y0 = 726
text(30, y0, 'How to check each time', 16, anchor='start', weight='bold')
cols = [(75, 'what'), (520, 'Wang'), (610, 'how you check it'), (1080, 'when')]
for x, h in cols: text(x, y0 + 28, h, 13, MUTED, anchor='start', weight='bold')
rows = [
    (1, GREY, 'comparator decides: CLK rise to decision', '366 ps', 'comparator pieces in Spectre', 'later'),
    (2, ORANGE, 'CPOUT falls to CMP CLK falls (4 gates)', '736 ps', 'databook: AND2 fall + NAND3 rise + BUF rise + INV fall', 'now'),
    (3, GREY, 'comparator resets', '263 ps', 'comparator pieces in Spectre', 'later'),
    (4, ORANGE, 'CPOUT rises to CMP CLK rises (same 4 gates)', '783 ps', 'databook: AND2 rise + NAND3 fall + BUF fall + INV rise', 'now'),
    (5, BLUE, 'CPOUT to CDAC switch gate (DFF pair + driver)', '511 ps', 'databook, once Fig. 3.11 shows the gates', 'next'),
    (6, BLUE, 'CDAC step settles on the nodes', 'window', 'switch and capacitor in Spectre', 'later'),
]
for k, (n, col, what, wang, how, when) in enumerate(rows):
    y = y0 + 56 + 26 * k
    mark(48, y - 5, n, col)
    text(75, y, what, 13, anchor='start'); text(520, y, wang, 13, anchor='start'); text(610, y, how, 13, anchor='start'); text(1080, y, when, 13, anchor='start')
yr = y0 + 56 + 26 * len(rows) + 16
text(30, yr, 'One bit cycle = 1 + 2 + 3 + 4 = 366 + 736 + 263 + 783 = 2148 ps (Wang). Zaan budget: about 1880 ps (D).', 14, anchor='start', weight='bold')
text(30, yr + 24, 'Rule: 5 + 6 must be done within 2 + 3 + 4, so the nodes are settled when CMP CLK rises again. Wang: 1782 − 511 = 1271 ps left for 6 (D).', 14, anchor='start')
add('</svg>')

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sar_logic_inner_loop.svg')
open(out, 'w', encoding='utf-8').write('\n'.join(o))
print(out)
