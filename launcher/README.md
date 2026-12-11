# Larp-Fall Launcher 3.1

Launcher em WPF (Windows PowerShell 5.1, sem dependências) que substitui o launcher WinForms da v3.0.
Ele detecta a GPU direto no D3D12 e adapta o Larp-Fall a ela.

## O que mudou

| | v3.0 | 3.1 |
| --- | --- | --- |
| Interface | WinForms 640×500, 3 abas | WPF 1120×740, 5 páginas, animações e tema escuro |
| GPU | Nome via WMI (VRAM limitada a 4 GB) | Consulta ao D3D12: Mesh Shaders, SV_Barycentrics, DXR, Shader Model e VRAM real |
| MeshEmu | Sempre ligado | Automático: só em GPUs sem Mesh Shaders (pode ser forçado) |
| Variáveis `LARP_*` | Fixas para a RX 5700 XT, editadas por regex no `launch.ps1` | Montadas pela GPU, VRAM e RAM detectadas (`LarpFall.Core.psm1`) |
| Presets | 3, iguais para qualquer placa | 5 (Estável, Máximo FPS, Equilibrado, Alta Nitidez, Ultra 1440p) e um recomendado pela GPU |
| Extras | — | Forçar GPU dedicada, cache NVIDIA de 2 GB, limpar cache, verificar atualizações, ZIP de diagnóstico anônimo, página de apoio com QR do Pix |

## Análise do fork `cgz12345/larp-nomesh-patch` v0.6.0

A "identificação automática" do fork fica em `larp/crates/larp-gpu/src/host.rs` (`require_shader_caps`), dentro do motor.
Ao criar o device, ele consulta:

- `D3D12_OPTIONS7.MeshShaderTier` + `D3D12_FEATURE_SHADER_MODEL ≥ 6.6`. Sem isso, liga a **emulação de Mesh Shaders no tradutor de shaders** (`set_mesh_emulation`).
- `D3D12_OPTIONS3.BarycentricsSupported`. Sem isso, liga o **fallback sem baricêntricas** (`set_no_barycentrics`).
- `D3D12_OPTIONS5.RaytracingTier`. Abaixo de 1.1, segue sem RT (o fork define `LARP_ALLOW_NO_RT=1`).
- `VendorId` (0x1002/0x10DE). Liga os workarounds de AMD (`LARP_HEAP_FIRST_LANE`, `LARP_NO_LIVE_QUADS`) ou as formas de float da NVIDIA.
- VRAM física abaixo de 10 GiB: o orçamento de streaming cai automaticamente para ⅓ da VRAM (`pager.rs::auto_stream_budget`).

O que veio para o Larp-Fall:

- **A mesma consulta ao D3D12**, feita no launcher (`bin\gpu-probe.ps1`, em processo separado com tempo-limite).
- **Emulação só quando necessária.** O proxy MeshEmu (`bin\d3d12.dll`) do Larp-Fall sempre declara `MeshShaderTier 1 (emulated)`, inclusive em RDNA 2+/RTX, que têm Mesh Shaders nativos. Agora ele é desligado nessas placas (renomeado para `d3d12.meshemu-off.dll`) e religado nas que precisam.
- **Workarounds por fabricante.** Os ajustes de AMD só valem em AMD, e os de pré-RDNA 2 (`NO_LIVE_QUADS=all`, GI sem RT, `shader-replace`) só valem em placas sem DXR 1.1.
- **Orçamento por VRAM.** 4 GB: 2000 MB. 6 GB: 3000 MB (recomendação do fork contra carregamento infinito). 8 GB: 3000 MB (calibrado na v3). 12 GB: 4500 MB. 16 GB: o padrão do jogo.
- A dica `larp.exe nv-profile --mb 2048` para NVIDIA virou um botão.

O que **não** veio (precisa do motor, não do launcher):

- O fallback sem `SV_Barycentrics` e a emulação de Mesh Shaders dentro do tradutor (`larp-shader/src/emit/mesh_emu.rs`, `lower.rs`). O `larp.exe` da v3.0 não tem `LARP_NO_BARYCENTRICS`. Por isso o launcher **avisa** quando a GPU não expõe baricêntricas (por exemplo, Pascal), em vez de prometer compatibilidade.

## Arquivos

```
Larp-Fall-Launcher.cmd        abre o launcher
options.ini                   frame_rate / stream_budget (auto = pela VRAM)
bin\larp-fall-launcher.ps1    interface WPF (-ValidateOnly monta e fecha, para testar)
bin\LarpFall.Core.psm1        lógica: detecção, presets, INI, variáveis
bin\gpu-probe.ps1             detecção isolada (sem -Json imprime um relatório)
bin\launch.ps1                inicia o jogo (também usado por series-x.cmd / series-s.cmd; -DryRun mostra tudo sem abrir)
assets\apoio-qr.png           QR code do Pix (página Apoiar)
assets\apoio.ini              pix copia e cola / link / texto da página Apoiar
tests\LarpFall.Core.Tests.ps1 testes da lógica (rodam em qualquer SO)
Instalar-Launcher.ps1         aplica tudo numa pasta do Larp-Fall ou do Larp Enhanced
```

## Instalar numa pasta existente

```powershell
powershell -ExecutionPolicy Bypass -File launcher\Instalar-Launcher.ps1 -Destino "D:\Larp-Fall-v3.0.0"
powershell -ExecutionPolicy Bypass -File launcher\Instalar-Launcher.ps1 -Destino "D:\larp-enhanced-v1.2.0"
```

Saves (`data\`), cache e binários não são tocados. Os arquivos substituídos vão para `.backup-launcher-<data>\`.
Ao aplicar o primeiro perfil, o `settings.ini` anterior é preservado como `settings.ini.antes-do-launcher`.

## Testar

```powershell
pwsh -NoProfile -File launcher\tests\LarpFall.Core.Tests.ps1            # lógica (91 verificações)
powershell -NoProfile -File bin\gpu-probe.ps1                            # relatório da sua GPU
powershell -NoProfile -File bin\launch.ps1 -DryRun                       # variáveis e comando, sem abrir o jogo
powershell -NoProfile -STA -File bin\larp-fall-launcher.ps1 -ValidateOnly
```
