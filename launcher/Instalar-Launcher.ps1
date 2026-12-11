# Instala o Launcher 3.1 sobre uma pasta ja extraida do Larp-Fall ou do Larp Enhanced.
#
#   powershell -ExecutionPolicy Bypass -File Instalar-Launcher.ps1 -Destino "D:\Larp-Fall-v3.0.0"
#   powershell -ExecutionPolicy Bypass -File Instalar-Launcher.ps1 -Destino "D:\larp-enhanced-v1.2.0"
#
# Acha sozinho a pasta que tem bin\larp.exe (a raiz ou Larp\), guarda os arquivos substituidos em
# .backup-launcher-<data>\ e nunca toca em data\, cache\, saves ou binarios.
param(
    [Parameter(Mandatory)][string]$Destino,
    [switch]$SemBackup
)
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot

$alvo = $null
foreach ($c in @($Destino, (Join-Path $Destino 'Larp'), (Join-Path $Destino 'release'))) {
    if (Test-Path -LiteralPath (Join-Path $c 'bin\larp.exe') -PathType Leaf) { $alvo = (Resolve-Path -LiteralPath $c).ProviderPath; break }
}
if (-not $alvo) { throw "Nao achei bin\larp.exe em '$Destino' (nem em Larp\ ou release\)." }

$arquivos = @(
    'Larp-Fall-Launcher.cmd',
    'bin\larp-fall-launcher.ps1',
    'bin\LarpFall.Core.psm1',
    'bin\gpu-probe.ps1',
    'bin\launch.ps1',
    'assets\apoio.ini',
    'assets\apoio-qr.png'
)
$backup = Join-Path $alvo ('.backup-launcher-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
foreach ($rel in $arquivos) {
    $de = Join-Path $src $rel
    if (-not (Test-Path -LiteralPath $de -PathType Leaf)) { continue }
    $para = Join-Path $alvo $rel
    # Nao sobrescreve a configuracao de apoio ja preenchida.
    if ($rel -eq 'assets\apoio.ini' -and (Test-Path -LiteralPath $para)) { continue }
    if ((Test-Path -LiteralPath $para) -and -not $SemBackup) {
        $b = Join-Path $backup $rel
        New-Item -ItemType Directory -Force (Split-Path -Parent $b) | Out-Null
        Copy-Item -LiteralPath $para -Destination $b
    }
    New-Item -ItemType Directory -Force (Split-Path -Parent $para) | Out-Null
    Copy-Item -LiteralPath $de -Destination $para -Force
    Write-Host "  + $rel"
}
# options.ini: so troca stream_budget fixo por auto se o usuario nunca mexeu (valor da v3.0).
$opt = Join-Path $alvo 'options.ini'
if (-not (Test-Path -LiteralPath $opt)) { Copy-Item -LiteralPath (Join-Path $src 'options.ini') -Destination $opt; Write-Host '  + options.ini' }
Write-Host ''
Write-Host "Launcher instalado em $alvo"
if (Test-Path -LiteralPath $backup) { Write-Host "Backup dos arquivos anteriores: $backup" }
Write-Host 'Abra Larp-Fall-Launcher.cmd.'
