param([string]$OutputDirectory = 'dist')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$output = [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)).FullName
$zip = Join-Path $output 'Larp-Fall-v1.0.1-Launcher.zip'
$stream = [IO.File]::Open($zip, [IO.FileMode]::Create)
$archive = New-Object IO.Compression.ZipArchive($stream, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in 'Jogar.cmd', 'Larp-Fall-Launcher.ps1', 'LEIA-ME.txt', 'LICENSE') {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $PSScriptRoot $file), $file) | Out-Null
    }
} finally {
    $archive.Dispose()
}
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath (Join-Path $output 'Larp-Fall-v1.0.1-Launcher.sha256.txt') -Value "$hash  $([IO.Path]::GetFileName($zip))" -Encoding ASCII
Get-Item -LiteralPath $zip
