# Detecta a GPU consultando o D3D12 (Mesh Shaders, SV_Barycentrics, DXR, Shader Model, VRAM real)
# e imprime o resultado em JSON. Roda em processo separado: se o driver travar, o launcher nao trava.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File bin\gpu-probe.ps1          (relatorio legivel)
#   powershell -NoProfile -ExecutionPolicy Bypass -File bin\gpu-probe.ps1 -Json    (JSON)
param([switch]$Json)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'LarpFall.Core.psm1') -Force
$probe = Invoke-LfGpuProbe
if ($Json) {
    $probe | ConvertTo-Json -Depth 6 -Compress
    exit 0
}
$compat = Get-LfCompatProfile $probe
Write-Host ''
Write-Host "  GPU          $($compat.Name)  [$($compat.Vendor) / $($compat.Family)]"
Write-Host "  VRAM         $($compat.VramMB) MB  (faixa $($compat.VramTier))"
Write-Host "  Fonte        $($probe.Source)$(if (-not $compat.Measured) { ' (estimado)' })"
Write-Host "  Mesh Shaders $(if ($compat.MeshNative) { 'nativos' } else { 'ausentes -> MeshEmu' })"
Write-Host "  Baricentric. $(if ($null -eq $compat.Barycentrics) { '?' } elseif ($compat.Barycentrics) { 'sim' } else { 'nao' })"
Write-Host "  DXR          $([math]::Floor($compat.DxrTier / 10)).$($compat.DxrTier % 10)"
Write-Host "  Shader Model $($compat.ShaderModel)"
Write-Host "  Modo         $(Get-LfModeText $compat.Mode)"
Write-Host "  Preset       $(Get-LfRecommendedPresetId $compat)"
foreach ($w in $compat.Warnings) { Write-Host "  ! $w" -ForegroundColor Yellow }
Write-Host ''
