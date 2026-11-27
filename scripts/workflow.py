#!/usr/bin/env python3
"""Create reproducible Typst project snapshots and review-ready renders.

The workflow deliberately stops after compilation and PDF rasterization. It
records build inputs and leaves visual and mathematical review to a person.
"""

from __future__ import annotations

import argparse
import contextlib
import datetime as dt
import hashlib
import json
import logging
import os
import shutil
import subprocess
import tempfile
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from project_config import BACKENDS, KINDS, font_arguments

LOGGER = logging.getLogger(__name__)
SCRIPT_DIRECTORY = Path(__file__).resolve().parent
SKILL_DIRECTORY = SCRIPT_DIRECTORY.parent
ASSETS_DIRECTORY = SKILL_DIRECTORY / "assets"
DEFAULT_TITLE = "Untitled study"
MANIFEST_FILENAME = "build.json"


class WorkflowError(RuntimeError):
    """Report an invalid workflow request before a build can start."""


@dataclass(frozen=True)
class BuildResult:
    """Describe one archived Typst build attempt.

    Attributes:
        success: Whether compilation, rasterization, and export all succeeded.
        run_directory: Directory that contains the immutable build attempt.
        manifest_path: Path to the attempt's JSON manifest.
        export_path: Published PDF path when ``success`` is true.
    """

    success: bool
    run_directory: Path
    manifest_path: Path
    export_path: Path | None


@dataclass(frozen=True)
class _CommandResult:
    """Capture one command without allowing a subprocess error to escape."""

    command: tuple[str, ...]
    returncode: int | None
    stdout: str
    stderr: str
    execution_error: str | None = None


