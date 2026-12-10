"""姿态后端：把视频或外部导出的关键点统一成 frames 结构。

frames 数据契约（同时也是 JSON 导出格式）：

    {
      "fps": 30,
      "width": 720, "height": 1280,        // 可选，仅用于换算与回放
      "frames": [
        {"t": 0.0, "landmarks": [ {"x":0.51,"y":0.42,"z":-0.02,"visibility":0.99}, ... 33 个 ]}
      ]
    }

mediapipe 是可选依赖：Python 3.13 目前没有官方轮子，请用 3.10–3.12 的虚拟环境安装。
没有 mediapipe 时，仍可用任何工具导出的关键点 JSON 跑全部分析逻辑——分析部分不依赖模型。
"""

from __future__ import annotations

import json
from pathlib import Path


def load_frames_json(path: str | Path) -> dict:
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    if isinstance(data, list):
        data = {"fps": 30.0, "frames": data}
    frames = data.get("frames") or []
    if not frames:
        raise ValueError(f"{path} 里没有 frames")
    for i, f in enumerate(frames):
        lms = f.get("landmarks") or []
        if len(lms) < 33:
            raise ValueError(f"第 {i} 帧关键点不足 33 个（实际 {len(lms)}）")
    data.setdefault("fps", 30.0)
    return data


def extract_mediapipe(video_path: str | Path, model_complexity: int = 1) -> dict:
    """用 mediapipe 从视频抽 33 关键点。未安装 mediapipe 时给出可执行的提示。"""
    try:
        import cv2  # noqa: F401
        import mediapipe as mp  # type: ignore
    except ImportError as exc:  # pragma: no cover - 依赖缺失路径
        raise RuntimeError(
            "需要 mediapipe + opencv-python；mediapipe 目前只支持 Python 3.10–3.12。\n"
            "  python -m venv .venv && .venv\\Scripts\\activate\n"
            "  pip install -r src/motion/requirements.txt\n"
            "若已在 3.13 上，请改用 --landmarks 传入外部工具导出的关键点 JSON。"
        ) from exc

    cap = cv2.VideoCapture(str(video_path))
    if not cap.isOpened():
        raise RuntimeError(f"打不开视频：{video_path}")
    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    with mp.solutions.pose.Pose(
        static_image_mode=False, model_complexity=model_complexity, min_detection_confidence=0.5
    ) as pose:
        frames = []
        idx = 0
        while True:
            ok, frame = cap.read()
            if not ok:
                break
            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            res = pose.process(rgb)
            if res.pose_landmarks:
                frames.append(
                    {
                        "t": round(idx / fps, 3),
                        "landmarks": [
                            {
                                "x": float(p.x),
                                "y": float(p.y),
                                "z": float(p.z),
                                "visibility": float(getattr(p, "visibility", 1.0)),
                            }
                            for p in res.pose_landmarks.landmark
                        ],
                    }
                )
            idx += 1
        h, w = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT)), int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    cap.release()
    if not frames:
        raise RuntimeError("视频里没有检测到人体姿态：换一段画面更亮、全身入镜的片段")
    return {"fps": fps, "width": w, "height": h, "frames": frames}


def extract(video: str | Path | None, landmarks: str | Path | None = None) -> dict:
    """统一入口：给了 landmarks JSON 就用它，否则尝试 mediapipe。"""
    if landmarks:
        return load_frames_json(landmarks)
    if not video:
        raise ValueError("需要 --video 或 --landmarks 之一")
    return extract_mediapipe(video)


def save_result(result: dict, out: str | Path) -> Path:
    p = Path(out)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return p
