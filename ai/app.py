"""Handwriting analysis service.

Run from the repository root:
    pip install -r ai/requirements.txt
    uvicorn ai.app:app --port 8000
Interactive docs: http://localhost:8000/docs
"""
import sys
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from fastapi import Body, FastAPI, HTTPException

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'ml' / 'dysgraphia'))
from predict import MODEL_PATH, drawings_from_json, features, resample  # noqa: E402

LOW, HIGH = 0.4, 0.75      # riskLevel cut-offs: not clinically validated
FACTOR_NAMES = {
    'speed': 'speed', 'acc': 'acceleration', 'jerk': 'jerk', 'gap': 'gap_between_strokes',
    'stroke_dur': 'stroke_duration', 'stroke_width': 'stroke_width',
    'strokes_per': 'stroke_rate', 'speed_peaks': 'shakiness', 'pauses_per': 'pause_count',
    'pause_ratio': 'pause_time', 'in_air': 'in_air_time', 'long_gaps': 'long_pause_count',
}

model = joblib.load(MODEL_PATH)
app = FastAPI(title='Dysgraphia analysis')


def factor_name(column):
    base = next(v for k, v in FACTOR_NAMES.items() if column.startswith(k))
    return f'{base}_variation' if column.endswith('_cv') else base


def top_factors(row, limit=3):
    """Features that push this score up the most (linear models only)."""
    pipe = model['model']
    clf = pipe.named_steps['clf']
    if not hasattr(clf, 'coef_'):
        return []
    z = pipe[:-1].transform(row)[0]
    push = z * clf.coef_[0]
    names = []
    for i in np.argsort(push)[::-1]:
        if push[i] <= 0 or len(names) == limit:
            break
        name = ('high_' if z[i] > 0 else 'low_') + factor_name(model['columns'][i])
        if name not in names:
            names.append(name)
    return names


def summary_metrics(drawings):
    """Plain numbers in the app's own units (line units and seconds)."""
    path = down = total = 0.0
    pauses = 0
    for drawing in (d for d in drawings if d):
        total += (max(s[-1, 2] for s in drawing) - min(s[0, 2] for s in drawing)) / 1000
        # between strokes: a pause is more than 1 second
        pauses += sum(cur[0, 2] - prev[-1, 2] > 1000 for prev, cur in zip(drawing, drawing[1:]))
        for raw in drawing:
            s = resample(raw)
            step = np.hypot(np.diff(s[:, 0]), np.diff(s[:, 1]))
            path += step.sum()
            down += (s[-1, 2] - s[0, 2]) / 1000
            # inside a stroke: nearly still for at least 150 ms
            slow = np.diff(np.r_[0, (step < 0.001).astype(int), 0])
            lengths = np.where(slow == -1)[0] - np.where(slow == 1)[0]
            pauses += int((lengths >= 15).sum())
    return {'meanVelocity': round(float(path / down), 2) if down else 0.0,
            'inAirRatio': round(float(max(1 - down / total, 0)), 2) if total else 0.0,
            'pauseCount': int(pauses)}


@app.post('/analyze')
def analyze(doc: dict = Body(...)):
    try:
        drawings = drawings_from_json(doc)
        row = pd.DataFrame([features(drawings)]).replace([np.inf, -np.inf], np.nan)
    except ValueError as e:
        raise HTTPException(422, str(e))
    except (KeyError, TypeError, IndexError, AttributeError):
        raise HTTPException(422, 'invalid drawing JSON, see docs/stroke-format.md')
    row = row[model['columns']]
    score = float(model['model'].predict_proba(row)[0, 1])
    level = 'low' if score < LOW else 'moderate' if score < HIGH else 'high'
    return {'riskScore': round(score, 2), 'riskLevel': level,
            'topFactors': top_factors(row), 'metrics': summary_metrics(drawings)}
