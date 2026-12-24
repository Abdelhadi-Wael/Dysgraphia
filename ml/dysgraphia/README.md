# Dysgraphia Screening Model

Screens for dysgraphia from the way a child writes, not what is written.
Input is the app's JSON (`docs/stroke-format.md`, `dysgraphia-drawing` or
`dysgraphia-assessment`, version 1). Output is a probability from 0.0 to 1.0.

## How it works
- Coordinates are divided by the median stroke height, and strokes are resampled to 100 Hz.
- Features: speed, acceleration, jerk, pauses and gaps between strokes.
- Hover (in-air) movement and pressure are not used.
- The `shapes` task and skipped tasks are left out.
- At least 20 strokes over 20 seconds are needed, otherwise it raises an error.

## Usage
    pip install -r requirements.txt
    python predict.py recording.json

From code: `from predict import predict_proba`, then `predict_proba(parsed_json)`.

Retrain: `python train.py dataSciRep_public.zip data2_SciRep_pub.xlsx`

## Results (nested cross-validation, 120 children)
| Accuracy | F1 | ROC-AUC |
|---|---|---|
| 0.717 | 0.686 | 0.813 |

These were measured on Wacom tablet recordings, not on recordings from the app,
so accuracy on app users is unknown. A screening aid, not a diagnosis.
