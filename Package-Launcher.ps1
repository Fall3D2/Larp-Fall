param(
    [Parameter(Mandatory)][string]$LarpExe,
    [Parameter(Mandatory)][string]$MeshEmuDll,
    [string]$OutputDirectory = 'dist'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$output = [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)).FullName
$zip = Join-Path $output 'Larp-Fall-v1.0.3-Windows-x64.zip'
$larp = (Resolve-Path -LiteralPath $LarpExe).ProviderPath
$mesh = (Resolve-Path -LiteralPath $MeshEmuDll).ProviderPath
$hashes = @(
    "$((Get-FileHash -LiteralPath $larp).Hash.ToLowerInvariant())  larp.exe"
    "$((Get-FileHash -LiteralPath $mesh).Hash.ToLowerInvariant())  d3d12.dll"
)
$stream = [IO.File]::Open($zip, [IO.FileMode]::Create)
$archive = New-Object IO.Compression.ZipArchive($stream, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in 'Jogar.cmd', 'Larp-Fall-Launcher.ps1', 'LEIA-ME.txt', 'LICENSE') {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot $file), $file) | Out-Null
    }
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $larp, 'portable/larp.exe') | Out-Null
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $mesh, 'portable/d3d12.dll') | Out-Null
    $writer = [IO.StreamWriter]::new($archive.CreateEntry('portable/SHA256SUMS.txt').Open())
    try {
        foreach ($line in $hashes) { $writer.WriteLine($line) }
    } finally {
        $writer.Dispose()
    }
} finally {
    $archive.Dispose()
}
Get-Item -LiteralPath $zip