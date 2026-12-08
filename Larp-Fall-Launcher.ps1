param(
    [string]$GameDir,
    [string]$CoreZip,
    [switch]$InstallOnly,
    [string]$MeshEmuFrom,
    [switch]$RequireMeshEmu,
    [switch]$Intro,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1')
$release = Join-Path $PSScriptRoot 'release'
$settings = Join-Path $release 'data\7952987A\settings.ini'
$config = Join-Path $release 'game-dir.txt'
$required = @(
    'bin\larp.exe', 'bin\d3d12.dll', 'bin\D3D12\D3D12Core.dll',
    'bin\SDL3.dll', 'bin\launch.ps1', 'options.ini',
    'presets\rdna1-8gb\settings.ini'
)

function Get-PortableHashes {
    $manifest = Join-Path $PSScriptRoot 'portable\SHA256SUMS.txt'
    if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
        throw 'Falta a pasta portable. Extraia o ZIP inteiro da release v1.0.5.'
    }
    $hashes = @{}
    foreach ($line in Get-Content -LiteralPath $manifest) {
        if ($line -notmatch '^([a-f0-9]{64})  (larp\.exe|d3d12\.dll)$' -or $hashes.ContainsKey($Matches[2])) {
            throw 'Manifesto SHA-256 invalido. Extraia novamente o ZIP da release.'
        }
        $hashes[$Matches[2]] = $Matches[1]
    }
    if ($hashes.Count -ne 2) {
        throw 'Manifesto incompleto. Extraia novamente o ZIP da release.'
    }
    return $hashes
}

function Test-PortableBinaries([string]$Folder, [hashtable]$Hashes) {
    foreach ($name in $Hashes.Keys) {
        $file = Join-Path $Folder $name
        if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or
            (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $Hashes[$name]) {
            return $false
        }
    }
    return $true
}

function Install-Core([hashtable]$Hashes) {
    $portable = Join-Path $PSScriptRoot 'portable'
    if (-not (Test-PortableBinaries $portable $Hashes)) {
        throw 'Binarios portateis ausentes ou invalidos. Extraia novamente o ZIP da release.'
    }
    if (Test-Path -LiteralPath $release) {
        throw 'Ja existe uma pasta release incompleta. Extraia a v1.0.5 em uma pasta nova.'
    }
    $expected = '7D7FC12420317E2D10DA1C9EB35A8C1C26BBCE66A524D4CB1426084AB1DB27B1'
    $work = Join-Path $PSScriptRoot ('.setup-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($work) | Out-Null
    try {
        if (-not $CoreZip) {
            $CoreZip = Join-Path $PSScriptRoot 'Larp-Fall-v1.0.0-Core.zip'
            if (-not (Test-Path -LiteralPath $CoreZip -PathType Leaf)) {
                $CoreZip = Join-Path $work 'core.zip'
                Write-Host 'Baixando o Core v1.0.0 do GitHub...'
                $ProgressPreference = 'SilentlyContinue'
                Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/Fall3D2/Larp-Fall/releases/download/v1.0.0/Larp-Fall-v1.0.0-Core.zip' -OutFile $CoreZip
            }
        }
        if ((Get-FileHash -LiteralPath $CoreZip -Algorithm SHA256).Hash -ne $expected) {
            throw 'O SHA-256 do Core nao confere. Baixe novamente o ZIP original.'
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $CoreZip).ProviderPath)
        try {
            foreach ($entry in $archive.Entries) {
                $name = $entry.FullName.Replace('\', '/')
                if ($name -notmatch '^release/(?:bin/(?:(?!d3d12\.dll$)[\w-]+\.dll|(?:launch|configure)\.ps1|D3D12/[\w-]+\.dll|shader-replace/(?:[a-z0-9-]+/)*[0-9a-f]{16}\.(?:compute|pixel)\.(?:dxil|interface|views))|presets/rdna1-8gb/settings\.ini|(?:controls\.example|options)\.ini)$') {
                    continue
                }
                $file = Join-Path $work $name
                [IO.Directory]::CreateDirectory((Split-Path -Parent $file)) | Out-Null
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $file, $false)
            }
        } finally {
            $archive.Dispose()
        }
        $stagedRelease = Join-Path $work 'release'
        $bin = Join-Path $stagedRelease 'bin'
        foreach ($name in $Hashes.Keys) {
            Copy-Item -LiteralPath (Join-Path $portable $name) -Destination (Join-Path $bin $name)
        }
        foreach ($file in $required) {
            if (-not (Test-Path -LiteralPath (Join-Path $stagedRelease $file) -PathType Leaf)) {
                throw "Arquivo obrigatorio ausente no Core: $file"
            }
        }
        [IO.Directory]::Move($stagedRelease, $release)
    } finally {
        [IO.Directory]::Delete($work, $true)
    }
}

