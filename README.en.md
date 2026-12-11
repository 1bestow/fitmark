# FitMark

> A local-first, offline-capable workout and movement-analysis tool that puts
> "what to train today, what I ate, and how well I moved" into one loop.
> Open source, exportable data, no account required. Online only makes one
> difference: the AI is used for food text parsing and after-the-fact
> interpretation — never in the training decision path.

[中文 README](README.md) · [Live demo](https://1bestow.github.io/fitmark/demo/index.html)

---

## What it is

Most fitness apps solve "logging". For someone cutting, the real blockers are
three things: **how much the plan should give**, **whether the eat/train gap adds
up**, and **whether the movement was actually right**.

FitMark puts all three on one screen:

- **Three numbers, one screen**: calorie budget (eat), training burn (train),
  remaining deficit (gap) — visible at once, no mental arithmetic.
- **The plan grows out of your log**: instead of picking a template, you say
  "back day, 40 minutes only" or "I want to chase strength"; the system reads
  your weight history and generates a plan down to kilograms and reps.
- **Movement quality you can audit**: import a training video, get an offline
  analysis of the skeleton and **equipment path** (barbell / dumbbell position),
  with deductions and one correction to take into the next session.
- **Evidence layering**: rules are L1 hard / L2 heuristic / L3 reference, and the
  product is only accountable for L1 and L2. Wherever AI participates it must
  cite its basis instead of producing a plausible-sounding conclusion.

The full trade-off reasoning lives in the design document (15 chapters, Chinese):
[docs/产品设计方案.md](docs/产品设计方案.md).

## Try it

Nothing to install — the interactive demo is a single HTML file:

- Online: https://1bestow.github.io/fitmark/demo/index.html
- Locally: open `demo/index.html`

It covers 7 views (Today / Plan / Train / Movement / Diet / Weekly / Recovery),
5 navigation forms and reflow from 320 to 1024 dp. The console on the left
switches width, height, font size, safe area and the FPS HUD, so you can see how
the same UI degrades gracefully across resolutions.

## Native app (v0.4.0, Flutter)

A Flutter client ships Android and Windows from one codebase. First public version; UI rebuilt against the brand spec.

**Download**: [Releases → v0.4.0](https://github.com/1bestow/fitmark/releases/tag/v0.4.0) (Android APK, debug-signed, minSdk 23).

| Today | Plan wizard | Generated plan |
|---|---|---|
| ![today](docs/screenshots/01-home.png) | ![wizard](docs/screenshots/02-plan-wizard.png) | ![result](docs/screenshots/03-plan-result.png) |

Implemented: one-screen calorie budget (intake / burn / remaining), 7-day training ticks, five-step plan wizard with three structural variants per run, in-session set tracking with rest countdown and floating "training in progress" bar, workout summary with RPE / pain / notes, food logging with ring + macro bars, recovery map with per-muscle hours since training, 1.9s logo splash, local JSON storage with fallback.

```bash
cd app
flutter pub get
flutter build windows --release   # build/windows/x64/runner/Release/
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
```

Status: exercised page by page on Windows; the Android build is produced but not yet walked end-to-end on a device.

## Quick start (plan engine)

The rules engine uses no external dependencies and no network:

```bash
node -e "
const { buildPlan, validatePlan, estimateMinutes } = require('./src/plan-engine/index.js');
const plan = buildPlan({ goal: 'hypertrophy', focus: '背', equip: 'gym', dur: 40 });
console.log(validatePlan(plan));   // []
console.log(estimateMinutes(plan));
"
```

## Motion analysis

```bash
python tests/test_motion.py                 # 14 offline tests, no video needed
python -m src.motion.analyze --backend keypoints \
  --input keypoints.json --out report.json --exercise squat --side right
```

The motion pipeline separates a pure geometry/scoring layer from a pluggable
pose backend; the repo ships a no-dependency keypoint backend and an optional
MediaPipe backend. Output is a versioned JSON contract (see
[src/motion/README.md](src/motion/README.md)).

## Docs

| File | Contents |
| --- | --- |
| [产品设计方案](docs/产品设计方案.md) | Product design v1.7: pillars, screens, plan logic, data model |
| [计划引擎规则](docs/计划引擎规则.md) | Deterministic rules, dosage, time model, tests |
| [动线分析技术设计](docs/动线分析技术设计.md) | Data contract, scoring, backend adapter |

## Project layout

```
fitmark/
├── demo/                  # zero-build interactive prototype (7 views)
├── docs/                  # design documents
├── src/
│   ├── plan-engine/       # deterministic workout plan generator (no deps)
│   └── motion/            # movement analysis: geometry + pluggable backends
└── tests/                 # offline tests (motion, plan engine)
```

## Tests

- `node --test src/plan-engine/test/` — engine invariants and 16-case matrix.
- `python tests/test_motion.py` — geometry, rep counting, scoring and report contract.

CI runs both on every push and pull request.

## License

[MIT](LICENSE).
