"""把逐帧几何量收敛成一次分析的结论：次数、行程、漂移、节奏、对称性、评分与纠正。"""

from __future__ import annotations

import numpy as np

from .geometry import (
    bar_point,
    bar_tilt_deg,
    joint_angles,
    mirror_symmetry,
    path_drift_ratio,
    pixel_scale_cm,
)

SCORE_WEIGHTS = {"stability": 40, "angles": 30, "tempo": 20, "symmetry": 10}

# 各动作的「底部关节角」参考区间（度）。缺省按深蹲的膝关节来判。
TARGET_ANGLES = {
    "squat": {"knee": (80, 110), "hip": (55, 110)},
    "deadlift": {"hip": (60, 110), "knee": (110, 160)},
    "press": {"elbow": (150, 180)},
    "row": {"elbow": (40, 90)},
}


def _smooth(y, k: int = 5):
    """滑动平均。两端用边缘值填充，避免零填充在首尾造出假的极值。"""
    if y.size < k:
        return y
    kernel = np.ones(k) / k
    pad = k // 2
    yp = np.pad(y, pad, mode="edge")
    return np.convolve(yp, kernel, mode="valid")


def count_reps(ys, amp_ratio: float = 0.15, min_frames: int = 4) -> int:
    """按负载点竖直轨迹数次数：相邻极值差超过振幅阈值才算一个完整行程。"""
    y = _smooth(np.asarray(ys, dtype=float))
    if y.size < min_frames:
        return 0
    amp = y.max() - y.min()
    if amp < 1e-6:
        return 0
    threshold = amp * amp_ratio
    # 找局部极值：y 最大 = 最低点（底部），最小 = 顶点
    extrema = []
    for i in range(1, len(y) - 1):
        if y[i] >= y[i - 1] and y[i] >= y[i + 1]:
            extrema.append((i, "bottom"))
        elif y[i] <= y[i - 1] and y[i] <= y[i + 1]:
            extrema.append((i, "top"))
    # 相邻同类极值合并，只保留交替序列
    merged = []
    for i, kind in extrema:
        if merged and merged[-1][1] == kind:
            # 同一类相邻：保留更极端的
            prev_i = merged[-1][0]
            if kind == "bottom" and y[i] > y[prev_i]:
                merged[-1] = (i, kind)
            elif kind == "top" and y[i] < y[prev_i]:
                merged[-1] = (i, kind)
            continue
        merged.append((i, kind))
    # 以「bottom → top → bottom」计一次；两个底部之间必须有足够的上下行程
    bottoms = [i for i, k in merged if k == "bottom"]
    reps = 0
    for a, b in zip(bottoms, bottoms[1:]):
        between = [i for i, k in merged if k == "top" and a < i < b]
        if not between:
            continue
        if y[a] - float(np.min(y[a : b + 1])) < threshold:
            continue
        reps += 1
    # 首尾不完整的行程不算
    return int(reps)


def _piecewise(value: float, points) -> float:
    """线性插值的分段评分：points = [(x, score), ...]，x 递增。"""
    xs = [p[0] for p in points]
    ss = [p[1] for p in points]
    if value <= xs[0]:
        return ss[0]
    if value >= xs[-1]:
        return ss[-1]
    for i in range(len(xs) - 1):
        if xs[i] <= value <= xs[i + 1]:
            t = (value - xs[i]) / (xs[i + 1] - xs[i])
            return ss[i] + (ss[i + 1] - ss[i]) * t
    return ss[-1]


