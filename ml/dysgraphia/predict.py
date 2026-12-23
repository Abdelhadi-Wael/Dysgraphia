"""Usage: python predict.py recording.svc   (keep dysgraphia_model.joblib in the same folder)"""
import os, sys, joblib
import numpy as np, pandas as pd
from scipy.signal import savgol_filter, argrelextrema

PAUSE_SPEED = 200.0   # tablet units/s
PAUSE_MS, GAP_MS = 150, 30
MODEL_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dysgraphia_model.joblib')


def load_file(path):
    rows = [l.split() for l in open(path) if l.strip()]
    d = np.array([r[:7] for r in rows if len(r) >= 7], dtype=float)
    assert len(d) > 20, f'{path}: could not parse, check the line format'
    return d[:, [0, 1, 2, 3, 6]]          # x, y, t, pen_down, pressure

def segments(d):
    d = d[np.argsort(d[:, 2], kind='stable')]
    d = d[np.r_[True, np.diff(d[:, 2]) > 0]]
    dt = np.diff(d[:, 2])
    cut = np.where((np.diff(d[:, 3]) != 0) | (dt > GAP_MS))[0] + 1
    return d, np.split(d, cut)

def kinematics(s):
    t = s[:, 2] / 1000
    x, y = savgol_filter(s[:, 0], 9, 3), savgol_filter(s[:, 1], 9, 3)
    vx, vy = np.gradient(x, t), np.gradient(y, t)        # signed (repo clipped negatives to 0)
    ax, ay = np.gradient(vx, t), np.gradient(vy, t)
    jx, jy = np.gradient(ax, t), np.gradient(ay, t)
    return np.hypot(vx, vy), np.hypot(ax, ay), np.hypot(jx, jy)

def stats(name, a):
    if len(a) == 0:
        return {f'{name}_{k}': np.nan for k in ('median', 'p95', 'cv')}
    return {f'{name}_median': np.median(a), f'{name}_p95': np.percentile(a, 95),
            f'{name}_cv': np.std(a) / (np.mean(a) + 1e-9)}

def features(raw):
    d, segs = segments(raw)
    total = (d[-1, 2] - d[0, 2]) / 1000
    f, down_time, gaps = {}, 0.0, np.diff(d[:, 2])
    for mode, state in (('surf', 1), ('air', 0)):
        sel = [s for s in segs if s[0, 3] == state]
        dur = [(s[-1, 2] - s[0, 2]) / 1000 for s in sel]
        V, A, J, path, peaks, pauses, pause_t, moving = [], [], [], 0.0, 0, 0, 0.0, 0.0
        for s, sec in zip(sel, dur):
            path += np.hypot(np.diff(s[:, 0]), np.diff(s[:, 1])).sum()
            if len(s) < 9: continue
            v, a, j = kinematics(s)
            V.append(v); A.append(a); J.append(j)
            peaks += len(argrelextrema(v, np.greater, order=2)[0]); moving += sec
            slow = np.r_[0, (v < PAUSE_SPEED).astype(int), 0]
            for i0, i1 in zip(np.where(np.diff(slow) == 1)[0], np.where(np.diff(slow) == -1)[0]):
                ms = s[i1 - 1, 2] - s[i0, 2]
                if ms >= PAUSE_MS: pauses += 1; pause_t += ms / 1000
        V, A, J = (np.concatenate(z) if z else np.array([]) for z in (V, A, J))
        f.update(stats(f'{mode}_speed', V)); f.update(stats(f'{mode}_acc', A)); f.update(stats(f'{mode}_jerk', J))
        f[f'{mode}_time'] = sum(dur)
        f[f'{mode}_path'] = path
        f[f'{mode}_strokes_per_s'] = len(sel) / total
        f[f'{mode}_stroke_dur_median'] = np.median(dur) if dur else np.nan
        f[f'{mode}_speed_peaks_per_s'] = peaks / (moving + 1e-9)   # shakiness
        f[f'{mode}_pauses_per_s'] = pauses / total
        f[f'{mode}_pause_ratio'] = pause_t / total
        if state: down_time = sum(dur)
    lifted = gaps[gaps > GAP_MS] / 1000          # pen out of tablet range
    f['total_time'] = total
    f['in_air_ratio'] = 1 - down_time / total
    f['long_gaps_per_s'] = len(lifted) / total
    f['gap_time_ratio'] = lifted.sum() / total
    p = d[d[:, 3] == 1, 4]
    f.update(stats('pressure', p))
    dp = [np.abs(np.diff(s[:, 4]) / np.diff(s[:, 2])) for s in segs if s[0, 3] == 1 and len(s) > 1]
    f.update(stats('pressure_rate', np.concatenate(dp) if dp else []))
    return f

def predict_proba_file(path, model_path=MODEL_PATH):
    """Dysgraphia probability (0.0-1.0) for one stroke file."""
    b = joblib.load(model_path)
    row = pd.DataFrame([features(load_file(path))]).replace([np.inf, -np.inf], np.nan)
    return float(b['model'].predict_proba(row[b['columns']])[0, 1])

if __name__ == '__main__':
    print(round(predict_proba_file(sys.argv[1]), 3))
