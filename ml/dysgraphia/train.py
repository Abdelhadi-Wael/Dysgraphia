"""Train on the public Wacom dataset, using only what the app can send.

Usage: python train.py dataSciRep_public.zip data2_SciRep_pub.xlsx
"""
import glob
import os
import re
import sys
import tempfile
import zipfile

import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.impute import SimpleImputer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, f1_score, recall_score, roc_auc_score
from sklearn.model_selection import GridSearchCV, StratifiedKFold
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.svm import SVC

from predict import features


def load_svc(path):
    """Keep pen-down points only, so a recording looks like what the app sends."""
    rows = [line.split() for line in open(path) if line.strip()]
    d = np.array([r[:7] for r in rows if len(r) >= 7], dtype=float)
    down = d[:, 3] == 1
    starts = np.where(np.diff(np.r_[0, down.astype(int), 0]) == 1)[0]
    ends = np.where(np.diff(np.r_[0, down.astype(int), 0]) == -1)[0]
    return [[np.column_stack([d[a:b, 0], d[a:b, 1], d[a:b, 2] - d[0, 2], d[a:b, 6] / 1023])
             for a, b in zip(starts, ends)]]


def make_search():
    pipe = Pipeline([('imp', SimpleImputer(strategy='median')), ('sc', StandardScaler()),
                     ('clf', LogisticRegression())])
    grid = [{'clf': [LogisticRegression(max_iter=5000)], 'clf__C': [0.03, 0.1, 0.3, 1]},
            {'clf': [SVC(probability=True, random_state=42)], 'clf__C': [0.3, 1, 3]},
            {'clf': [RandomForestClassifier(n_estimators=200, random_state=42)],
             'clf__min_samples_leaf': [2, 5]}]
    return GridSearchCV(pipe, grid, scoring='roc_auc', n_jobs=-1,
                        cv=StratifiedKFold(4, shuffle=True, random_state=42))


def evaluate(X, y):
    rows = []
    for rep in range(5):
        prob = np.zeros(len(y))
        for tr, te in StratifiedKFold(5, shuffle=True, random_state=rep).split(X, y):
            prob[te] = make_search().fit(X.iloc[tr], y[tr]).predict_proba(X.iloc[te])[:, 1]
        pred = prob >= 0.5
        rows.append({'accuracy': accuracy_score(y, pred), 'f1': f1_score(y, pred),
                     'roc_auc': roc_auc_score(y, prob), 'sensitivity': recall_score(y, pred),
                     'specificity': recall_score(y, pred, pos_label=0)})
    return pd.DataFrame(rows).mean()


if __name__ == '__main__':
    root = tempfile.mkdtemp()
    zipfile.ZipFile(sys.argv[1]).extractall(root)
    labels = pd.read_excel(sys.argv[2]).set_index('ID')['diag'].astype(str).str.strip()
    X, y = {}, {}
    for p in sorted(glob.glob(f'{root}/**/*.svc', recursive=True)):
        if sum(1 for line in open(p) if line.strip()) < 20:
            continue
        i = int(re.match(r'u(\d+)', os.path.basename(p)).group(1))
        X[i], y[i] = features(load_svc(p)), int(labels[i] == 'DYSGR')
    X = pd.DataFrame.from_dict(X, orient='index').replace([np.inf, -np.inf], np.nan)
    y = pd.Series(y)[X.index].values
    print(X.shape, y.sum(), 'dysgraphic')

    with_p = evaluate(X, y)
    no_p = evaluate(X[[c for c in X if not c.startswith('pressure')]], y)
    print('with pressure\n', with_p.round(3), '\nwithout pressure\n', no_p.round(3))
    # pressure is often missing in the app, so keep it only if it clearly helps
    use_p = with_p['roc_auc'] > no_p['roc_auc'] + 0.02
    if not use_p:
        X = X[[c for c in X if not c.startswith('pressure')]]
    metrics = with_p if use_p else no_p
    final = make_search().fit(X, y)
    print('pressure used:', use_p, final.best_params_)
    joblib.dump({'model': final.best_estimator_, 'columns': list(X.columns),
                 'cv_metrics': metrics.to_dict()}, 'dysgraphia_model.joblib')
    metrics.to_csv('metrics_features.csv', header=False)
