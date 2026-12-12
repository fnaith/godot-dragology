# harness/run.py — P0+P1 addon skeleton test runner
# exit: 0 pass / 1 engine error or failed assertion / 2 setup problem
import os, re, subprocess, sys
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

def run_godot(args, tag, timeout=180):
    prepare()
    try:
        p = subprocess.run([GODOT] + args, capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as e:
        out = (e.stdout or "") if isinstance(e.stdout, str) else (e.stdout or b"").decode("utf-8", "replace")
        err = (e.stderr or "") if isinstance(e.stderr, str) else (e.stderr or b"").decode("utf-8", "replace")
        (OUT / f"{tag}.out.log").write_text(out, encoding="utf-8")
        (OUT / f"{tag}.err.log").write_text(err, encoding="utf-8")
        print(f"FAIL: {tag} timed out after {timeout}s")
        sys.exit(1)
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
    # 1. Run P0+P1 test scene
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_scene.tscn", "--quit"],
                     "test_scene")
    if code != 0:
        print(f"FAIL: test_scene exited with code {code}")
        sys.exit(code)

    # 1b. Run DragController characterization tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_drag_controller.tscn"],
                     "test_drag_controller")
    if code != 0:
        print(f"FAIL: test_drag_controller exited with code {code}")
        sys.exit(code)

    # 1c. Run Control wrapper tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_control_wrapper.tscn"],
                     "test_control_wrapper")
    if code != 0:
        print(f"FAIL: test_control_wrapper exited with code {code}")
        sys.exit(code)

    # 1d. Run Control host tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_control_host.tscn"],
                     "test_control_host")
    if code != 0:
        print(f"FAIL: test_control_host exited with code {code}")
        sys.exit(code)

    # 1e. Run embedding smoke tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_embedding_smoke.tscn"],
                     "test_embedding_smoke")
    if code != 0:
        print(f"FAIL: test_embedding_smoke exited with code {code}")
        sys.exit(code)

    # 1f. Run embedding Camera2D tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_embedding_camera2d.tscn"],
                     "test_embedding_camera2d")
    if code != 0:
        print(f"FAIL: test_embedding_camera2d exited with code {code}")
        sys.exit(code)

    # 1g. Run embedding CanvasLayer tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_embedding_canvaslayer.tscn"],
                     "test_embedding_canvaslayer")
    if code != 0:
        print(f"FAIL: test_embedding_canvaslayer exited with code {code}")
        sys.exit(code)

    # 1h. Run embedding scaled control tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_embedding_scaled_control.tscn"],
                     "test_embedding_scaled_control")
    if code != 0:
        print(f"FAIL: test_embedding_scaled_control exited with code {code}")
        sys.exit(code)

    # 1i. Run embedding SubViewport tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_embedding_subviewport.tscn"],
                     "test_embedding_subviewport")
    if code != 0:
        print(f"FAIL: test_embedding_subviewport exited with code {code}")
        sys.exit(code)

    # 2. Run optimization tests (P4)
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_optimization.tscn", "--quit"],
                     "test_optimization")
    if code != 0:
        print(f"FAIL: test_optimization exited with code {code}")
        sys.exit(code)

    # 3. Run transform tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_transform.tscn", "--quit"],
                     "test_transform")
    if code != 0:
        print(f"FAIL: test_transform exited with code {code}")
        sys.exit(code)

    # 4. Run interpolation tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_interpolation.tscn", "--quit"],
                     "test_interpolation")
    if code != 0:
        print(f"FAIL: test_interpolation exited with code {code}")
        sys.exit(code)

    # 4b. Run paths tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_paths.tscn", "--quit"],
                     "test_paths")
    if code != 0:
        print(f"FAIL: test_paths exited with code {code}")
        sys.exit(code)

    # 4c. Run P2 tests (grabPos, lockPast)
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_p2.tscn", "--quit"],
                     "test_p2")
    if code != 0:
        print(f"FAIL: test_p2 exited with code {code}")
        sys.exit(code)

    # 4d. Run natural-neighbor tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_natural_neighbor.tscn", "--quit"],
                     "test_natural_neighbor")
    if code != 0:
        print(f"FAIL: test_natural_neighbor exited with code {code}")
        sys.exit(code)

    # 4e. Run bounds/layers tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_bounds_layers.tscn", "--quit"],
                     "test_bounds_layers")
    if code != 0:
        print(f"FAIL: test_bounds_layers exited with code {code}")
        sys.exit(code)

    # 4f. Run delaunay tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_delaunay.tscn", "--quit"],
                     "test_delaunay")
    if code != 0:
        print(f"FAIL: test_delaunay exited with code {code}")
        sys.exit(code)

    # 4g. Run user-ops tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_user_ops.tscn", "--quit"],
                     "test_user_ops")
    if code != 0:
        print(f"FAIL: test_user_ops exited with code {code}")
        sys.exit(code)

    # 4h. Run path-semantics tests (adapted from svgx/path.test.tsx)
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_path_semantics.tscn", "--quit"],
                     "test_path_semantics")
    if code != 0:
        print(f"FAIL: test_path_semantics exited with code {code}")
        sys.exit(code)

    # 5. Run examples loading tests (P5)
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_examples.tscn", "--quit"],
                     "test_examples")
    if code != 0:
        print(f"FAIL: test_examples exited with code {code}")
        sys.exit(code)

    # 5b. Run mini-games smoke tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_mini_games.tscn"],
                     "test_mini_games")
    if code != 0:
        print(f"FAIL: test_mini_games exited with code {code}")
        sys.exit(code)

    # 5c. Run chainNow (chained snap) tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_chain_now.tscn", "--quit"],
                      "test_chain_now")
    if code != 0:
        print(f"FAIL: test_chain_now exited with code {code}")
        sys.exit(code)

    # 5d. Run simple-triangle smooth interpolation tests
    code = run_godot(["--headless", "--path", ".", "--scene", "res://tests/test_simple_triangle_smooth.tscn", "--quit"],
                      "test_simple_triangle_smooth")
    if code != 0:
        print(f"FAIL: test_simple_triangle_smooth exited with code {code}")
        sys.exit(code)

    # 4. Run CLI harness (JSON report)
    code = run_godot(["--headless", "--path", ".", "-s", "res://harness/cli.gd"],
                     "cli")
    if code != 0:
        print(f"FAIL: cli exited with code {code}")
        sys.exit(code)

    # 5. Check report
    report_path = OUT / "report.json"
    if report_path.exists():
        import json
        report = json.loads(report_path.read_text(encoding="utf-8"))
        print(f"PASS: {report['tests']}/{report['tests']} tests, {report['classes_registered']} classes registered")
    else:
        print("WARN: no report.json generated")

    # 6. Check for error markers in output
    out_log = (OUT / "test_scene.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) (?:P0\+P1 )?Tests Passed|All (\d+) Tests Passed", out_log)
    if m:
        a = m.group(1) or m.group(3)
        b = m.group(2) or m.group(3)
        if a == b:
            print(f"PASS: All {a} P0+P1 tests passed")
        else:
            print(f"FAIL: P0+P1 tests {a}/{b}")
            sys.exit(1)
    else:
        print("FAIL: test output missing success marker")
        sys.exit(1)

    dc_log = (OUT / "test_drag_controller.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) DragController Characterization Tests Passed", dc_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} drag-controller characterization tests passed")
    else:
        print("FAIL: drag-controller characterization test output missing success marker or failures")
        sys.exit(1)

    cw_log = (OUT / "test_control_wrapper.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Control Wrapper Tests Passed", cw_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} control-wrapper tests passed")
    else:
        print("FAIL: control-wrapper test output missing success marker or failures")
        sys.exit(1)

    ch_log = (OUT / "test_control_host.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Control Host Tests Passed", ch_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} control-host tests passed")
    else:
        print("FAIL: control-host test output missing success marker or failures")
        sys.exit(1)

    es_log = (OUT / "test_embedding_smoke.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Embedding Smoke Tests Passed", es_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} embedding-smoke tests passed")
    else:
        print("FAIL: embedding-smoke test output missing success marker or failures")
        sys.exit(1)

    ec_log = (OUT / "test_embedding_camera2d.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Embedding Camera2D Tests Passed", ec_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} embedding-camera2d tests passed")
    else:
        print("FAIL: embedding-camera2d test output missing success marker or failures")
        sys.exit(1)

    ecl_log = (OUT / "test_embedding_canvaslayer.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Embedding CanvasLayer Tests Passed", ecl_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} embedding-canvaslayer tests passed")
    else:
        print("FAIL: embedding-canvaslayer test output missing success marker or failures")
        sys.exit(1)

    esc_log = (OUT / "test_embedding_scaled_control.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Embedding Scaled Control Tests Passed", esc_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} embedding-scaled-control tests passed")
    else:
        print("FAIL: embedding-scaled-control test output missing success marker or failures")
        sys.exit(1)

    esv_log = (OUT / "test_embedding_subviewport.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Embedding SubViewport Tests Passed", esv_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} embedding-subviewport tests passed")
    else:
        print("FAIL: embedding-subviewport test output missing success marker or failures")
        sys.exit(1)

    opt_log = (OUT / "test_optimization.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Optimization Tests Passed", opt_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} optimization tests passed")
    else:
        print("FAIL: optimization test output missing success marker")
        sys.exit(1)

    tf_log = (OUT / "test_transform.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Transform Tests Passed", tf_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} transform tests passed")
    else:
        print("FAIL: transform test output missing success marker")
        sys.exit(1)

    ex_log = (OUT / "test_examples.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Examples Loaded", ex_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} examples loaded")
    else:
        print("FAIL: examples test output missing success marker or failures")
        sys.exit(1)

    mg_log = (OUT / "test_mini_games.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Mini Games Smoke Tests Passed", mg_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} mini-games smoke tests passed")
    else:
        print("FAIL: mini-games smoke test output missing success marker or failures")
        sys.exit(1)

    ip_log = (OUT / "test_interpolation.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Interpolation Tests Passed", ip_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} interpolation tests passed")
    else:
        print("FAIL: interpolation test output missing success marker")
        sys.exit(1)

    pa_log = (OUT / "test_paths.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Paths Tests Passed", pa_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} paths tests passed")
    else:
        print("FAIL: paths test output missing success marker")
        sys.exit(1)

    p2_log = (OUT / "test_p2.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) P2 Tests Passed", p2_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} P2 tests passed")
    else:
        print("FAIL: p2 test output missing success marker or failures")
        sys.exit(1)

    nn_log = (OUT / "test_natural_neighbor.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Natural Neighbor Tests Passed", nn_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} natural-neighbor tests passed")
    else:
        print("FAIL: natural-neighbor test output missing success marker or failures")
        sys.exit(1)

    bl_log = (OUT / "test_bounds_layers.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Bounds/Layers Tests Passed", bl_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} bounds/layers tests passed")
    else:
        print("FAIL: bounds/layers test output missing success marker or failures")
        sys.exit(1)

    de_log = (OUT / "test_delaunay.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Delaunay Tests Passed", de_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} delaunay tests passed")
    else:
        print("FAIL: delaunay test output missing success marker or failures")
        sys.exit(1)

    uo_log = (OUT / "test_user_ops.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) UserOps Tests Passed", uo_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} user-ops tests passed")
    else:
        print("FAIL: user-ops test output missing success marker or failures")
        sys.exit(1)

    ps_log = (OUT / "test_path_semantics.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) Path Semantics Tests Passed", ps_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} path-semantics tests passed")
    else:
        print("FAIL: path-semantics test output missing success marker or failures")
        sys.exit(1)

    cn_log = (OUT / "test_chain_now.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) ChainNow Tests Passed", cn_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} chain-now tests passed")
    else:
        print("FAIL: chain-now test output missing success marker or failures")
        sys.exit(1)

    sts_log = (OUT / "test_simple_triangle_smooth.out.log").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(\d+)/(\d+) SimpleTriangle Four Modes Tests Passed", sts_log)
    if m and m.group(1) == m.group(2):
        print(f"PASS: All {m.group(1)} simple-triangle four-modes tests passed")
    else:
        print("FAIL: simple-triangle smooth test output missing success marker or failures")
        sys.exit(1)

    print("PASS: All tests verified (P0+P1 + drag-controller + control-wrapper + control-host + embedding-smoke + embedding-camera2d + embedding-canvaslayer + embedding-scaled-control + embedding-subviewport + P4 optimization + transform + interpolation + paths + P2 + natural-neighbor + bounds/layers + delaunay + user-ops + path-semantics + P5 examples + mini-games + chain-now + simple-triangle-smooth)")

if __name__ == "__main__":
    main()
