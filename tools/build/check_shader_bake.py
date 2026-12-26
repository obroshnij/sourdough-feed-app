#!/usr/bin/env python3
"""Checks that an exported pack holds the shaders the iPhone will ask for (D-084). Owner: T1.

  python3 -I tools/build/check_shader_bake.py build/ios-device/Sourdough.pck
  python3 -I tools/build/check_shader_bake.py PACK --log LOG [--log LOG]   # LOG: a --verbose run, from the phone or a Mac

Godot looks a shader up by two names: the group (renderer settings plus the engine's own shader code) and the version
(the material's code). A baked file under any other name is never read, and nothing warns about it: the phone
compiles the shader itself and keeps the result, so only the first launch after a shader change is slow.

Without a log this checks the group and the number of materials. With a log it also checks that every name the run
missed is in the pack. Exit 0 on a match, 1 on a miss, 2 when a file can't be read.
"""
import argparse
import re
import struct
import sys
from pathlib import Path

# The group an iPhone 13 Pro (device) asked for in every log since 2026-12-05, Godot 4.7.2, 16-bit variants, which Metal
# always uses. It changes with the Godot version and with a few project settings. When it does, read the new one from a
# phone log: "Shader cache miss for SceneForwardMobileShaderRD/<group>/<version>".
SCENE = "SceneForwardMobileShaderRD"
PHONE_GROUP = "d62fbfd5b17269ffddb9a426006ac3f57e497a0754625bd6193e29bf42f3f7a4"
# Godot's own built-in materials that shader_bake.tscn doesn't also hold (4.7.2).
ENGINE_ONLY = 3
# Built by the editor binary only, so a Mac log asks for it and the exported game never does (checked 2026-12-26 with
# the macOS export template: 0 misses on an empty cache).
EDITOR_ONLY = {"CanvasShaderRD/5454ca85157b6953b76bf324ebe90594c466e36301bf1b3e6adcce117d705c79/"
               "c2f7efc3419efdd79fabd056897820a83f2ac2c9"}
BAKE_SCENE = "src/main/shader_bake.tscn"
MISS = re.compile(r"Shader cache miss for (\w+/[0-9a-f]{64}/[0-9a-f]{40})")


def pack_files(path: Path) -> list[tuple[str, int]]:
    """Path and size of every file in a Godot 4 pack (format 3 or 4)."""
    data = path.read_bytes()
    if data[:4] != b"GDPC" or struct.unpack_from("<I", data, 4)[0] not in (3, 4):
        raise ValueError(f"{path} is not a Godot 4.7 pack")
    at = struct.unpack_from("<Q", data, 32)[0]
    count = struct.unpack_from("<I", data, at)[0]
    at += 4
    out = []
    for _ in range(count):
        length = struct.unpack_from("<I", data, at)[0]
        name = data[at + 4:at + 4 + length].rstrip(b"\0").decode()
        at += 4 + length
        out.append((name, struct.unpack_from("<Q", data, at + 8)[0]))
        at += 36  # offset, size, MD5, flags
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("pack", type=Path)
    ap.add_argument("--log", type=Path, action="append", default=[])
    args = ap.parse_args()
    root = Path(__file__).resolve().parents[2]
    try:
        files = pack_files(args.pack)
        scene = (root / BAKE_SCENE).read_text(encoding="utf-8")
        logs = [(p.name, p.read_text(encoding="utf-8", errors="replace")) for p in args.log]
    except (OSError, ValueError, struct.error) as err:
        print(f"SHADER_BAKE_PCK ERROR {err}")
        return 2

    baked, size = set(), 0
    for name, length in files:
        found = re.search(r"shader_cache/(\w+/[0-9a-f]{64}/[0-9a-f]{40})\.", name)
        if found:
            baked.add(found.group(1))
            size += length
    problems = []
    in_group = sum(1 for b in baked if b.startswith(f"{SCENE}/{PHONE_GROUP}/"))
    # One material per node, and the sky shader has its own renderer.
    materials = scene.count("material_override = SubResource(")
    if in_group == 0:
        groups = sorted({b.split("/")[1][:12] for b in baked if b.startswith(SCENE + "/")})
        problems.append(f"no 3D shader in the group the iPhone asks for ({PHONE_GROUP[:12]}); the pack has "
                        f"{', '.join(groups) or 'none'}. Renderer settings or the Godot version changed")
    elif in_group != materials + ENGINE_ONLY:
        problems.append(f"{in_group} 3D shaders in the iPhone's group, expected {materials + ENGINE_ONLY} ({materials} "
                        f"in {BAKE_SCENE} and {ENGINE_ONLY} of Godot's own). Extra ones are leftovers of an old bake: "
                        "move .godot/exported away and export again")
    for name, text in logs:
        asked = set(MISS.findall(text)) - EDITOR_ONLY
        missing = sorted(asked - baked)
        print(f"  {name}: {len(asked)} shaders missed in that run, {len(asked) - len(missing)} of them in this pack")
        problems += [f"{name} asked for {m}, not in the pack" for m in missing]
    for p in problems:
        print(f"  {p}")
    print(f"SHADER_BAKE_PCK {'FAIL' if problems else 'PASS'}: {in_group} 3D shaders in the iPhone's group, "
          f"{len(baked)} shader files, {size / 1048576:.1f} MiB")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
