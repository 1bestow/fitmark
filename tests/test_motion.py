"""动线分析核心逻辑的离线测试：不需要视频、不需要 mediapipe。"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from src.motion.analysis import SCORE_WEIGHTS, analyze_session, count_reps  # noqa: E402
from src.motion.geometry import (  # noqa: E402
    angle_deg,
    bar_point,
    bar_tilt_deg,
    mirror_symmetry,
    path_drift_ratio,
    phase_split,
    pixel_scale_cm,
    resample_path,
)


def _lm(x, y, z=0.0, vis=0.99):
    return {"x": x, "y": y, "z": z, "visibility": vis}


def _base_pose():
    return [_lm(0.5, 0.5) for _ in range(33)]


def make_frame(t, dx=0.0, dy=0.0, knee_bend=0.0, drop=0.0):
    """构造一帧深蹲姿态：dx/dy 让器械水平/竖直移动，drop 让髋膝下沉（制造屈膝）。"""
    lms = _base_pose()
    y = 0.5 + dy
    # 肩
    lms[11] = _lm(0.44, 0.34 + dy)
    lms[12] = _lm(0.56, 0.34 + dy)
    # 肘/腕（杠铃握在两腕之间）
    lms[13] = _lm(0.41 + dx, 0.42 + y * 0.1 + dy)
    lms[14] = _lm(0.59 + dx, 0.42 + y * 0.1 + dy)
    lms[15] = _lm(0.42 + dx, 0.44 + y * 0.1 + dy)
    lms[16] = _lm(0.58 + dx, 0.44 + y * 0.1 + dy)
    # 髋
    lms[23] = _lm(0.47, 0.55 + drop)
    lms[24] = _lm(0.53, 0.55 + drop)
    # 膝
    lms[25] = _lm(0.42, 0.64 + drop - knee_bend)
    lms[26] = _lm(0.58, 0.64 + drop - knee_bend)
    # 踝
    lms[27] = _lm(0.45, 0.78)
    lms[28] = _lm(0.55, 0.78)
    return {"t": t, "landmarks": lms}


def make_squat_series(reps=3, drift=0.0, fps=30.0):
    frames = []
    total = int(3.0 * fps)
    for i in range(total):
        t = i / fps
        phase = math.sin(2 * math.pi * reps * t / 3.0)
        frames.append(make_frame(t, dx=drift * math.sin(2 * math.pi * t / 3.0), dy=0.08 * phase))
    return frames


# ---------- geometry ----------


def test_angle_deg_right_and_straight():
    assert abs(angle_deg((0, 0), (1, 0), (1, 1)) - 90.0) < 1e-6
    assert abs(angle_deg((0, 0), (1, 0), (2, 0)) - 180.0) < 1e-6


def test_bar_point_barbell_is_wrist_midpoint():
    lms = _base_pose()
    lms[15] = _lm(0.4, 0.5)
    lms[16] = _lm(0.6, 0.5)
    x, y = bar_point(lms, "barbell")
    assert abs(x - 0.5) < 1e-9 and abs(y - 0.5) < 1e-9


def test_bar_tilt_detects_level_and_tilted():
    lms = _base_pose()
    lms[15] = _lm(0.4, 0.5)
    lms[16] = _lm(0.6, 0.5)
    assert bar_tilt_deg(lms) < 1e-6
    lms[16] = _lm(0.6, 0.6)
    assert bar_tilt_deg(lms) > 20


def test_path_drift_ratio_straight_vs_wobble():
    straight = np.column_stack([np.full(20, 0.5), np.linspace(0.2, 0.8, 20)])
    assert path_drift_ratio(straight) == 0.0
    wobble = np.column_stack([0.5 + 0.08 * np.sin(np.linspace(0, 6, 20)), np.linspace(0.2, 0.8, 20)])
    assert path_drift_ratio(wobble) > 0.01


def test_resample_path_keeps_endpoints():
    pts = np.column_stack([np.linspace(0, 1, 7), np.linspace(0, 2, 7)])
    out = resample_path(pts, 5)
    assert out.shape == (5, 2)
    assert np.allclose(out[0], pts[0]) and np.allclose(out[-1], pts[-1])


def test_pixel_scale_cm_uses_shoulder_width():
    lms = _base_pose()
    lms[11] = _lm(0.4, 0.3)
    lms[12] = _lm(0.6, 0.3)
    scale = pixel_scale_cm(lms, height_cm=180)
    assert abs(scale - (0.23 * 180 / 0.2)) < 1e-6


def test_mirror_symmetry_zero_for_symmetric():
    lms = _base_pose()
    lms[11] = _lm(0.4, 0.3)
    lms[12] = _lm(0.6, 0.3)
    lms[23] = _lm(0.45, 0.5)
    lms[24] = _lm(0.55, 0.5)
    lms[25] = _lm(0.4, 0.6)
    lms[26] = _lm(0.6, 0.6)
    lms[27] = _lm(0.42, 0.75)
    lms[28] = _lm(0.58, 0.75)
    assert mirror_symmetry(lms) < 1e-6
    lms[26] = _lm(0.62, 0.5)
    assert mirror_symmetry(lms) > 3


def test_phase_split_covers_whole_clip():
    ys = np.sin(np.linspace(0, 4 * np.pi, 60))
    parts = phase_split(ys, 30.0)
    assert set(parts) == {"down", "up"}
    assert parts["down"]["start"] == 0
    assert parts["up"]["end"] == len(ys) - 1
    assert parts["down"]["end"] == parts["up"]["start"]


# ---------- counting & analysis ----------


def test_count_reps_clean_sine():
    t = np.linspace(0, 8 * math.pi, 300)  # 4 个完整周期 → 底部互成一次
    ys = 0.5 + 0.1 * np.sin(t)
    assert count_reps(ys) == 3


def test_count_reps_flat_is_zero():
    assert count_reps(np.full(30, 0.5)) == 0


def test_analyze_needs_three_frames():
    try:
        analyze_session([make_frame(0), make_frame(0.1)])
    except ValueError as exc:
        assert "帧数不足" in str(exc)
    else:
        raise AssertionError("应拒绝少于 3 帧的输入")


def test_analyze_squat_reps_and_score_range():
    frames = make_squat_series(reps=4, drift=0.0)  # 4 个周期 → 3 次完整动作
    r = analyze_session(frames, exercise="squat")
    assert r["reps"] == 3
    assert 0 <= r["score"]["total"] <= 100
    assert set(r["score"]["parts"]) == set(SCORE_WEIGHTS)
    assert r["score"]["weights"] == SCORE_WEIGHTS
    assert r["rom_cm"] > 0
    assert isinstance(r["issues"], list)
    assert r["degraded"] is False


def test_analyze_flags_big_drift():
    frames = make_squat_series(reps=2, drift=0.07)
    r = analyze_session(frames, exercise="squat")
    assert r["drift_cm"] > 5
    assert any(i["code"] == "bar_drift" for i in r["issues"])
    assert all(i["cue"] for i in r["issues"])


def test_analyze_small_drift_not_flagged():
    frames = make_squat_series(reps=2, drift=0.001)
    r = analyze_session(frames, exercise="squat")
    assert not any(i["code"] == "bar_drift" for i in r["issues"])


if __name__ == "__main__":
    failed = 0
    for name, fn in sorted(globals().items()):
        if name.startswith("test_") and callable(fn):
            try:
                fn()
                print(f"PASS {name}")
            except Exception as exc:  # noqa: BLE001
                failed += 1
                print(f"FAIL {name}: {type(exc).__name__}: {exc}")
    print(f"\n{len([n for n in globals() if n.startswith('test_')]) - failed} passed, {failed} failed")
    raise SystemExit(1 if failed else 0)
