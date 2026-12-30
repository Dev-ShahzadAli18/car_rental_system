"""Minimal .env file loader with no external dependencies."""

import os
from pathlib import Path

DEFAULT_ENV_PATH = Path(__file__).resolve().parent.parent / '.env'


def _strip_quotes(value: str) -> str:
    if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
        return value[1:-1]
    return value


def load_env(path: Path = DEFAULT_ENV_PATH) -> None:
    """Load non-empty KEY=VALUE entries from *path* into ``os.environ``.

    Existing environment variables take precedence, and blank values are
    ignored so unfilled placeholders in ``.env`` do not mask real settings.
    """
    if not path.is_file():
        return

    for raw_line in path.read_text(encoding='utf-8').splitlines():
        line = raw_line.strip()
        if not line or line.startswith('#'):
            continue
        if line.startswith('export '):
            line = line[len('export '):].strip()
        if '=' not in line:
            continue

        key, value = line.split('=', 1)
        key = key.strip()
        value = _strip_quotes(value.strip())

        if key and value and key not in os.environ:
            os.environ[key] = value
