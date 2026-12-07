#!/usr/bin/env python3
"""Stand-in for Google's metadata server, inside the dev VM.

Google client libraries (Application Default Credentials) ask the metadata server for a token when
GCE_METADATA_HOST points here (set in /etc/environment by provision.sh). It serves a short-lived
service-account access token that the HOST pushes in (a timer kept outside these dotfiles writes
~/.local/state/gcp-token/token.json: access_token, expiry, email, project). My gcloud login and
refresh tokens never enter the VM.

Listens on 127.0.0.1 only. Stdlib only.
"""
import http.server
import json
import os
import time

PORT = 8099
TOKEN_FILE = os.path.expanduser("~/.local/state/gcp-token/token.json")
BASE = "/computeMetadata/v1"
STATIC = {
    f"{BASE}/instance/service-accounts/default/scopes": "https://www.googleapis.com/auth/cloud-platform",
    f"{BASE}/universe/universe-domain": "googleapis.com",
}
FROM_TOKEN = {  # served from the pushed token file
    f"{BASE}/instance/service-accounts/default/email": "email",
    f"{BASE}/project/project-id": "project",
}


def load_token():
    try:
        with open(TOKEN_FILE) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


class Handler(http.server.BaseHTTPRequestHandler):
    def _send(self, code, body, content_type="application/text"):
        data = body.encode()
        self.send_response(code)
        self.send_header("Metadata-Flavor", "Google")
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = self.path.split("?", 1)[0].rstrip("/")
        if path in ("", BASE):  # detection ping
            return self._send(200, "computeMetadata/\n")
        if self.headers.get("Metadata-Flavor") != "Google":
            return self._send(403, "Missing Metadata-Flavor: Google header\n")
        if path == f"{BASE}/instance/service-accounts/default/token":
            token = load_token()
            if token is None:
                return self._send(503, "No token yet: the host pushes one\n")
            left = int(token["expiry"] - time.time())
            if left < 60:
                return self._send(503, "Token expired: the host's gcloud login may need renewing\n")
            body = {"access_token": token["access_token"], "expires_in": left, "token_type": "Bearer"}
            return self._send(200, json.dumps(body), "application/json")
        if path in STATIC:
            return self._send(200, STATIC[path])
        if path in FROM_TOKEN:
            value = (load_token() or {}).get(FROM_TOKEN[path])
            return self._send(200, value) if value else self._send(404, "Not known yet\n")
        return self._send(404, "Not served by the dev VM metadata shim\n")

    def log_message(self, *args):  # never log request lines (no secrets in them, but keep journald quiet)
        pass


if __name__ == "__main__":
    http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