def init_project(
    project_dir: Path | str,
    title: str = DEFAULT_TITLE,
    kind: str = "note",
    backend: str = "builtin",
) -> Path:
    """Initialize a Typst project from the skill's bundled assets.

    Args:
        project_dir: New project directory, or an existing empty directory.
        kind: Document profile, such as book or slides.
        backend: Built-in renderer or a pinned public template adapter.
        title: Text to place in the starter document's ``__TITLE__`` token.

    Returns:
        The resolved project directory.

    Raises:
        WorkflowError: If the destination is non-empty or bundled assets are
            incomplete.
        OSError: If the filesystem cannot create or copy project files.
    """
    if kind not in BACKENDS.get(backend, ()):
        raise WorkflowError("Incompatible document kind and backend")
    destination = Path(project_dir).expanduser().resolve(strict=False)
    destination_existed = destination.exists()
    if destination_existed:
        if not destination.is_dir():
            raise WorkflowError(f"Project path is not a directory: {destination}")
        if any(destination.iterdir()):
            raise WorkflowError(
                "Refusing to initialize a non-empty project directory: "
                f"{destination}"
            )

    template_source = ASSETS_DIRECTORY / "template"
    starter_source = ASSETS_DIRECTORY / "starter.typ"
    if kind == "slides" and backend == "touying":
        starter_source = ASSETS_DIRECTORY / "slides" / "main.typ"
    if kind in ("talk", "patent", "bilingual"):
        starter_source = ASSETS_DIRECTORY / kind / "main.typ"
    if not template_source.is_dir():
        raise WorkflowError(f"Missing bundled template directory: {template_source}")
    if not starter_source.is_file():
        raise WorkflowError(f"Missing bundled starter document: {starter_source}")

    destination.parent.mkdir(parents=True, exist_ok=True)
    stage = Path(
        tempfile.mkdtemp(prefix=f".{destination.name}.init-", dir=destination.parent)
    )
    moved_entries: list[Path] = []
    try:
        shutil.copytree(template_source, stage / "template", symlinks=True)
        starter_contents = starter_source.read_text(encoding="utf-8")
        if "__TITLE__" not in starter_contents:
            raise WorkflowError(
                "Bundled starter document does not contain the __TITLE__ token."
            )
        encoded_title = json.dumps(title, ensure_ascii=False)
        config_text = (ASSETS_DIRECTORY / "config.toml").read_text(encoding="utf-8")
        config_text = config_text.replace(
            'title = "Untitled study"', f"title = {encoded_title}"
        )
        config_text = config_text.replace('kind = "note"', f'kind = "{kind}"')
        config_text = config_text.replace(
            'backend = "builtin"', f'backend = "{backend}"'
        )
        if kind == "slides" and backend == "touying":
            shutil.copy2(
                ASSETS_DIRECTORY / "slides" / "slide-style.typ",
                stage / "slide-style.typ",
            )
        if kind == "talk":
            for name in ("slides.typ", "talk-content.typ", "talk-style.typ"):
                shutil.copy2(ASSETS_DIRECTORY / "talk" / name, stage / name)
            shutil.copy2(
                ASSETS_DIRECTORY / "slides" / "slide-style.typ",
                stage / "slide-style.typ",
            )
        if kind == "bilingual":
            shutil.copy2(
                ASSETS_DIRECTORY / "bilingual" / "bilingual-style.typ",
                stage / "bilingual-style.typ",
            )
        if kind == "patent":
            for name in ("patent-style.typ", "disclosure.typ"):
                shutil.copy2(ASSETS_DIRECTORY / "patent" / name, stage / name)
            config_text = config_text.replace(
                'subtitle = ""', 'subtitle = "技术交底书 · 发明人讨论稿"'
            )
        if kind in ("book", "report"):
            config_text = config_text.replace("toc = false", "toc = true")
        if kind == "journal":
            config_text = config_text.replace("columns = 1", "columns = 2")
        (stage / "config.toml").write_text(config_text, encoding="utf-8")
        (stage / "main.typ").write_text(
            starter_contents.replace("__TITLE__", encoded_title), encoding="utf-8"
        )
        for relative_directory in (
            Path("assets") / "figures",
            Path("content") / "en",
            Path("content") / "zh",
            Path("sections"),
            Path("export"),
        ):
            (stage / relative_directory).mkdir(parents=True, exist_ok=False)

        if destination_existed:
            _move_stage_into_empty_directory(stage, destination, moved_entries)
        else:
            if destination.exists():
                raise WorkflowError(
                    "Project directory was created during initialization: "
                    f"{destination}"
                )
            os.replace(stage, destination)
        LOGGER.info("Initialized Typst project at %s", destination)
        return destination
    except Exception:
        if destination_existed:
            _remove_moved_entries(moved_entries)
        raise
    finally:
        if stage.exists():
            shutil.rmtree(stage)


