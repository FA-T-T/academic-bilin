"""Inspect Typst fonts or install a local licensed font into one project."""

from __future__ import annotations

import argparse
import hashlib
import logging
import shutil
import subprocess
from collections.abc import Sequence
from pathlib import Path

from project_config import font_arguments, read_config

LOGGER = logging.getLogger(__name__)


def install_font(source: Path, root: Path, license_file: Path) -> Path:
    """Copy a font and its license to project-local assets without overwrites.

    Args:
        source: Local TTF, OTF, TTC, or OTC file.
        root: Existing project root.
        license_file: License supplied with the font.

    Returns:
        Installed font path, in a content-addressed directory.

    Raises:
        ValueError: If source format or destination is invalid.
        OSError: If file operations fail.
    """
    if not root.is_dir() or not source.is_file() or not license_file.is_file():
        raise ValueError("Project, font, and license must exist")
    if source.suffix.lower() not in (".ttf", ".otf", ".ttc", ".otc"):
        raise ValueError("Expected a TTF, OTF, TTC, or OTC font")
    with source.open("rb") as stream:
        if stream.read(4) not in (b"\x00\x01\x00\x00", b"OTTO", b"ttcf", b"true"):
            raise ValueError("File header does not identify a supported font")
    digest = hashlib.sha256(source.read_bytes()).hexdigest()
    directory = root / "assets" / "fonts" / digest
    directory.mkdir(parents=True, exist_ok=False)
    try:
        destination = directory / source.name
        shutil.copy2(source, destination)
        shutil.copy2(license_file, directory / "FONT-LICENSE.txt")
    except Exception:
        shutil.rmtree(directory)
        raise
    LOGGER.info("Installed %s; SHA256 %s", destination, digest)
    return destination


def check_fonts(root: Path) -> bool:
    """Report configured family availability using the actual Typst search path.

    Args:
        root: Project with config.toml.

    Returns:
        True when every configured family is visible to Typst. This does not
        establish glyph coverage or bold/italic availability.
    """
    config = read_config(root)
    if config is None:
        raise ValueError("Font inspection requires config.toml")
    result = subprocess.run(
        ["typst", "fonts", *font_arguments(root)],
        check=True,
        capture_output=True,
        text=True,
    )
    available = {line.strip().casefold() for line in result.stdout.splitlines()}
    success = True
    for role in ("body", "cjk", "heading", "mono", "math"):
        for family in config["fonts"][role]:
            found = family.casefold() in available
            LOGGER.info("%s: %s [%s]", role, family, "found" if found else "MISSING")
            success = success and found
    upstream = {
        "ieee": ("TeX Gyre Termes", "TeX Gyre Cursor"),
        "ams": ("New Computer Modern Mono",),
    }
    for family in upstream.get(config["document"]["backend"], ()):
        found = family.casefold() in available
        LOGGER.info("upstream: %s [%s]", family, "found" if found else "MISSING")
        success = success and found
    return success


def main(argv: Sequence[str] | None = None) -> int:
    """Run font inspection or project-local installation.

    Args:
        argv: Optional command arguments; None uses process arguments.

    Returns:
        Zero on success and one on missing fonts or invalid input.
    """
    logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    check = sub.add_parser("check")
    check.add_argument("root", type=Path)
    install = sub.add_parser("install")
    install.add_argument("source", type=Path)
    install.add_argument("--root", type=Path, required=True)
    install.add_argument("--license", dest="license_file", type=Path, required=True)
    args = parser.parse_args(argv)
    try:
        if args.command == "check":
            return 0 if check_fonts(args.root.resolve()) else 1
        install_font(
            args.source.resolve(), args.root.resolve(), args.license_file.resolve()
        )
        return 0
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        LOGGER.error("%s", error)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