$meshRoot = Join-Path $release 'bin\meshemu'
$meshTools = Join-Path $meshRoot 'tools'
$verifiedMeshFiles = @{
    'meshemu-conv.exe' = 'BCB6E1289C85CBDDB318A1842BFEBD495371D4080D1674DDA25FF95FD150BE8C'
    'dxcompiler.dll'   = 'F79943B02F73B621421B58A569FD6EE120D0023FB6BFA23844ECAD6B00D6A295'
}

function Import-MeshEmu([string]$Source) {
    $folder = (Resolve-Path -LiteralPath $Source -ErrorAction Stop).ProviderPath
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
        throw '-MeshEmuFrom deve apontar para a pasta tools do MeshEmu.'
    }

    # Validate the pair before installing anything. An interrupted import can be retried.
    if (-not (Test-PortableBinaries $folder $verifiedMeshFiles)) {
        throw 'Conversor ou DXC incompativel. Aponte para tools da versao MeshEmu ABI v10/v11 validada.'
    }
    foreach ($name in $verifiedMeshFiles.Keys) {
        $destination = Join-Path $meshTools $name
        if ((Test-Path -LiteralPath $destination) -and
            (Get-FileHash -LiteralPath $destination).Hash -ne $verifiedMeshFiles[$name]) {
            throw "Ja existe um $name diferente em $meshTools. Preserve-o em outra pasta antes de importar."
        }
    }

    [IO.Directory]::CreateDirectory($meshTools) | Out-Null
    foreach ($name in $verifiedMeshFiles.Keys) {
        $destination = Join-Path $meshTools $name
        if (Test-Path -LiteralPath $destination) { continue }
        $temporary = Join-Path $meshTools ('.import-' + [guid]::NewGuid().ToString('N'))
        try {
            [IO.File]::Copy((Join-Path $folder $name), $temporary, $false)
            if ((Get-FileHash -LiteralPath $temporary).Hash -ne $verifiedMeshFiles[$name]) {
                throw "O arquivo $name mudou durante a importacao."
            }
            [IO.File]::Move($temporary, $destination)
        } finally {
            [IO.File]::Delete($temporary)
        }
    }
    # Keep the existing proxy settings and any attribution files shipped with the tools.
    foreach ($name in 'meshemu-conv-licenses.txt', 'dxc-licenses') {
        $notice = Join-Path $folder $name
        if ((Test-Path -LiteralPath $notice) -and -not (Test-Path -LiteralPath (Join-Path $meshTools $name))) {
            Copy-Item -LiteralPath $notice -Destination $meshTools -Recurse
        }
    }
    $corner = Join-Path $meshRoot 'corner.txt'
    if (-not (Test-Path -LiteralPath $corner)) {
        [IO.File]::Open($corner, [IO.FileMode]::CreateNew).Dispose()
    }
    Write-Host "MeshEmu ABI v10/v11 importado em $meshTools"
}

function Test-Rdna1Only {
    try {
        $physical = @(Get-CimInstance Win32_VideoController | Where-Object { $_.PNPDeviceID -like 'PCI\*' })
        return $physical.Count -eq 1 -and
            $physical[0].PNPDeviceID -like 'PCI\VEN_1002*' -and
            $physical[0].Name -match '\bRX\s*5[34567]\d{2}\b'
    } catch {
        return $false
    }
}