def build_project(
    source: Path | str,
    project_root: Path | str,
    ppi: int = 144,
) -> BuildResult:
    """Compile one in-root Typst source and archive its PDF-backed preview.

    Args:
        source: Existing ``.typ`` document located under ``project_root``.
        project_root: Root passed to Typst and used for all build artifacts.
        ppi: Resolution for ``pdftoppm`` page images.

    Returns:
        A result pointing to a rendered or failed build manifest.

    Raises:
        WorkflowError: If the source escapes the root or input arguments are
            invalid. Tool failures are represented by a failed result instead.
    """
    if ppi <= 0:
        raise WorkflowError("PPI must be a positive integer.")

    root = _resolve_project_root(project_root)
    source_path, source_relative = _resolve_source(source, root)
    if source_path.suffix.lower() != ".typ":
        raise WorkflowError(f"SOURCE must have a .typ suffix: {source_path}")

    try:
        font_flags = font_arguments(root)
    except ValueError as error:
        raise WorkflowError(str(error)) from error
    run_directory = _create_run_directory(root, source_relative)
    manifest_path = run_directory / MANIFEST_FILENAME
    snapshot_pdf = run_directory / "snapshot.pdf"
    dependencies_file = run_directory / "dependencies.json"
    stdout_log = run_directory / "stdout.log"
    stderr_log = run_directory / "stderr.log"
    page_prefix = run_directory / "page"
    export_path = _export_path(root, source_relative)

    typst_command = [
        "typst",
        "compile",
        "--root",
        str(root),
        *font_flags,
        "--deps",
        str(dependencies_file),
        str(source_path),
        str(snapshot_pdf),
    ]
    manifest: dict[str, Any] = {
        "schema_version": 1,
        "source": _display_path(source_path, root),
        "root": str(root),
        "output": _display_path(run_directory, root),
        "created_at_utc": _utc_now(),
        "commands": {
            "typst_compile": typst_command,
            "pdftoppm": None,
        },
        "versions": {
            "typst": _tool_version("typst", ("--version",)),
            "pdftoppm": None,
        },
        "dependencies_file": dependencies_file.name,
        "dependency_scope": (
            "Typst --deps paths when available, augmented with the source and "
            "regular files under template and configured font directories at "
            "build time. This inventory does not "
            "parse Typst syntax."
        ),
        "dependency_parse_error": None,
        "dependencies": [],
        "snapshot_pdf_sha256": None,
        "rendered_pages": [],
        "published_pdf": None,
        "status": "failed",
        "review_status": "pending",
        "error": None,
    }

    compile_result = _run_command(typst_command, cwd=root)
    _append_command_logs(stdout_log, stderr_log, "typst compile", compile_result)
    if compile_result.returncode != 0:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error=_command_failure_message("typst compile", compile_result),
        )
    if not snapshot_pdf.is_file() or snapshot_pdf.stat().st_size == 0:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error="typst compile reported success but did not create snapshot.pdf.",
        )

    pdftoppm_path = shutil.which("pdftoppm")
    if pdftoppm_path is None:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error=(
                "pdftoppm was not found on PATH. Install Poppler's pdftoppm; "
                "no alternate preview renderer was used."
            ),
            stderr_log=stderr_log,
        )

    pdftoppm_command = [
        "pdftoppm",
        "-png",
        "-r",
        str(ppi),
        str(snapshot_pdf),
        str(page_prefix),
    ]
    manifest["commands"]["pdftoppm"] = pdftoppm_command
    manifest["versions"]["pdftoppm"] = _tool_version("pdftoppm", ("-v",))
    render_result = _run_command(pdftoppm_command, cwd=root)
    _append_command_logs(stdout_log, stderr_log, "pdftoppm", render_result)
    if render_result.returncode != 0:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error=_command_failure_message("pdftoppm", render_result),
        )

    rendered_pages = sorted(run_directory.glob("page-*.png"), key=_page_sort_key)
    if not rendered_pages:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error="pdftoppm reported success but did not create any page PNG files.",
        )

    try:
        _publish_snapshot(snapshot_pdf, export_path)
    except OSError as error:
        return _finish_build(
            manifest,
            source_path,
            root,
            dependencies_file,
            snapshot_pdf,
            run_directory,
            manifest_path,
            error=f"Could not publish the rendered snapshot: {error}",
        )

    manifest["status"] = "rendered"
    manifest["published_pdf"] = _display_path(export_path, root)
    result = _finish_build(
        manifest,
        source_path,
        root,
        dependencies_file,
        snapshot_pdf,
        run_directory,
        manifest_path,
        error=None,
        export_path=export_path,
    )
    LOGGER.info("Rendered %s to %s", source_path, run_directory)
    return result


def main(argv: Sequence[str] | None = None) -> int:
    """Run the project initializer or one deterministic build attempt.

    Args:
        argv: Command-line arguments without the executable name. ``None``
            reads arguments from the current process.

    Returns:
        Zero on success, one for a failed build, and two for invalid input.
    """
    parser = _create_argument_parser()
    arguments = parser.parse_args(argv)
    _configure_logging()
    try:
        if arguments.command == "init":
            init_project(
                arguments.project_dir,
                arguments.title,
                arguments.kind,
                arguments.backend,
            )
            return 0

        result = build_project(arguments.source, arguments.root, arguments.ppi)
        if result.success:
            return 0
        LOGGER.error("Build failed. Preserved attempt: %s", result.manifest_path.parent)
        return 1
    except (OSError, WorkflowError) as error:
        LOGGER.error("%s", error)
        return 2


