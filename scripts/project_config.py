"""Read the shared TOML configuration and resolve project font directories."""

from __future__ import annotations

import math
import re
import tomllib
from pathlib import Path
from typing import Any

KINDS = ("note", "book", "report", "journal", "slides", "talk", "patent", "bilingual")
BACKENDS = {
    "builtin": KINDS,
    "ilm": ("note", "book", "report"),
    "ieee": ("journal",),
    "ams": ("journal",),
    "touying": ("slides",),
}


def read_config(root: Path) -> dict[str, Any] | None:
    """Load and validate a config, returning None for legacy projects.

    Args:
        root: Project directory containing an optional config.toml.

    Returns:
        Parsed configuration or None when no configuration exists.

    Raises:
        ValueError: If a required field or value is invalid.
        OSError: If the file cannot be read.
    """
    path = root / "config.toml"
    if not path.exists():
        return None
    with path.open("rb") as stream:
        config = tomllib.load(stream)
    try:
        d = config["document"]
        if d["kind"] not in BACKENDS.get(d["backend"], ()):
            raise ValueError("Incompatible document.kind and document.backend")
        for key in ("title", "subtitle", "lang", "date", "abstract"):
            if not isinstance(d[key], str):
                raise ValueError(f"document.{key} must be a string")
        for group, keys in {
            "style": ("heading_numbering", "equation_numbering"),
            "page": ("paper",),
        }.items():
            for key in keys:
                if not isinstance(config[group][key], str):
                    raise ValueError(f"{group}.{key} must be a string")
        if not isinstance(d["toc"], bool):
            raise ValueError("document.toc must be a boolean")
        for key in ("authors", "keywords"):
            _strings(d[key], f"document.{key}")
        for key in ("body", "cjk", "heading", "mono", "math", "paths"):
            _strings(config["fonts"][key], f"fonts.{key}")
            if key not in {"paths", "cjk"} and not config["fonts"][key]:
                raise ValueError(f"fonts.{key} cannot be empty")
        for key in ("accent", "background"):
            if not re.fullmatch(r"[0-9A-Fa-f]{6}", config["style"][key]):
                raise ValueError(f"style.{key} must be a six-digit RGB color")
        for group, keys in {
            "style": ("body_pt", "leading_em", "spacing_em", "indent_em"),
            "page": ("margin_mm",),
            "slides": ("width_mm", "height_mm", "body_pt"),
        }.items():
            for key in keys:
                value = config[group][key]
                minimum = 0 if key == "indent_em" else 0.001
                if (
                    type(value) not in (int, float)
                    or not math.isfinite(value)
                    or value < minimum
                ):
                    raise ValueError(f"{group}.{key} is not a valid length")
        if type(config["page"]["columns"]) is not int or config["page"][
            "columns"
        ] not in (1, 2):
            raise ValueError("page.columns must be 1 or 2")
        if config["slides"]["aspect_ratio"] not in ("16-9", "4-3"):
            raise ValueError("slides.aspect_ratio must be 16-9 or 4-3")
    except (KeyError, TypeError) as error:
        raise ValueError(f"Incomplete or invalid config.toml: {error}") from error
    return config


def font_arguments(root: Path) -> list[str]:
    """Return Typst CLI arguments for existing configured font directories.

    Args:
        root: Root against which relative font paths are resolved.

    Returns:
        Alternating --font-path flags and absolute directories.
    """
    config = read_config(root)
    if config is None:
        return []
    arguments: list[str] = []
    for value in config["fonts"]["paths"]:
        path = Path(value).expanduser()
        if not path.is_absolute():
            path = root / path
        if path.is_dir():
            arguments.extend(("--font-path", str(path.resolve())))
    return arguments


def _strings(value: object, field: str) -> None:
    """Reject scalar strings and mixed arrays in list-valued fields."""
    if not isinstance(value, list) or any(not isinstance(v, str) for v in value):
        raise ValueError(f"{field} must be an array of strings")
