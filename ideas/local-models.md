# Local models on `server`

Hardware as built (verified 2026-10-28):

| Component | Value |
|---|---|
| GPU | Quadro P4000, **8 GB VRAM** (8107 MiB, ~7.5 GiB usable), Pascal `sm_61`, ~192 GB/s, no tensor cores |
| CPU | Xeon E3-1545M v5, 4c/8t Skylake, DDR4 dual channel (~25–30 GB/s peak) |
| RAM | 62 GB (59 GB available) |
| Disk | ~700 GB free on `/`; models live in `/var/lib/models` |
| llama.cpp | 0.7.0 (build 11669, commit 620d222) |

## Why this box is unusual

* **VRAM is the wall, not RAM.** Anything over ~7 GB of weights has to be split with
  `--n-cpu-moe` (MoE experts stay on CPU) or plain layer offload (dense models).
* **CPU memory bandwidth sets the token rate** for offloaded models. Measured on the
  35B-A3B Q4: 3B active ≈ 1.8 GB read per token → 8.4 tok/s CPU-only ≈ 15 GB/s effective.
* **Qwen3.5 / Qwen3.6 / Ornith are hybrid-attention** (Gated DeltaNet + Gated
  Attention, 3:1). Only every 4th layer keeps a growing KV cache, so long context is
  cheap: the 35B-A3B needs ≈5.4 GB KV for the *full* 262k at f16, ≈2.7 GB at `q8_0`.
  The 9B needs ≈8.8 GB at f16 for 262k, ≈4.4 GB at `q8_0`.
* **Prefill at depth is the real long-context cost**, not generation. Prompt
  processing runs at ~230 tok/s on an empty cache but ~70 tok/s at 32k depth and
  ~40 tok/s at 128k depth. A cold 128k prompt therefore costs ~20–30 minutes; a warm
  one costs seconds. Client-side prompt caching is what makes long sessions usable.

## CUDA builds must target Pascal

Stock `pkgs.llama-cpp-cuda` is built against CUDA 13, which dropped Pascal, and its
default arch list starts at `sm_75`. The binary loads and then dies at the first kernel:

```
CUDA error: no kernel image is available for execution on the device
```

`modules/system/llama-server.nix` therefore builds the server LLM against
`cudaPackages_12_9` (last release with Pascal support) with
`-DGGML_CUDA_ARCHITECTURES=61`, instead of the stock `llama-cpp-cuda`.

## Candidate models

| Model | Total / active | Q4_K_M | Context | License | Notes |
|---|---|---|---|---|---|
| Ornith-1.5-35B-A3B | 35B / 3B MoE | 21.7 GB | 256k | MIT | Agentic-coding post-train of Qwen3.5-MoE. Vendor: SWE-bench Verified 79%, Pro 59.6% |
| Qwen3.6-35B-A3B | 35B / 3B MoE | 22.1 GB (UD) | 256k (1M YaRN) | Apache-2.0 | Broader 44-benchmark coverage; BenchLM 43.7 vs 36.0 overall, coding 31.8 vs 25.7. Ships an MTP head |
| Ornith-1.5-9B | 9B dense hybrid | 5.8 GB | 256k | MIT | Fits fully in VRAM; same architecture as Qwen3.5-9B |
| Qwen3.5-9B | 9B dense hybrid | 5.7 GB | 256k | Apache-2.0 | Base model the Ornith 9B is derived from |
| Qwen3.8-27B | 27B dense | 16.5 GB | 256k | Apache-2.0 | Higher quality class, but dense → 12+ GB offloaded, ~5 tok/s. Poor fit |
| GLM-4.7-Flash | 30B / 3B MoE | 18.3 GB | 128k | MIT | Older agentic model; nothing it does better than the 35B-A3B pair |
| Laguna XS 2.1 | 33B / 3B MoE | 15.8–21.8 GB | 256k | OpenMDW-1.1 | Needs `laguna` arch; absent from llama.cpp 0.7.0 |

The GGUFs on disk carry an extra `blk.40` / `blk.32` MTP (`nextn`) head that build
11669 reports as "unused tensor … ignoring". Speculative MTP is therefore not
available yet; `ngram-simple` speculative decoding **is** available but not worth it
(see below).

## Measured on this machine

All runs on the Pascal CUDA build, `-t 8 -ctk q8_0 -ctv q8_0`, one repetition.

### 35B-A3B, VRAM-safe expert offload

| Model | `--n-cpu-moe` | pp512 | tg128 |
|---|---|---|---|
| Ornith-1.5-35B-A3B | 30 | 246.1 tok/s | 19.8 tok/s |
| Ornith-1.5-35B-A3B | 40 | 219.6 tok/s | 17.6 tok/s |
| Qwen3.6-35B-A3B | 32 | 243.0 tok/s | 18.4 tok/s |
| Qwen3.6-35B-A3B | 36 | 230.8 tok/s | 17.6 tok/s |
| Qwen3.6-35B-A3B | 40 | 217.4 tok/s | 16.8 tok/s |
| Ornith-1.5-35B-A3B | CPU only | 38.3 tok/s | 8.4 tok/s |

