"""Writes a piece folder in one go: all or nothing."""
import json
import shutil
from contextlib import contextmanager
from pathlib import Path


def to_json(content):
    return json.dumps(content, ensure_ascii=False, indent=1) + "\n"


def write(folder, files):
    """`files`: `{"relative/path": text or bytes}`."""
    for path, content in files.items():
        target = folder / path
        target.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(content, bytes):
            target.write_bytes(content)
        else:
            target.write_text(content, encoding="utf-8", newline="\n")


@contextmanager
def staging(folder):
    """A temporary folder next to `folder`, which replaces it if all went well.

    The app deletes it itself if it kills the atelier: its name is fixed.
    """
    folder = Path(folder)
    temporary = folder.with_name(f".{folder.name}.chantier")
    old = folder.with_name(f".{folder.name}.ancien")
    shutil.rmtree(temporary, ignore_errors=True)
    temporary.mkdir(parents=True)
    try:
        yield temporary
        shutil.rmtree(old, ignore_errors=True)
        if folder.exists():
            folder.rename(old)
        try:
            temporary.rename(folder)
        except OSError:
            if old.exists():
                old.rename(folder)
            raise
        shutil.rmtree(old, ignore_errors=True)
    finally:
        shutil.rmtree(temporary, ignore_errors=True)
