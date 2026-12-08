"""Verify that a trusted Windows package extracts to the exact tested files."""

import argparse
import filecmp
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from package import MANIFEST, SUMS, verify


def verify_checkout_rebuilds(archive, repository, identity, scratch):
    packager = Path(__file__).resolve().parents[1] / "package.py"
    command = [sys.executable, "-B", str(packager)]
    commit = identity["sourceCommit"]
    for autocrlf, eol in (("false", "lf"), ("true", "crlf")):
        environment = {
            **os.environ,
            "GIT_CONFIG_COUNT": "2",
            "GIT_CONFIG_KEY_0": "core.autocrlf",
            "GIT_CONFIG_VALUE_0": autocrlf,
            "GIT_CONFIG_KEY_1": "core.eol",
            "GIT_CONFIG_VALUE_1": eol,
        }
        subprocess.run(
            [*command, "verify", str(archive), "--repository", str(repository), "--commit", commit],
            check=True, env=environment, stdout=subprocess.DEVNULL,
        )
        output = scratch / eol
        subprocess.run(
            [*command, "build", "--repository", str(repository), "--commit", commit,
             "--output", str(output)],
            check=True, env=environment, stdout=subprocess.DEVNULL,
        )
        if not filecmp.cmp(archive, output / identity["archive"], shallow=False):
            raise SystemExit(f"Rebuilt ZIP differs with core.autocrlf={autocrlf} and core.eol={eol}")


def test_roundtrip(archive, repository, expected_commit):
    identity = verify(archive, expected_commit=expected_commit, repository=repository)
    with tempfile.TemporaryDirectory(prefix="RetailForge archive ") as scratch:
        scratch_path = Path(scratch)
        verify_checkout_rebuilds(archive, repository, identity, scratch_path)
        extracted = scratch_path / "Windows 包校验"
        with ZipFile(archive) as package:
            package.extractall(extracted)
        manifest = json.loads((extracted / MANIFEST).read_text(encoding="utf-8"))
        entries = {item["path"]: item for item in manifest["files"]}
        observed = {
            item.relative_to(extracted).as_posix()
            for item in extracted.rglob("*")
            if item.is_file()
        }
        if observed != set(entries) | {MANIFEST, SUMS}:
            raise SystemExit("The extracted inventory differs from the package manifest")
        for name, reference in entries.items():
            path = extracted / name
            with path.open("rb") as contents:
                digest = hashlib.file_digest(contents, "sha256").hexdigest()
            if (path.stat().st_size, digest) != (reference["size"], reference["sha256"]):
                raise SystemExit(f"Extracted file differs from its manifest: {name}")
    print(f"Package round trip PASS: {identity['edition']} {identity['sourceCommit']} ({len(entries)} files)")
    print("LF and CRLF rebuild comparison PASS")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--repository", type=Path, required=True)
    parser.add_argument("--commit", required=True)
    arguments = parser.parse_args()
    test_roundtrip(arguments.archive, arguments.repository, arguments.commit)
