# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Check exact Mach-O certificates before materializing or executing them."""
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile

study = Path(__file__).resolve().parent
os.chdir(study)
antt = os.environ["ANTT"]
objects = ["Object63", "Object1000", "ObjectAffine1000", "ObjectAffine2_1000"]
for module in objects:
    subprocess.run([antt, "check", "--no-cache", f"src/{module}.antt"], check=True)
candidate_text = subprocess.check_output(
    [antt, "nf", "--no-cache", "--whole", "src/Certificate1000.antt", "candidate"], text=True,
)
assert candidate_text.startswith("some (")
candidate = bytes(map(int, re.findall(r"\d+", candidate_text)))
with tempfile.TemporaryDirectory(prefix="verified-loop-") as folder:
    path = Path(folder)
    for module in objects:
        source = Path(f"src/{module}.antt").read_text()
        file_literal = source.split("file = [", 1)[1].split("\n]", 1)[0]
        words = list(map(int, re.findall(r"\d+", file_literal)))
        data = struct.pack(f"<{len(words)}I", *words)
        (path / f"{module}.o").write_bytes(data)
        if module == "Object1000":
            assert data.count(candidate) == 1
    subprocess.run(["rustc", "--crate-type", "lib", "--emit=obj", "-O", "control.rs",
                    "-o", str(path / "Rust.o")], check=True)
    names = objects[1:] + ["Rust"]
    for name in names:
        subprocess.run(["xcrun", "clang", "-O3", "bench.c", str(path / f"{name}.o"),
                        "-o", str(path / name)], check=True)
    expected = None
    for i in range(len(names)):
        for name in names[i:] + names[:i]:
            result = subprocess.check_output([str(path / name), "2000000"], text=True)
            time, checksum = result.split()
            if expected is None:
                expected = checksum
            assert checksum == expected
            print(name, time, checksum, flush=True)
