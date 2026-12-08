# Larp-Fall

**Larp-Fall** é um fork do **larp** (baseado na linha [iceboerg00/larp-amd](https://github.com/iceboerg00/larp-amd) e [larpcity/larp](https://github.com/larpcity/larp)), desenvolvido e calibrado especialmente para trazer **compatibilidade real, gráficos fotorrealistas sem artefatos e estabilidade em placas AMD RDNA 1 (série RX 5000 — como a RX 5700 / RX 5700 XT 8 GB)**, que oficialmente não são suportadas no `larp-amd` padrão por não possuírem *Mesh Shaders* nem *Ray Tracing* em hardware — funcionando também em placas **RDNA 2/3/4, NVIDIA e Intel**.

> **Aviso legal:** Este repositório **não contém arquivos, código proprietário ou assets de nenhum jogo**. Você deve fornecer seus próprios arquivos. O **Larp-Fall** não é afiliado nem endossado por nenhuma desenvolvedora ou publicadora.

**[Baixar Larp-Fall v1.0.5 para Windows x64](https://github.com/Fall3D2/Larp-Fall/releases/tag/v1.0.5)**

Em **Assets**, escolha **Larp-Fall-v1.0.5-Windows-x64.zip**. Extraia o ZIP inteiro e abra **`series-x.cmd`**. O launcher instala `larp.exe` e `d3d12.dll` recompilados para uma base x64 comum a processadores Intel e AMD. Na primeira execução, ele baixa e valida os componentes de suporte da v1.0.0.

O padrão é o motor Larp Enhanced 1.2.0 com o MeshEmu, no perfil Xbox Series X. Os binários usam o mesmo código-fonte do motor e da DLL do Enhanced local, compilado para x64 portátil sem dependência global de AVX2. A compatibilidade do jogo, dos drivers e dos complementos continua sujeita aos requisitos de cada componente.

---

## Destaques do Larp-Fall (Foco em RDNA 1 / 8 GB VRAM)

Enquanto builds padrão bloqueiam ou sofrem com tela escura, artefatos de geometria e travamentos em placas **RX 5000 (RDNA 1)**, o **Larp-Fall** integra em um único pacote:

1. **Emulação de Mesh Shaders otimizada para RDNA 1 (`d3d12.dll` / MeshEmu C++ AVX2 + LTCG):**
   - Caminho rápido `MESHEMU_FAST_INDIRECT=1` no `EmulateIndirect` (reduz em 33% as barreiras de pipeline de GPU no *slow-path* mantendo o buffer completo de 256 MB por *draw* — **zero triângulos esticados e zero artefatos em movimento**).
   - Cache `thread_local` *lock-free* de 64 entradas em `FindEmu` (validado por `g_psoEpoch` atômico), eliminando ~99% da disputa de *mutex* nas ~3.000–5.000 chamadas/quadro de `SetPipelineState`.
   - *Diff* de *root arguments* e remoção de pacotes redundantes de topologia `TRIANGLELIST` no `FlushBatch`.
   - Compilação assíncrona de PSOs em 2 threads de baixa prioridade (`THREAD_PRIORITY_BELOW_NORMAL`), eliminando congelamentos no *render thread*.
2. **Iluminação Global Dinâmica dedicada para RDNA 1 (`ambient_rdna1.rs`):**
   - 6 shaders HLSL `cs_5_1` nativos (`Radiance`, `Resolve` e `Air`) com **Depth Crease AO** e **Indoor Air Clamp** — restaura luz indireta realista, sombras de contato profundas, nuvens volumétricas e **elimina 100% do estouro de brilho ao entrar em interiores**.
   - Calibrado fisicamente (`LARP_RDNA1_AMBIENT = 0.80`, `SHADE = 1.15,0.65`, `AIR = 1.6`, `exposure = default 0.0 EV`) para contraste fílmico ACES real (sem aspecto "plástico").
3. **O melhor de todos os forks consolidado no núcleo Rust (`larp.exe` — `znver4` + LTO + `mimalloc`):**
   - **`build-larp-CNF/larp`:** *detiling/tiling* rápido por faixas coalescidas (`texture.rs`, PR #1716), reuso de buffer `thread_local!` no BCPack (`bcpack.rs`) e cache *lock-free* com deduplicação `Flight` (`cache.rs`).
   - **`iceboerg00/larp-amd`:** guarda de 4 GiB + sanitização de null SRVs + `checked_mul` (`byteviews.rs`, PR #189 — previne `DXGI_ERROR_INVALID_CALL` / *device removed*) e correção de janela *borderless*.
   - **`larpcity/larp`:** correção de ordenação `Acquire`/`Release` no *seqlock* de *readbacks* (`readbacks.rs`, PR #1774), deduplicação de estado fixo (`draw.rs`), descarte de listas vazias, heaps compartilhados de 16 MiB (`-433 MB` VRAM) e correção de `realloc` (`copystat.rs`).
   - **`RicerBoy/DropItLikeItsHot`:** MXCSR FTZ+DAZ (`0x8040`) em todas as threads (`threads.rs`), eliminando lentidões por números subnormais.
4. **Preset pronto para 8 GB de VRAM (`release/presets/rdna1-8gb/settings.ini`):**
   - **1920x1080 Fullscreen** com **AMD FSR 3.1.6 Balanced + Frame Generation 2x + Anti-Lag 2**.
   - `stream_budget = 2000`, `lod_scale = 0.75`, `small_cull_threshold = 1`, `max_tex_upgrades_per_frame = 10` e `texture_detail = 1 level down` + `manual_mip_bias = -1` (texturas nítidas em 1080p sem linha de corte/sumiço ao andar ou dirigir).

---

## Galeria Visual (Capturas reais em RX 5700 XT — 1920x1080)

> Todas as capturas abaixo foram gravadas ao vivo em **AMD Radeon RX 5700 XT (RDNA 1, 8 GB) + Ryzen 5 7500F + 16 GB DDR5** durante testes de movimento, interiores e panoramas pesados.

| Panorama Porto, Cruzeiro e Roda-Gigante (4.552 draws/quadro) | Centro de Vice City ao Entardecer/Noite |
| :---: | :---: |
| ![Panorama Vice City](docs/screenshots/01_vice_city_port_skyline.png) | ![Downtown Vice City](docs/screenshots/02_downtown_balcony.png) |

| Interior da Cobertura (Zero estouro de luz + RDNA 1 GI) | Piscina no Terraço (Reflexos em tempo real e refração) |
| :---: | :---: |
| ![Interior Cobertura](docs/screenshots/03_penthouse_interior.png) | ![Piscina Reflexos](docs/screenshots/04_rooftop_pool_reflections.png) |

---

## Dados de Benchmark e Amostragens Reais

**Ambiente de teste:**
- **GPU:** AMD Radeon RX 5700 XT 8 GB GDDR6 (`gfx1010` / RDNA 1 — sem Mesh Shaders, DXR tier 0, VRS tier 0)
- **CPU:** AMD Ryzen 5 7500F (6C/12T Zen 4)
- **RAM:** 16 GB DDR5-5200
- **Resolução:** `1920x1080` Fullscreen · **Upscaler:** AMD FSR 3.1.6 Balanced · **Frame Gen:** FSR 3.1.6 2x · **Anti-Lag 2:** Ativo

### Evolução antes vs. depois do Larp-Fall

| Cenário / Métrica | Build inicial (sem otimizações) | Larp-Fall v1.0.0 (final validado) | Ganho / Melhoria |
| :--- | :---: | :---: | :---: |
| **FPS base (panorama pesado 4.500+ draws)** | `12–13 FPS` (`75–82 ms`) | **`16,3–19,0 FPS`** (`52–61 ms`) | **+35% a +46% FPS base** |
| **FPS exibido na tela (FSR 3.1.6 FG 2x)** | `~13 FPS` (FG off) | **`~33–38 FPS`** (panorama) · **`40–55+ FPS`** (interiores/ruas) | **2,5× a 3× mais fluidez** |
| **Tempo de CPU (`preparing` / submissão)** | `6,2–6,9 ms` | **`3,8–4,6 ms`** | **-35% latência de CPU** |
| **Tempo de GPU no passe principal** | `15,0–20,0 ms` | **`11,4 ms`** (máximo em stress) | **-40% carga de GPU** |
| **VRAM utilizada / orçamento** | `6.488 / 5.999 MB` (estouro PCIe) | **`5.807 / 6.127 MB`** (folga estável) | **-680 MB VRAM (zero paginação)** |
| **Artefatos geométricos / linha de sumiço** | Frequentes (triângulos esticados + pop-in) | **0 artefatos · 0 `skipped` em >2,2M indirect draws** | **100% limpo** |
| **Iluminação em interiores** | Estourada / branca ou escura demais | **Fílmica natural (`0.80` GI + `1.6` Air Clamp)** | **Corrigido** |

### Amostragem de stress-test contínuo em movimento (`stress1` a `stress3`)

| Rodada | Cenário testado | FPS base (mín / méd / máx) | FPS exibido (FG 2x) | Pico VRAM | Erros / Stalls |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `stress1` | Interior da cobertura + varanda + troca de câmera | `13,1 / 16,3 / 17,6` | `26–35 FPS` | `5.905 / 6.086 MB` | `0` |
| `stress2` | Corrida + piscina + reflexos de água (`fastIndirect=0`) | `14,0 / 17,3 / 20,4` | `28–41 FPS` | `5.974 / 6.244 MB` | `0` |
| `stress3` | Panorama completo porto + cidade (`fastIndirect=1`, 4.552 draws) | **`16,3 / 17,2 / 19,0`** | **`33–38 FPS`** | **`5.807 / 6.127 MB`** | **`0`** |

---

## Como Baixar e Instalar (Passo a Passo)

### Pré-requisitos
- **Windows 10 ou Windows 11 (64-bit)** atualizado.
- **Driver AMD Adrenalin atualizado** (recomendado 25.x/26.x ou mais recente).
- **Arquivo de paginação do Windows (Pagefile)** em **"Tamanho gerenciado pelo sistema"** (o jogo precisa de pelo menos 11 GB de *commit* livre em PCs com 16 GB de RAM).
- **Seus próprios arquivos do jogo** (pasta contendo `game_scarlett_master.exe`).

### Instalação rápida no Windows

1. Baixe **Larp-Fall-v1.0.5-Windows-x64.zip** em [Releases](https://github.com/Fall3D2/Larp-Fall/releases/tag/v1.0.5).
2. Extraia os arquivos em uma pasta gravável e abra **`series-x.cmd`** na raiz.
3. Aponte para a pasta que já contém `game_scarlett_master.exe`. O launcher
   guarda o caminho e aplica o preset só quando ainda não há um `settings.ini`.
4. Abra **`series-x.cmd`** nas próximas partidas. O log fica em
   `release/logs/play.log`. O launcher usa o perfil Xbox Series X.cmd -SeriesS`.

Se já tiver baixado o Core, deixe **Larp-Fall-v1.0.0-Core.zip** ao lado de
`series-x.cmd` para reaproveitá-lo. `series-x.cmd -InstallOnly` prepara o Core.
`series-x.cmd -CheckOnly` confere uma instalação existente sem iniciar o jogo.

Os complementos FSR continuam disponíveis na [v1.0.0](https://github.com/Fall3D2/Larp-Fall/releases/tag/v1.0.0).
Para usá-los, extraia os dois ZIPs em `release/bin/fsr/`; em uma instalação já
configurada, ajuste a escala e a geração de quadros no menu F10. Para migrar de uma versão anterior, extraia a v1.0.5 em uma pasta nova. Rode series-x.cmd -InstallOnly e copie apenas release/data/ da instalação anterior.

#### Ativar o conversor em RDNA 1

Ao indicar a pasta do jogo, o launcher procura larp-enhanced-v1.2.0/Larp/bin/meshemu/tools dentro dela e importa automaticamente o conversor validado. A DLL proxy vem no pacote. Se já tiver o conversor v10/v11 em outra instalação,
importe a pasta que contém `meshemu-conv.exe` e `dxcompiler.dll` com:

```cmd
series-x.cmd -InstallOnly -MeshEmuFrom "D:\OutraInstalacao\bin\meshemu\tools"
```

A importação verifica os dois SHA-256 e cria o marcador `corner.txt`.
O conversor é um componente separado do ZIP. Use `-CheckOnly -RequireMeshEmu`
para verificar a instalação sem abrir o jogo. Quando o Windows identifica uma
única GPU PCI Radeon RX 5000, o launcher faz essa checagem antes de abrir o jogo.
Em sistemas com várias GPUs, passe `-RequireMeshEmu` explicitamente.

Para diagnosticar tela preta, confira `release/logs/play.log`,
`release/bin/meshemu/meshemu.log` e `release/bin/meshemu/convert.log`.


### Atalhos dentro do jogo
- **`F10`**: abre o menu gráfico ao vivo (permite alternar FSR entre `balanced` e `performance`, ligar/desligar Frame Generation `2x`, ajustar nitidez e exposição em tempo real).
- **`F9`**: exibe o painel de FPS, tempo de CPU/GPU e uso de VRAM.
- **`F7`**: alterna câmera em primeira pessoa.

---

## Parâmetros Principais Configurados no Larp-Fall

### Variáveis de ambiente (`release\bin\launch.ps1`)
| Variável | Valor no Larp-Fall | Função |
| :--- | :---: | :--- |
| `LARP_RDNA1_AMBIENT` | `0.80` | Intensidade fisicamente calibrada da GI dinâmica em RDNA 1 |
| `LARP_RDNA1_AMBIENT_SHADE` | `1.15,0.65` | Oclusão de contato (Depth Crease AO) em cantos, sombras e vegetação |
| `LARP_RDNA1_AMBIENT_AIR` | `1.6` | Teto atmosférico (impede estouro de luz em interiores) |
| `LARP_MESH_CORNER` | `1` | Habilita *corner draws* diretos em 1 passo no MeshEmu |
| `LARP_MESHEMU_QUEUES` / `LARP_ONE_QUEUE` | `1` / `1` | Fila unificada estável para emulação de Mesh Shaders em RDNA 1 |
| `LARP_NO_LIVE_QUADS` | `all` | Proteção total contra *device removed* (`0x887A0006`) em pixel shaders AMD |
| `LARP_TEXTURE_AT_CACHE` | `1` | Cache *lock-free* por thread para `placed_textures` |
| `LARP_HOST_RAM_FLOOR_MB` | `1280` | Reserva 1,25 GB de RAM física livre (evita `E_OUTOFMEMORY` em 16 GB RAM) |
| `LARP_PIPELINES_ON_DEMAND` | `1` | Compila pipelines sob demanda (boot rápido em ~70s) |
| `LARP_PIPELINE_WAIT_MS` | `1` | Limita espera máxima no *render thread* a 1 ms para pipelines novos |
| `LARP_KEPT_MIPS_MB` | `64` | Mantém mips críticos residentes sem pressionar a VRAM |
| `LARP_ANTILAG2` | `1` | Ativa AMD Anti-Lag 2 nativo para reduzir latência com FSR FG 2x |
| `LARP_DISPLAY_MODE` | `fullscreen` | Tela cheia exclusiva para melhor *frame pacing* |

### Configurações gráficas (`release\presets\rdna1-8gb\settings.ini` + `options.ini`)
- `resolution = 1920x1080`, `frame_rate = 30` (clock nativo do console → até **60 FPS** suaves com `frame_generation = 2x`)
- `upscaler = fsr`, `upscaler_mode = balanced`, `upscaler_sharpening = 0.4`, `manual_mip_bias = -1`
- `texture_detail = 1 level down` (mips nativos para 1080p — economiza >1 GB de VRAM mantendo placas e texturas nítidas)
- `stream_budget = 2000`, `lod_scale = 0.75`, `small_cull_threshold = 1`, `grass_lod = 0.5`, `max_tex_upgrades_per_frame = 10` (elimina a linha de corte/sumiço ao andar ou dirigir)
- `exposure = default` (`0.0 EV`), `lighting_quality = medium`, `directional_shadow_quality = low`, `local_shadow_quality = low`, `volumetrics_quality = low`

---

## Solução de Problemas (FAQ)

| Sintoma | Solução |
| :--- | :--- |
| **Quedas bruscas de FPS em placas de 8 GB** | Feche programas pesados em segundo plano que consomem VRAM (navegadores com muitas abas, slicers 3D, gravadores). Em testes, fechar apps de fundo liberou mais de **1 GB de VRAM**. |
| **Quer mais FPS em áreas muito densas** | Aperte **`F10`** dentro do jogo e mude `upscaler_mode` de `balanced` para **`performance`**. |
| **Artefatos raros em algum shader indireto específico** | Defina `$env:MESHEMU_FAST_INDIRECT = '0'` em `bin\launch.ps1` para forçar limpeza explícita de `kDrawArgs` antes de cada *indirect dispatch*. |
| **Erro `"memory allocation of ... bytes failed"`** | Coloque o arquivo de paginação do Windows em **"Gerenciado pelo sistema"** (necessário em PCs com 16 GB de RAM). |
| **Notebooks com GPU integrada + dedicada** | Em **Configurações do Windows → Sistema → Tela → Elementos gráficos**, adicione `bin\larp.exe` como **Alto desempenho**. |
| **Aviso de segurança** | ⚠️ **Nunca execute scripts copiados de comentários em issues** (`iex`, `irm`, comandos PowerShell desconhecidos). Baixe apenas releases oficiais ou compile do código-fonte. |

---

## Compilando os binários da release

1. Baixe e extraia **Larp-Fall-v1.0.2-Source.zip** dos [assets da release](https://github.com/Fall3D2/Larp-Fall/releases/tag/v1.0.2). Esse ZIP contém as fontes exatas do motor e do MeshEmu distribuídos nesta versão.
2. Abra um **x64 Native Tools Command Prompt for Visual Studio** com MSVC, Windows SDK e Rust via `rustup`. Execute **`Build-Portable.cmd`** na pasta extraída.
3. Os binários ficam em `source/larp-fall/target/x86_64-pc-windows-msvc/release/larp.exe` e `source/meshemu/d3d12.dll`. Use `Package-Launcher.ps1 -LarpExe <exe> -MeshEmuDll <dll>` a partir deste repositório para montar o ZIP do launcher.

O Rust usa `target-cpu=x86-64`. Os caminhos SIMD que detectam AVX2 em tempo de execução continuam ativos. A DLL usa a base SSE2 do MSVC x64.

---

## Créditos e Licença

O **Larp-Fall** é construído sobre o trabalho incrível da comunidade:
- **[iceboerg00/larp-amd](https://github.com/iceboerg00/larp-amd)** — base de referência AMD, correções de `byteviews` (#189) e melhorias de estabilidade.
- **[larpcity/larp](https://github.com/larpcity/larp)** — camada principal, correção de *seqlock* de *readbacks* (#1774), otimizações de listas vazias e heaps compartilhados de 16 MiB.
- **[build-larp-CNF/larp](https://github.com/build-larp-CNF/larp)** — reescrita rápida de *detiling* de texturas (#1716), reuso de buffer no BCPack e deduplicação `Flight` no cache.
- **[VIctory-RDNA1-Hybrid](https://github.com/Marvisak/VIctory)** — base da iluminação global dinâmica para placas RDNA 1.
- **[RicerBoy/DropItLikeItsHot](https://github.com/RicerBoy/DropItLikeItsHot)** — otimização MXCSR FTZ+DAZ (`0x8040`) nas threads.

Licenciado sob **GPL-3.0-or-later**. Veja o arquivo [LICENSE](LICENSE).
