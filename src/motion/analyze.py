"""刻练 FitMark · 动线分析命令行。

用法：
    python -m src.motion.analyze --video demo.mp4 --exercise squat --out out/squat.json
    python -m src.motion.analyze --landmarks pose.json --exercise deadlift --bar barbell
运行位置：仓库根目录。
"""

from __future__ import annotations

import argparse
import json
import sys

from .analysis import analyze_session
from .backends import extract, save_result


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="导入视频或关键点 JSON，输出动线分析结论")
    ap.add_argument("--video", help="训练视频路径（需要 mediapipe）")
    ap.add_argument("--landmarks", help="已导出的 33 关键点 JSON（不需要 mediapipe）")
    ap.add_argument("--exercise", default="squat", help="squat / deadlift / press / row")
    ap.add_argument("--bar", default="barbell", choices=["barbell", "dumbbell"], help="器械类型")
    ap.add_argument("--height", type=float, default=175.0, help="受试者身高 cm，用于把坐标换算成厘米")
    ap.add_argument("--out", help="结果 JSON 输出路径")
    ap.add_argument("--quiet", action="store_true", help="只输出结果 JSON")
    args = ap.parse_args(argv)

    try:
        data = extract(args.video, args.landmarks)
    except Exception as exc:  # 依赖缺失、视频打不开、关键点不全
        print(f"抽取失败：{exc}", file=sys.stderr)
        return 2

    try:
        result = analyze_session(
            data["frames"],
            exercise=args.exercise,
            fps=float(data.get("fps") or 30.0),
            height_cm=args.height,
            bar_kind=args.bar,
        )
    except Exception as exc:
        print(f"分析失败：{exc}", file=sys.stderr)
        return 1

    if args.out:
        path = save_result(result, args.out)
        print(f"已写入 {path}", file=sys.stderr)

    if args.quiet:
        print(json.dumps(result, ensure_ascii=False))
    else:
        print(f"{result['exercise']} · {result['reps']} 次 · {result['score']['total']} 分")
        print(f"  行程 {result['rom_cm']} cm · 漂移 {result['drift_cm']} cm · 节奏 {result['tempo']['mean_sec']} s/次")
        for issue in result["issues"]:
            print(f"  - {issue['text']} → {issue['cue']}")
        print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
