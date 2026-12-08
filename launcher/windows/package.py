"""Build or verify a RetailForge Windows source distribution."""

import argparse
import hashlib
import io
import json
import os
import re
import stat
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import BadZipFile, ZIP_STORED, ZipFile, ZipInfo

REPOSITORY = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPOSITORY / "scripts"))
from gate2_zip import safe_name


VERSION = "1.0"
ARCHIVES = {
    "original": "RetailForge-Studio-Original-Windows-x64-V1.0.zip",
    "08j": "RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip",
}
PROFILES = {"original": ("data-original", 8764), "08j": ("data-08j", 8765)}
MANIFEST = "PACKAGE-MANIFEST.json"
SUMS = "SHA256SUMS.txt"
CONFIG = "launcher/windows/launcher.config.json"
REQUIRED = {
    "Install.cmd", "Start.cmd", "Stop.cmd", "Backup.cmd", "Repair.cmd", "README-FIRST.txt",
    "LICENSE", "THIRD-PARTY-NOTICES.md", "THIRD-PARTY-NOTICES.zh-CN.md",
    "docs/INSTALLATION.md", "docs/INSTALLATION.zh-CN.md",
    "requirements-windows.lock", "apps/web/pnpm-lock.yaml", "apps/web/package.json",
    "apps/api/__main__.py", "core/database.py", "scripts/windows-runtime.lock.json",
    "scripts/setup-windows.ps1", "scripts/start-windows.ps1", CONFIG,
    "launcher/windows/Bootstrap.cmd", "launcher/windows/Launcher.ps1",
    "launcher/windows/Dependencies.ps1", "launcher/windows/Service.ps1",
    "launcher/windows/service_supervisor.py",
}
ALLOWED_EXACT = REQUIRED | {
    ".env.example",
    "LICENSE-COMPATIBILITY-REPORT.md", "LICENSE-COMPATIBILITY-REPORT.zh-CN.md",
    "OPEN-SOURCE-ATTRIBUTION.md", "OPEN-SOURCE-ATTRIBUTION.zh-CN.md",
    "THIRD-PARTY-PROVENANCE-EXCEPTIONS.md", "THIRD-PARTY-PROVENANCE-EXCEPTIONS.zh-CN.md",
    "docs/security/public-preview-limitations.md", "docs/security/public-preview-limitations.zh-CN.md",
    "apps/web/.node-version", "apps/web/index.html", "apps/web/tsconfig.json",
    "apps/web/vite.config.ts",
}
SOURCE_SUFFIXES = {
    "apps/web/src/": {".ts", ".tsx", ".css", ".svg", ".ico", ".png", ".json"},
    "apps/web/public/": {".css", ".svg", ".ico", ".png", ".txt"},
    "apps/api/": {".py", ".json"},
    "core/": {".py", ".json"},
    "migrations/": {".sql"},
}
SOURCE_COMMIT = re.compile(r"[0-9a-f]{40}(?:[0-9a-f]{24})?")
PACKAGE_PATH = re.compile(r"(?:[A-Za-z0-9_.@+-]+/)*[A-Za-z0-9_.@+-]+")
MAX_PACKAGE_BYTES = 64 * 1024 * 1024
MAX_UNCOMPRESSED_BYTES = 128 * 1024 * 1024
MAX_ENTRIES = 2048


def package_path(name):
    if name in ALLOWED_EXACT or name == "apps/__init__.py":
        return True
    path = safe_name(name)
    if name.startswith("launcher/windows/") and len(path.parts) == 3:
        return path.suffix in {".ps1", ".cmd", ".psm1", ".py", ".md"} and path.name != "package.py"
    return any(name.startswith(prefix) and path.suffix in suffixes
               for prefix, suffixes in SOURCE_SUFFIXES.items())


def sha256(contents):
    return hashlib.sha256(contents).hexdigest()


def check_paths(paths):
    missing = REQUIRED - paths.keys()
    if missing:
        raise ValueError("Missing package files: " + ", ".join(sorted(missing)))
    invalid = [name for name in paths if not PACKAGE_PATH.fullmatch(name)]
    if invalid:
        raise ValueError("Unsupported paths in package: " + ", ".join(sorted(invalid)))


def edition_of(files):
    config = json.loads(files[CONFIG])
    edition = config["edition"]
    expected = PROFILES[edition]
    if config["version"] != VERSION or (config["dataDirectory"], config["port"]) != expected:
        raise ValueError("The launcher configuration does not match its edition")
    return edition


def git(repository, *args, input_bytes=None):
    result = subprocess.run(
        ["git", "-C", str(repository), *args],
        input=input_bytes, check=True, stdout=subprocess.PIPE,
    )
    return result.stdout


