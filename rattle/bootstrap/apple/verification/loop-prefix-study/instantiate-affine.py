# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Write a private certificate instance for an eligible numeric MIR candidate.

This is untrusted proof search: the caller must check whole-MIR equality and
the exact assembled object against the generated certificate. No source text
or heuristic recognition alone can accept an export.
"""
import json
from pathlib import Path
import re
import struct
import sys


def main(module, work):
    study = Path(__file__).resolve().parent
    text = Path(module).read_text()
    lines = [line for line in text.splitlines() if line.startswith("mir = ")]
    if len(lines) != 1:
        return 1
    mir = lines[0]

    def unique(pattern):
        found = re.findall(pattern, mir)
        if len(found) != 1:
            raise ValueError("not a unique numeric candidate")
        return int(found[0])

    try:
        entry_id = unique(r"^mir = \(\(114 ∷ 97 ∷ 119 ∷ 95 ∷ 108 ∷ 111 ∷ 111 ∷ 112 ∷ \[\], (\d+)\) ∷ \[\], ")
        prefix = f"RattleReference.Encoding.BuiltIn.of_code {entry_id} record "
        if mir.count(prefix) != 1:
            return 1
        start = mir.index(prefix) + len(prefix)
        if mir[start] != "{":
            return 1
        nesting = 0
        for end in range(start, len(mir)):
            if mir[end] == "{":
                nesting += 1
            elif mir[end] == "}":
                nesting -= 1
                if nesting == 0:
                    break
        else:
            return 1
        tail = mir[end+1:]
        if not tail.startswith(" ∷ ") or not tail.endswith(")"):
            return 1
        tail = tail[3:-1]
        mir = mir[start:end+1]
        def constant(local):
            return unique(
                rf"RattleLanguage\.Syntax\.assign {local} "
                r"\(RattleLanguage\.Syntax\.operand \(RattleLanguage\.Syntax\.constant "
                r"\(RattleLanguage\.Syntax\.int RattleLanguage\.Syntax\.u32\) (\d+)\)\)"
            )
        limit, increment, stride = (constant(local) for local in (13, 18, 29))
        if not (0 < limit < 2**32 and 0 < stride < 2**32
                and 0 <= increment < 2**32 and limit % stride == 0
                and limit + stride < 2**32):
            return 1
        iterations = limit // stride
        delta = iterations * increment
        if not (0 < iterations <= 65535 and 0 <= delta <= 4095):
            return 1 # single unsigned ADD-immediate and bounded proof-search study
    except ValueError:
        return 1

    work = Path(work).resolve()
    dest = work / "affine-study"
    (dest / "src").mkdir(parents=True)
    config = json.loads((study / "antt-project.json").read_text())
    config["mounts"] = {k: str((study / v).resolve()) for k, v in config["mounts"].items()}
    (dest / "antt-project.json").write_text(json.dumps(config))
    (dest / "src/Lib.antt").write_text("pub mod Mir1000\npub mod ObjectAffineParam\npub mod ProgramDefinitions\n")

    template = (study / "src/Mir1000.antt").read_text()
    for name, value in (("entry_id", entry_id), ("limit", limit), ("increment", increment),
                        ("stride", stride), ("iterations", iterations), ("delta", delta)):
        template, count = re.subn(rf"^{name} = \d+$", f"{name} = {value}", template, flags=re.M)
        if count != 1:
            raise ValueError(f"missing unique certificate parameter {name}")
    (dest / "src/Mir1000.antt").write_text(template)
    (dest / "src/ObjectAffineParam.antt").write_bytes(
        (study / "src/ObjectAffineParam.antt").read_bytes()
    )
    # Preserve the complete lowered definition tail, rather than assuming
    # it is empty or stable between core revisions. The entry function is
    # replaced only by the independent recurrence template. Every proof,
    # including lookup, context, full MIR evaluation and final artifact
    # equality, is checked against the resulting actual full program.
    defs = (study / "src/ProgramDefinitions.antt").read_text()
    header = defs.split("definitions = ", 1)[0]
    (dest / "src/ProgramDefinitions.antt").write_text(header + "definitions = " + tail + "\n")
    build_config = work / "antt-project.json"
    config = json.loads(build_config.read_text())
    config["mounts"]["LoopPrefixStudy"] = "affine-study"
    build_config.write_text(json.dumps(config))
    machine = struct.pack("<II", 0x11000000 + delta * 1024, 0xD65F03C0)
    print(",".join(map(str, machine)))
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
