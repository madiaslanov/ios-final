import base64
import os
import uuid
from pathlib import Path

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse

PUBLIC_BASE_URL = os.getenv("PUBLIC_BASE_URL", "http://127.0.0.1:8080").rstrip("/")
RESULTS = Path("/tmp/piapi-results")
RESULTS.mkdir(parents=True, exist_ok=True)

app = FastAPI(title="Local PiAPI")
tasks: dict[str, Path] = {}
FACE = cv2.CascadeClassifier(cv2.data.haarcascades + "haarcascade_frontalface_default.xml")
EYES = cv2.CascadeClassifier(cv2.data.haarcascades + "haarcascade_eye.xml")

TINY_JPEG = base64.b64decode(
    "/9j/4AAQSkZJRgABAQAAAQABAAD/2wCEAAkGBxISEhUQEhIVFhUVFRUVFRUVFRUVFRUWFxUVFRUYHSggGBolGxUVITEhJSkrLi4uFx8zODMtNygtLisBCgoKDg0OGhAQGy0lHyUtLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLf/AABEIAAEAAQMBIgACEQEDEQH/xAABAAEBAQEBAQAAAAAAAAAAAAABAgMEBQb/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIQAxAAAAGf/9k="
)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/api/v1/task")
def create_task(payload: dict):
    task_id = str(uuid.uuid4())
    path = RESULTS / f"{task_id}.jpg"
    path.write_bytes(_compose(payload))
    tasks[task_id] = path
    return {"data": {"task_id": task_id, "status": "pending"}}


@app.get("/api/v1/task/{task_id}")
def task_status(task_id: str):
    path = tasks.get(task_id) or RESULTS / f"{task_id}.jpg"
    if not path.exists():
        return {"data": {"task_id": task_id, "status": "failed", "error": "task not found"}}
    return {
        "data": {
            "task_id": task_id,
            "status": "completed",
            "output": {"image_url": f"{PUBLIC_BASE_URL}/local-face/{task_id}.jpg"},
        }
    }


@app.get("/local-face/{task_id}.jpg")
def result_image(task_id: str):
    path = tasks.get(task_id) or RESULTS / f"{task_id}.jpg"
    if not path.exists():
        raise HTTPException(status_code=404, detail="image not found")
    return FileResponse(path, media_type="image/jpeg")


def _compose(payload: dict) -> bytes:
    source = payload.get("input", {})
    target = _limit(_decode_image(source.get("target_image")))
    swap = _limit(_decode_image(source.get("swap_image")))
    if target is None:
        return TINY_JPEG
    if swap is None:
        return _jpeg(target)

    destination = _face_box(target)
    origin = _face_box(swap)
    if destination is None or origin is None:
        return _jpeg(target)

    aligned = _align(swap, origin, target, destination)
    x, y, width, height = _place(destination, target.shape)
    face = aligned[y : y + height, x : x + width]
    if face.shape[0] != height or face.shape[1] != width:
        return _jpeg(target)
    matched = _match_color(face, target[y : y + height, x : x + width])
    matched = _sharpen(matched)
    mask = _face_mask(width, height)
    blended = target.copy()
    alpha = (mask.astype(np.float32) / 255.0)[..., None]
    roi = blended[y : y + height, x : x + width].astype(np.float32)
    mixed = matched.astype(np.float32) * alpha + roi * (1.0 - alpha)
    blended[y : y + height, x : x + width] = np.clip(mixed, 0, 255).astype(np.uint8)
    return _jpeg(blended)


def _decode_image(value) -> np.ndarray | None:
    if not isinstance(value, str) or not value:
        return None
    raw = value.split(",", 1)[1] if "," in value else value
    try:
        data = base64.b64decode(raw)
    except Exception:
        return None
    image = cv2.imdecode(np.frombuffer(data, dtype=np.uint8), cv2.IMREAD_COLOR)
    if image is None or image.size == 0:
        return None
    return image


def _limit(image: np.ndarray | None, longest: int = 1400) -> np.ndarray | None:
    if image is None:
        return None
    height, width = image.shape[:2]
    scale = longest / max(height, width)
    if scale >= 1:
        return image
    return cv2.resize(image, (int(width * scale), int(height * scale)), interpolation=cv2.INTER_AREA)


