# harness/perf_baseline.py - Dragology perf baseline runner
# Usage:
#   python harness/perf_baseline.py
#   python harness/perf_baseline.py --scenario reorderable_list_example
#   python harness/perf_baseline.py --output harness/perf_baselines/my.json
#   python harness/perf_baseline.py --compare before.json after.json
import argparse, json, os, subprocess, sys
from datetime import datetime, timezone
from pathlib import Path

GODOT = os.environ.get("GODOT_PATH", r"C:\Program Files\Godot\Godot.exe")
OUT_DIR = Path("harness/perf_baselines")
ERR_MARK = ("SCRIPT ERROR:", "Parse Error:", "SHADER ERROR:")
ERR_WHITELIST = (
    "RID allocations of type",
    "resources still in use at exit",
    "Pages in use exist at exit",
    "RID of type",
    "ObjectDB instances leaked at exit",
)


def run_godot_single(scenario: str | None, output: str | None, timeout: int = 300) -> dict:
    cmd = [GODOT, "--headless", "--disable-vsync", "--path", ".", "-s", "res://tests/perf/perf_runner.gd", "--"]
    if scenario:
        cmd.append(f"--scenario={scenario}")
    else:
        cmd.append("--all")
    if output:
        cmd.append(f"--output={output}")
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    combined = p.stdout + p.stderr
    bad = [l for l in combined.splitlines() if any(m in l for m in ERR_MARK) and not any(w in l for w in ERR_WHITELIST)]
    if bad:
        print(f"FAIL: perf runner had {len(bad)} error line(s)")
        for l in bad[:10]:
            print("  " + l)
        sys.exit(1)
    if p.returncode != 0:
        print(f"FAIL: perf runner exited with code {p.returncode}")
        print(combined[-2000:])
        sys.exit(p.returncode)
    begin = "PERF_JSON_BEGIN"
    end = "PERF_JSON_END"
    if begin not in combined or end not in combined:
        print("FAIL: PERF_JSON markers missing")
        print(combined[-2000:])
        sys.exit(1)
    payload = combined.split(begin, 1)[1].split(end, 1)[0].strip()
    return json.loads(payload)


def run_godot(scenario: str | None, output: str | None, timeout: int = 300) -> dict:
    if scenario:
        return run_godot_single(scenario, output, timeout=timeout)
    # Run each scenario in a fresh Godot process to avoid cross-scenario accumulation.
    scenario_names = [
        "reorderable_list_example",
        "timeline_example",
        "embedding_showcase_example",
        "card_hand_manager_example",
        "card_piles_example",
        "lists_in_lists_example",
        "nodes_and_noodles_example",
        "tactile_tessellations_example",
        "perf_stress_example",
    ]
    all_results = []
    machine = None
    timestamp = None
    for name in scenario_names:
        print(f"PERF: running {name} (separate process)...")
        rep = run_godot_single(name, None, timeout=timeout)
        if machine is None:
            machine = rep.get("machine")
            timestamp = rep.get("timestamp")
        for s in rep.get("scenarios", []):
            all_results.append(s)
    report = {
        "schema": "dragology.perf.v1",
        "timestamp": timestamp or datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "machine": machine or {},
        "scenarios": all_results,
    }
    return report


def save_report(report: dict, output: str | None) -> Path:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    if output:
        path = Path(output)
    else:
        ts = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        path = OUT_DIR / f"perf-{ts}.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    return path


def print_summary(report: dict) -> None:
    scenarios = report.get("scenarios", [])
    print(f"PERF: {len(scenarios)} scenario(s)")
    for s in scenarios:
        ok = s.get("ok")
        name = s.get("name")
        if not ok:
            print(f"  FAIL {name}: {s.get('error')}")
            continue
        print(f"  {name}: init={s.get('init_ms', 0):.2f}ms avg={s.get('avg_frame_ms', 0):.3f}ms p95={s.get('p95_frame_ms', 0):.3f}ms max={s.get('max_frame_ms', 0):.3f}ms nodes={s.get('node_count')}")


def compare_reports(before_path: str, after_path: str) -> int:
    before = json.loads(Path(before_path).read_text(encoding="utf-8"))
    after = json.loads(Path(after_path).read_text(encoding="utf-8"))
    bmap = {s["name"]: s for s in before.get("scenarios", []) if s.get("ok")}
    amap = {s["name"]: s for s in after.get("scenarios", []) if s.get("ok")}
    names = sorted(set(bmap) | set(amap))
    print("PERF COMPARE")
    print(f"  before: {before_path}")
    print(f"  after:  {after_path}")
    for n in names:
        b = bmap.get(n)
        a = amap.get(n)
        if not b or not a:
            print(f"  {n}: missing in {'before' if not b else 'after'}")
            continue
        for k in ["init_ms", "avg_frame_ms", "p95_frame_ms", "max_frame_ms"]:
            bv = float(b.get(k, 0.0))
            av = float(a.get(k, 0.0))
            delta = av - bv
            pct = (delta / bv * 100.0) if bv else 0.0
            print(f"  {n}.{k}: {bv:.3f} -> {av:.3f} ({delta:+.3f}, {pct:+.2f}%)")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--scenario", default=None)
    ap.add_argument("--output", default=None)
    ap.add_argument("--compare", nargs=2, metavar=("BEFORE", "AFTER"))
    ap.add_argument("--timeout", type=int, default=300)
    args = ap.parse_args()

    if args.compare:
        return compare_reports(args.compare[0], args.compare[1])

    report = run_godot(args.scenario, args.output, timeout=args.timeout)
    out = save_report(report, args.output)
    print_summary(report)
    print(f"PERF: wrote {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
