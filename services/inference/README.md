# Inference (YOLOv8 serving)
Loads the ACTIVE model versions (from data-engineering versioning registry)
and runs detection per frame. Emits raw detection events that follow
`shared/contracts/event.schema.json`. No severity, no alerts — raw facts only.
In: frames. Out: detection events (class, confidence, bbox).
