#!/usr/bin/env python3
"""Build a CurseForge ZIP containing only the installable addon."""
import argparse
import re
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "GillMates"


def build(output, build_id, release_candidate=None):
    toc = (ADDON / "GillMates.toc").read_text(encoding="utf-8-sig")
    core = (ADDON / "Grund.lua").read_text(encoding="utf-8-sig")
    version = re.search(r"^## Version: ([0-9]+\.[0-9]+(?:\.[0-9]+)?)$", toc, re.M).group(1)
    declared = re.search(r'^ns\.VERSION = "([^"]+)"$', core, re.M).group(1)
    if declared != version:
        raise SystemExit("The TOC and Lua versions differ.")
    if build_id and not re.fullmatch(r"[a-zA-Z0-9]+(?:[.-][a-zA-Z0-9]+)*", build_id):
        raise SystemExit("Invalid build suffix.")

    version_label = version
    if build_id:
        version_label = f"{version}-beta.{build_id}"
    if release_candidate is not None:
        if release_candidate < 1:
            raise SystemExit("The release candidate number must be positive.")
        version_label = f"{version}-rc.{release_candidate}"
    files = {path.name: path.read_bytes() for path in (ADDON / "LICENSE.txt", ADDON / "Bindings.xml")}
    for line in toc.splitlines():
        if line.strip() and not line.startswith("#"):
            filename = line.strip()
            if not re.fullmatch(r"[A-Za-z0-9]+\.lua", filename):
                raise SystemExit(f"Unexpected TOC entry: {filename}")
            files[filename] = (ADDON / filename).read_bytes()
    files["GillMates.toc"] = toc.replace(f"## Version: {version}", f"## Version: {version_label}").encode()
    files["Grund.lua"] = core.replace(f'ns.VERSION = "{version}"', f'ns.VERSION = "{version_label}"').encode()
    for asset in (ADDON / "Media").rglob("*"):
        if asset.is_file() and asset.suffix.lower() in {".ogg", ".tga", ".ttf", ".txt"}:
            files[asset.relative_to(ADDON).as_posix()] = asset.read_bytes()
    if "Media/Ikon.tga" not in files or "Mega.lua" not in files:
        raise SystemExit("Required media or Megaquarium code is missing.")

    output.mkdir(parents=True, exist_ok=True)
    target = output / f"GillMates-{version_label}.zip"
    with ZipFile(target, "w") as archive:
        for name, content in sorted(files.items()):
            archive.writestr(ZipInfo(f"GillMates/{name}"), content, compress_type=ZIP_DEFLATED)
    with ZipFile(target) as archive:
        if archive.testzip() is not None or len(archive.namelist()) != len(files):
            raise SystemExit("The ZIP failed validation.")
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "dist")
    build_type = parser.add_mutually_exclusive_group()
    build_type.add_argument("--build-id", default="")
    build_type.add_argument("--release-candidate", type=int)
    args = parser.parse_args()
    print(build(args.out, args.build_id, args.release_candidate))
