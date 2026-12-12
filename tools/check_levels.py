"""Plays every level by itself with autoplay, headless, and says how each went.

    py -3 tools/check_levels.py [world ...] [--frames N]

Each run is `run/nexgen.exe --null --frames N --screen main -- autoplay level W L`; refresh run/ with tools/run.py first.
Prints errors and warnings, how many enemies each level starts with, whether autoplay won it, and a summary.
"""
import concurrent.futures
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.join(HERE, '..', 'run', 'nexgen.exe')


def play(world, level, frames):
    out = subprocess.run([RUN, '--null', '--frames', str(frames), '--screen', 'main', '--', 'autoplay', 'level', str(world), str(level)],
                         cwd=os.path.dirname(RUN), capture_output=True, text=True, timeout=600).stdout
    lines = out.splitlines()
    problems = sorted(set(l for l in lines if '[error]' in l or ('[warn]' in l and 'too much drawn' not in l)))
    overflow = sum('too much drawn' in l for l in lines)
    start = next((l.split('script: ')[1] for l in lines if 'script: level' in l and 'enemies' in l), '?')
    won = any(' won, score' in l for l in lines)
    lost = any(' lost,' in l for l in lines)
    return world, level, start, won, lost, problems, overflow, 'EXIT OK' in out


def main():
    args = sys.argv[1:]
    frames = 3600
    if '--frames' in args:
        i = args.index('--frames'); frames = int(args[i + 1]); del args[i:i + 2]
    worlds = [int(a) for a in args] or [1, 2, 3, 4, 5, 6]
    jobs = [(w, l) for w in worlds for l in range(1, 18)]
    wins = 0
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for world, level, start, won, lost, problems, overflow, ok in pool.map(lambda j: play(j[0], j[1], frames), jobs):
            wins += won
            state = 'WON ' if won else ('lost' if lost else '... ')
            print('%d-%-2d %s %s%s%s' % (world, level, state, start, '' if ok else '  EXIT FAILED', ('  overflow x%d' % overflow) if overflow else ''))
            for p in problems: print('      ' + p)
    print('%d of %d won by autoplay' % (wins, len(jobs)))


if __name__ == '__main__':
    main()