`--n-cpu-moe 20` is not viable at any context — it OOMs before the context is built.
The prior note suggesting 20–26 was written for the laptop's smaller model file and
does not hold here.

### Throughput vs context depth

| Model | `--n-cpu-moe` | Context | pp128 at depth | tg64 at depth |
|---|---|---|---|---|
| Ornith-1.5-35B-A3B | 30 | 32k | 70.2 tok/s | 15.2 tok/s |
| Ornith-1.5-35B-A3B | 40 | 32k | 63.5 tok/s | 13.3 tok/s |
| Ornith-1.5-35B-A3B | 40 | 128k | 39.8 tok/s | 8.8 tok/s |
| Qwen3.6-35B-A3B | 36 | 32k | 69.6 tok/s | 13.9 tok/s |
| Ornith-1.5-9B | 0 | 0 | 365.7 tok/s (pp512) | 21.3 tok/s (tg128) |
| Ornith-1.5-9B | 0 | 32k | 166.7 tok/s | 16.9 tok/s |

The 9B is only ~10% faster than the 35B at generating at 32k, but 2.4× faster at
prefill. The 35B's 3B-active MoE is what keeps it competitive despite 4× the weights.

### VRAM fit (measured with `nvidia-smi` after load)

| Model | Context | `--n-cpu-moe` | VRAM | Result |
|---|---|---|---|---|
| Ornith-1.5-35B-A3B | 256k | 36 | 7375 MiB (np=4) | fits, tight |
| Ornith-1.5-35B-A3B | 256k | 32 | — | OOM (compute buffers) |
| Ornith-1.5-35B-A3B | 128k | 34 | 6439 MiB | fits |
| Ornith-1.5-35B-A3B | 64k | 32 | 6505 MiB | fits |
| Ornith-1.5-35B-A3B | 32k | 31 | 6631 MiB | fits |
| Qwen3.6-35B-A3B | 256k | 36 | 7703 MiB | fits, very tight |
| Ornith-1.5-9B | 128k | 0 | 7843 MiB | fits, very tight |
| Ornith-1.5-9B | 256k | 0 | — | OOM (4.6 GB KV) |

Rules of thumb: ~0.5 GB of expert weights per layer, ~10 KB of `q8_0` KV per token,
~2.6 GB of non-expert weights + compute buffers.

### Speculative decoding

`--spec-type ngram-simple` on a 5.4k-token "rewrite this file" prompt: 14.7 tok/s vs
16.2 tok/s baseline, 34 of 294 drafts accepted (11%). Net loss — leave it off.

## Recommendations

| Use | Model / preset | Why |
|---|---|---|
| Default for agentic coding | `Qwen3.6-35B-32k` | Best benchmark average, Apache-2.0, 15–18 tok/s |
| Fastest 35B, MIT licence | `Ornith-1.5-35B-32k` | ~8% faster at equal offload; vendor SWE-bench 79% |
| Long sessions (128k–256k) | `Ornith-1.5-35B-128k` / `-256k` | Only models whose KV fits; expect 9 tok/s and slow cold prefill |
| Snappy chat, autocomplete, quick edits | `Ornith-1.5-9B-64k` | Full GPU, 21 tok/s, 365 tok/s prefill |
| Avoid | dense 27B/32B, ~400B MoEs, `laguna` models | Offload-bound or unsupported |

Practical notes:

* Your own usage profile (median 32k, p90 236k, max 310k) exceeds what a single
  262k preset can hold at the tail. Past ~250k, either compact the conversation or
  accept that the oldest turns must be dropped — no model on this card goes further
  without falling off a latency cliff.
* Cold prefill dominates: first prompt of a long session is minutes, later turns are
  cheap *if* the client keeps the prefix stable (pi/opencode do).
* 256k presets are for cache-warm work, not for a fresh 200k paste.

## Router wiring

`modules/system/llama-server.nix` on `server` runs the router from a preset file
rather than `--models-dir`, because a discovered 35B file would load with default
flags (no `--n-cpu-moe`) and need ~20 GB of VRAM. Presets live in the Nix store and
define every loadable model with its own context and offload level:

```
Ornith-1.5-35B-{32k,128k,256k}
Qwen3.6-35B-{32k,128k,256k}
Ornith-1.5-9B-{64k,128k}
```

Two traps that cost time:

1. Router **precedence is CLI arg > per-model preset > `[*]`**, so `-c`/`--ctx-size`
   must not appear on the ExecStart line or it overrides every preset.
2. `LLAMA_ARG_MODELS_DIR` and `HF_HUB_CACHE` are in the systemd user environment
   (set by `environment.sessionVariables`) and make the router scan `/var/lib/models`
   and the HF cache, exposing raw GGUFs with default flags. The server unit unsets
   them; the wrapper only sets them on the laptop. Models in `~/.cache/llama.cpp`
   still show up (currently one stray Qwen3.5-4B) but a 4B at `-ngl 99` is harmless.

Each host declares its presets in Nix via `custom.llamaServer.models`; the
module renders them to a store-resident `--models-preset` INI file. Adding a
model or context variant means adding an attrset entry in that host's
`default.nix` (and dropping the GGUF in `/var/lib/models`).
