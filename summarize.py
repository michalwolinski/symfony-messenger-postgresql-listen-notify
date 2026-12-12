#!/usr/bin/env python3
"""Prints the tables of the article from runs/: latency (median, 95th percentile, maximum), the share of messages handled
within a given wait, and the statements an idle worker sent. Plain Python 3, no dependencies.
    python3 summarize.py
"""
from pathlib import Path

RUNS = Path(__file__).parent / 'runs'
DENSE = [('LISTEN/NOTIFY --sleep=0', 'notify-sleep0'), ('LISTEN/NOTIFY --sleep=0.1', 'notify-sleep0.1'), ('LISTEN/NOTIFY --sleep=1', 'notify-sleep1'),
         ('poll --sleep=0.1', 'poll-sleep0.1'), ('poll --sleep=1', 'poll-sleep1')]
SPARSE = [('LISTEN/NOTIFY --sleep=1', 'sparse-notify-sleep1'), ('poll --sleep=1', 'sparse-poll-sleep1')]


def samples(prefix: str) -> list[float]:
    """milliseconds, sorted, all repetitions of one configuration"""
    out: list[float] = []
    for f in sorted(RUNS.glob(f'{prefix}-rep*.lat')):
        out += [float(line.split(',')[1]) * 1000 for line in f.read_text().split() if line]
    return sorted(out)


def fmt(x: float) -> str:
    return f'{x:.1f}' if x < 10 else f'{x:.0f}'


def row(label: str, prefix: str) -> str:
    v = samples(prefix)
    return f'{label:28} n={len(v):<4} median {fmt(v[int(len(v) * .5)]):>5} ms   p95 {fmt(v[int(len(v) * .95)]):>5} ms   max {fmt(v[-1]):>5} ms'


def share(prefix: str, ms: float) -> float:
    v = samples(prefix)
    return 100 * sum(1 for x in v if x <= ms) / len(v)


print('Latency from dispatch() to the handler, a message every 50-400 ms')
for label, prefix in DENSE:
    print(' ', row(label, prefix))
print('\nLatency, a message every 1.2-3 s')
for label, prefix in SPARSE:
    print(' ', row(label, prefix))
print('\nShare of messages handled within 10 / 50 / 100 / 500 ms (percent)')
for label, prefix in DENSE + [(f'{a} (sparse)', b) for a, b in SPARSE]:
    print(f'  {label:36}', ' / '.join(f'{share(prefix, ms):5.1f}' for ms in (10, 50, 100, 500)))
print('\nStatements an idle worker sent (pg_stat_statements, calls | statement)')
for f in sorted(RUNS.glob('*.idle')):
    body = [line for line in f.read_text().splitlines() if line]
    print(f'  {f.name}: ' + ('none' if not body else f'{len(body)} statement kinds'))
    for line in body[:6]:
        print('     ', line[:100])
