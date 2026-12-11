# Testes da logica do Launcher 3.1 (sem interface). Rodam no PowerShell 5.1 ou 7, em qualquer SO:
#   pwsh -NoProfile -File launcher/tests/LarpFall.Core.Tests.ps1
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\bin\LarpFall.Core.psm1') -Force
$script:fails = 0; $script:passes = 0
function Assert([bool]$Cond, [string]$What) {
    if ($Cond) { $script:passes++ } else { $script:fails++; Write-Host "FALHOU: $What" -ForegroundColor Red }
}
function New-Probe([string]$Name, [int]$Vendor, [int]$Vram, [int]$Mesh, [int]$Bary, [int]$Dxr, [int]$Sm = 0x66, [int]$Ram = 16, [int]$Threads = 12, [switch]$Estimated) {
    [pscustomobject]@{
        Source = 'teste'; Driver = '1.0'; RamGB = $Ram; Threads = $Threads
        Adapters = @([pscustomobject]@{
            Index = 0; Name = $Name; VendorId = $Vendor; DeviceId = 0; VramMB = $Vram; SharedMB = 0; Software = $false
            D3D12 = -not $Estimated; FeatureLevel = '12_1'; MeshShaderTier = $(if ($Estimated) { -1 } else { $Mesh })
            Barycentrics = $Bary; RaytracingTier = $Dxr; ShaderModel = $Sm; WaveLaneMin = 32; WaveLaneMax = 64
            Error = ''; Measured = -not $Estimated
        })
    }
}

# --- Perfis de compatibilidade (valores reais de CheckFeatureSupport) ---
$rx5700 = Get-LfCompatProfile (New-Probe 'AMD Radeon RX 5700 XT' 0x1002 8176 0 1 0 0x66)
Assert ($rx5700.Mode -eq 'emulado') 'RX 5700 XT -> emulado'
Assert ($rx5700.MeshEmu -and $rx5700.RtFallback) 'RX 5700 XT -> MeshEmu + fallback RT'
Assert ($rx5700.Family -eq 'RDNA 1') 'RX 5700 XT -> RDNA 1'
Assert ($rx5700.VramTier -eq '8gb') 'RX 5700 XT -> 8gb'
Assert ((Get-LfRecommendedPresetId $rx5700) -eq 'equilibrado') 'RX 5700 XT -> Equilibrado'

$rx6800 = Get-LfCompatProfile (New-Probe 'AMD Radeon RX 6800 XT' 0x1002 16368 10 1 11 0x67)
Assert ($rx6800.Mode -eq 'nativo' -and -not $rx6800.MeshEmu -and -not $rx6800.RtFallback) 'RX 6800 XT -> nativo sem MeshEmu'
Assert ((Get-LfRecommendedPresetId $rx6800) -eq 'ultra') 'RX 6800 XT 16 GB -> Ultra'
Assert ($rx6800.ShaderModel -eq '6.7') 'Shader Model formatado'

$gtx1660 = Get-LfCompatProfile (New-Probe 'NVIDIA GeForce GTX 1660 SUPER' 0x10DE 6144 10 1 0)
Assert ($gtx1660.Mode -eq 'hibrido' -and -not $gtx1660.MeshEmu -and $gtx1660.RtFallback) 'GTX 1660 -> hibrido'

$gtx1070 = Get-LfCompatProfile (New-Probe 'NVIDIA GeForce GTX 1070' 0x10DE 8192 0 0 0 0x65)
Assert ($gtx1070.Mode -eq 'emulado') 'GTX 1070 -> emulado'
Assert ($gtx1070.Family -eq 'Pascal') 'GTX 1070 -> Pascal'
Assert (@($gtx1070.Warnings | Where-Object { $_ -like '*SV_Barycentrics*' }).Count -eq 1) 'GTX 1070 avisa baricentricas'
Assert (@($gtx1070.Warnings | Where-Object { $_ -like '*Shader Model 6.5*' }).Count -eq 1) 'GTX 1070 avisa SM 6.5'