def _align(swap: np.ndarray, origin, target: np.ndarray, destination) -> np.ndarray:
    src_eyes = _eye_centers(swap, origin)
    dst_eyes = _eye_centers(target, destination)
    if src_eyes and dst_eyes:
        matrix = cv2.getAffineTransform(_triangle(src_eyes), _triangle(dst_eyes))
        return cv2.warpAffine(
            swap,
            matrix,
            (target.shape[1], target.shape[0]),
            flags=cv2.INTER_LANCZOS4,
            borderMode=cv2.BORDER_REFLECT_101,
        )
    x, y, width, height = _place(destination, target.shape)
    sx, sy, sw, sh = _inner(origin, swap.shape, 0.12, 0.02, 0.12, 0.02)
    crop = swap[sy : sy + sh, sx : sx + sw]
    canvas = np.zeros_like(target)
    canvas[y : y + height, x : x + width] = cv2.resize(crop, (width, height), interpolation=cv2.INTER_LANCZOS4)
    return canvas


def _triangle(eyes: tuple) -> np.ndarray:
    left, right = eyes
    dx = right[0] - left[0]
    dy = right[1] - left[1]
    third = (left[0] - dy, left[1] + dx)
    return np.float32([left, right, third])


def _eye_centers(image: np.ndarray, box):
    x, y, width, height = box
    band = max(8, int(height * 0.62))
    gray = cv2.cvtColor(image[y : y + band, x : x + width], cv2.COLOR_BGR2GRAY)
    found = EYES.detectMultiScale(gray, scaleFactor=1.08, minNeighbors=6, minSize=(max(10, width // 12), max(10, width // 12)))
    if len(found) < 2:
        return None
    centers = []
    for ex, ey, ew, eh in found:
        centers.append((x + ex + ew / 2, y + ey + eh / 2, ew * eh))
    centers.sort(key=lambda item: item[2], reverse=True)
    first, second = centers[0], centers[1]
    left, right = (first, second) if first[0] < second[0] else (second, first)
    if right[0] - left[0] < width * 0.18:
        return None
    return (left[0], left[1]), (right[0], right[1])


def _place(box, shape):
    return _inner(box, shape, 0.16, 0.1, 0.16, 0.06)


def _inner(box, shape, left_pad: float, top_pad: float, right_pad: float, bottom_pad: float):
    x, y, width, height = box
    image_height, image_width = shape[:2]
    left = min(image_width - 8, max(0, x + int(width * left_pad)))
    top = min(image_height - 8, max(0, y + int(height * top_pad)))
    right = max(left + 8, min(image_width, x + int(width * (1 - right_pad))))
    bottom = max(top + 8, min(image_height, y + int(height * (1 - bottom_pad))))
    return left, top, right - left, bottom - top


def _match_color(source: np.ndarray, destination: np.ndarray) -> np.ndarray:
    src = cv2.cvtColor(source, cv2.COLOR_BGR2LAB).astype(np.float32)
    dst = cv2.cvtColor(destination, cv2.COLOR_BGR2LAB).astype(np.float32)
    matched = src.copy()
    for channel in range(3):
        src_std = float(src[:, :, channel].std()) or 1.0
        dst_std = float(dst[:, :, channel].std()) or 1.0
        matched[:, :, channel] = (src[:, :, channel] - src[:, :, channel].mean()) * (dst_std / src_std) + dst[:, :, channel].mean()
    # Keep most of the person's own color, only pull the light toward the costume portrait.
    mixed = np.clip(src * 0.72 + matched * 0.28, 0, 255).astype(np.uint8)
    return cv2.cvtColor(mixed, cv2.COLOR_LAB2BGR)


def _sharpen(image: np.ndarray) -> np.ndarray:
    soft = cv2.GaussianBlur(image, (0, 0), 1.05)
    return cv2.addWeighted(image, 1.28, soft, -0.28, 0)


def _face_mask(width: int, height: int) -> np.ndarray:
    mask = np.zeros((height, width), dtype=np.uint8)
    cv2.ellipse(
        mask,
        (width // 2, int(height * 0.54)),
        (max(4, int(width * 0.44)), max(4, int(height * 0.46))),
        0,
        0,
        360,
        255,
        -1,
    )
    blur = max(3, (min(width, height) // 9) | 1)
    return cv2.GaussianBlur(mask, (blur, blur), 0)


def _face_box(image: np.ndarray):
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    faces = FACE.detectMultiScale(gray, scaleFactor=1.08, minNeighbors=4, minSize=(48, 48))
    if len(faces) == 0:
        return None
    x, y, width, height = max(faces, key=lambda item: item[2] * item[3])
    return int(x), int(y), int(width), int(height)


def _jpeg(image: np.ndarray) -> bytes:
    ok, encoded = cv2.imencode(".jpg", image, [int(cv2.IMWRITE_JPEG_QUALITY), 93])
    return encoded.tobytes() if ok else TINY_JPEG
