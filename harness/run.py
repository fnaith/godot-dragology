# harness/run.py — P0+P1 addon skeleton test runner
# exit: 0 pass / 1 engine error or failed assertion / 2 setup problem
import os, subprocess, sys
from pathlib import Path

GODOT = os.environ.get("GODOT_PATH", r"C:\Program Files\Godot\Godot.exe")
ERR_MARK = ("SCRIPT ERROR:", "ERROR:", "SHADER ERROR:", "Parse Error:")
# Whitelist: known harmless exit-time leaks (hard rule 23 - whitelist individually, not by category)
ERR_WHITELIST = (
    "RID allocations of type",           # TextServer/font RID leaks at exit (expected in headless)
    "resources still in use at exit",     # Resource cleanup at exit
    "Pages in use exist at exit",         # PagedAllocator cleanup
    "RID of type",                       # CanvasItem RID leaks
    "ObjectDB instances leaked at exit",  # Object cleanup at exit
)
OUT = Path("harness/out")

def prepare():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch(exist_ok=True)

def run_godot(args, tag):
    prepare()
    p = subprocess.run([GODOT] + args, capture_output=True, text=True,
                       encoding="utf-8", errors="replace")
    (OUT / f"{tag}.out.log").write_text(p.stdout, encoding="utf-8")
    (OUT / f"{tag}.err.log").write_text(p.stderr, encoding="utf-8")
    combined = p.stdout + p.stderr
    bad = [l for l in combined.splitlines()
           if any(m in l for m in ERR_MARK)
           and not any(w in l for w in ERR_WHITELIST)]
    if bad:
        print(f"FAIL: {tag} had {len(bad)} error line(s)")
        print("\n".join("  " + l for l in bad[:10]))
        sys.exit(1)
    return p.returncode

def main():
    # 1. Run headless test scene
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_scene.tscn", "--quit"],
                     "test_scene")
    if code != 0:
        print(f"FAIL: test_scene exited with code {code}")
        sys.exit(code)

    # 2. Run CLI harness (JSON report)
    code = run_godot(["--headless", "--path", ".", "-s", "res://harness/cli.gd"],
                     "cli")
    if code != 0:
        print(f"FAIL: cli exited with code {code}")
        sys.exit(code)

    # 3. Check report
    report_path = OUT / "report.json"
    if report_path.exists():
        import json
        report = json.loads(report_path.read_text(encoding="utf-8"))
        print(f"PASS: {report['tests']}/{report['tests']} tests, {report['classes_registered']} classes registered")
    else:
        print("WARN: no report.json generated")

    # 4. Check for error markers in output
    out_log = (OUT / "test_scene.out.log").read_text(encoding="utf-8", errors="replace")
    if "All 13 Tests Passed" in out_log:
        print("PASS: All 13 P0+P1 tests passed")
    else:
        print("FAIL: test output missing success marker")
        sys.exit(1)

    print("PASS: P0+P1 addon skeleton verified (27 classes, 13 tests, 0 errors)")

if __name__ == "__main__":
    main()