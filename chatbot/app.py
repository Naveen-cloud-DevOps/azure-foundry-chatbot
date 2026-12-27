"""Local chatbot backed by an Azure AI Foundry deployment (stdlib only).

Run:  python app.py      then open http://localhost:8000
Config is read from .env next to this file (FOUNDRY_ENDPOINT, FOUNDRY_API_KEY, FOUNDRY_DEPLOYMENT).
"""
import json
import os
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent


def load_env(path: Path) -> None:
    if not path.exists():
        return
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip())


load_env(HERE / ".env")
ENDPOINT = os.environ["FOUNDRY_ENDPOINT"].rstrip("/")
API_KEY = os.environ["FOUNDRY_API_KEY"]
DEPLOYMENT = os.environ.get("FOUNDRY_DEPLOYMENT", "gpt-5-mini")
API_VERSION = os.environ.get("FOUNDRY_API_VERSION", "2025-04-01-preview")
PORT = int(os.environ.get("PORT", "8000"))
SYSTEM_PROMPT = os.environ.get(
    "SYSTEM_PROMPT", "You are a friendly, concise assistant running on Azure AI Foundry."
)
CHAT_URL = f"{ENDPOINT}/openai/deployments/{DEPLOYMENT}/chat/completions?api-version={API_VERSION}"


def call_foundry(history: list) -> dict:
    messages = [{"role": "system", "content": SYSTEM_PROMPT}] + history[-20:]
    # max_completion_tokens works for both gpt-4o-mini and gpt-5.x (gpt-5.x rejects max_tokens/temperature)
    payload = json.dumps({"messages": messages, "max_completion_tokens": 2000}).encode()
    req = urllib.request.Request(
        CHAT_URL,
        data=payload,
        headers={"Content-Type": "application/json", "api-key": API_KEY},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.load(resp)
    return {
        "reply": data["choices"][0]["message"]["content"],
        "model": data.get("model"),
        "tokens": data.get("usage", {}).get("total_tokens"),
    }


class Handler(BaseHTTPRequestHandler):
    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            self._send(200, (HERE / "index.html").read_bytes(), "text/html; charset=utf-8")
        else:
            self._send(404, b"Not found", "text/plain")

    def do_POST(self):
        if self.path != "/api/chat":
            return self._send(404, b"Not found", "text/plain")
        try:
            body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
            result = call_foundry(body.get("messages", []))
            self._send(200, json.dumps(result).encode(), "application/json")
        except urllib.error.HTTPError as e:
            detail = e.read().decode(errors="replace")
            msg = "Rate limited (capacity 1) - wait a few seconds and retry." if e.code == 429 else detail
            self._send(e.code, json.dumps({"error": msg}).encode(), "application/json")
        except Exception as e:  # noqa: BLE001
            self._send(500, json.dumps({"error": str(e)}).encode(), "application/json")

    def log_message(self, fmt, *args):
        print(f"[{self.log_date_time_string()}] {fmt % args}")


if __name__ == "__main__":
    print(f"Foundry deployment: {DEPLOYMENT} @ {ENDPOINT}")
    print(f"Chatbot running at http://localhost:{PORT}  (Ctrl+C to stop)")
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