def analyze_session(
    frames,
    exercise: str = "squat",
    fps: float = 30.0,
    height_cm: float = 175.0,
    bar_kind: str = "barbell",
) -> dict:
    """分析一次导入视频的动线。

    frames: [{"t": 秒, "landmarks": [33 个 {x,y,z,visibility}]}]
    返回可直接序列化为 JSON 的结论，字段与 docs/产品设计方案.md 8.11 对齐。
    """
    if len(frames) < 3:
        raise ValueError("帧数不足（至少需要 3 帧才可能看出一条轨迹）")

    bar_pts, tilts, angles, sym = [], [], [], []
    scale = float("nan")
    for f in frames:
        lms = f.get("landmarks") or []
        if len(lms) < 33:
            continue
        bar_pts.append(bar_point(lms, "barbell" if bar_kind == "barbell" else "dumbbell"))
        tilts.append(bar_tilt_deg(lms))
        angles.append(joint_angles(lms))
        s = mirror_symmetry(lms)
        if not np.isnan(s):
            sym.append(s)
        if np.isnan(scale):
            scale = pixel_scale_cm(lms, height_cm)

    if len(bar_pts) < 3:
        raise ValueError("有效帧不足：关键点缺失太多，无法建立器械轨迹")

    pts = np.asarray(bar_pts, dtype=float)
    if np.isnan(scale) or scale <= 0:
        scale = 1.0
        estimated_scale = True
    else:
        estimated_scale = False

    # 竖直行程与漂移
    travel_units = float(pts[:, 1].max() - pts[:, 1].min())
    travel_cm = float(travel_units * scale)
    mid_x = float(np.median(pts[:, 0]))
    drift_units = float(np.max(np.abs(pts[:, 0] - mid_x)))
    drift_cm = round(drift_units * scale, 1)
    drift_ratio = path_drift_ratio(pts)

    # 次数与节奏
    reps = count_reps(pts[:, 1])
    y = np.asarray(pts[:, 1], dtype=float)
    bottoms = [
        i for i in range(1, len(y) - 1) if y[i] >= y[i - 1] and y[i] >= y[i + 1]
    ]
    durations = [
        (b - a) / fps for a, b in zip(bottoms, bottoms[1:]) if b > a
    ]
    mean_sec = float(np.mean(durations)) if durations else 0.0
    cv = float(np.std(durations) / np.mean(durations)) if durations and np.mean(durations) > 0 else 1.0

    # 底部关节角（取 y 最大的一帧）
    bottom_idx = int(np.argmax(y))
    ja = angles[bottom_idx] if angles else {}
    knee = ja.get("knee_l", float("nan"))
    hip = ja.get("hip_l", float("nan"))

    symmetry_deg = float(np.mean(sym)) if sym else float("nan")
    tilt = float(np.max(np.abs(tilts))) if tilts else 0.0
    # 杠铃杆倾斜：以 0° 为基准，取与 90° 的最小偏差
    tilt_deg = float(min(abs(tilt), abs(180 - tilt))) if tilt > 0 else 0.0

    # 分项评分
    stability = _piecewise(drift_ratio, [(0.03, 1.0), (0.06, 0.9), (0.10, 0.75), (0.18, 0.55), (0.30, 0.3), (0.45, 0.1)])
    target = TARGET_ANGLES.get(exercise, TARGET_ANGLES["squat"])
    angle_parts = []
    for key, (lo, hi) in target.items():
        val = ja.get(f"{key}_l", float("nan"))
        if val is None or np.isnan(val):
            continue
        if lo <= val <= hi:
            angle_parts.append(1.0)
        else:
            dist = lo - val if val < lo else val - hi
            angle_parts.append(max(0.0, 1.0 - dist / 45.0))
    angle_score = float(np.mean(angle_parts)) if angle_parts else 0.6

    tempo = _piecewise(cv, [(0.05, 1.0), (0.15, 0.9), (0.30, 0.75), (0.50, 0.55), (0.80, 0.3)])
    symmetry = 1.0 if np.isnan(symmetry_deg) else _piecewise(symmetry_deg, [(1, 1.0), (4, 0.9), (8, 0.7), (15, 0.45), (25, 0.2)])

    parts = {
        "stability": round(stability, 2),
        "angles": round(angle_score, 2),
        "tempo": round(tempo, 2),
        "symmetry": round(symmetry, 2),
    }
    total = round(sum(parts[k] * w for k, w in SCORE_WEIGHTS.items()))

    # 扣分项：每条都要能落到帧与一句可执行的纠正
    issues = []

    def add(code, text, cue, frame=None):
        issues.append({"code": code, "text": text, "cue": cue, "frame": frame})

    if drift_cm > 5:
        add(
            "bar_drift",
            f"轨迹前后漂移 {drift_cm} cm（建议 ≤5 cm）",
            "下放时让杆保持在足中线上方，起杠前先确认重心",
            bottom_idx,
        )
    if not np.isnan(knee) and not (target.get("knee", (0, 999))[0] <= knee <= target.get("knee", (0, 999))[1]):
        lo, hi = target.get("knee", (80, 110))
        add(
            "knee_angle",
            f"底部膝关节 {knee:.0f}°，参考区间 {lo:.0f}–{hi:.0f}°",
            "深度不够就再降一点；过深且腰先塌，就停在这个深度",
            bottom_idx,
        )
    if not np.isnan(symmetry_deg) and symmetry_deg > 6:
        add("asymmetry", f"左右关节角平均相差 {symmetry_deg:.1f}°", "把重心多放一点在较弱那侧，注意别用代偿借力", bottom_idx)
    if tilt_deg > 8:
        add("bar_tilt", f"杠铃杆倾斜约 {tilt_deg:.0f}°", "两侧同高起杠，握距对称，别一侧先发力", bottom_idx)
    if reps == 0:
        add("no_rep", "没有识别到完整的一次动作", "确认整段动作都在画面内，且镜头没有大幅移动", None)

    return {
        "exercise": exercise,
        "frames": len(pts),
        "fps": fps,
        "reps": reps,
        "rom_cm": round(travel_cm, 1),
        "drift_cm": drift_cm,
        "drift_ratio": round(drift_ratio, 3),
        "bar_tilt_deg": round(tilt_deg, 1),
        "tempo": {"mean_sec": round(mean_sec, 2), "cv": round(cv, 2)},
        "angles": {
            "knee_l": None if np.isnan(knee) else round(float(knee), 1),
            "hip_l": None if np.isnan(hip) else round(float(hip), 1),
        },
        "symmetry_deg": None if np.isnan(symmetry_deg) else round(symmetry_deg, 1),
        "score": {"total": total, "parts": parts, "weights": SCORE_WEIGHTS},
        "issues": issues,
        "degraded": False,
        "scale_estimated": estimated_scale,
    }
