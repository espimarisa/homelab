import datetime
import json
import os
import urllib.request
from beets.plugins import BeetsPlugin

LOG_DIR = "/config/beets-logs"
EVENT_LOG = os.path.join(LOG_DIR, "tubifarry-events.log")


class NotifyAndLogPlugin(BeetsPlugin):
    def __init__(self):
        super().__init__()
        self.webhook_url = os.environ.get("BEETS_DISCORD_WEBHOOK_URL", "").strip()
        os.makedirs(LOG_DIR, exist_ok=True)
        self.register_listener("album_imported", self.on_imported)
        self.register_listener("import_task_choice", self.on_choice)

    def on_imported(self, lib, album):
        msg = f"✅ **Beets imported:** {album.albumartist} - {album.album}"
        self._write_log(
            "IMPORTED",
            f"{album.albumartist} - {album.album} -> {album.path.decode('utf-8', 'replace')}",
        )
        self._send_discord(msg)

    def on_choice(self, session, task):
        choice_name = getattr(task.choice_flag, "name", str(task.choice_flag))
        if choice_name == "SKIP":
            paths = ", ".join(p.decode("utf-8", "replace") for p in task.paths)
            self._write_log("SKIPPED", paths)
            self._send_discord(
                f"⚠️ **Beets skipped** (needs manual `beet import -I`): `{paths}`"
            )

    def _write_log(self, status, detail):
        ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        with open(EVENT_LOG, "a", encoding="utf-8") as f:
            f.write(f"[{ts}] {status}: {detail}\n")

    def _send_discord(self, content):
        if not self.webhook_url:
            self._log.warning(
                "BEETS_DISCORD_WEBHOOK_URL is not set; skipping Discord notification"
            )
            return

        payload = json.dumps({"content": content}).encode("utf-8")
        req = urllib.request.Request(
            self.webhook_url,
            data=payload,
            headers={
                "Content-Type": "application/json",
                "User-Agent": "beets-tubifarry",
            },
        )
        try:
            urllib.request.urlopen(req, timeout=10)
        except Exception as exc:
            self._log.warning("Discord webhook failed: {0}", exc)
