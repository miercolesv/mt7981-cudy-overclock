#!/usr/bin/env python3
"""Draws docs/images/benchmarks.png from data/openssl.csv. Needs matplotlib."""
import csv
from collections import defaultdict
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.patches import Patch

here = Path(__file__).resolve().parent
LIGHT, DARK = '#9CC9E8', '#0B5A8F'
ROUTERS = ['WR3000H v1', 'M3000 v2']
TESTS = [  # test, title, unit, divisor, axis end, ticks, decimals
    ('chacha20-poly1305', 'ChaCha20-Poly1305', 'GB/s', 1e9, .72, [0, .2, .4, .6], 2),
    ('aes-256-gcm', 'AES-256-GCM', 'GB/s', 1e9, 1.75, [0, .5, 1, 1.5], 2),
    ('sha256', 'SHA-256', 'GB/s', 1e9, 1.8, [0, .5, 1, 1.5], 2),
    ('x25519', 'X25519 key exchange', 'thousand per second', 1e3, 7.4, [0, 2, 4, 6], 1),
    ('memory-write', 'Memory write (one core)', 'GB/s', 1e9, 4.2, [0, 1, 2, 3, 4], 1),
]

runs, mhz = defaultdict(list), {}
with open(here / 'data/openssl.csv') as f:
    for d in csv.DictReader(f):
        mhz[d['router']] = d['mhz']
        runs[d['test'], d['router'], d['cores'] == '1'].append(float(d['value']))

plt.rcParams.update({'font.size': 11, 'axes.spines.top': False, 'axes.spines.right': False, 'axes.titlelocation': 'left'})
fig, axs = plt.subplots(2, 3, figsize=(9.6, 3.8), layout='constrained', sharey=True)
axs = axs.ravel()
ys = range(len(ROUTERS) - 1, -1, -1)
for ax, (test, title, unit, div, end, ticks, dec) in zip(axs, TESTS):
    for y, r in zip(ys, ROUTERS):
        one = [v / div for v in runs[test, r, True]]
        every = [v / div for v in runs[test, r, False]]
        top = every or one
        mean = sum(top) / len(top)
        if every:
            ax.barh(y, mean, height=.62, color=LIGHT, edgecolor=DARK, lw=.8)
        ax.barh(y, sum(one) / len(one), height=.3 if every else .62, color=DARK, zorder=3)
        ax.plot(top, [y - .18, y, y + .18], 'o', ms=4, color='black', mec='white', mew=.5, zorder=4)
        ax.text(max(top) + end * .03, y, f'{mean:.{dec}f}', va='center', fontsize=10)
    ax.set(xlim=(0, end), xticks=ticks, title=title, xlabel=unit, ylim=(-.5, len(ROUTERS) - .5))
    ax.set_yticks(list(ys), [f'{r} ({mhz[r]} MHz)' for r in ROUTERS])
    ax.tick_params(axis='y', length=0)
axs[5].axis('off')
axs[5].legend(handles=[Patch(facecolor=LIGHT, edgecolor=DARK, label='all cores'), Patch(facecolor=DARK, label='one core'),
                       Line2D([], [], marker='o', ls='', color='black', ms=4, label='each of the 3 runs')],
              loc='center left', frameon=False, title='Longer bars are better', alignment='left')
out = here.parent / 'docs/images/benchmarks.png'
fig.savefig(out, dpi=200, facecolor='white', metadata={'Software': None})
print('saved', out)
