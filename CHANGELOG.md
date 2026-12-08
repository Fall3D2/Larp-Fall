# Changelog — Larp-Fall

## v2.0.0 — Larp-Fall v2 (2026-12-08) — Universal Intel + AMD, MeshEmu Embutido, Launcher 1-Clique e Portes `v1.2.6-rc.2`

### Compatibilidade Universal & Correções Críticas de Instalação
- **Compatibilidade total com processadores Intel + AMD (`-C target-cpu=x86-64-v3`):** `larp.exe` agora é compilado para `x86-64-v3` (AVX2 + FMA + BMI1/2, sem AVX-512), funcionando perfeitamente em **Intel (4ª a 14ª geração / Core Ultra)** e **AMD Ryzen (Zen 1 a Zen 5)**.
- **MeshEmu Tools 100% embutidos no pacote (`release/bin/meshemu/tools/`):** incluídos `meshemu-conv.exe`, `dxcompiler.dll`, `corner.txt`, `corner-filter.txt` e licenças — resolve definitivamente os erros `MeshEmu v10/v11 ausente ou incompleto` e `AVISO: Conversor MeshEmu ausente`.
- **Auto-configuração no primeiro boot (`launch.ps1` + `Larp-Fall-Launcher.cmd`):** aplica automaticamente o preset calibrado (`settings.ini` + `options.ini`) ao localizar `game_scarlett_master.exe` — basta apontar o executável e jogar.
- **Detecção de Antivírus (`avp.exe` Kaspersky) e Exclusão Defender:** alerta o usuário automaticamente quando o Kaspersky está ativo (principal causa de tela preta / congelamento `Exit -805306369` durante a compilação inicial de shaders) e oferece botão 1-clique para exclusão no Windows Defender.

### Novo Instalador & Launcher (`release/Larp-Fall-Launcher.cmd`)
- **Interface gráfica 1-clique (Windows Forms dark):** seleciona a pasta do jogo (`game_scarlett_master.exe`), verifica o status de todos os componentes (`larp.exe`, `d3d12.dll`, `SDL3.dll`, FSR 3.1.6, MeshEmu, presets), baixa os pacotes FSR 3.1.6 direto da Release do GitHub, aplica o preset RDNA 1 8 GB, edita gráficos/GI e gera ZIP de diagnóstico.

