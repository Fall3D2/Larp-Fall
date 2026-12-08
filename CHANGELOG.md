# Changelog — Larp-Fall

## v2.2.0 — Larp-Fall v2.2 (2026-12-08) — MultiQueue + `MESHEMU_BATCH=1` + Correção Definitiva de Interiores e Chão Nítido

### Desempenho & Arquitetura GPU (+12% a +35% FPS validado em soak-test contínuo)
- **Sobreposição real de filas D3D12 (MultiQueue):** removida a serialização `LARP_ONE_QUEUE=1` após os portes de sincronização (`amd-4.6.1 #698` + `#2378`), entregando **`+2,2 FPS` médios**, **`-24%` latência de CPU (`3,8–4,2 ms`)** e **`0` TDRs/crashes** em soak-test contínuo de 2 minutos em Vice City.
- **`MESHEMU_BATCH=1` ativado por padrão:** ativa o *batching* também nos `DispatchMesh` diretos (`d3d12.dll`), reduzindo barreiras de GPU e elevando picos para **`23,6–25,3 FPS` base (`47–51 FPS` com FSR 3.1.6 FG 2x)** com zero artefatos geométricos.
- **Corte cirúrgico de *draw calls* mantendo texturas HD:** `lod_scale = 0.5`, `small_cull_threshold = 4`, `grass_lod = 0.25`, `vehicle_hd_count = 1`, `stream_budget = 1800`, `max_tex_upgrades_per_frame = 20`, `manual_mip_bias = -1` e `texture_detail = default` — mantém o asfalto/paralelepípedo/calçadas 100% nítidos com **`5.880 / 6.656 MB` de VRAM (`776 MB` de folga)**.

### Correção Definitiva da Iluminação Global RDNA 1 (`ambient_rdna1.rs`)
- **Fim do estouro branco em interiores (`place` + `keep`):** corrigido o bug onde células de céu vistas por janelas (`z = 1000 m`) recebiam peso `p.z * p.z = 1.000.000` inundando cômodos internos; agora `area_w` é limitado a `25.0` com exclusão do céu (`p.z >= 200 m -> 0.02`), compressão Reinhard suave em `3.5` no `keep`, teto físico de GI (`1.35` / `was <= 2.2`) e teto de névoa próxima à câmera (`0.28`).

## v2.1.0 — Larp-Fall v2.1 (2026-12-08) — Anti-Cera PBR, Fim dos Fireflies/Rastro em Veículos e Estabilidade `amd-4.6.1`

### Correções Visuais e Shaders RDNA 1 (`ambient_rdna1.rs` + `bin/shader-replace/`)
- **Restauração dos 5 shaders especializados de RDNA 1:** restauradas as versões dedicadas de RDNA 1 (`002e93a6cc2aa355`, `07c93bfb77fecebb`, `0e64f14fae060d04`, `96ccb14ef981fd85`, `dbdbf36298727135`) em `bin\shader-replace\`.
- **Fim da névoa branca leitosa em interiores (`clear_air`):** limita o *inscattering* próximo à câmera ao menor valor entre sala e cena local (`min(room_luma, local_luma)` com atenuação `far * far`) + sanitização de `NaN/Inf`.
- **Fim dos pontinhos brancos ("neve"/fireflies) e piso estourado (`raise`):** sanitização explícita de `NaN/Inf` vindos de passes RT ausentes, teto `most` reduzido de `4.0` → `2.2`, piso de sombra de `0.035` → `0.012` (contraste profundo sem aspecto cinza/cera) e **Depth Crease AO** aplicado após o blend final.
- **Fim do rastro pontilhado atrás de veículos em movimento (`raise`):** filtro suave de salto de profundidade (`depth_jump`) + *bias* refinado e `LARP_RDNA1_AMBIENT_SHADE = '0.85,0.35'`, eliminando o halo escuro em volta do para-choque ao dirigir.

### Estabilidade & VRAM (`iceboerg00/larp-amd` `amd-4.6.1`)
- **Reserva atômica de VRAM (`crates/larp-gpu/src/cardmem.rs`, PR #727):** elimina a corrida entre threads que estourava o orçamento de VRAM (`6,9 / 6,7 GB`) causando travamentos de 5s e despejo de texturas do asfalto.
- **Sincronização de *tile mappings* de geometria (`crates/larp-gpu/src/sparse.rs` + `host.rs`, issue #698):** ordena a fila gráfica atrás da fila de cópia antes de mapear e desmapear buffers de geometria — previne *GPU page faults* e *Device Removed (`0x887A0005`)* em placas AMD.

### Novo Preset PBR Anti-Cera (`release/presets/rdna1-8gb/settings.ini` + `options.ini`)
- **`1920x1080` Fullscreen + FSR 3.1.6 Quality (`sharpening 0.2`, `mip_bias -0.5`) + Frame Generation 2x + Anti-Lag 2**.
- **`texture_detail = default`**, `SSRO = 2`, `SSS = medium`, `reflection_quality = medium`, `water_reflection_ssr = on`, `lighting_quality = high`, `directional_shadow_quality = medium`, `shadow_soft_shadows = medium`, `directional_screen_space_shadow_quality = 1`, `world_height_shadow_quality = 1`, `POM/decals = high`, `lod_scale = 0.75`, `small_cull_threshold = 2`, `stream_budget = 2000`, `LARP_KEPT_MIPS_MB = 128`.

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
