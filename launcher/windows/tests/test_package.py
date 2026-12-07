"""Verify that a trusted Windows package extracts to the exact tested files."""

import argparse
import hashlib
import json
from pathlib import Path
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from package import MANIFEST, SUMS, verify


def test_roundtrip(archive, repository, expected_commit):
    identity = verify(archive, expected_commit=expected_commit, repository=repository)
    with tempfile.TemporaryDirectory(prefix="RetailForge archive ") as scratch:
        extracted = Path(scratch) / "Windows 包校验"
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


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--repository", type=Path, required=True)
    parser.add_argument("--commit", required=True)
    arguments = parser.parse_args()
    test_roundtrip(arguments.archive, arguments.repository, arguments.commit)
