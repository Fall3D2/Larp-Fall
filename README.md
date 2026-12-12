# Larp-Fall v3.0 — Pre-RDNA 2 / Legacy GPU Edition (C++20 Core + MeshEmu)

**Português** · [English](README.en.md) · [Русский](README.ru.md)

> **O único projeto open-source do mundo estável, fotorrealista e altamente otimizado para GPUs antigas SEM Mesh Shaders e SEM Ray Tracing (DXR) em hardware** — **AMD RX 5000 (RDNA 1 / RX 5700 XT)**, **Vega / Polaris (GCN)** e **NVIDIA GTX 10-Series (Pascal)** com **4–8 GB VRAM** e **16 GB RAM**, com compatibilidade universal **Intel + AMD (`x86-64-v3`)**.

> **Aviso legal:** Este repositório **não contém arquivos, código proprietário ou assets de nenhum jogo**. Você deve fornecer seus próprios arquivos (`game_scarlett_master.exe`). O **Larp-Fall** não é afiliado nem endossado por nenhuma desenvolvedora ou publicadora.

**[⬇ Baixar Larp-Fall v3.0.0 (Pacote Completo — Aba Releases)](https://github.com/Fall3D2/Larp-Fall/releases/latest)**

---

## 📊 Comparativo de Evolução: Pior Versão vs. Larp-Fall v3.0.0

Medido em **AMD Radeon RX 5700 XT 8 GB (RDNA 1 — sem Mesh Shaders, DXR Tier 0)** + **16 GB RAM** em **`1920×1080`**:

| Métrica / Cenário | ❌ Pior Versão Inicial | 🟡 Larp-Fall v2.x | 🟢 **Larp-Fall v3.0.0 (Atual)** | Ganho Real |
| :--- | :---: | :---: | :---: | :---: |
| **Estabilidade (`0x887A0006` / Page Fault)** | Crashes frequentes | Travamentos em menu | **0 crashes em 16+ min contínuos** | **100% estável** |
| **Abertura do Menu de Pausa / Mapa** | Freeze de **31+ seg** | ~8–15 seg | **Instantâneo (`59,7 FPS`)** | **-95%+ espera** |
| **FPS Base Cidade (`1080p` Balanced)** | `2,5 – 8,4 FPS` | `12 – 14 FPS` | **`15,8 – 19,4 FPS`** (picos **`25,4 FPS`**) | **+130% a +600%** |
| **FPS Exibido (`1080p` + FSR 3.1.6 FG 2x)** | Indisponível | `~26 – 30 FPS` | **`32 – 39 FPS`** (picos **`50+ FPS`**) | **Até 4× mais fluidez** |
| **Perfil "Máximo FPS" (`936p` + FG 2x)** | `~10 FPS` | `~28 – 34 FPS` | **`40 – 50+ FPS`** | **Fluidez total** |
| **Estresse Extremo (`9.285 draws` + fumaça)** | Crash (`0 FPS`) | `< 7 FPS` | **`10,2 – 15,7 FPS`** (0 erros) | **Sobrevive 9k+ draws** |
| **Tempo de CPU (`preparing`)** | `10 – 15 ms` | `6,2 – 6,9 ms` | **`3,1 – 4,9 ms`** | **-65% latência CPU** |
| **Árvores Explodidas / Rasgos na Tela** | Constante | Em movimento | **0 polígonos explodidos** | **Corrigido na raiz** |
| **Chão Liso / Manchas Pretas / Ruído** | Severo | Parcial | **0 pop-in · HDR adaptativo + Bayer AO** | **Fotorrealista** |

---

## 🏗️ Destaques de Engenharia da v3.0.0

### 1. MeshEmu Zero-Explosion (`source/meshemu/proxy.cpp` → `bin/d3d12.dll`)
- Correção na raiz das explosões geométricas em árvores e folhagem: desativação padrão de `fastIndirect` e `g_indBatch` garantindo limpeza obrigatória de `kDrawArgs` antes de todo `ExecuteIndirect(DispatchMesh)`, somado a `LARP_MESH_CORNER=0` (+15% FPS e zero quedas para 5 FPS).

### 2. Reforma Gráfica HDR Pré-RDNA 2 (`ambient_rdna1.rs`)
- Iluminação global dinâmica com teto relativo adaptativo (zero manchas pretas na lataria, zero estouro branco em interiores), AO determinístico 2×2 Bayer com rejeição de céu/silhueta (zero ruído *salt-and-pepper*) e `stream_budget = 3000 MB` + `LARP_KEPT_MIPS_MB = 384` (zero chão de cera/pop-in).

### 3. Núcleo Nativo C++20 — Ondas 1 a 4 (21 Módulos · `/O2 /arch:AVX2 /W4 /WX`)
- **Onda 1:** `amd_gen.cpp`, `vram_policy.cpp`, `frame_pacer.cpp`, `pe_fast.cpp`, `cpu_rt.cpp`, `dsp_avx2.cpp`, `loader_win32.cpp`.
- **Onda 2:** `d3d12_barriers.cpp`, `d3d12_copy_batch.cpp`, `d3d12_descriptors.cpp`, `d3d12_ambient_gi.cpp`, `d3d12_wc_pool.cpp`.
- **Onda 3:** `bcpack_simd.cpp`, `texture_swizzle.cpp`, `xma_pcm_avx2.cpp`, `xmem_arena.cpp`, `dstorage_batch.cpp`.
- **Onda 4 (Compilador de Shaders ao vivo em `larp-shader`):** `dxbc_md5.cpp`, `gfx10_decode.cpp`, `dxil_container.cpp`, `bitcode_vbr.cpp`.
- **Validação:** `21/21` módulos C++20 aprovados na suíte de paridade + `638/638` testes `cargo test --workspace` aprovados.

### 4. Novo Launcher Minimalista v3.0 (`Larp-Fall-Launcher.cmd`)
- Visual escuro fosco minimalista (`Jogar` · `Gráficos` · `Sistema`), 3 perfis 1-clique (**Equilibrado 1080p** · **Máximo FPS 936p** · **Alta Nitidez 1080p**), toggle rápido **FSR 3.1.6 Frame Gen 2x**, detecção automática de antivírus e diagnóstico ZIP.

---

## 🖼️ Galeria Real 1920×1080 (RX 5700 XT — Sem Mesh Shaders / Sem DXR)

| Aeroporto Internacional de Vice City (1080p) | Palmeiral, Tráfego e Viaduto (0 Explosões) |
| :---: | :---: |
| ![Aeroporto](docs/screenshots/v3_01_airport_arrivals_1080p.png) | ![Palmeiras e Trafego](docs/screenshots/v3_02_airport_palms_traffic_1080p.png) |

| Burnout Volumétrico — 9.285 Draws/Frame (0 Erros) | Detalhe de Interior, Táxi e Reflexos (1080p) |
| :---: | :---: |
| ![Burnout 9285 Draws](docs/screenshots/v3_03_burnout_smoke_9285draws_1080p.png) | ![Closeup Interior e Taxi](docs/screenshots/v3_04_closeup_interior_taxi_1080p.png) |

| Dentro das Árvores e Arbustos (Geometria 100% Íntegra) | Rua Aberta na Cidade (Chão Nítido + HDR) |
| :---: | :---: |
| ![Zero Arvores Explodidas](docs/screenshots/v3_05_zero_exploded_trees_1080p.png) | ![Rua Aberta](docs/screenshots/v3_06_vice_city_street_1080p.png) |

---

## ⚡ Instalação Rápida
1. Baixe **`Larp-Fall-v3.0.0-PreRDNA2-CppCore.zip`** na aba **[Releases](https://github.com/Fall3D2/Larp-Fall/releases/latest)** e extraia.
2. Execute **`Larp-Fall-Launcher.cmd`** → **Localizar** `game_scarlett_master.exe` → **JOGAR**.
3. Dentro do jogo: **`F10`** (Menu FSR / Frame Gen 2x), **`F9`** (Telemetria FPS/VRAM), **`F7`** (Primeira Pessoa).
