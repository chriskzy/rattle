"""Measure current Apple ARM64 backend proof cache use in a fresh scratch cache.

Pass the exact signed, cache-enabled AnTT executable built from this tree.
The first check is deliberately --no-cache; a separate disposable cache then
records a fill and two warm checks. No shared/persistent user cache is altered.
"""
from pathlib import Path
import json
import os
import subprocess
import sys
import tempfile
import time

root = Path(__file__).resolve().parents[3]
checker = Path(sys.argv[1]).resolve()
proof = root / "rattle/bootstrap/arm64/proof/src/Entering.antt"
args = [str(checker), "check", "--step-limit", "400000000000",
        "--memory-limit", "256GiB", str(proof)]
with tempfile.TemporaryDirectory(prefix="antt-mac-backend-cache-") as temp:
    cache = Path(temp) / "cache"
    cache.mkdir()
    environment = {**os.environ, "ANTT_CACHE_DIR": str(cache)}
    results = {}
    for mode in ("cold-no-cache", "cache-fill", "cache-warm", "cache-warm-repeat"):
        command = args.copy()
        if mode == "cold-no-cache":
            command.insert(2, "--no-cache")
        start = time.monotonic()
        run = subprocess.run(command, cwd=root / "rattle", env=environment,
                             capture_output=True, text=True)
        elapsed = time.monotonic() - start
        receipt = run.stdout + run.stderr
        assert run.returncode == 0, (mode, receipt[-2000:])
        assert "64 declaration(s) admitted, 0 rejected, 0 with holes" in receipt, (mode, receipt[-2000:])
        if mode != "cold-no-cache":
            assert any(cache.rglob("*.oantt")), "cache-enabled run wrote no artifacts"
        results[mode] = {"seconds": elapsed, "admitted": 64, "rejected": 0, "holes": 0}
    print(json.dumps(results, indent=2))
