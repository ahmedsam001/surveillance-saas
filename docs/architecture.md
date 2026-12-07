# Architecture (summary)

On-premise per site. RTSP cameras → Frame Dispatcher → Inference (YOLOv8,
active versions from the Data Engineering registry) → structured detection
events (`shared/contracts/event.schema.json`) → Master Agent (zone/shift
rules, correlation, severity) → Local DB (SQLite/SQLCipher, `database/`)
→ Alert Engine → React dashboard (LAN) + Flutter app (LAN/Tailscale, FCM
for critical). Feedback Collector stores human verdicts; Data Engineering
runs a weekly fine-tune from unused feedback and versions the result.

Fares Cloud is deliberately minimal: a License Server (hardware
fingerprint check at startup) and a Report Receiver (monthly AES-256
aggregate report — no images, no PII).

Full source document: System Architecture — Surveillance SaaS (team drive).
