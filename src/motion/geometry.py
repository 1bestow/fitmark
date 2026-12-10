"""纯几何函数：输入是 MediaPipe 33 关键点，输出是可解释的量。

坐标约定：MediaPipe 归一化坐标，x 向右、y 向下、原点在画面左上角。
所有函数只依赖 numpy，便于在没有视频与模型的环境里单独测试。
"""

from __future__ import annotations

import numpy as np

# MediaPipe Pose 的 33 点索引（只列用到的）
LM = {
    "l_shoulder": 11,
    "r_shoulder": 12,
    "l_elbow": 13,
    "r_elbow": 14,
    "l_wrist": 15,
    "r_wrist": 16,
    "l_hip": 23,
    "r_hip": 24,
    "l_knee": 25,
    "r_knee": 26,
    "l_ankle": 27,
    "r_ankle": 28,
}

# 肩宽约等于身高的 23%（人体测量学的常用近似），用于把像素/归一化坐标换成厘米
SHOULDER_WIDTH_RATIO = 0.23


def _pt(landmarks, idx):
    p = landmarks[idx]
    return np.array([float(p["x"]), float(p["y"])], dtype=float)


def angle_deg(a, b, c) -> float:
    """以 b 为顶点、a→b→c 的夹角（度）。三点共线为 180°。"""
    v1 = np.asarray(a, dtype=float) - np.asarray(b, dtype=float)
    v2 = np.asarray(c, dtype=float) - np.asarray(b, dtype=float)
    n1 = np.linalg.norm(v1)
    n2 = np.linalg.norm(v2)
    if n1 < 1e-9 or n2 < 1e-9:
        return float("nan")
    cos = float(np.clip(np.dot(v1, v2) / (n1 * n2), -1.0, 1.0))
    return float(np.degrees(np.arccos(cos)))


def bar_point(landmarks, kind: str = "dumbbell") -> np.ndarray:
    """器械负载点。

    dumbbell：取两腕的中点（两只哑铃时，左右各一个点，这里给中点用于轨迹主线）；
    barbell ：取两腕中点作杆中心；杆是否倾斜由 bar_tilt_deg 单独判断。
    """
    lw = _pt(landmarks, LM["l_wrist"])
    rw = _pt(landmarks, LM["r_wrist"])
    if kind not in ("dumbbell", "barbell"):
        raise ValueError(f"未知器械类型：{kind}")
    return (lw + rw) / 2.0


def bar_tilt_deg(landmarks) -> float:
    """两腕连线与水平线的夹角（度）。杠铃杆明显倾斜时说明两侧不平衡。"""
    lw = _pt(landmarks, LM["l_wrist"])
    rw = _pt(landmarks, LM["r_wrist"])
    dx = rw[0] - lw[0]
    dy = rw[1] - lw[1]
    if abs(dx) < 1e-9:
        return 90.0
    return float(np.degrees(np.arctan2(dy, dx)))


def joint_angles(landmarks) -> dict:
    """髋、膝、肘的左右角度（度）。返回 nan 表示该侧关键点不可用。"""
    out = {}
    for side in ("l", "r"):
        hip = _pt(landmarks, LM[f"{side}_hip"])
        knee = _pt(landmarks, LM[f"{side}_knee"])
        ankle = _pt(landmarks, LM[f"{side}_ankle"])
        shoulder = _pt(landmarks, LM[f"{side}_shoulder"])
        elbow = _pt(landmarks, LM[f"{side}_elbow"])
        wrist = _pt(landmarks, LM[f"{side}_wrist"])
        out[f"hip_{side}"] = angle_deg(shoulder, hip, knee)
        out[f"knee_{side}"] = angle_deg(hip, knee, ankle)
        out[f"elbow_{side}"] = angle_deg(shoulder, elbow, wrist)
    return out


def vertical_travel(points) -> float:
    """轨迹在竖直方向的总行程（与输入同单位，通常是归一化坐标）。"""
    arr = np.asarray(points, dtype=float)
    if arr.shape[0] < 2:
        return 0.0
    return float(arr[:, 1].max() - arr[:, 1].min())


def path_drift_ratio(points) -> float:
    """轨迹相对其自身中轴线的最大水平偏移，除以竖直行程，得到无量纲的「漂移比」。

    用比值而不是像素，避免不同机位、不同分辨率下阈值失效。
    """
    arr = np.asarray(points, dtype=float)
    if arr.shape[0] < 2:
        return 0.0
    travel = vertical_travel(arr)
    if travel < 1e-6:
        return 0.0
    mid_x = float(np.median(arr[:, 0]))
    return float(np.max(np.abs(arr[:, 0] - mid_x)) / travel)


def resample_path(points, n: int = 12) -> np.ndarray:
    """按弧长把轨迹重采样成 n 个点，便于做形状比较与可视化。"""
    arr = np.asarray(points, dtype=float)
    if arr.shape[0] < 2 or n < 2:
        return arr
    seg = np.linalg.norm(np.diff(arr, axis=0), axis=1)
    cum = np.concatenate([[0.0], np.cumsum(seg)])
    total = cum[-1]
    if total < 1e-9:
        return np.repeat(arr[:1], n, axis=0)
    targets = np.linspace(0.0, total, n)
    out = []
    for t in targets:
        i = int(np.searchsorted(cum, t, side="right") - 1)
        i = min(max(i, 0), len(arr) - 2)
        seg_len = cum[i + 1] - cum[i]
        ratio = 0.0 if seg_len < 1e-12 else (t - cum[i]) / seg_len
        out.append(arr[i] + (arr[i + 1] - arr[i]) * ratio)
    return np.asarray(out)


def phase_split(ys, fps: float) -> dict:
    """把一次动作按负载点竖直位置切成「下放 / 底部 / 上举」。

    简化规则：y 最大的一段为最底部；从起点到最低点为下放，之后为上举。
    返回每段的首帧、末帧与秒数；帧不足时返回空 dict。
    """
    arr = np.asarray(ys, dtype=float)
    if arr.size < 3:
        return {}
    low = int(np.argmax(arr))
    return {
        "down": {"start": 0, "end": low, "sec": round(low / fps, 2)},
        "up": {"start": low, "end": int(arr.size - 1), "sec": round((arr.size - 1 - low) / fps, 2)},
    }


def pixel_scale_cm(landmarks, height_cm: float = 175.0) -> float:
    """由肩宽估算「多少厘米/坐标单位」，用于把归一化坐标换成厘米。

    归一化坐标下画面宽度为 1，因此肩宽比例 × 身高 ÷ 肩宽坐标距离 = 厘米/单位。
    这是单目估计，只用于同一段视频内的相对比较。
    """
    ls = _pt(landmarks, LM["l_shoulder"])
    rs = _pt(landmarks, LM["r_shoulder"])
    px = float(np.linalg.norm(rs - ls))
    if px < 1e-6:
        return float("nan")
    return (SHOULDER_WIDTH_RATIO * height_cm) / px


def mirror_symmetry(landmarks) -> float:
    """左右镜像误差（度）：同名关节角左右差的绝对值均值，0 表示完全对称。"""
    ja = joint_angles(landmarks)
    pairs = [("hip_l", "hip_r"), ("knee_l", "knee_r"), ("elbow_l", "elbow_r")]
    diffs = []
    for a, b in pairs:
        va, vb = ja.get(a), ja.get(b)
        if va is None or vb is None:
            continue
        if np.isnan(va) or np.isnan(vb):
            continue
        diffs.append(abs(va - vb))
    return float(np.mean(diffs)) if diffs else float("nan")
