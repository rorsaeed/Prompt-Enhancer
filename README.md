# Wan2GP — Standalone Prompt Enhancer

A self-contained Windows app that runs the **Wan2GP prompt enhancer** as a standalone
[Gradio 5](https://www.gradio.app/) web UI — no Conda, no system Python, no manual
dependency hunting required.

> **Based on [Wan2GP](https://github.com/deepbeepmeep/Wan2GP) by
> [@deepbeepmeep](https://github.com/deepbeepmeep).** This repository packages only
> the prompt-enhancement component with a fully automated Windows setup.

---

## What it does

Given a short user prompt (and optionally an image or video), the app expands it
into a rich, cinematic description ready for video/image generation models (Wan, FLUX,
etc.).  It exposes the same four enhancer backends that Wan2GP uses internally.

| Mode | Description |
|---|---|
| **T2V** | Text → Video generation prompt |
| **T2I** | Text → Image generation prompt |
| **T2T** | Text → Speech / script |
| **IT2V** | Image + Text → Video prompt |
| **IT2I** | Image + Text → Image prompt |
| **I2V** | Image only → Video prompt |
| **I2I** | Image only → Image prompt |
| **VT2V** | Video + Text → Video prompt |
| **VT2I** | Video + Text → Image prompt |
| **V2V** | Video only → Video prompt |
| **V2I** | Video only → Image prompt |

---

## Requirements

| | |
|---|---|
| **OS** | Windows 10 / 11 (64-bit) |
| **GPU** | NVIDIA RTX 20xx – 50xx (≥ 8 GB VRAM recommended) |
| **VRAM** | ~4 GB (GGUF Q4 mode) / ~8 GB (INT8 mode) |
| **RAM** | 16 GB+ |
| **Internet** | Required on first run (downloads Python + packages + models) |
| **CUDA driver** | 550+ (CUDA Toolkit itself is **not** required — PyTorch ships its own) |

---

## Quick Start (Windows)

```
1. Double-click  setup.bat   ← one-time; ~10-15 min, downloads ~4 GB
2. Double-click  run.bat     ← opens http://127.0.0.1:7860
```

That's it. `setup.bat` downloads and configures everything inside a local
`python_env\` folder — nothing is installed system-wide.

### Command-line options for `run.bat`

```bat
run.bat                          :: default port 7860
run.bat --port 7861
run.bat --share                  :: public Gradio link (useful for remote access)
run.bat --models-dir D:\models   :: custom models directory
```

---

## Enhancer models

Models are **downloaded automatically** on first use from HuggingFace into the
`ckpts\` folder.

| # | Model | Size | Backend |
|---|---|---|---|
| 1 | Florence2 + LLaMA 3.2 Vision | ~6 GB | INT8 (quanto) |
| 2 | Florence2 + LLaMA JoyCaption | ~6 GB | INT8 (quanto) |
| 3 | Qwen3.5-4B Abliterated | ~2.5 GB | GGUF Q4 / INT8 |
| 4 | Qwen3.5-9B Abliterated | ~5 GB | GGUF Q4 / INT8 |

**Recommended for most users:** Model 3 with `gguf` backend — fast, low VRAM,
CUDA-accelerated dequantization.

---

## What `setup.bat` installs

Everything goes into `python_env\` — no system-wide changes.

| Component | Version |
|---|---|
| Python (embedded) | 3.11.9 |
| PyTorch | 2.10.0 + CUDA 13.0 |
| Gradio | 5.x |
| mmgp (memory management) | ≥ 3.7.6 |
| Triton (Windows) | 3.6.0 |
| Flash Attention 2 | 2.8.3 |
| SageAttention 2 | 2.2.0 |
| GGUF llama.cpp CUDA kernels | 1.0.2 |

Triton, Flash Attention and SageAttention are optional — the app falls back
gracefully if they fail to install.

---

## GPU compatibility

| GPU family | SM | PyTorch | GGUF CUDA | Flash Attn 2 | SageAttn 2 | Triton |
|---|---|---|---|---|---|---|
| RTX 20xx | 75 | ✅ | ✅ | ✅ | ✅ | JIT |
| RTX 30xx | 86 | ✅ | ✅ | ✅ | ✅ | JIT |
| RTX 40xx | 89 | ✅ | ✅ | ✅ | ✅ | JIT |
| RTX 50xx | 100 | ✅ | ✅ | ✅ | ⚠️ no SM100 kernel | JIT |

> SageAttention 2 on RTX 50xx falls back to standard attention (still works, just
> no speed bonus for that path). A SM 100 build is expected in a future release.

---

## Project structure

```
Wan2GP/
├── setup.bat                  ← one-time environment setup
├── run.bat                    ← launch script
├── requirements.txt           ← Python package list
├── prompt_enhancer_app.py     ← main Gradio application
├── shared/
│   ├── prompt_enhancer/       ← model loaders (Florence2, Qwen3.5)
│   ├── qtypes/                ← quantization backends (GGUF, FP8, etc.)
│   ├── llm_engines/           ← nanovllm / cudagraph inference engine
│   └── utils/                 ← file locator, solver utilities
└── ckpts/                     ← model weights (auto-downloaded, git-ignored)
```

---

## Updating

Re-run `setup.bat` at any time — it skips the Python download if it already
exists and only re-installs / upgrades packages.

---

## Uninstalling

Delete the `python_env\` folder.  Nothing was written outside the project directory.

---

## Credits & License

- **Original project**: [Wan2GP](https://github.com/deepbeepmeep/Wan2GP) by
  [@deepbeepmeep](https://github.com/deepbeepmeep) — prompt enhancer models,
  inference code, and quantization support.
- **Flash Attention 2 Windows wheel**: [deepbeepmeep/kernels](https://github.com/deepbeepmeep/kernels)
- **SageAttention Windows wheel**: [woct0rdho/SageAttention](https://github.com/woct0rdho/SageAttention)

See [LICENSE.txt](LICENSE.txt) for license terms.
