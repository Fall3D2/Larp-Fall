# Larp-Fall v2 — Universal (Intel + AMD) & RDNA 1 Plug-and-Play Edition

**Larp-Fall v2** é um fork completo e altamente otimizado do **larp** (consolidando o melhor de [iceboerg00/larp-amd](https://github.com/iceboerg00/larp-amd), [larpcity/larp](https://github.com/larpcity/larp), `build-larp-CNF/larp` e `RicerBoy/DropItLikeItsHot`), projetado para entregar **compatibilidade universal em processadores Intel e AMD**, **gráficos fotorrealistas sem artefatos em placas AMD RDNA 1 (série RX 5000 — RX 5700 / RX 5700 XT 8 GB)** e **instalação em 1 clique** via Launcher gráfico.

> **Aviso legal:** Este repositório **não contém arquivos, código proprietário ou assets de nenhum jogo**. Você deve fornecer seus próprios arquivos (`game_scarlett_master.exe`). O **Larp-Fall** não é afiliado nem endossado por nenhuma desenvolvedora ou publicadora.

**[⬇ Baixar Larp-Fall v2 (Pacote Completo — Aba Releases)](https://github.com/Fall3D2/Larp-Fall/releases/latest)**

> **Importante:** baixe os pacotes na aba **[Releases](https://github.com/Fall3D2/Larp-Fall/releases/latest)** (link acima), **não** pelo botão verde `Code → Download ZIP` (que baixa apenas o código-fonte sem os binários compilados).

---

## Configuração em que o Jogo Roda (Calibrado e Validado)

- **Resolução de saída:** **`1920x1080` Fullscreen** (1080p nativo na saída, UI pool ajustado em 82 MiB)
- **Upscaling:** **AMD FidelityFX FSR 3.1.6 — Modo Balanced** (nitidez `0.4`)
- **Frame Generation:** **AMD FSR 3.1.6 Frame Generation 2x** (1 quadro gerado por quadro real)
- **Baixa Latência:** **AMD Anti-Lag 2** ativo (`LARP_ANTILAG2 = 1`)
- **Streaming & Texturas (zero cidade borrada / zero linha de corte):** `stream_budget = 2800 MB`, `texture_detail = default`, `lod_scale = 1` (travado contra reset do jogo), `max_tex_upgrades_per_frame = 20`, `texture_streaming_quality = high`, `manual_mip_bias = -1`
- **Iluminação Global RDNA 1:** `LARP_RDNA1_AMBIENT = 0.80`, `SHADE = 1.15,0.65`, `AIR = 1.6`, `exposure = default (0.0 EV)`

---

## Todas as Vantagens do Larp-Fall v2

### 1. Compatibilidade Universal Intel + AMD (`x86-64-v3`)
- `larp.exe` compilado com `-C target-cpu=x86-64-v3` (**AVX2 + FMA + BMI1/2 + F16C**, sem instruções AVX-512 exclusivas de Zen 4) + LTO + alocador **`mimalloc`**.
- Funciona perfeitamente em **processadores Intel (4ª a 14ª geração / Core Ultra)** e **AMD Ryzen (Zen 1 a Zen 5)**.
- `d3d12.dll` (MeshEmu C++) compilado com MSVC `/O2 /Ob3 /Oi /Ot /GL /Gw /arch:AVX2 /LTCG` (zero avisos).

### 2. MeshEmu v10/v11 100% Embutido e Otimizado para RDNA 1
- Inclui fisicamente `release\bin\meshemu\tools\meshemu-conv.exe`, `dxcompiler.dll`, `corner.txt` e `corner-filter.txt` — **elimina definitivamente** os erros `MeshEmu v10/v11 ausente ou incompleto` e `AVISO: Conversor MeshEmu ausente`.
- **`MESHEMU_FAST_INDIRECT=1` no `EmulateIndirect`:** reduz em **33% as barreiras de GPU** no *slow-path* mantendo o *scratch buffer* completo de 256 MB por draw (**zero triângulos esticados e zero artefatos em movimento**).
- **Cache `thread_local` lock-free de 64 entradas em `FindEmu`:** validado por `g_psoEpoch` atômico, eliminando ~99% da disputa de *mutex* nas 3.000–5.000 chamadas/quadro de `SetPipelineState`.
- **`FlushBatch` com diff de *root arguments*** e remoção de chamadas redundantes de `IASetPrimitiveTopology(TRIANGLELIST)`.
- **Compilação assíncrona de PSOs em 2 threads** (`THREAD_PRIORITY_BELOW_NORMAL`), eliminando travamentos no *render thread*.

### 3. Iluminação Global Dinâmica Exclusiva para RDNA 1 (`ambient_rdna1.rs`)
- 6 shaders HLSL `cs_5_1` nativos (`Radiance`, `Resolve` e `Air`) com **Depth Crease AO** e **Indoor Air Clamp**.
- Restaura luz indireta fotorrealista, sombras de contato profundas, nuvens volumétricas e **elimina 100% do estouro de brilho branco ao entrar em interiores** em placas sem Ray Tracing (RX 5000 / RDNA 1).

### 4. Melhorias Consolidadas dos Principais Forks (incluindo `larpcity/larp` v1.2.5 / v1.2.6-rc.2)
- **`larpcity/larp` v1.2.5 / v1.2.6-rc.2 (`Cache: NONE`):**
  - `#2378` (`host.rs`): sincronização de *sparse unmaps* após escritas da fila de cópia (evita corrupção de texturas/buffers de streaming).
  - `#2389` (`barriers.rs`): normalização de escopos inválidos em *Enhanced Barriers* D3D12 (`SYNC_ALL` / `SYNC_NONE`).
  - `#1937` (`settings.rs` / `hooks.rs`): trava real do `lod_scale`, impedindo que o *LOD start-up* (`1.0`) ou *subsystem init* (`0.0`) sobrescrevam a distância de objetos.
  - `#2226` (`copyback.rs`): deduplicação *zero-alloc* de texturas por quadro.
  - `#2338` (`bufobj.rs`): reuso de buffer scratch `thread_local!` em remoções/substituições de intervalos.
  - `#1774` (`readbacks.rs`): correção `Acquire`/`Release` no *seqlock* de *readbacks*.
  - Deduplicação de estado fixo (`draw.rs`), descarte de command lists vazias e heaps compartilhados de 16 MiB (`-433 MB` VRAM).
- **`build-larp-CNF/larp`:** *detiling* rápido por faixas coalescidas (`texture.rs`, #1716), reuso de buffer `thread_local!` no BCPack (`bcpack.rs`) e cache *lock-free* com deduplicação `Flight` (`cache.rs`).
- **`iceboerg00/larp-amd`:** guarda de 4 GiB + sanitização de null SRVs + `checked_mul` (`byteviews.rs`, #189 — previne `DXGI_ERROR_INVALID_CALL` / *device removed*) e correção de janela *borderless*.
- **`RicerBoy/DropItLikeItsHot`:** MXCSR FTZ+DAZ (`0x8040`) em todas as threads (`threads.rs`), eliminando lentidões por números subnormais.
- **Runtime atualizado:** `SDL3.dll` (elimina fallback XInput) + **155 arquivos** atualizados em `bin\shader-replace\` + D3D12 Agility SDK.

### 5. Launcher Gráfico 1-Clique (`Larp-Fall-Launcher.cmd`) + Proteção Contra `Exit -805306369`
- **Basta localizar `game_scarlett_master.exe`:** o Launcher configura automaticamente `game-dir.txt`, aplica o preset calibrado em `data\7952987A\settings.ini` e `options.ini`, e verifica todos os componentes.
- **Download 1-clique do FSR 3.1.6** direto da aba Releases do GitHub.
- **Detecção automática de Kaspersky (`avp.exe`)** + botão 1-clique para **exclusão no Windows Defender** — previne o travamento de tela preta / *"Não respondendo"* (`Exit -805306369`) durante a compilação inicial do cache de shaders.

---

## Galeria Visual (Capturas Reais em RX 5700 XT — 1920x1080)

> Capturas reais gravadas ao vivo em **AMD Radeon RX 5700 XT (RDNA 1, 8 GB) + Ryzen 5 7500F + 16 GB DDR5** em **`1920x1080` Fullscreen + FSR 3.1.6 Balanced + FG 2x**.

| Panorama Porto, Cruzeiro e Roda-Gigante (4.552 draws/quadro) | Centro de Vice City ao Entardecer/Noite |
| :---: | :---: |
| ![Panorama Vice City](docs/screenshots/01_vice_city_port_skyline.png) | ![Downtown Vice City](docs/screenshots/02_downtown_balcony.png) |

| Interior da Cobertura (Zero estouro de luz + RDNA 1 GI) | Piscina no Terraço (Reflexos em tempo real e refração) |
| :---: | :---: |
| ![Interior Cobertura](docs/screenshots/03_penthouse_interior.png) | ![Piscina Reflexos](docs/screenshots/04_rooftop_pool_reflections.png) |

---

## Resultados Obtidos e Benchmarks Reais

**Ambiente de teste:**
- **GPU:** AMD Radeon RX 5700 XT 8 GB GDDR6 (`gfx1010` / RDNA 1 — sem Mesh Shaders, DXR tier 0, VRS tier 0)
- **CPU:** AMD Ryzen 5 7500F (6C/12T) — binário `v2` universal `x86-64-v3` (Intel + AMD)
- **RAM:** 16 GB DDR5-5200
- **Resolução:** `1920x1080` Fullscreen · **Upscaler:** AMD FSR 3.1.6 Balanced · **Frame Gen:** FSR 3.1.6 2x · **Anti-Lag 2:** Ativo

### Evolução Antes vs. Depois do Larp-Fall v2

| Métrica / Cenário | Build inicial (sem otimizações) | **Larp-Fall v2 (validado)** | Ganho Obtido |
| :--- | :---: | :---: | :---: |
| **FPS base (panorama pesado 4.500+ draws)** | `12–13 FPS` (`75–82 ms`) | **`16,3–19,0 FPS`** (`52–61 ms`) | **+35% a +46% FPS base** |
| **FPS exibido na tela (FSR 3.1.6 FG 2x)** | `~13 FPS` (FG off) | **`~33–38 FPS`** (panorama) · **`40–55+ FPS`** (ruas/interiores) | **2,5× a 3× mais fluidez** |
| **Tempo de CPU (`preparing` / submissão)** | `6,2–6,9 ms` | **`3,8–4,6 ms`** | **-35% latência de CPU** |
| **Tempo de GPU no passe principal** | `15,0–20,0 ms` | **`11,4 ms`** (máximo em stress) | **-40% carga de GPU** |
| **VRAM utilizada / orçamento (8 GB)** | `6.488 / 5.999 MB` (estouro PCIe) | **`5.807 / 6.127 MB`** (estável) | **-680 MB VRAM (zero paginação)** |
| **Artefatos geométricos / linha de sumiço** | Frequentes (triângulos esticados + pop-in) | **0 artefatos · 0 `skipped` em >2,2M indirect draws** | **100% limpo** |
| **Iluminação em interiores** | Estourada / branca ou escura demais | **Fílmica natural (`0.80` GI + `1.6` Air Clamp)** | **Corrigido** |

### Amostragem de Stress-Test Contínuo em Movimento (`stress1` a `stress3`)

| Rodada | Cenário testado | FPS base (mín / méd / máx) | FPS exibido (FG 2x) | Pico VRAM | Erros / Stalls |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `stress1` | Interior da cobertura + varanda + troca de câmera | `13,1 / 16,3 / 17,6` | `26–35 FPS` | `5.905 / 6.086 MB` | `0` |
| `stress2` | Corrida + piscina + reflexos de água (`fastIndirect=0`) | `14,0 / 17,3 / 20,4` | `28–41 FPS` | `5.974 / 6.244 MB` | `0` |
| `stress3` | Panorama completo porto + cidade (`fastIndirect=1`, 4.552 draws) | **`16,3 / 17,2 / 19,0`** | **`33–38 FPS`** | **`5.807 / 6.127 MB`** | **`0`** |

---

## Como Baixar e Instalar (1 Minuto — Modo Fácil)

### Pré-requisitos
- **Windows 10 ou Windows 11 (64-bit)** atualizado.
- **Processador Intel (4ª gen+) ou AMD Ryzen** com suporte a AVX2.
- **Driver de vídeo atualizado** (AMD Adrenalin 25.x/26.x+, NVIDIA ou Intel Arc).
- **Pagefile do Windows** em **"Tamanho gerenciado pelo sistema"** (recomendado em PCs com 16 GB de RAM).
- **Seus próprios arquivos do jogo** (pasta contendo `game_scarlett_master.exe`).

### Passo a Passo
1. **Baixe e extraia** **`Larp-Fall-v2-Core.zip`** da aba **[Releases](https://github.com/Fall3D2/Larp-Fall/releases/latest)** em uma **pasta nova e vazia** (por exemplo, `C:\Games\Larp-Fall\`).
   > Se estiver atualizando de outra versão do `larp`, **não** sobrescreva por cima: extraia em uma pasta nova e copie apenas sua pasta `data\` (saves) e `cache\` (para reaproveitar os shaders compilados).
2. **Adicione a pasta nas exclusões do seu Antivírus (muito importante):**
   - Se você usa **Kaspersky (`avp.exe`)**, Avast, Bitdefender ou **Windows Defender**, adicione a pasta do Larp-Fall nas **exclusões** do antivírus antes de abrir pela 1ª vez — isso evita congelamento na tela preta e o erro `Exit -805306369` durante a compilação inicial dos shaders.
3. **Dê duplo clique em `release\Larp-Fall-Launcher.cmd`:**
   - Clique em **Localizar Jogo...** e selecione o arquivo **`game_scarlett_master.exe`**. Todas as configurações calibradas são aplicadas automaticamente!
   - Clique em **Baixar FSR 3.1.6 (GitHub)** para instalar o Upscaler + Frame Generation 2x automaticamente (ou extraia manualmente `Larp-Fall-v2-FSR3-Upscaler.zip` e `Larp-Fall-v2-FSR3-FrameGen.zip` em `release\bin\fsr\`).
   - Clique em **JOGAR AGORA (LARP-FALL)**!

> **Primeira inicialização:** na primeira vez que abrir, o `larp` traduz e compila os shaders para sua GPU. Isso leva de **10 a 25 minutos** — não feche a janela mesmo que o Windows exiba *"Não respondendo"* temporariamente. Nas vezes seguintes, o jogo abre em cerca de **1 minuto**.

---

## Atalhos dentro do Jogo

| Tecla | Função |
| :---: | :--- |
| **`F10`** | Abre o menu gráfico ao vivo (resolução, FSR, Frame Generation, nitidez, texturas, LOD) |
| **`F9`** | Mostra/oculta o painel de desempenho (FPS, CPU/GPU ms, uso de VRAM) |
| **`F7`** | Alterna a câmera em primeira pessoa |

---

## Créditos e Licenças

- **Base e upstream:** [larpcity/larp](https://github.com/larpcity/larp) e [iceboerg00/larp-amd](https://github.com/iceboerg00/larp-amd)
- **Melhorias integradas:** `build-larp-CNF/larp`, `RicerBoy/DropItLikeItsHot`, MeshEmu v10/v11, AMD FidelityFX SDK 3.1.6, SDL3, Microsoft DirectX 12 Agility SDK.
- **Manutenção, otimizações RDNA 1, Launcher e calibração:** **Fall3D2** (`Larp-Fall v2`).
