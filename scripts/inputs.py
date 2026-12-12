"""Fetch and validate the pinned build inputs."""

from base64 import b64decode
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
import os
from pathlib import Path
import platform
import tarfile
from typing import Literal, NotRequired, TypedDict, cast

from build_common.fetch import fetch_verified, sha256_file

ROOT = Path(__file__).resolve().parents[1]
LOCK_PATH = ROOT / "locks" / "inputs.json"
OUT = ROOT / "out"
CACHE = OUT / "inputs"
HOST_SYSTEM = platform.system()
HOST_ARCH = platform.machine().lower()
if HOST_SYSTEM == "Darwin" and HOST_ARCH == "arm64":
    HOST_ARCH = "aarch64"

MACOS_HOSTS = ("aarch64-macos", "x86_64-macos")
WINDOWS_HOSTS = ("aarch64-windows", "x86_64-windows")
if HOST_SYSTEM == "Windows":
    architecture = os.environ.get("PROCESSOR_ARCHITEW6432", HOST_ARCH).lower()
    HOST_ARCH = {"amd64": "x86_64", "arm64": "aarch64"}.get(architecture, architecture)
if HOST_SYSTEM == "Windows" and f"{HOST_ARCH}-windows" in WINDOWS_HOSTS:
    HOST_LIBC = None
    HOST_TRIPLET = f"{HOST_ARCH}-windows"
elif HOST_SYSTEM == "Darwin" and f"{HOST_ARCH}-macos" in MACOS_HOSTS:
    HOST_LIBC = None
    HOST_TRIPLET = f"{HOST_ARCH}-macos"
elif HOST_SYSTEM == "Linux" and HOST_ARCH in ("x86_64", "aarch64"):
    try:
        HOST_LIBC = "gnu" if os.confstr("CS_GNU_LIBC_VERSION") else "musl"
    except OSError:
        # musl reports EINVAL for the glibc-specific confstr name.
        HOST_LIBC = "musl"
    HOST_TRIPLET = f"{HOST_ARCH}-linux-{HOST_LIBC}"
else:
    raise SystemExit(f"Unsupported build host: {HOST_SYSTEM} {HOST_ARCH}")


class Input(TypedDict):
    url: str
    sha256: str
    license: str
    role: str
    format: NotRequired[Literal["gitiles-tree", "gitiles-text"]]
    hosts: NotRequired[list[str]]


class Lock(TypedDict):
    version: str
    source_epoch: int
    library_version: str
    files: dict[str, Input]


def read_lock() -> Lock:
    return cast(Lock, json.loads(LOCK_PATH.read_bytes()))


def selected_files(lock: Lock, host: str = HOST_TRIPLET) -> dict[str, Input]:
    return {
        name: spec
        for name, spec in lock["files"].items()
        if "hosts" not in spec or host in spec["hosts"]
    }


def gitiles_tree_digest(path: Path) -> str:
    # Gitiles can change archive timestamps when serving the same tree.
    entries: dict[str, tuple[str, int, str]] = {}
    try:
        with tarfile.open(path) as archive:
            for entry in archive:
                if entry.name in entries:
                    raise ValueError(f"Duplicate source entry: {entry.name}")
                content = entry.linkname
                stream = archive.extractfile(entry) if entry.isfile() else None
                if stream is not None:
                    with stream:
                        content = sha256(stream.read()).hexdigest()
                entries[entry.name] = (entry.type.decode("ascii"), entry.mode, content)
    except (OSError, EOFError, tarfile.TarError):
        return ""
    return sha256(
        json.dumps(entries, sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()


def fetch(name: str, spec: Input) -> None:
    if Path(name).name != name or name in (".", ".."):
        raise ValueError(f"Invalid input name: {name}")
    format = spec.get("format")
    fetch_verified(
        CACHE / name,
        spec["url"],
        spec["sha256"],
        checksum=gitiles_tree_digest if format == "gitiles-tree" else sha256_file,
        transform=b64decode if format == "gitiles-text" else None,
    )


def fetch_all(lock: Lock, *, include_verification: bool = False) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    # Limit concurrent Gitiles requests, especially framework resources and stubs.
    with ThreadPoolExecutor(max_workers=2) as source_pool:
        with ThreadPoolExecutor(max_workers=6) as binary_pool:
            downloads = [
                (source_pool if "format" in spec else binary_pool).submit(
                    fetch, name, spec
                )
                for name, spec in selected_files(lock).items()
                if include_verification or spec["role"] != "verification"
            ]
            for download in downloads:
                download.result()


if __name__ == "__main__":
    lock = read_lock()
    if HOST_TRIPLET in WINDOWS_HOSTS:
        for name, spec in selected_files(lock).items():
            if spec["role"] in ("windows-jna", "jdk", "verification"):
                fetch(name, spec)
    else:
        fetch_all(lock, include_verification=True)