$rx5600 = Get-LfCompatProfile (New-Probe 'AMD Radeon RX 5600 XT' 0x1002 6128 0 1 0)
Assert ($rx5600.VramTier -eq '6gb') 'RX 5600 XT -> 6gb'
Assert ((Get-LfRecommendedPresetId $rx5600) -eq 'desempenho') 'RX 5600 XT -> Maximo FPS'
Assert ((Get-LfStreamBudget (Get-LfDefaultState) $rx5600) -eq '3000') '6 GB -> stream budget 3000'
Assert ((Get-LfConsole (Get-LfDefaultState) $rx5600) -eq 'series-s') '6 GB -> Series S'

$rtx4070 = Get-LfCompatProfile (New-Probe 'NVIDIA GeForce RTX 4070' 0x10DE 12010 10 1 11 0x68)
Assert ($rtx4070.Mode -eq 'nativo' -and $rtx4070.Family -eq 'Ada Lovelace') 'RTX 4070 -> nativo/Ada'
Assert ((Get-LfRecommendedPresetId $rtx4070) -eq 'ultra') 'RTX 4070 12 GB -> Ultra'

$igpu = Get-LfCompatProfile (New-Probe 'Intel(R) UHD Graphics 770' 0x8086 128 0 0 0)
Assert ($igpu.Integrated -and (Get-LfRecommendedPresetId $igpu) -eq 'estavel') 'iGPU -> Estavel'

# Sem medicao: estimado pelo nome
$est = Get-LfCompatProfile (New-Probe 'AMD Radeon RX 580 2048SP' 0x1002 8192 0 -1 -1 -1 -Estimated)
Assert (-not $est.Measured -and $est.Family -eq 'Polaris (GCN 4)' -and $est.Mode -eq 'emulado') 'RX 580 estimada -> Polaris/emulado'
$est2 = Get-LfCompatProfile (New-Probe 'NVIDIA GeForce RTX 3060' 0x10DE 12288 0 -1 -1 -1 -Estimated)
Assert ($est2.Mode -eq 'nativo') 'RTX 3060 estimada -> nativo'

$none = Get-LfCompatProfile $null
Assert (-not $none.Found -and $none.MeshEmu) 'Sem GPU -> perfil seguro'

# Multi-GPU: escolhe a de maior VRAM e sinaliza notebook hibrido
$hyb = New-Probe 'Intel(R) Iris(R) Xe Graphics' 0x8086 128 0 0 0
$hyb.Adapters += [pscustomobject]@{ Index = 1; Name = 'NVIDIA GeForce RTX 3050 Laptop GPU'; VendorId = 0x10DE; DeviceId = 0; VramMB = 4096
    SharedMB = 0; Software = $false; D3D12 = $true; FeatureLevel = '12_2'; MeshShaderTier = 10; Barycentrics = 1; RaytracingTier = 11
    ShaderModel = 0x67; WaveLaneMin = 32; WaveLaneMax = 32; Error = ''; Measured = $true }
$hc = Get-LfCompatProfile $hyb
Assert ($hc.Name -like '*RTX 3050*' -and $hc.HybridLaptop) 'Notebook hibrido detectado'

# --- Ambiente ---
$st = Get-LfDefaultState
$root = Join-Path ([IO.Path]::GetTempPath()) ('lf-test-' + [guid]::NewGuid().ToString('N'))
$e = Get-LfLaunchEnvironment -Root $root -State $st -Compat $rx5700
Assert ($e['MESHEMU_BATCH'] -eq '0' -and $e['LARP_MESH_CORNER'] -eq '0') 'RDNA1: variaveis MeshEmu'
Assert ($e['LARP_RDNA1_AMBIENT'] -eq '0.85' -and $e['LARP_RAY_MISS'] -eq '1') 'RDNA1: GI sem RT'
Assert ($e['LARP_NO_LIVE_QUADS'] -eq 'all' -and $e['LARP_ANTILAG2'] -eq '1') 'RDNA1: ajustes AMD da v3'
Assert ($e['LARP_KEPT_MIPS_MB'] -eq '384') '8 GB: kept mips 384'
Assert ($e['LARP_PRELOAD_THREADS'] -eq '4') '16 GB RAM: 4 workers como na v3'

