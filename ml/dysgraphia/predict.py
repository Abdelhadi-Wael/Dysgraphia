"""Dysgraphia screening from app JSON (docs/stroke-format.md, version 1).

Usage: python predict.py recording.json
"""
import json
import os
import sys

import joblib
import numpy as np
import pandas as pd
from scipy.signal import argrelextrema, savgol_filter

MODEL_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dysgraphia_model.joblib')
STEP_MS = 10          # every stroke is resampled to 100 Hz
PAUSE_SPEED = 0.2     # median stroke heights per second
PAUSE_MS = 150
MIN_STROKES, MIN_SECONDS = 20, 20


def drawings_from_json(doc):
    """Return a list of drawings; a drawing is a list of (n, 4) arrays of x, y, t_ms, p."""
    if doc.get('version') != 1:
        raise ValueError('unsupported version')
    if doc.get('format') == 'dysgraphia-drawing':
        raw = [doc['drawing']]
    elif doc.get('format') == 'dysgraphia-assessment':
        # the shapes task is not handwriting, so it is left out
        raw = [t['drawing'] for t in doc['tasks'] if not t.get('skipped') and t['id'] != 'shapes']
    else:
        raise ValueError('unsupported format')
    return [[np.array([[q['x'], q['y'], q['t'], q.get('p', 0.5)] for q in s], dtype=float)
             for s in d['strokes'] if s] for d in raw]


def resample(s):
    s = s[np.argsort(s[:, 2], kind='stable')]
    s = s[np.r_[True, np.diff(s[:, 2]) > 0]]
    if len(s) < 2:
        return s
    t = np.arange(s[0, 2], s[-1, 2] + 1e-9, STEP_MS)
    return np.column_stack([np.interp(t, s[:, 2], s[:, 0]), np.interp(t, s[:, 2], s[:, 1]),
                            t, np.interp(t, s[:, 2], s[:, 3])])


def stats(name, a):
    if len(a) == 0:
        return {f'{name}_{k}': np.nan for k in ('median', 'p95', 'cv')}
    return {f'{name}_median': np.median(a), f'{name}_p95': np.percentile(a, 95),
            f'{name}_cv': np.std(a) / (np.mean(a) + 1e-9)}


def features(drawings):
    drawings = [d for d in drawings if d]
    strokes = [s for d in drawings for s in d]
    heights = [np.ptp(s[:, 1]) for s in strokes if np.ptp(s[:, 1]) > 0]
    seconds = sum(max(s[-1, 2] for s in d) - min(s[0, 2] for s in d) for d in drawings) / 1000
    if len(strokes) < MIN_STROKES or seconds < MIN_SECONDS or not heights:
        raise ValueError(f'not enough handwriting: need at least {MIN_STROKES} strokes '
                         f'over {MIN_SECONDS} seconds')
    scale = np.median(heights)

    V, A, J, P, rates, gaps, durs, widths = [], [], [], [], [], [], [], []
    peaks = pauses = 0
    pause_time = down_time = moving = 0.0
    for d in drawings:
        for prev, cur in zip(d, d[1:]):
            gaps.append(max(cur[0, 2] - prev[-1, 2], 0) / 1000)
        for raw in d:
            s = resample(raw)
            dur = (s[-1, 2] - s[0, 2]) / 1000
            durs.append(dur)
            down_time += dur
            widths.append(np.ptp(s[:, 0]) / scale)
            P.append(s[:, 3])
            if len(s) > 1:
                rates.append(np.abs(np.diff(s[:, 3])) / np.diff(s[:, 2]) * 1000)
            if len(s) < 9:
                continue
            x, y = savgol_filter(s[:, 0] / scale, 9, 3), savgol_filter(s[:, 1] / scale, 9, 3)
            t = s[:, 2] / 1000
            vx, vy = np.gradient(x, t), np.gradient(y, t)
            ax, ay = np.gradient(vx, t), np.gradient(vy, t)
            v = np.hypot(vx, vy)
            V.append(v)
            A.append(np.hypot(ax, ay))
            J.append(np.hypot(np.gradient(ax, t), np.gradient(ay, t)))
            peaks += len(argrelextrema(v, np.greater, order=2)[0])
            moving += dur
            slow = np.diff(np.r_[0, (v < PAUSE_SPEED).astype(int), 0])
            for i0, i1 in zip(np.where(slow == 1)[0], np.where(slow == -1)[0]):
                ms = s[i1 - 1, 2] - s[i0, 2]
                if ms >= PAUSE_MS:
                    pauses += 1
                    pause_time += ms / 1000

    f = {}
    for name, a in (('speed', V), ('acc', A), ('jerk', J)):
        f.update(stats(name, np.concatenate(a) if a else []))
    f.update(stats('gap', np.array(gaps)))
    f.update(stats('stroke_dur', np.array(durs)))
    f['stroke_width_median'] = np.median(widths)
    f['strokes_per_s'] = len(strokes) / seconds
    f['speed_peaks_per_s'] = peaks / (moving + 1e-9)
    f['pauses_per_s'] = pauses / seconds
    f['pause_ratio'] = pause_time / seconds
    f['in_air_ratio'] = 1 - down_time / seconds
    f['long_gaps_per_s'] = sum(g > 1 for g in gaps) / seconds

    # 0.5 on every point means the device has no pressure
    p = np.concatenate(P)
    known = not np.all(p == 0.5)
    f.update(stats('pressure', p if known else []))
    f.update(stats('pressure_rate', np.concatenate(rates) if known and rates else []))
    return f


def predict_proba(doc, model_path=MODEL_PATH):
    """Dysgraphia probability (0.0-1.0) for one parsed app JSON document."""
    b = joblib.load(model_path)
    row = pd.DataFrame([features(drawings_from_json(doc))]).replace([np.inf, -np.inf], np.nan)
    return float(b['model'].predict_proba(row[b['columns']])[0, 1])


if __name__ == '__main__':
    with open(sys.argv[1], encoding='utf-8') as fh:
        print(round(predict_proba(json.load(fh)), 3))