### Melhorias portadas de `larpcity/larp` v1.2.5 / v1.2.6-rc.2 (Cache: NONE — 100% compatível com cache de shaders)
- **Fix de corrida em *sparse unmaps* (`crates/larp-gpu/src/host.rs`, upstream #2378):** `tiles_send` agora sincroniza `behind_copies(GRAPHICS)` antes de desmapear tiles reservados também fora do modo estrito, evitando corrupção de texturas/buffers de streaming recém-copiados.
- **Normalização de *Enhanced Barriers* (`crates/larp-gpu/src/barriers.rs`, upstream #2389):** impede combinações inválidas da especificação D3D12 (`SYNC_NONE` com acesso != `ACCESS_NO_ACCESS` e `SYNC_ALL` combinado com outras flags como `SYNC_COPY`), ampliando com segurança para `SYNC_ALL`.
- **Trava real do `lod_scale` (`crates/larp-game/src/hooks.rs`, `crates/larp-hle/src/settings.rs`, `apps/larp/src/hooks.rs`, `apps/larp/src/run.rs`, upstream #1937):** impede que o *LOD start-up* (`1.0`) e um *subsystem init* (`0.0`) sobrescrevam o `lod_scale` configurado em `settings.ini`, mantendo a distância de detalhes consistente por toda a sessão.
- **Deduplicação *zero-alloc* em copybacks (`crates/larp-gpu/src/copyback.rs`, upstream #2226):** substitui a alocação temporária `Vec<&Arc<HostTexture>>` por verificação *in-place* `first_pointer` por quadro.
- **Reuso de buffer scratch em `bufobj` (`crates/larp-gpu/src/bufobj.rs`, upstream #2338):** reutiliza `MEETING_SCRATCH` (`thread_local!`) nas remoções e substituições de intervalos de objetos de buffer, reduzindo pressão no alocador.

## v1.0.0 (2026-12-07) — Lançamento Inicial (RDNA 1 Edition)

### MeshEmu (`source/meshemu/proxy.cpp` → `release/bin/d3d12.dll`)
- **Compilação otimizada:** MSVC `/O2 /Ob3 /Oi /Ot /GL /Gw /arch:AVX2 /LTCG` com zero avisos.
- **`FindEmu` lock-free (cache `thread_local` de 64 entradas):** utiliza `g_psoEpoch` atômico para evitar `std::shared_lock<std::shared_mutex>(g_psoMu)` em ~99% das chamadas de `SetPipelineState`.
- **Roteamento seguro de *indirect draws*:** *VS-mode* (`vtxBytes == 0`) usa `BatchedEmulateIndirect` (8-way × 3 MB); *slow-path* (`vtxBytes > 0`) usa `EmulateIndirect` com o *scratch buffer* completo de 256 MB + `MESHEMU_FAST_INDIRECT=1` (33% menos barreiras de GPU, 0 sobreposição de vértices e 0 artefatos em movimento).
- **`FlushBatch` otimizado:** diff de *root signature* e `ApplyGfxArgs(self, s->gfx.args, cur)` ao final de cada lote, pulando também `IASetPrimitiveTopology(TRIANGLELIST)` redundantes.
- **`AsyncPsoWorker`:** compilação assíncrona de PSOs em 2 threads de baixa prioridade (`THREAD_PRIORITY_BELOW_NORMAL`), evitando travamentos no *render thread*.
- **`CopyRootArgs` & `ScratchReadState`:** cópia reduzida apenas aos argumentos ativos e remoção de `COPY_SOURCE` fora de modo *profile*.

### Camada Rust (`source/larp-fall/` → `release/bin/larp.exe`)
- **Iluminação Global Dinâmica RDNA 1 (`crates/larp-gpu/src/ambient_rdna1.rs`):** portado e calibrado com 6 shaders HLSL `cs_5_1` (`Radiance`, `Resolve`, `Air`), Depth Crease AO, Indoor Air Clamp e suporte a `R11G11B10_FLOAT` + `R16G16B16A16_FLOAT` com *fallback* de profundidade.
- **Proteção contra *device removed* em buffer views (`crates/larp-gpu/src/byteviews.rs`):** portado de `iceboerg00/larp-amd` (`f5642cc` / PR #189) — guarda de 4 GiB (`LIMIT = 0xFFFF_FFC0`), sanitização de null SRVs e `checked_mul`.
- **Correção de *seqlock* em readbacks (`crates/larp-gpu/src/copyback/readbacks.rs`):** portado de `larpcity/larp` (`590f3e7` / PR #1774) — ordenação `Acquire`/`Release` + *fences* e eliminação de corrida de hash em `closing()`/`check()`.
- **Detiling rápido de texturas (`crates/larp-formats/src/texture.rs`):** portado de `build-larp-CNF/larp` (PR #1716) — faixas coalescidas por padrão de *swizzle* RDNA2/Scarlett (49/49 testes unitários aprovados).
- **Reuso de buffer no BCPack (`crates/larp-formats/src/bcpack.rs`):** portado de `build-larp-CNF/larp` — buffer `thread_local!` (`RECORDS`, teto 8 MiB) eliminando alocações por textura.
- **Cache de pipelines concorrente (`crates/larp-pipeline/src/cache.rs`):** portado de `build-larp-CNF/larp` — caminho rápido *lock-free* para *hits* e deduplicação `Flight` por chave em *misses* (3/3 testes aprovados).
- **Otimizações de GPU & memória (`larpcity/larp`):** deduplicação de estado fixo (`draw.rs`, `54bf91a`), descarte de command lists vazias (`d964563`), heaps compartilhados de 16 MiB (`45ea36c`, `-433 MB` VRAM) e correção de `realloc` (`copystat.rs`, `7d92e86`).
- **MXCSR FTZ+DAZ (`crates/larp-loader/src/threads.rs`):** portado de `RicerBoy/DropItLikeItsHot` v1.2.3 — ativa `0x8040` via inline assembly em todo `DLL_THREAD_ATTACH`.

### Presets e Runtime (`release/`)
- Preset RDNA 1 8 GB calibrado em testes de estresse em movimento (`stress1`–`stress3`), eliminando linha de corte de streaming e mantendo VRAM estável abaixo do orçamento.
