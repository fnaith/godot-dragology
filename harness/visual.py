# harness/visual.py — odiff-based visual regression for godot-dragology
# Usage: python harness/visual.py --name=test_scene --max-percent=0.1
# Compares harness/visual/current/<name>.png against harness/visual/baseline/<name>.png
import argparse, os, subprocess, sys
from pathlib import Path

OUT = Path("harness/visual")
BASELINE = OUT / "baseline"
CURRENT = OUT / "current"
DIFF = OUT / "diff"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", required=True, help="Screenshot name (without .png)")
    ap.add_argument("--max-percent", type=float, default=0.1, help="Max allowed diff percentage")
    args = ap.parse_args()

    baseline = BASELINE / f"{args.name}.png"
    current = CURRENT / f"{args.name}.png"
    diff = DIFF / f"{args.name}_diff.png"

    if not baseline.exists():
        print(f"WARN: no baseline for {args.name} — saving current as baseline")
        if current.exists():
            import shutil
            shutil.copy2(current, baseline)
            print(f"OK: baseline created at {baseline}")
        else:
            print(f"FAIL: no current screenshot at {current}")
            sys.exit(2)
        return

    if not current.exists():
        print(f"FAIL: no current screenshot at {current}")
        sys.exit(2)

    # Run odiff
    result = subprocess.run(
        ["odiff", str(baseline), str(current), str(diff)],
        capture_output=True, text=True, encoding="utf-8", errors="replace"
    )

    # odiff output: "X pixels (Y%) are different" or "Images are identical"
    output = result.stdout + result.stderr
    print(output.strip())

    # Parse diff percentage
    import re
    m = re.search(r"(\d+(?:\.\d+)?)\s*%", output)
    if m:
        pct = float(m.group(1))
        if pct <= args.max_percent:
            print(f"PASS: {args.name} diff {pct}% <= {args.max_percent}%")
            sys.exit(0)
        else:
            print(f"FAIL: {args.name} diff {pct}% > {args.max_percent}%")
            sys.exit(1)
    elif "identical" in output.lower() or result.returncode == 0:
        print(f"PASS: {args.name} identical")
        sys.exit(0)
    else:
        print(f"FAIL: odiff error (exit {result.returncode})")
        sys.exit(2)

if __name__ == "__main__":
    main()