$e2 = Get-LfLaunchEnvironment -Root $root -State $st -Compat $rx6800
Assert (-not $e2.Contains('MESHEMU_BATCH') -and -not $e2.Contains('LARP_RDNA1_AMBIENT')) 'RDNA2: sem MeshEmu nem GI RDNA1'
Assert (-not $e2.Contains('LARP_NO_LIVE_QUADS') -and -not $e2.Contains('LARP_SHADER_REPLACE')) 'RDNA2: sem workarounds pre-RDNA2'
Assert (-not $e2.Contains('LARP_KEPT_MIPS_MB')) '16 GB: sem limite de mips'

$e3 = Get-LfLaunchEnvironment -Root $root -State $st -Compat $gtx1070
Assert ($e3['MESHEMU_BATCH'] -eq '0' -and -not $e3.Contains('LARP_ANTILAG2') -and -not $e3.Contains('LARP_NO_LIVE_QUADS')) 'Pascal: MeshEmu sim, ajustes AMD nao'

$st2 = Get-LfDefaultState; $st2.meshEmu = 'off'; $st2.giStrength = 'off'; $st2.dred = $true
$e4 = Get-LfLaunchEnvironment -Root $root -State $st2 -Compat $rx5700
Assert (-not $e4.Contains('MESHEMU_BATCH') -and -not $e4.Contains('LARP_RDNA1_AMBIENT') -and $e4['LARP_D3D12_DRED'] -eq '1') 'Escolhas manuais respeitadas'

# --- Presets ---
$fsrAll = [pscustomobject]@{ Upscaler = $true; FrameGen = $true }
$fsrNone = [pscustomobject]@{ Upscaler = $false; FrameGen = $false }
$v = Resolve-LfPresetValues -Preset (Get-LfPreset 'equilibrado') -Compat $rx5700 -Fsr $fsrAll
Assert ($v['resolution'] -eq '1920x1080' -and $v['upscaler'] -eq 'fsr' -and $v['frame_generation'] -eq '2x') 'Equilibrado com FSR'
Assert ($v['texture_detail'] -eq 'full' -and $v['antilag2'] -eq 'on') 'Equilibrado 8 GB AMD'
$v2 = Resolve-LfPresetValues -Preset (Get-LfPreset 'qualidade') -Compat $rx5600 -Fsr $fsrNone
Assert ($v2['upscaler'] -eq 'off' -and $v2['frame_generation'] -eq 'off' -and -not $v2.Contains('upscaler_mode')) 'Sem FSR -> upscaler/FG off'
Assert ($v2['texture_detail'] -eq '1 level down') '6 GB -> textura 1 nivel abaixo'
$v3 = Resolve-LfPresetValues -Preset (Get-LfPreset 'desempenho') -Compat $rx5700 -Fsr $fsrAll -FrameGen $false
Assert ($v3['frame_generation'] -eq 'off') 'Frame Gen desligado pelo usuario'
foreach ($p in Get-LfPresets) {
    $vals = Resolve-LfPresetValues -Preset $p -Compat $rtx4070 -Fsr $fsrAll
    Assert ($vals['resolution'] -in '3840x2160', '2560x1440', '1920x1080', '1664x936', '1280x720') "Preset $($p.Id): resolucao valida"
    Assert ($vals['upscaler_mode'] -in 'native', 'quality', 'balanced', 'performance', 'ultra performance') "Preset $($p.Id): modo valido"
    foreach ($q in 'directional_shadow_quality', 'shadow_soft_shadows', 'reflection_quality', 'volumetrics_lighting_quality') {
        Assert ($vals[$q] -in 'low', 'medium', 'high', 'ultra') "Preset $($p.Id): $q valido"
    }
    Assert ($vals['lod_scale'] -in '0.25', '0.5', '0.75', '1', '1.5', '2', '4') "Preset $($p.Id): lod_scale valido"
    Assert ($vals['small_cull_threshold'] -in '0', '0.5', '1', '2', '4') "Preset $($p.Id): small_cull valido"
}

