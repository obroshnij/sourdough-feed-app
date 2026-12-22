"""Writes the generated Godot 4.7.2 headers that the SourdoughIOS plugin's includes need (D-128, ADR-021).

Godot makes these with SCons during an engine build. SCons isn't installed here, and the plugin needs only a
few headers, so this calls Godot's own generator functions directly, with the settings of the official
iOS export templates (no profiler, no disabled classes, version 4.7.2.stable "official").

    python3 -I tools/build/gen_godot_headers.py GODOT_SRC OUT_DIR

GODOT_SRC is the extracted godot-4.7.2-stable folder (core/, misc/utility/, methods.py, version.py).
OUT_DIR gets core/... with the generated headers, to go on the include path before GODOT_SRC.
Run by tools/build/build_sourdough_ios.sh. Nothing here touches the network.
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

# Generated header -> (generator file, function, source inputs). Inputs are paths under GODOT_SRC or values.
HEADERS = [
    ("core/extension/gdextension_interface.gen.h", "core/extension/make_interface_header.py", "run",
     ["path:core/extension/gdextension_interface.json"]),
    ("core/extension/ext_wrappers.gen.h", "core/extension/make_wrappers.py", "run", []),
    ("core/object/gdvirtual.gen.h", "core/object/make_virtuals.py", "run", []),
    ("core/disabled_classes.gen.h", "core/core_builders.py", "disabled_class_builder", ["value:disabled"]),
    ("core/version_generated.gen.h", "core/core_builders.py", "version_info_builder", ["value:version"]),
    ("core/profiling/profiling.gen.h", "core/profiling/profiling_builders.py", "profiler_gen_builder", []),
]


class Value:
    """Stands in for an SCons Value node: read() gives the value back."""

    def __init__(self, value: object) -> None:
        self.value = value

    def read(self) -> object:
        return self.value

    def __str__(self) -> str:
        return str(self.value)


def load(path: Path, name: str):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src = Path(sys.argv[1]).resolve()
    out = Path(sys.argv[2]).resolve()
    if not (src / "core" / "object" / "object.h").is_file() or not (src / "version.py").is_file():
        print(f"ERROR: {src} is not an extracted Godot source folder")
        return 2
    # Appended, never prepended, so Python's own modules always win over anything in the source folder.
    sys.path.append(str(src))
    import methods  # noqa: E402 (Godot's helpers: generated_wrapper, get_buffer, get_version_info)
    import version  # noqa: E402

    if (version.major, version.minor, version.patch, version.status) != (4, 7, 2, "stable"):
        print(f"ERROR: expected Godot 4.7.2 stable, found {version.major}.{version.minor}.{version.patch}.{version.status}")
        return 1
    info = methods.get_version_info("", silent=True)
    info["build"] = "official"  # the export templates' GODOT_VERSION_BUILD; nothing in the plugin reads it
    values = {"disabled": [], "version": info}
    env = {"profiler": "", "profiler_sample_callstack": False, "profiler_track_memory": False,
           "profiler_record_on_demand": False}

    for header, gen_file, func, inputs in HEADERS:
        target = out / header
        target.parent.mkdir(parents=True, exist_ok=True)
        sources = []
        for item in inputs:
            kind, _, arg = item.partition(":")
            sources.append(str(src / arg) if kind == "path" else Value(values[arg]))
        module = load(src / gen_file, "godot_gen_" + Path(gen_file).stem)
        getattr(module, func)([str(target)], sources, env)
        print(f"wrote {header} ({target.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
