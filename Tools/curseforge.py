#!/usr/bin/env python3
"""Upload GillMates using the CurseForge author upload API.

A plain version such as 1.17.0 is an official release and goes public as soon as CurseForge approves it.
A version with a suffix (-beta.N or -rc.N) is a beta that waits for a manual release.
"""
import argparse
import json
import os
import re
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from zipfile import ZipFile

HOST = "https://wow.curseforge.com"
PROJECT = 1911893


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def request(path, token, body=None, content_type=None):
    headers = {"X-Api-Token": token}
    if content_type:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(HOST + path, data=body, headers=headers)
    try:
        with urllib.request.build_opener(NoRedirect()).open(req, timeout=60) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        raise SystemExit(f"CurseForge request failed with HTTP {error.code}: {path}") from None
    except (urllib.error.URLError, TimeoutError, ValueError):
        raise SystemExit(f"CurseForge did not return a valid response: {path}") from None


def make_upload(zip_path, metadata):
    boundary = uuid.uuid4().hex
    body = (
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"metadata\"\r\n"
        "Content-Type: application/json\r\n\r\n" + json.dumps(metadata) +
        f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; "
        f"filename=\"{zip_path.name}\"\r\nContent-Type: application/zip\r\n\r\n"
    ).encode() + zip_path.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    return body, f"multipart/form-data; boundary={boundary}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("--wow-version", required=True)
    parser.add_argument("--changelog", type=Path, required=True)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    token = os.environ.get("CF_API_KEY")
    version_file = re.fullmatch(r"GillMates-([A-Za-z0-9.-]+)\.zip", args.zip.name)
    if not version_file:
        raise SystemExit("Expected a versioned GillMates ZIP.")
    toc_interface = int("".join(f"{int(part):02d}" for part in args.wow_version.split(".")))
    with ZipFile(args.zip) as archive:
        toc = archive.read("GillMates/GillMates.toc").decode()
        if not re.search(rf"^## Interface: {toc_interface}$", toc, re.M):
            raise SystemExit("The configured client version does not match the ZIP's TOC.")
    version = version_file.group(1)
    sections = re.split(r"^## ", args.changelog.read_text(encoding="utf-8"), flags=re.M)
    if len(sections) < 2:
        raise SystemExit("Missing a version heading in the changelog.")
    notes = ("## " + sections[1]).strip()
    official = re.fullmatch(r"[0-9]+(?:\.[0-9]+)+", version) is not None
    if official and sections[1].split("\n", 1)[0].strip() != version:
        raise SystemExit(f"The newest changelog section is not {version}.")
    metadata = {
        "displayName": f"GillMates {version}",
        "releaseType": "release" if official else "beta",
        "changelogType": "markdown",
        "changelog": notes,
        "isMarkedForManualRelease": not official,
    }
    if args.dry_run:
        print(json.dumps({**metadata, "wowVersion": args.wow_version}, indent=2))
        return
    if not token:
        raise SystemExit("The CF_API_KEY secret is missing.")
    versions = request("/api/game/wow/versions", token)
    matches = [v["id"] for v in versions if v["name"] == args.wow_version]
    if len(matches) != 1:
        raise SystemExit(f"Expected exactly one CurseForge client version named {args.wow_version}.")
    metadata["gameVersions"] = matches
    body, content_type = make_upload(args.zip, metadata)
    result = request(f"/api/projects/{PROJECT}/upload-file", token, body, content_type)
    if not isinstance(result.get("id"), int):
        raise SystemExit("CurseForge did not return an upload ID.")
    print(f"CurseForge accepted file {result['id']} for project {PROJECT}.")


if __name__ == "__main__":
    main()
