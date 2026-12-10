"""刻练 FitMark · 动线分析（导入视频，离线推理）。

模块边界：
    geometry.py   纯几何：关节角、器械点、轨迹漂移、相位切分、镜像对称——只用 numpy，可单测；
    analysis.py   指标与评分：把逐帧几何量收敛成次数、行程、节奏、稳定性、对称性与扣分项；
    backends.py   姿态后端：mediapipe（可选）或外部导出的关键点 JSON；
    analyze.py    命令行入口。

设计口径（与 docs/产品设计方案.md 8.11 对应）：
    主角是器械轨迹而不是骨架；扣分必须落到具体帧；识别不到器械时降级为「仅骨架」并注明。
"""

from .geometry import (
    LM,
    angle_deg,
    bar_point,
    bar_tilt_deg,
    joint_angles,
    path_drift_ratio,
    resample_path,
    vertical_travel,
)
from .analysis import analyze_session, SCORE_WEIGHTS

__all__ = [
    "LM",
    "angle_deg",
    "bar_point",
    "bar_tilt_deg",
    "joint_angles",
    "path_drift_ratio",
    "resample_path",
    "vertical_travel",
    "analyze_session",
    "SCORE_WEIGHTS",
]
