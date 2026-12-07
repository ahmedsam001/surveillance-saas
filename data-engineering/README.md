# Surveillance SaaS — Data Engineering

Data Engineering deliverables for the Restaurant/Café Surveillance SaaS
graduation project: dataset pipeline, local database schema, feedback →
training-data pipeline, model versioning, and the weekly fine-tune job.

**Owner:** Ahmed Sami Fathi (Data Engineer)
**Status:** v0.1 — repo skeleton + SQLite schema (draft for team review)

## Layout

| Path | What lives there |
|---|---|
| `db/` | `schema.sql` (SQLite/SQLCipher local DB), `seed.sql` (the 4 real v1 models + datasets), `migrations/` |
| `configs/model_schemas/` | Per-model class schemas (single source of truth for class order) |
| `src/ingestion/` | Source downloaders (Roboflow / Kaggle / GitHub) with post-download verification |
| `src/cleaning/` | Exact + perceptual-hash dedup, corrupt/orphan cleanup |
| `src/validation/` | QA checks: pairing, label validity, class counts, split leakage |
| `src/conversion/` | Format converters (VOC → YOLO, polygons → boxes) |
| `src/merge/` | Dataset merge builders (one per model) |
| `src/training/` | YOLOv8 training entry points |
| `src/evaluation/` | Test-split evaluation + report generation |
| `src/feedback/` | Feedback Collector → training-data export |
| `src/versioning/` | Model/dataset version registry + rollback |
| `datasets/` | Local dataset working area (data itself is git-ignored) |
| `reports/qa/` | Merge reports and audit reports |
| `reports/training/` | Training reports (metrics per run) |
| `scripts/` | Scheduled jobs (weekly fine-tune cron) |
| `notebooks/` | Colab notebooks (build / training) |
| `tests/` | Pipeline tests |

## The four models

| Model | Classes | v1 dataset |
|---|---|---|
| Fire & Smoke | 2 | 15,086 images / 24,036 boxes — audit PASS |
| Flood / Water | 2 | 7,393 images / 26,370 boxes — audit PASS |
| PPE — Kitchen | 10 | 16,115 images / 78,353 boxes — audit PASS |
| PPE — Construction | 13 | 8,999 images / 63,209 boxes — audit PASS with notes |

Datasets live on Google Drive under `CV_Models_Datasets/Final_Data/`;
QA and audit reports under `Final_Data/_QA_Reports/`.

## Database quick start

```bash
sqlite3 surveillance.db < db/schema.sql
sqlite3 surveillance.db < db/seed.sql
```

In production the same schema runs under **SQLCipher** (encrypted at rest).
