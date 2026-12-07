# Surveillance SaaS — Restaurant/Café Safety Monitoring

On-premise (100% local) surveillance platform: RTSP cameras → YOLOv8
detection models → a Master Agent that applies site context → local alerts
and dashboards. The only cloud piece is **Fares Cloud** (license check +
monthly encrypted aggregate reports — no images, no PII).

**Team:** 9 people, 7 roles · Graduation project

## How it flows

```
RTSP Cameras
   → Frame Dispatcher          (frames, per-zone routing)
   → Inference (YOLOv8)        (raw detection events — shared/contracts/)
   → Master Agent              (zone/shift rules, correlation, severity)
   → Local DB (SQLite/SQLCipher) + Alert Engine → Web Dashboard (React, LAN)
                                                → Mobile App (Flutter, LAN/Tailscale + FCM)
   → Feedback Collector        (human verdicts → weekly fine-tune loop)
Fares Cloud: License Server (HW fingerprint) · Report Receiver (monthly AES-256)
```

## Work division (repo map)

| Folder | Owns | Key contents |
|---|---|---|
| `services/frame-dispatcher/` | Camera ingestion | RTSP pulling, frame sampling, zone routing |
| `services/inference/` | Model serving | Loads active model versions, emits detection events |
| `services/master-agent/` | Decision logic | Rules, correlation, severity, alert/suppress decisions |
| `services/alert-engine/` | Notifications | Dashboard alerts, FCM push, cooldowns, acks |
| `services/feedback-collector/` | Human feedback | TP/FP verdicts + corrections into the DB |
| `data-engineering/` | **Datasets & training** (Ahmed) | Dataset pipeline, DB schema (`db/`), model versioning, weekly fine-tune |
| `web-dashboard/` | React dashboard | Live events, alerts, management, labeling UI |
| `mobile-app/` | Flutter app | Alerts and feedback on the go |
| `cloud-fares/` | Minimal cloud | License server + encrypted report receiver |
| `infra/` | Deployment | Docker, on-prem install, LAN/Tailscale setup |
| `shared/contracts/` | Everyone | The detection-event JSON contract between services |
| `docs/` | Everyone | Architecture, decisions, meeting notes |
| `tests/` | QA | Integration + end-to-end tests |

## Data Engineering status

Four v1 datasets built, merged and audited (47,593 images / 191,968 boxes):
Fire & Smoke, Flood/Water, PPE-Kitchen, PPE-Construction — see
`data-engineering/README.md` and `data-engineering/db/seed.sql`.
The local DB schema lives in `data-engineering/db/schema.sql` and is the
shared contract for every service that touches the database.