def _create_argument_parser() -> argparse.ArgumentParser:
    """Create the command-line parser for the standalone workflow script."""
    parser = argparse.ArgumentParser(
        description="Initialize and archive review-ready Typst builds."
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    init_parser = subparsers.add_parser("init", help="create a project")
    init_parser.add_argument("project_dir", metavar="PROJECT_DIR")
    init_parser.add_argument("--title", default=DEFAULT_TITLE, metavar="TEXT")

    init_parser.add_argument("--kind", choices=KINDS, default="note")
    init_parser.add_argument("--backend", choices=tuple(BACKENDS), default="builtin")

    build_parser = subparsers.add_parser("build", help="compile and rasterize")
    build_parser.add_argument("source", metavar="SOURCE")
    build_parser.add_argument("--root", required=True, metavar="PROJECT_ROOT")
    build_parser.add_argument("--ppi", default=144, type=_positive_integer)
    return parser


def _positive_integer(value: str) -> int:
    """Validate a positive integer supplied through ``argparse``."""
    try:
        number = int(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("must be an integer") from error
    if number <= 0:
        raise argparse.ArgumentTypeError("must be positive")
    return number


def _configure_logging() -> None:
    """Configure concise CLI diagnostics when no application handler exists."""
    logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")


def _resolve_project_root(project_root: Path | str) -> Path:
    """Resolve and validate an existing project root directory."""
    root = Path(project_root).expanduser()
    if not root.exists() or not root.is_dir():
        raise WorkflowError(f"PROJECT_ROOT must be an existing directory: {root}")
    return root.resolve()


def _resolve_source(source: Path | str, root: Path) -> tuple[Path, Path]:
    """Resolve a source and prove that it remains under ``root``."""
    source_path = Path(source).expanduser()
    if not source_path.exists() or not source_path.is_file():
        raise WorkflowError(f"SOURCE must be an existing file: {source_path}")
    resolved_source = source_path.resolve()
    try:
        relative_source = resolved_source.relative_to(root)
    except ValueError as error:
        raise WorkflowError(
            f"SOURCE must remain inside PROJECT_ROOT: {resolved_source}"
        ) from error
    return resolved_source, relative_source


def _create_run_directory(root: Path, source_relative: Path) -> Path:
    """Reserve a unique timestamped output directory for one source path."""
    render_parent = root / "assets" / "render" / source_relative.with_suffix("")
    render_parent.mkdir(parents=True, exist_ok=True)
    timestamp = dt.datetime.now(tz=dt.UTC).strftime("%Y%m%dT%H%M%S.%fZ")
    attempt = 0
    while True:
        suffix = "" if attempt == 0 else f"-{attempt}"
        candidate = render_parent / f"{timestamp}{suffix}"
        try:
            candidate.mkdir()
            return candidate
        except FileExistsError:
            attempt += 1


def _export_path(root: Path, source_relative: Path) -> Path:
    """Map each in-root source path to a non-colliding published PDF path."""
    return root / "export" / source_relative.with_suffix(".pdf")


def _tool_version(executable: str, arguments: Sequence[str]) -> str | None:
    """Return the first version line exposed by a tool, if available."""
    result = _run_command([executable, *arguments], cwd=None)
    if result.returncode != 0:
        return None
    version_output = (result.stdout or result.stderr).strip()
    if not version_output:
        return None
    return version_output.splitlines()[0]


def _run_command(command: Sequence[str], cwd: Path | None) -> _CommandResult:
    """Run a command with argument vectors and capture its complete output."""
    command_tuple = tuple(str(part) for part in command)
    try:
        completed = subprocess.run(
            command_tuple,
            cwd=str(cwd) if cwd is not None else None,
            check=False,
            capture_output=True,
            text=True,
        )
    except OSError as error:
        return _CommandResult(
            command=command_tuple,
            returncode=None,
            stdout="",
            stderr=f"{type(error).__name__}: {error}\n",
            execution_error=str(error),
        )
    return _CommandResult(
        command=command_tuple,
        returncode=completed.returncode,
        stdout=_as_text(completed.stdout),
        stderr=_as_text(completed.stderr),
    )


def _as_text(value: str | bytes | None) -> str:
    """Normalize subprocess output to text for archived logs."""
    if value is None:
        return ""
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value


def _append_command_logs(
    stdout_log: Path,
    stderr_log: Path,
    stage: str,
    result: _CommandResult,
) -> None:
    """Append one command's trace and streams to the build attempt logs."""
    command_text = json.dumps(result.command, ensure_ascii=False)
    _append_text(stdout_log, f"[{stage}] command: {command_text}\n{result.stdout}")
    error_text = result.stderr
    if result.execution_error is not None:
        error_text = f"execution error: {result.execution_error}\n{error_text}"
    _append_text(stderr_log, f"[{stage}] command: {command_text}\n{error_text}")


def _append_text(path: Path, text: str) -> None:
    """Append UTF-8 text while keeping tool output available after failures."""
    with path.open("a", encoding="utf-8") as output:
        output.write(text)
        if not text.endswith("\n"):
            output.write("\n")


def _command_failure_message(stage: str, result: _CommandResult) -> str:
    """Create a concise manifest error for an unsuccessful command."""
    if result.execution_error is not None:
        return f"{stage} could not start: {result.execution_error}"
    return f"{stage} exited with status {result.returncode}."


def _finish_build(
    manifest: dict[str, Any],
    source: Path,
    root: Path,
    dependencies_file: Path,
    snapshot_pdf: Path,
    run_directory: Path,
    manifest_path: Path,
    error: str | None,
    export_path: Path | None = None,
    stderr_log: Path | None = None,
) -> BuildResult:
    """Finalize a manifest without changing a previous successful export."""
    if error is not None:
        manifest["status"] = "failed"
        manifest["error"] = error
        workflow_stderr_log = stderr_log or run_directory / "stderr.log"
        _append_text(workflow_stderr_log, f"[workflow] {error}\n")
    manifest["dependencies"], manifest["dependency_parse_error"] = (
        _collect_dependency_records(dependencies_file, root, source)
    )
    if snapshot_pdf.is_file():
        manifest["snapshot_pdf_sha256"] = _sha256(snapshot_pdf)
    manifest["rendered_pages"] = [
        page.name
        for page in sorted(run_directory.glob("page-*.png"), key=_page_sort_key)
    ]
    manifest["finished_at_utc"] = _utc_now()
    _write_json_atomically(manifest_path, manifest)
    return BuildResult(
        success=manifest["status"] == "rendered",
        run_directory=run_directory,
        manifest_path=manifest_path,
        export_path=export_path if manifest["status"] == "rendered" else None,
    )


def _collect_dependency_records(
    dependencies_file: Path,
    root: Path,
    source: Path,
) -> tuple[list[dict[str, str]], str | None]:
    """Hash Typst-reported inputs plus the copied project template files."""
    dependencies: list[Path] = [source]
    parse_error: str | None = None
    if dependencies_file.is_file():
        try:
            payload = json.loads(dependencies_file.read_text(encoding="utf-8"))
            dependencies.extend(_existing_dependency_paths(payload, root))
        except (OSError, UnicodeDecodeError, json.JSONDecodeError) as error:
            parse_error = str(error)

    template_directory = root / "template"
    if template_directory.is_dir():
        dependencies.extend(
            path.resolve() for path in template_directory.rglob("*") if path.is_file()
        )

    if (root / "config.toml").is_file():
        dependencies.append(root / "config.toml")
        for value in font_arguments(root)[1::2]:
            dependencies.extend(
                path for path in Path(value).rglob("*") if path.is_file()
            )
    unique_dependencies = _unique_paths(dependencies)
    return [
        {"path": _display_path(path, root), "sha256": _sha256(path)}
        for path in unique_dependencies
        if path.is_file()
    ], parse_error


def _existing_dependency_paths(payload: Any, root: Path) -> list[Path]:
    """Extract existing file paths from a JSON dependency payload."""
    paths: list[Path] = []
    for value in _walk_json_strings(payload):
        candidate = Path(value)
        if not candidate.is_absolute():
            candidate = root / candidate
        try:
            resolved = candidate.resolve(strict=True)
        except OSError:
            continue
        if resolved.is_file():
            paths.append(resolved)
    return paths


def _walk_json_strings(payload: Any) -> Iterable[str]:
    """Yield string values from a JSON-compatible dependency structure."""
    if isinstance(payload, str):
        yield payload
    elif isinstance(payload, list):
        for value in payload:
            yield from _walk_json_strings(value)
    elif isinstance(payload, dict):
        for value in payload.values():
            yield from _walk_json_strings(value)


def _unique_paths(paths: Iterable[Path]) -> list[Path]:
    """Deduplicate paths while preserving the source-first inventory order."""
    seen: set[Path] = set()
    unique: list[Path] = []
    for path in paths:
        resolved = path.resolve()
        if resolved not in seen:
            seen.add(resolved)
            unique.append(resolved)
    return unique


def _publish_snapshot(snapshot_pdf: Path, export_path: Path) -> None:
    """Atomically replace one source's published PDF after a complete render."""
    export_path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary_name = tempfile.mkstemp(
        prefix=f".{export_path.name}.", suffix=".tmp", dir=export_path.parent
    )
    os.close(descriptor)
    temporary_path = Path(temporary_name)
    try:
        shutil.copy2(snapshot_pdf, temporary_path)
        os.replace(temporary_path, export_path)
    finally:
        with contextlib.suppress(FileNotFoundError):
            temporary_path.unlink()


def _write_json_atomically(path: Path, contents: dict[str, Any]) -> None:
    """Write a complete JSON manifest without exposing a partial final file."""
    descriptor, temporary_name = tempfile.mkstemp(
        prefix=f".{path.name}.", suffix=".tmp", dir=path.parent
    )
    temporary_path = Path(temporary_name)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as output:
            json.dump(contents, output, ensure_ascii=False, indent=2, sort_keys=True)
            output.write("\n")
        os.replace(temporary_path, path)
    finally:
        with contextlib.suppress(FileNotFoundError):
            temporary_path.unlink()


def _sha256(path: Path) -> str:
    """Return the SHA-256 digest of a regular file in bounded memory."""
    digest = hashlib.sha256()
    with path.open("rb") as input_file:
        for block in iter(lambda: input_file.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def _display_path(path: Path, root: Path) -> str:
    """Prefer root-relative manifest paths while retaining external inputs."""
    try:
        return str(path.relative_to(root))
    except ValueError:
        return str(path)


def _page_sort_key(path: Path) -> tuple[int, str]:
    """Sort Poppler page outputs numerically when their suffix is numeric."""
    page_number = path.stem.removeprefix("page-")
    try:
        return int(page_number), path.name
    except ValueError:
        return 0, path.name


def _utc_now() -> str:
    """Return an ISO-8601 UTC timestamp suitable for a build manifest."""
    return dt.datetime.now(tz=dt.UTC).isoformat()


def _move_stage_into_empty_directory(
    stage: Path,
    destination: Path,
    moved_entries: list[Path],
) -> None:
    """Move a staged project into an empty pre-existing destination directory."""
    for entry in stage.iterdir():
        target = destination / entry.name
        if target.exists():
            raise WorkflowError(
                "Project directory changed during initialization: " f"{target}"
            )
        shutil.move(str(entry), str(target))
        moved_entries.append(target)
    stage.rmdir()


def _remove_moved_entries(entries: Sequence[Path]) -> None:
    """Undo entries introduced into a pre-existing empty project directory."""
    for entry in reversed(entries):
        if entry.is_dir() and not entry.is_symlink():
            shutil.rmtree(entry)
        else:
            with contextlib.suppress(FileNotFoundError):
                entry.unlink()


if __name__ == "__main__":
    raise SystemExit(main())
