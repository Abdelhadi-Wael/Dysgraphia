# Dysgraphia Screening Model

A machine learning model that screens for dysgraphia from the way a child writes,
not what is written. It takes one handwriting recording and returns a probability
from 0.0 to 1.0.

## How it works
- Reads pen position, time, pressure and pen status (pen tilt and angle are ignored).
- Extracts motor features: speed, acceleration, jerk (shakiness), pauses,
  in-air time and pressure.
- Classifies them with logistic regression, selected using nested cross-validation.

Trained on raw Wacom tablet recordings (`.svc`) from 120 children
(57 dysgraphic, 63 typical). It expects input in the same format and units.

## Usage
    pip install -r requirements.txt
    python predict.py recording.svc

Input: the first line is the number of points, then one point per line:
`x y time_ms pen_status azimuth altitude pressure`

## Results (nested cross-validation)
| Accuracy | F1 | ROC-AUC | Sensitivity | Specificity |
|---|---|---|---|---|
| 0.787 | 0.760 | 0.839 | 0.712 | 0.854 |

A screening aid, not a diagnosis.

## Files
- `predict.py`: scores a recording
- `dysgraphia_model.joblib`: trained model
- `dysgraphia_colab.ipynb`: training code
- `metrics_features.csv`: evaluation scores