# --- INI ---
[IO.Directory]::CreateDirectory($root) | Out-Null
$ini = Join-Path $root 'settings.ini'
[IO.File]::WriteAllText($ini, "; comentario`r`n[picture]`r`nresolution = 1280x720 ; antigo`r`n`r`n[untested]`r`nlod_scale = 1`r`n")
Set-LfIniValues -Path $ini -Values ([ordered]@{ resolution = '1920x1080'; frame_generation = '2x'; grass_lod = '0.5'; lod_scale = '0.75' })
$text = [IO.File]::ReadAllText($ini)
$r = Read-LfIni $ini
Assert ($r['resolution'] -eq '1920x1080' -and $r['lod_scale'] -eq '0.75' -and $r['grass_lod'] -eq '0.5') 'INI: valores gravados'
Assert ($text.Contains('; comentario')) 'INI: comentario preservado'
$lines = $text -split "`r`n"
Assert ([array]::IndexOf($lines, 'frame_generation = 2x') -lt [array]::IndexOf($lines, '[untested]')) 'INI: chave de picture na secao certa'
Assert ([array]::IndexOf($lines, 'grass_lod = 0.5') -gt [array]::IndexOf($lines, '[untested]')) 'INI: chave untested na secao certa'
$new = Join-Path $root 'novo\settings.ini'
Set-LfIniValues -Path $new -Values ([ordered]@{ resolution = '1664x936'; lod_scale = '0.5' })
Assert ((Read-LfIni $new)['lod_scale'] -eq '0.5') 'INI: arquivo novo criado'
$opt = Join-Path $root 'options.ini'
[IO.File]::WriteAllText($opt, "; x`r`nframe_rate = 60`r`n")
Set-LfIniValues -Path $opt -Values ([ordered]@{ frame_rate = '30'; stream_budget = '3000' }) -Flat
Assert (-not ([IO.File]::ReadAllText($opt)).Contains('[')) 'options.ini sem secoes'

# --- Estado e MeshEmu ---
$sp = Join-Path $root 'launcher.json'
$s = Get-LfDefaultState; $s.preset = 'ultra'; $s.gpu = New-Probe 'X' 0x1002 8192 0 1 0
Write-LfState $sp $s
$back = Read-LfState $sp
Assert ($back.preset -eq 'ultra' -and $back.gpu.Adapters[0].Name -eq 'X') 'Estado: ida e volta'

$bin = Join-Path $root 'bin'; [IO.Directory]::CreateDirectory($bin) | Out-Null
[IO.File]::WriteAllText((Join-Path $bin 'd3d12.dll'), 'proxy')
Assert (-not (Set-LfMeshEmuProxy $root $false)) 'MeshEmu desligado'
Assert (Test-Path (Join-Path $bin 'd3d12.meshemu-off.dll')) 'Proxy renomeado'
Assert (Set-LfMeshEmuProxy $root $true) 'MeshEmu religado'
Assert ([IO.File]::ReadAllText((Join-Path $bin 'd3d12.dll')) -eq 'proxy') 'Proxy restaurado intacto'

[IO.Directory]::CreateDirectory((Join-Path $root 'assets')) | Out-Null
[IO.File]::WriteAllText((Join-Path $root 'assets\apoio.ini'), "pix = chave-teste`r`nlink = https://exemplo`r`n")
$d = Read-LfDonateConfig $root
Assert ($d.Pix -eq 'chave-teste' -and -not $d.Qr) 'Apoio: config lida, QR ausente'

Remove-Item -LiteralPath $root -Recurse -Force
Write-Host "$($script:passes) passaram, $($script:fails) falharam"
if ($script:fails) { exit 1 }
