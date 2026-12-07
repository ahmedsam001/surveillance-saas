# Frame Dispatcher
Pulls RTSP streams from site cameras, samples frames at the configured rate,
and routes each frame to the Inference service models assigned to that
camera's zone. No decisions here — transport only.
In: RTSP streams (cameras table). Out: frames + camera/zone metadata.
