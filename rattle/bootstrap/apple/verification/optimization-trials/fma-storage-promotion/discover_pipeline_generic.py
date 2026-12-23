#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Extend a fresh generic source promotion certificate with checked pass plans.

This only generates a separate project. The caller must check the complete
actual source identity and program composition bridge cold before using it.
On generator failure, remove no original modules: the primary promotion
candidate remains untouched and can be verified as a fallback.
"""
from pathlib import Path
import argparse,json,shutil,subprocess,sys

HERE=Path(__file__).resolve().parent

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("candidate",type=Path)
    ap.add_argument("output",type=Path)
    ap.add_argument("--scalar",action="store_true",help="also propagate guarded strict scalar floating operations")
    ap.add_argument("--all-scalar-ops",action="store_true",help="extend proved propagation to integer arithmetic and typed casts")
    ap.add_argument("--constant-ops",action="store_true",help="also fold stable integral immediate operands and sweep proved pure literal homes")
    ap.add_argument("--control-facts",action="store_true",help="intersect stable source facts at control joins and preserve exact exit witnesses")
    args=ap.parse_args()
    if args.control_facts and not args.constant_ops:ap.error("--control-facts requires --constant-ops")
    if args.constant_ops and not args.all_scalar_ops:ap.error("--constant-ops requires --all-scalar-ops")
    primary=args.candidate.resolve();out=args.output.resolve()
    if out.exists():raise SystemExit("output must be fresh")
    if json.loads((primary/"receipt.json").read_text()).get("status")!="candidate":
        raise SystemExit("primary candidate was not selected")
    shutil.copytree(primary,out)
    src=out/"src"
    helpers=HERE/"src/PropagationHelpers.antt"
    shutil.copyfile(helpers,src/"PropagationHelpers.antt")
    modules={"discover_join_generic.py":"Joined",
        ("discover_control_propagation_generic.py" if args.control_facts else ("discover_scalar_propagation_generic.py" if args.all_scalar_ops or args.scalar else "discover_propagation_generic.py")):"Propagated",
        "discover_sweep_generic.py":"Swept",
        "discover_compact_layout_generic.py":"CompactLayout",
        "discover_compact_generic.py":"Compact"}
    try:
        with (src/"Lib.antt").open("a") as f:f.write("pub mod PropagationHelpers\n")
        for script,module in modules.items():
            extra=["--all-scalar-ops"] if args.all_scalar_ops and script=="discover_scalar_propagation_generic.py" else []
            if args.constant_ops and script in ("discover_scalar_propagation_generic.py","discover_sweep_generic.py"):extra.append("--constant-ops")
            run=subprocess.run([sys.executable,str(HERE/script),str(out),*extra],capture_output=True,text=True)
            (out/(script+".log")).write_text(run.stdout+run.stderr)
            if run.returncode:raise ValueError(f"{script} failed; see stage log")
            with (src/"Lib.antt").open("a") as f:f.write(f"pub mod {module}\n")
        stages={name:json.loads((out/(name+"-receipt.json")).read_text())
                for name in ("join","propagation","sweep","compact")}
        report={"status":"candidate","scalar":args.scalar or args.all_scalar_ops,"all_scalar_ops":args.all_scalar_ops,"constant_ops":args.constant_ops,"control_facts":args.control_facts,"stages":stages}
    except (ValueError, OSError, KeyError) as error:
        report={"status":"refused","reason":str(error)}
        # Prevent accidental use of an incomplete pipeline.
        (out/"antt-project.json").unlink(missing_ok=True)
    (out/"pipeline-receipt.json").write_text(json.dumps(report,indent=2)+"\n")
    print(report["status"],"full pipeline")
    return 0

if __name__=="__main__":raise SystemExit(main())
