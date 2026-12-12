# Larp-Fall v3.0 — Pre-RDNA 2 / Legacy GPU Edition (C++20 Core + MeshEmu)

[Português](README.md) · **English** · [Русский](README.ru.md)

> **The only open-source project in the world that is stable, photorealistic and highly optimized for old GPUs WITHOUT Mesh Shaders and WITHOUT hardware Ray Tracing (DXR)** — **AMD RX 5000 (RDNA 1 / RX 5700 XT)**, **Vega / Polaris (GCN)** and **NVIDIA GTX 10-Series (Pascal)** with **4–8 GB VRAM** and **16 GB RAM**, with universal **Intel + AMD (`x86-64-v3`)** compatibility.

> **Legal notice:** This repository **contains no game files, proprietary code or assets**. You must provide your own files (`game_scarlett_master.exe`). **Larp-Fall** is not affiliated with or endorsed by any developer or publisher.

**[⬇ Download Larp-Fall v3.0.0 (Full Package — Releases Tab)](https://github.com/Fall3D2/Larp-Fall/releases/latest)**

---

## 📊 Evolution Comparison: Worst Version vs. Larp-Fall v3.0.0

Measured on **AMD Radeon RX 5700 XT 8 GB (RDNA 1 — no Mesh Shaders, DXR Tier 0)** + **16 GB RAM** at **`1920×1080`**:

| Metric / Scenario | ❌ Worst Initial Version | 🟡 Larp-Fall v2.x | 🟢 **Larp-Fall v3.0.0 (Current)** | Real Gain |
| :--- | :---: | :---: | :---: | :---: |
| **Stability (`0x887A0006` / Page Fault)** | Frequent crashes | Freezes in menus | **0 crashes in 16+ min continuous** | **100% stable** |
| **Pause Menu / Map Opening** | **31+ sec** freeze | ~8–15 sec | **Instant (`59.7 FPS`)** | **-95%+ wait** |
| **Base City FPS (`1080p` Balanced)** | `2.5 – 8.4 FPS` | `12 – 14 FPS` | **`15.8 – 19.4 FPS`** (peaks **`25.4 FPS`**) | **+130% to +600%** |
| **Displayed FPS (`1080p` + FSR 3.1.6 FG 2x)** | Unavailable | `~26 – 30 FPS` | **`32 – 39 FPS`** (peaks **`50+ FPS`**) | **Up to 4× smoother** |
| **"Max FPS" Profile (`936p` + FG 2x)** | `~10 FPS` | `~28 – 34 FPS` | **`40 – 50+ FPS`** | **Total smoothness** |
| **Extreme Stress (`9,285 draws` + smoke)** | Crash (`0 FPS`) | `< 7 FPS` | **`10.2 – 15.7 FPS`** (0 errors) | **Survives 9k+ draws** |
| **CPU Time (`preparing`)** | `10 – 15 ms` | `6.2 – 6.9 ms` | **`3.1 – 4.9 ms`** | **-65% CPU latency** |
| **Exploded Trees / Screen Tears** | Constant | In motion | **0 exploded polygons** | **Fixed at the root** |
| **Flat Floor / Black Spots / Noise** | Severe | Partial | **0 pop-in · Adaptive HDR + Bayer AO** | **Photorealistic** |

---

## 🏗️ v3.0.0 Engineering Highlights

### 1. MeshEmu Zero-Explosion (`source/meshemu/proxy.cpp` → `bin/d3d12.dll`)
- Root-cause fix for geometric explosions in trees and foliage: `fastIndirect` and `g_indBatch` are disabled by default, guaranteeing mandatory cleanup of `kDrawArgs` before every `ExecuteIndirect(DispatchMesh)`, plus `LARP_MESH_CORNER=0` (+15% FPS and zero drops to 5 FPS).

### 2. Pre-RDNA 2 HDR Graphics Overhaul (`ambient_rdna1.rs`)
- Dynamic global illumination with an adaptive relative ceiling (zero black spots on car paint, zero white blowout in interiors), deterministic 2×2 Bayer AO with sky/silhouette rejection (zero *salt-and-pepper* noise), and `stream_budget = 3000 MB` + `LARP_KEPT_MIPS_MB = 384` (zero wax floor/pop-in).

### 3. Native C++20 Core — Waves 1 to 4 (21 Modules · `/O2 /arch:AVX2 /W4 /WX`)
- **Wave 1:** `amd_gen.cpp`, `vram_policy.cpp`, `frame_pacer.cpp`, `pe_fast.cpp`, `cpu_rt.cpp`, `dsp_avx2.cpp`, `loader_win32.cpp`.
- **Wave 2:** `d3d12_barriers.cpp`, `d3d12_copy_batch.cpp`, `d3d12_descriptors.cpp`, `d3d12_ambient_gi.cpp`, `d3d12_wc_pool.cpp`.
- **Wave 3:** `bcpack_simd.cpp`, `texture_swizzle.cpp`, `xma_pcm_avx2.cpp`, `xmem_arena.cpp`, `dstorage_batch.cpp`.
- **Wave 4 (live shader compiler in `larp-shader`):** `dxbc_md5.cpp`, `gfx10_decode.cpp`, `dxil_container.cpp`, `bitcode_vbr.cpp`.
- **Validation:** `21/21` C++20 modules passed the parity suite + `638/638` `cargo test --workspace` tests passed.

### 4. New Minimalist v3.0 Launcher (`Larp-Fall-Launcher.cmd`)
- Minimalist matte dark look (`Play` · `Graphics` · `System`), 3 one-click profiles (**Balanced 1080p** · **Max FPS 936p** · **High Sharpness 1080p**), quick **FSR 3.1.6 Frame Gen 2x** toggle, automatic antivirus detection and ZIP diagnostics.

---

## 🖼️ Real 1920×1080 Gallery (RX 5700 XT — No Mesh Shaders / No DXR)

| Vice City International Airport (1080p) | Palms, Traffic and Overpass (0 Explosions) |
| :---: | :---: |
| ![Airport](docs/screenshots/v3_01_airport_arrivals_1080p.png) | ![Palms and Traffic](docs/screenshots/v3_02_airport_palms_traffic_1080p.png) |

| Volumetric Burnout — 9,285 Draws/Frame (0 Errors) | Interior, Taxi and Reflections Detail (1080p) |
| :---: | :---: |
| ![Burnout 9285 Draws](docs/screenshots/v3_03_burnout_smoke_9285draws_1080p.png) | ![Interior and Taxi Closeup](docs/screenshots/v3_04_closeup_interior_taxi_1080p.png) |

| Inside Trees and Bushes (100% Intact Geometry) | Open City Street (Sharp Ground + HDR) |
| :---: | :---: |
| ![Zero Exploded Trees](docs/screenshots/v3_05_zero_exploded_trees_1080p.png) | ![Open Street](docs/screenshots/v3_06_vice_city_street_1080p.png) |

---

## ⚡ Quick Installation
1. Download **`Larp-Fall-v3.0.0-PreRDNA2-CppCore.zip`** from the **[Releases](https://github.com/Fall3D2/Larp-Fall/releases/latest)** tab and extract it.
2. Run **`Larp-Fall-Launcher.cmd`** → **Locate** `game_scarlett_master.exe` → **PLAY**.
3. In game: **`F10`** (FSR / Frame Gen 2x menu), **`F9`** (FPS/VRAM telemetry), **`F7`** (First Person).
