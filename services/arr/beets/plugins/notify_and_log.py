import datetime
import json
import logging
import os
import re
import traceback
import urllib.request
from beets.plugins import BeetsPlugin

LOG_DIR = "/config/beets-logs"
EVENT_LOG = os.path.join(LOG_DIR, "tubifarry-events.log")


class _SessionErrorBuffer(logging.Handler):
    """Captures WARNING/ERROR records and tracebacks emitted during an import."""

    def __init__(self):
        super().__init__(level=logging.WARNING)
        self.records = []

    def emit(self, record):
        msg = record.getMessage()
        if record.exc_info:
            msg += "\n" + "".join(traceback.format_exception(*record.exc_info))
        self.records.append(f"[{record.levelname}] {record.name}: {msg}")

    def flush_for_paths(self, paths):
        # Return buffered warnings/errors and clear for the next task
        out = list(self.records)
        self.records.clear()
        return out


class NotifyAndLogPlugin(BeetsPlugin):
    def __init__(self):
        super().__init__()
        self.webhook_url = os.environ.get("BEETS_DISCORD_WEBHOOK_URL", "").strip()
        os.makedirs(LOG_DIR, exist_ok=True)

        self._err_buffer = _SessionErrorBuffer()
        logging.getLogger("beets").addHandler(self._err_buffer)

        self.register_listener("album_imported", self.on_imported)
        self.register_listener("import_task_choice", self.on_choice)
        self.register_listener("import_task_files", self.on_files_done)

    def on_files_done(self, session, task):
        # Clear any warnings belonging to a task that succeeded
        self._err_buffer.records.clear()

    def on_imported(self, lib, album):
        msg = f"✅ **Beets imported:** {album.albumartist} - {album.album}"
        self._write_log(
            "IMPORTED",
            f"{album.albumartist} - {album.album} -> {album.path.decode('utf-8', 'replace')}",
        )
        self._send_discord(msg)

    def on_choice(self, session, task):
        choice_name = getattr(task.choice_flag, "name", str(task.choice_flag))
        if choice_name not in ("SKIP", "ABORT"):
            return

        paths = [p.decode("utf-8", "replace") for p in task.paths]
        paths_str = ", ".join(paths)
        reason = self._diagnose_failure(task, choice_name)
        errors = self._err_buffer.flush_for_paths(paths)

        fail_log_path = self._write_failure_file(
            paths, choice_name, reason, task, errors
        )
        self._write_log(choice_name, f"{paths_str} ({reason}) -> {fail_log_path}")
        self._send_discord(
            f"⚠️ **Beets {choice_name.lower()}:** `{paths_str}`\n"
            f"Reason: {reason} (`{os.path.basename(fail_log_path)}`)"
        )

    # disgusting failure parser, i have no idea if this works.
    def _diagnose_failure(self, task, choice_name):
        if choice_name == "ABORT":
            return "Import aborted"

        candidates = getattr(task, "candidates", None) or []
        if not candidates:
            return "No MusicBrainz/Chroma candidates found"

        top = candidates[0]
        dist = getattr(top, "distance", None)
        rec = getattr(task, "rec", None)
        rec_name = getattr(rec, "name", str(rec)) if rec is not None else "unknown"

        details = [f"recommendation={rec_name}"]
        if dist is not None:
            details.append(
                f"top_distance={float(dist):.3f} (similarity={1.0 - float(dist):.1%})"
            )
        if getattr(top, "extra_tracks", None):
            details.append(f"unmatched_tracks={len(top.extra_tracks)}")
        if getattr(top, "mapping", None) is not None and getattr(task, "items", None):
            missing = len(getattr(top.info, "tracks", [])) - len(top.mapping)
            if missing > 0:
                details.append(f"missing_tracks={missing}")

        return ", ".join(details)

    # ugly method to write failure files
    def _write_failure_file(self, paths, choice_name, reason, task, errors):
        now = datetime.datetime.now()
        ts_file = now.strftime("%Y%m%d-%H%M%S")
        ts_human = now.strftime("%Y-%m-%d %H:%M:%S")

        base_name = os.path.basename(paths[0].rstrip("/")) if paths else "unknown"
        slug = re.sub(r"[^A-Za-z0-9._-]+", "_", base_name).strip("_")[:60] or "unknown"
        filename = f"import-failed-{ts_file}-{slug}.log"
        filepath = os.path.join(LOG_DIR, filename)

        lines = [
            f"Timestamp: {ts_human}",
            f"Status:    {choice_name}",
            f"Reason:    {reason}",
            "Paths:",
            *[f"  - {p}" for p in paths],
            "",
            "Items:",
        ]

        for item in getattr(task, "items", []) or []:
            item_path = item.path.decode("utf-8", "replace")