function Find-GameFolder([string]$Folder) {
    if (-not $Folder) { return }
    $item = Get-Item -LiteralPath $Folder.Trim().Trim('"') -ErrorAction SilentlyContinue
    if ($item -is [IO.DirectoryInfo] -and
        (Test-Path -LiteralPath (Join-Path $item.FullName 'game_scarlett_master.exe') -PathType Leaf)) {
        return $item.FullName
    }
}
try {
    if ($InstallOnly -and $CheckOnly) { throw 'Use -InstallOnly ou -CheckOnly separadamente.' }
    if ($CheckOnly -and $MeshEmuFrom) { throw 'Use -InstallOnly -MeshEmuFrom para importar. -CheckOnly so verifica.' }
    $hashes = Get-PortableHashes
    $missing = @($required | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $release $_) -PathType Leaf)
    })
    if ($missing.Count) {
        if ($CheckOnly) { throw ('Arquivos ausentes: ' + ($missing -join ', ')) }
        Install-Core $hashes
    }
    if (-not (Test-PortableBinaries (Join-Path $release 'bin') $hashes)) {
        throw 'A pasta release contem binarios de outra versao. Extraia a v1.0.5 em uma pasta nova.'
    }

    if ($GameDir) {
        $folder = Find-GameFolder $GameDir
        if (-not $folder) { throw 'A pasta indicada precisa conter game_scarlett_master.exe.' }
    } elseif (Test-Path -LiteralPath $config -PathType Leaf) {
        $folder = Find-GameFolder (Get-Content -LiteralPath $config -TotalCount 1)
    }
    if (-not $folder -and -not $CheckOnly -and -not $InstallOnly) {
        $folder = Find-GameFolder (Read-Host 'Informe a pasta que contem game_scarlett_master.exe')
    }
    if (-not $folder -and -not $InstallOnly) {
        throw 'Selecione uma pasta valida usando series-x.cmd ou informe -GameDir.'
    }

    if (-not $CheckOnly) {
        if ($MeshEmuFrom) {
            Import-MeshEmu $MeshEmuFrom
        } elseif ($folder -and -not (Test-Path -LiteralPath (Join-Path $meshTools 'meshemu-conv.exe'))) {
            $enhancedTools = Join-Path $folder 'larp-enhanced-v1.2.0\Larp\bin\meshemu\tools'
            if (Test-PortableBinaries $enhancedTools $verifiedMeshFiles) {
                Write-Host 'Importando o MeshEmu do Larp Enhanced junto a pasta do jogo.'
                Import-MeshEmu $enhancedTools
            }
        }
    }
    if ($RequireMeshEmu -or (-not $InstallOnly -and (Test-Rdna1Only))) {
        if (-not (Test-PortableBinaries $meshTools $verifiedMeshFiles) -or
            -not (Test-Path -LiteralPath (Join-Path $meshRoot 'corner.txt') -PathType Leaf)) {
            throw 'MeshEmu v10/v11 ausente ou incompleto. Use series-x.cmd -InstallOnly -MeshEmuFrom "CAMINHO\meshemu\tools". Veja LEIA-ME.txt.'
        }
    }
    if ($InstallOnly) {
        Write-Host "Core pronto em $release"
        exit 0
    }

    if ($CheckOnly) {
        Write-Host "Pacote e pasta do jogo conferidos: $folder"
        exit 0
    }

    $gameFolder = Join-Path $folder 'game_scarlett_master.exe'
    if (-not (Test-Path -LiteralPath $settings -PathType Leaf)) {
        [IO.Directory]::CreateDirectory((Split-Path -Parent $settings)) | Out-Null
        $preset = [IO.File]::ReadAllText((Join-Path $release 'presets\rdna1-8gb\settings.ini'))
        $fsr = Join-Path $release 'bin\fsr'
        if (-not (Test-Path -LiteralPath (Join-Path $fsr 'amd_fidelityfx_upscaler_dx12.dll') -PathType Leaf) -or
            -not (Test-Path -LiteralPath (Join-Path $fsr 'amd_fidelityfx_loader_dx12.dll') -PathType Leaf)) {
            $preset = $preset -replace '(?m)^upscaler = fsr\b', 'upscaler = off'
            $preset = $preset -replace '(?m)^frame_generation = 2x\b', 'frame_generation = off'
        } elseif (-not (Test-Path -LiteralPath (Join-Path $fsr 'amd_fidelityfx_framegeneration_dx12.dll') -PathType Leaf)) {
            $preset = $preset -replace '(?m)^frame_generation = 2x\b', 'frame_generation = off'
        }
        $stream = [IO.File]::Open($settings, [IO.FileMode]::CreateNew)
        try {
            $bytes = [Text.Encoding]::UTF8.GetBytes($preset)
            $stream.Write($bytes, 0, $bytes.Length)
        } finally {
            $stream.Dispose()
        }
    }
    Set-Content -LiteralPath $config -Value $folder -Encoding UTF8
    Write-Host "Jogo: $gameFolder"
    Write-Host ("Log: " + (Join-Path $release 'logs\play.log'))
    & (Join-Path $release 'bin\launch.ps1') -Intro:$Intro
    exit $LASTEXITCODE
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}