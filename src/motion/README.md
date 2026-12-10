# 动线分析（motion）

导入一段训练视频（或已导出的关键点 JSON），离线分析**器械轨迹 + 关节角度 + 节奏 + 对称性**，输出一次可解释的结论：次数、行程、漂移、评分、扣分项与纠正。

不做实时摄像头推理。理由见顶部 README「核心设计决策」。

## 数据契约

```json
{
  "fps": 30.0,
  "width": 1280,
  "height": 720,
  "frames": [
    {
      "t": 0.0,
      "landmarks": [
        {"x": 0.51, "y": 0.32, "z": -0.1, "visibility": 0.99},
        "…共 33 个，顺序为 MediaPipe Pose 的索引…"
      ]
    }
  ]
}
```

坐标是 MediaPipe 归一化坐标：x 向右、y 向下、原点左上角。关键点少于 33 个的帧会被跳过。

## 模块

| 文件 | 职责 |
|---|---|
| `geometry.py` | 纯几何：器械点、杆倾斜、关节角、漂移比、等距重采样、阶段切分、像素↔厘米、镜像对称 |
| `analysis.py` | 汇总：次数、行程、节奏、评分（稳定性 40 / 角度 30 / 节奏 20 / 对称 10）、扣分项 |
| `backends.py` | 输入适配：关键点 JSON、视频（mediapipe）、结果落盘 |
| `analyze.py` | 命令行入口 |

## 用法

```bash
# 已有关键点：只需 numpy
python -m src.motion.analyze --landmarks pose.json --exercise squat

# 视频：需要 mediapipe + opencv
python -m src.motion.analyze --video demo.mp4 --exercise squat --bar barbell --height 175 --out out/squat.json

# 只想拿 JSON（给 App 或脚本消费）
python -m src.motion.analyze --landmarks pose.json --quiet
```

`--exercise`：`squat` / `deadlift` / `press` / `row`；`--bar`：`barbell` / `dumbbell`；`--height` 用于 cm 换算（默认 175）。

## 输出字段

| 字段 | 含义 |
|---|---|
| `reps` | 完整动作次数（底部→顶部→底部，且行程超过振幅阈值） |
| `rom_cm` | 器械竖直行程（厘米，单目估算） |
| `drift_cm` / `drift_ratio` | 前后漂移：相对自身中轴的最大水平偏移，>5 cm 扣分 |
| `tempo` | 相邻两次底部之间的平均秒数与变异系数 |
| `angles` / `symmetry_deg` | 底部帧的膝/髋角与左右对称误差 |
| `score` | 总分与四项分项（权重固定写在 `SCORE_WEIGHTS`） |
| `issues[]` | `{code, text, cue, frame}`：每条都落到帧，并给一句下次训练要做的动作提示 |
| `scale_estimated` | `true` 表示厘米换算是按身高推的，只用于同一段视频内相对比较 |

## 换姿态后端

`backends.extract()` 是唯一入口：返回上面的数据契约即可。要换成 RTMPose / YOLO-Pose，只需实现一个函数产出 33 点（或映射到 33 点索引），其余代码不动。

## 依赖

```
numpy
opencv-python      # 读视频
mediapipe          # 逐帧姿态；仅视频模式需要
```

mediapipe 目前对 Python 版本较敏感（3.10–3.12 较稳）。不想折腾模型时，可以先用其他工具导出关键点 JSON，走 `--landmarks` 路径。

## 已知边界

- 单目 2D：深度方向的变化不体现，侧拍/正拍的角度差异会影响 cm 数字。
- 关键点缺失过多、轨迹不足 3 帧时直接报错；不会输出「只有骨架」的结论。
- 器械点取两腕中点（杠铃）或两腕（哑铃），摄像头看不到手时这一帧无效。
