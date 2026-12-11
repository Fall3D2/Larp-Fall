# Inicia o jogo com o larp.exe desta pasta e espera ele terminar. Chamado pelo Launcher 3.1
# (larp-fall-launcher.ps1), por series-x.cmd e por series-s.cmd (que passa -SeriesS).
#
# O que muda em relacao a v3.0: as variaveis LARP_* deixam de ser fixas para a RX 5700 XT.
# A GPU e detectada (bin\gpu-probe.ps1, resultado guardado em launcher.json) e o perfil decide:
#   - MeshEmu (bin\d3d12.dll) so em GPUs sem Mesh Shaders; em RDNA 2+/RTX ele fica desligado.
#   - Iluminacao sem RT (LARP_RDNA1_AMBIENT*, LARP_RAY_MISS) so em GPUs sem DXR 1.1.
#   - Ajustes de AMD so em AMD; orcamento de streaming e mips pela VRAM real.
# options.ini (frame_rate, stream_budget) continua valendo como na v3.0.
param([switch]$Intro, [switch]$SeriesS, [switch]$SeriesX, [switch]$DryRun)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin
Import-Module (Join-Path $bin 'LarpFall.Core.psm1') -Force
$paths = Get-LfPaths $here
$state = Read-LfState $paths.State

# Pasta do jogo: game-dir.txt (configure.cmd / launcher).
$gameDir = ''
if (Test-Path -LiteralPath $paths.GameFile -PathType Leaf) {
    $gameDir = ([string](Get-Content -LiteralPath $paths.GameFile -TotalCount 1)).Trim()
}
if (-not (Test-LfGameDir $gameDir)) {
    & (Join-Path $bin 'configure.ps1')
    $gameDir = ([string](Get-Content -LiteralPath $paths.GameFile -TotalCount 1)).Trim()
}
$title = Join-Path $gameDir 'game_scarlett_master.exe'

# options.ini: `key = value`, `;` comenta. Chave ausente mantem o padrao.
$opt = @{ frame_rate = [string]$state.frameRate; stream_budget = 'auto' }
if (Test-Path -LiteralPath $paths.Options) {
    foreach ($line in Get-Content -LiteralPath $paths.Options) {
        $t = ($line -replace '[;#].*$', '').Trim()
        if (-not $t) { continue }
        $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim().ToLowerInvariant() }
        if ($null -eq $v -or -not $opt.ContainsKey($k)) { throw "$($paths.Options): opcao desconhecida: $line" }
        $opt[$k] = $v
    }
}
if ($opt['frame_rate'] -notin '30', '40', '60') { throw "options.ini: frame_rate deve ser 30, 40 ou 60, nao $($opt['frame_rate'])" }
if ($opt['stream_budget'] -notmatch '^(auto|default|[1-9][0-9]{0,6})$') {
    throw "options.ini: stream_budget deve ser auto, default ou um numero de MB (ex.: 3000), nao $($opt['stream_budget'])"
}
$state['frameRate'] = $opt['frame_rate']

# GPU: usa o resultado guardado; sem ele, detecta agora.
$probe = $state['gpu']
if (-not $probe -or -not $probe.Adapters) {
    try {
        $raw = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $bin 'gpu-probe.ps1') -Json
        $probe = ConvertTo-LfHashtable (($raw -join '') | ConvertFrom-Json)
        $state['gpu'] = $probe
        Write-LfState $paths.State $state
    } catch { $probe = $null }
}
if ($probe) { $probe = [pscustomobject]@{ Adapters = @($probe.Adapters | ForEach-Object { [pscustomobject]$_ }); Driver = $probe.Driver; RamGB = $probe.RamGB; Threads = $probe.Threads } }
$compat = Get-LfCompatProfile $probe

if ($opt['stream_budget'] -ne 'auto') { $state['streamBudget'] = $opt['stream_budget'] }
$budget = Get-LfStreamBudget $state $compat
$console = Get-LfConsole $state $compat
if ($SeriesS) { $console = 'series-s' }
if ($SeriesX) { $console = 'series-x' }

# MeshEmu: liga/desliga o proxy d3d12.dll conforme a GPU (ou a escolha manual no launcher).
$wantMesh = Test-LfMeshEmuWanted $state $compat
$meshOn = $wantMesh
if (-not $DryRun) {
    try { $meshOn = Set-LfMeshEmuProxy $here $wantMesh }
    catch { Write-Host "AVISO: nao foi possivel alternar o MeshEmu ($($_.Exception.Message))." -ForegroundColor Yellow }
}

# Somente estas variaveis: nada herdado do shell.
Get-ChildItem env:LARP_*, env:MESHEMU_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
$state['meshEmu'] = $(if ($meshOn) { 'on' } else { 'off' })
$envs = Get-LfLaunchEnvironment -Root $here -State $state -Compat $compat
foreach ($k in $envs.Keys) { Set-Item -Path "env:$k" -Value $envs[$k] }

New-Item -ItemType Directory -Force $paths.Cache, $paths.Data, $paths.Logs | Out-Null
$av = Get-LfAntivirus
if ($av.Count) {
    Write-Host "AVISO: $($av -join ', ') ativo. Adicione '$here' nas exclusoes para evitar congelamentos na compilacao de shaders." -ForegroundColor Yellow
}

$args_ = @('run', "`"$title`"", '--execute')
if ($console -eq 'series-s') { $args_ += @('--console', 'series-s') }
if ($budget -ne 'default') { $args_ += @('--stream-budget', $budget) }
$args_ += '--'
if (-not $Intro -and -not $state.intro) { $args_ += '-skipToIIS' }

Write-Host "Larp-Fall Launcher $(Get-LfVersion)"
Write-Host "jogo:    $title (Xbox $(if ($console -eq 'series-s') { 'Series S' } else { 'Series X' }))"
Write-Host "gpu:     $($compat.Name) - $(Get-LfModeText $compat.Mode)"
Write-Host "meshemu: $(if ($meshOn) { 'ligado' } else { 'desligado' }) | stream budget: $budget | $($opt['frame_rate']) FPS"
Write-Host "log:     $($paths.PlayLog)"
if ($DryRun) {
    $envs.GetEnumerator() | ForEach-Object { Write-Host ("  {0} = {1}" -f $_.Key, $_.Value) }
    Write-Host ("  larp.exe " + ($args_ -join ' '))
    exit 0
}

Set-Location $here
$log = $paths.PlayLog
$p = Start-Process -FilePath $paths.Larp -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
try { $p.PriorityClass = 'AboveNormal' } catch { }
$p.WaitForExit()
if (Test-Path -LiteralPath "$log.err") {
    for ($attempt = 0; $attempt -lt 10; $attempt++) {
        try {
            Get-Content -LiteralPath "$log.err" | Add-Content -LiteralPath $log -ErrorAction Stop
            Remove-Item -LiteralPath "$log.err" -Force -ErrorAction SilentlyContinue
            break
        } catch { Start-Sleep -Milliseconds 300 }
    }
}
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode
