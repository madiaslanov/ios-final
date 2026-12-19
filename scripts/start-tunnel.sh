#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$ROOT/batyr-ai-swift/BatyrAI/ServerConfig.json"
LOG="${TMPDIR:-/tmp}/batyr-cloudflared.log"
PIDFILE="${TMPDIR:-/tmp}/batyr-cloudflared.pid"

if ! command -v cloudflared >/dev/null 2>&1; then
  echo "cloudflared не найден. Установи его: brew install cloudflared" >&2
  exit 1
fi

if ! curl -fsS -m 3 http://127.0.0.1:8080/api/health >/dev/null; then
  echo "Локальный сервер на http://127.0.0.1:8080 не отвечает." >&2
  exit 1
fi

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  kill "$(cat "$PIDFILE")" || true
  sleep 1
fi

: > "$LOG"
cloudflared tunnel --url http://127.0.0.1:8080 --no-autoupdate >"$LOG" 2>&1 &
echo $! > "$PIDFILE"

URL=""
for _ in {1..30}; do
  URL="$(grep -Eo 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG" | head -1 || true)"
  if [[ -n "$URL" ]]; then
    break
  fi
  sleep 1
done

if [[ -z "$URL" ]]; then
  echo "Туннель не поднялся. Лог: $LOG" >&2
  exit 1
fi

python3 - "$CONFIG" "$URL" <<'PY'
import json, sys
path, url = sys.argv[1], sys.argv[2]
with open(path, "w", encoding="utf-8") as handle:
    json.dump({"apiBaseURL": url}, handle, ensure_ascii=False, indent=2)
    handle.write("\n")
PY

ENV_FILE="$ROOT/batyr-ai-backend/.env"
python3 - "$ENV_FILE" "$URL" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
url = sys.argv[2]
lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []
written = False
out = []
for line in lines:
    if line.startswith("PUBLIC_BASE_URL="):
        out.append(f"PUBLIC_BASE_URL={url}")
        written = True
    else:
        out.append(line)
if not written:
    out.append(f"PUBLIC_BASE_URL={url}")
path.write_text("\n".join(out) + "\n", encoding="utf-8")
PY

(
  cd "$ROOT/batyr-ai-backend"
  docker compose -f docker-compose.local.yml up -d piapi
)

echo "Туннель: $URL"
echo "Адрес записан в batyr-ai-swift/BatyrAI/ServerConfig.json"
echo "Пересобери приложение и поставь его на телефон."
echo "Туннель работает, пока жив процесс cloudflared, pid $(cat "$PIDFILE")."
