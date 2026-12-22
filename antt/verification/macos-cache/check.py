"""Exercise real cache receipts using signed copies and a differently signed binary.

Run: python3 antt/verification/macos-cache/check.py PATH_TO_ANTT
Requires native Apple Silicon macOS, codesign, and the checked-in incr fixture.
No cache is used outside the temporary directory. This is a bounded integration
check, not a proof of XNU's code-signing or hash implementation.
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
BIN = Path(sys.argv[1]).resolve()
assert sys.platform == "darwin" and os.uname().machine == "arm64"


def run(binary, fixture, cache):
    start = time.monotonic()
    report = subprocess.run(
        [binary, "report", "src/Top.antt"], cwd=fixture,
        env={**os.environ, "ANTT_CACHE_DIR": str(cache)},
        check=True, capture_output=True,
    )
    return json.loads(report.stdout), time.monotonic() - start


with tempfile.TemporaryDirectory(prefix="antt-macos-cache-") as directory:
    room = Path(directory)
    fixture = room / "fixture"
    shutil.copytree(ROOT / "fixtures/surface/libraries/incr", fixture)
    cache = room / "cache"
    cache.mkdir()
    copy = room / "copy"
    different = room / "different"
    shutil.copy2(BIN, copy)
    shutil.copy2(BIN, different)
    subprocess.run(["codesign", "--force", "--sign", "-", "--identifier",
                    "antt-macos-cache-negative-control", different], check=True)
    cold, cold_s = run(BIN, fixture, cache)
    warm, warm_s = run(copy, fixture, cache)
    first_id = cold["antt"]["kernel_build"]
    assert ".bid-" in first_id
    assert len(first_id.split(".bid-")[1]) == 40
    assert warm["antt"]["kernel_build"] == first_id
    artifacts = list(cache.rglob("*.oantt"))
    assert artifacts, "no real module cache was written"
    assert any(first_id.encode() in file.read_bytes()[:1024] for file in artifacts)
    assert any(m["origin"] == "loaded from the cache" for m in warm["modules"])
    changed, changed_s = run(different, fixture, cache)
    assert changed["antt"]["kernel_build"] != first_id
    assert all(m["origin"] != "loaded from the cache" for m in changed["modules"])

    assert any(changed["antt"]["kernel_build"].encode() in file.read_bytes()[:1024]
               for file in cache.rglob("*.oantt")), "old identity was not replaced"
    # The stale-proof negative control changes an indirectly read definition;
    # the proof above it must fail even with warm artifacts.
    defs = fixture / "src/Defs.antt"
    defs.write_text(defs.read_text().replace("double n = n + n", "double n = zero"))
    for fresh in (cache, room / "empty"):
        rejected = subprocess.run([different, "check", "src/Top.antt"],
                                  cwd=fixture, env={**os.environ, "ANTT_CACHE_DIR": str(fresh)},
                                  capture_output=True, text=True)
        assert rejected.returncode == 1 and "1 rejected" in rejected.stderr, (rejected.stdout, rejected.stderr)
    print(f"same copy identity: {first_id}")
    print(f"changed signature identity: {changed['antt']['kernel_build']}")
    print(f"cache artifacts: {len(artifacts)}; cold={cold_s:.3f}s warm={warm_s:.3f}s changed={changed_s:.3f}s")
    print("PASS: actual signed binary, copied binary, fresh identity and actual cache artifacts")