def source_files(repository, commit):
    entries = git(repository, "ls-tree", "-r", "-z", "--full-tree", commit)
    objects = {}
    folded = set()
    for entry in entries.rstrip(b"\0").split(b"\0"):
        fields, raw_name = entry.split(b"\t", 1)
        name = raw_name.decode("utf-8", errors="surrogateescape")
        if not package_path(name):
            continue
        canonical = safe_name(name).as_posix()
        mode, kind, object_id = fields.split()
        if kind != b"blob" or mode not in {b"100644", b"100755"} or canonical.casefold() in folded:
            raise ValueError(f"Unsupported or repeated package file: {canonical}")
        folded.add(canonical.casefold())
        objects[canonical] = object_id
    check_paths(objects)

    requested = b"".join(object_id + b"\n" for object_id in objects.values())
    blobs = io.BytesIO(git(repository, "cat-file", "--batch", input_bytes=requested))
    files = {}
    for name, object_id in objects.items():
        expected = [object_id, b"blob"]
        header = blobs.readline().split()
        if len(header) != 3 or header[:2] != expected:
            raise ValueError(f"Unable to read package blob: {name}")
        size = int(header[2])
        content = blobs.read(size)
        if len(content) != size or blobs.read(1) != b"\n":
            raise ValueError(f"Incomplete package blob: {name}")
        files[name] = content
    return files


def package_metadata(edition, commit, files):
    return {
        "schema": 1,
        "edition": edition,
        "launcherVersion": VERSION,
        "sourceCommit": commit,
        "archive": ARCHIVES[edition],
        "files": [{"path": name, "size": len(files[name]), "sha256": sha256(files[name])}
                  for name in sorted(files)],
    }


def checksums(files):
    return "".join(f"{sha256(files[name])}  {name}\n" for name in sorted(files)).encode("utf-8")


def archive_identity(path, metadata):
    with path.open("rb") as file:
        digest = hashlib.file_digest(file, "sha256").hexdigest()
    return {"archive": metadata["archive"], "edition": metadata["edition"],
            "sourceCommit": metadata["sourceCommit"], "files": len(metadata["files"]),
            "size": path.stat().st_size, "sha256": digest}


def verify(path, *, expected_commit=None, repository=None):
    if path.stat().st_size > MAX_PACKAGE_BYTES:
        raise ValueError("ZIP is larger than the Windows launcher package limit")
    with ZipFile(path) as package:
        entries = package.infolist()
        if len(entries) > MAX_ENTRIES or sum(entry.file_size for entry in entries) > MAX_UNCOMPRESSED_BYTES:
            raise ValueError("ZIP contents exceed the Windows launcher package limit")
        files = {}
        folded = set()
        for entry in entries:
            name = safe_name(entry.filename).as_posix()
            if (entry.is_dir() or stat.S_IFMT(entry.external_attr >> 16) not in {0, stat.S_IFREG}
                    or name.casefold() in folded):
                raise ValueError(f"Unsupported or repeated ZIP entry: {name}")
            if name not in {MANIFEST, SUMS} and not package_path(name):
                raise ValueError(f"Unexpected ZIP entry: {name}")
            folded.add(name.casefold())
            files[name] = package.read(entry)
    if MANIFEST not in files or SUMS not in files:
        raise ValueError("ZIP is missing package metadata")
    if files.pop(SUMS) != checksums(files):
        raise ValueError("Package checksum list does not match ZIP contents")
    metadata = json.loads(files.pop(MANIFEST))
    check_paths(files)
    edition = edition_of(files)
    commit = metadata["sourceCommit"]
    if not isinstance(commit, str) or not SOURCE_COMMIT.fullmatch(commit):
        raise ValueError("Missing or invalid package source commit")
    if expected_commit is not None and expected_commit != commit:
        raise ValueError("Unexpected package source commit")
    if metadata != package_metadata(edition, commit, files):
        raise ValueError("Package manifest does not match ZIP contents")
    if repository is not None and files != source_files(repository, commit):
        raise ValueError("ZIP source does not match the exact Git commit")
    return archive_identity(path, metadata)


def build(repository, revision, output):
    commit = git(repository, "rev-parse", "--verify", f"{revision}^{{commit}}").decode("ascii").strip()
    files = source_files(repository, commit)
    edition = edition_of(files)
    metadata = package_metadata(edition, commit, files)
    files[MANIFEST] = (json.dumps(metadata, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    files[SUMS] = checksums(files)
    output.mkdir(parents=True, exist_ok=True)
    target = output / metadata["archive"]
    with tempfile.TemporaryDirectory(prefix=".windows-launcher-", dir=output) as work:
        staged = Path(work) / target.name
        with ZipFile(staged, "x") as package:
            for name, contents in sorted(files.items()):
                member = ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
                member.create_system = 3
                member.external_attr = (stat.S_IFREG | 0o644) << 16
                package.writestr(member, contents, compress_type=ZIP_STORED)
        result = verify(staged, expected_commit=commit)
        os.link(staged, target)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    create = commands.add_parser("build")
    create.add_argument("--repository", type=Path, default=REPOSITORY)
    create.add_argument("--commit", default="HEAD")
    create.add_argument("--output", type=Path, required=True)
    inspect = commands.add_parser("verify")
    inspect.add_argument("archive", type=Path)
    inspect.add_argument("--commit")
    inspect.add_argument("--repository", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "build":
            result = build(args.repository, args.commit, args.output)
        else:
            result = verify(args.archive, expected_commit=args.commit, repository=args.repository)
    except (BadZipFile, KeyError, OSError, TypeError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")
    print(json.dumps(result, sort_keys=True))


if __name__ == "__main__":
    main()
