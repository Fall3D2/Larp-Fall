param(
    [string]$GameDir,
    [string]$CoreZip,
    [switch]$InstallOnly,
    [string]$MeshEmuFrom,
    [switch]$RequireMeshEmu,
    [switch]$Intro,
    [switch]$CheckOnly,
    [ValidateSet('auto', 'pt', 'en', 'ru')]
    [string]$Lang = 'auto'
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1')

# Launcher text: Portuguese (the developer's language), English and Russian.
# `-Lang auto` follows LARP_LAUNCHER_LANG, then the Windows display language,
# and falls back to English.
if ($Lang -eq 'auto') {
    $Lang = if ($env:LARP_LAUNCHER_LANG -in 'pt', 'en', 'ru') {
        $env:LARP_LAUNCHER_LANG
    } else {
        $ui = [Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName
        if ($ui -eq 'ru') { 'ru' } elseif ($ui -eq 'pt') { 'pt' } else { 'en' }
    }
}
$script:LauncherText = @{
    pt = @{
        portable_missing          = 'Falta a pasta portable. Extraia o ZIP inteiro da release v1.0.5.'
        manifest_invalid          = 'Manifesto SHA-256 invalido. Extraia novamente o ZIP da release.'
        manifest_incomplete       = 'Manifesto incompleto. Extraia novamente o ZIP da release.'
        portable_binaries_invalid = 'Binarios portateis ausentes ou invalidos. Extraia novamente o ZIP da release.'
        release_exists            = 'Ja existe uma pasta release incompleta. Extraia a v1.0.5 em uma pasta nova.'
        downloading_core          = 'Baixando o Core v1.0.0 do GitHub...'
        core_hash_mismatch        = 'O SHA-256 do Core nao confere. Baixe novamente o ZIP original.'
        core_file_missing         = 'Arquivo obrigatorio ausente no Core: {0}'
        meshemu_from_invalid      = '-MeshEmuFrom deve apontar para a pasta tools do MeshEmu.'
        meshemu_incompatible      = 'Conversor ou DXC incompativel. Aponte para tools da versao MeshEmu ABI v10/v11 validada.'
        meshemu_exists            = 'Ja existe um {0} diferente em {1}. Preserve-o em outra pasta antes de importar.'
        meshemu_changed           = 'O arquivo {0} mudou durante a importacao.'
        meshemu_imported          = 'MeshEmu ABI v10/v11 importado em {0}'
        install_check_exclusive   = 'Use -InstallOnly ou -CheckOnly separadamente.'
        check_meshemu_exclusive   = 'Use -InstallOnly -MeshEmuFrom para importar. -CheckOnly so verifica.'
        missing_files             = 'Arquivos ausentes: {0}'
        release_other_version     = 'A pasta release contem binarios de outra versao. Extraia a v1.0.5 em uma pasta nova.'
        game_folder_invalid       = 'A pasta indicada precisa conter game_scarlett_master.exe.'
        prompt_game_folder        = 'Informe a pasta que contem game_scarlett_master.exe'
        select_folder             = 'Selecione uma pasta valida usando series-x.cmd ou informe -GameDir.'
        importing_enhanced        = 'Importando o MeshEmu do Larp Enhanced junto a pasta do jogo.'
        meshemu_missing           = 'MeshEmu v10/v11 ausente ou incompleto. Use series-x.cmd -InstallOnly -MeshEmuFrom "CAMINHO\meshemu\tools". Veja LEIA-ME.txt.'
        core_ready                = 'Core pronto em {0}'
        check_ok                  = 'Pacote e pasta do jogo conferidos: {0}'
        game_path                 = 'Jogo: {0}'
        log_path                  = 'Log: {0}'
    }
    en = @{
        portable_missing          = 'The portable folder is missing. Extract the whole release ZIP (v1.0.5).'
        manifest_invalid          = 'Invalid SHA-256 manifest. Extract the release ZIP again.'
        manifest_incomplete       = 'Incomplete manifest. Extract the release ZIP again.'
        portable_binaries_invalid = 'Portable binaries are missing or invalid. Extract the release ZIP again.'
        release_exists            = 'An incomplete release folder already exists. Extract v1.0.5 into a new folder.'
        downloading_core          = 'Downloading Core v1.0.0 from GitHub...'
        core_hash_mismatch        = 'The Core SHA-256 does not match. Download the original ZIP again.'
        core_file_missing         = 'Required file missing from Core: {0}'
        meshemu_from_invalid      = '-MeshEmuFrom must point to the MeshEmu tools folder.'
        meshemu_incompatible      = 'Incompatible converter or DXC. Point to the tools from a validated MeshEmu ABI v10/v11 version.'
        meshemu_exists            = 'A different {0} already exists in {1}. Move it to another folder before importing.'
        meshemu_changed           = 'The file {0} changed during the import.'
        meshemu_imported          = 'MeshEmu ABI v10/v11 imported into {0}'
        install_check_exclusive   = 'Use -InstallOnly or -CheckOnly separately.'
        check_meshemu_exclusive   = 'Use -InstallOnly -MeshEmuFrom to import. -CheckOnly only checks.'
        missing_files             = 'Missing files: {0}'
        release_other_version     = 'The release folder contains binaries from another version. Extract v1.0.5 into a new folder.'
        game_folder_invalid       = 'The selected folder must contain game_scarlett_master.exe.'
        prompt_game_folder        = 'Enter the folder containing game_scarlett_master.exe'
        select_folder             = 'Select a valid folder with series-x.cmd or pass -GameDir.'
        importing_enhanced        = 'Importing MeshEmu from Larp Enhanced next to the game folder.'
        meshemu_missing           = 'MeshEmu v10/v11 is missing or incomplete. Use series-x.cmd -InstallOnly -MeshEmuFrom "PATH\meshemu\tools". See LEIA-ME.txt.'
        core_ready                = 'Core is ready in {0}'
        check_ok                  = 'Package and game folder verified: {0}'
        game_path                 = 'Game: {0}'
        log_path                  = 'Log: {0}'
    }
    ru = @{
        portable_missing          = 'Папка portable отсутствует. Распакуйте ZIP релиза v1.0.5 полностью.'
        manifest_invalid          = 'Неверный манифест SHA-256. Распакуйте ZIP релиза заново.'
        manifest_incomplete       = 'Неполный манифест. Распакуйте ZIP релиза заново.'
        portable_binaries_invalid = 'Портативные двоичные файлы отсутствуют или повреждены. Распакуйте ZIP релиза заново.'
        release_exists            = 'Уже существует неполная папка release. Распакуйте v1.0.5 в новую папку.'
        downloading_core          = 'Скачивание Core v1.0.0 с GitHub...'
        core_hash_mismatch        = 'SHA-256 Core не совпадает. Скачайте исходный ZIP заново.'
        core_file_missing         = 'В Core отсутствует обязательный файл: {0}'
        meshemu_from_invalid      = '-MeshEmuFrom должен указывать на папку tools MeshEmu.'
        meshemu_incompatible      = 'Несовместимый конвертер или DXC. Укажите tools из проверенной версии MeshEmu ABI v10/v11.'
        meshemu_exists            = 'В {1} уже есть другой {0}. Переместите его в другую папку перед импортом.'
        meshemu_changed           = 'Файл {0} изменился во время импорта.'
        meshemu_imported          = 'MeshEmu ABI v10/v11 импортирован в {0}'
        install_check_exclusive   = 'Используйте -InstallOnly или -CheckOnly по отдельности.'
        check_meshemu_exclusive   = 'Для импорта используйте -InstallOnly -MeshEmuFrom. -CheckOnly только проверяет.'
        missing_files             = 'Отсутствуют файлы: {0}'
        release_other_version     = 'В папке release находятся двоичные файлы другой версии. Распакуйте v1.0.5 в новую папку.'
        game_folder_invalid       = 'Указанная папка должна содержать game_scarlett_master.exe.'
        prompt_game_folder        = 'Укажите папку, содержащую game_scarlett_master.exe'
        select_folder             = 'Выберите корректную папку через series-x.cmd или передайте -GameDir.'
        importing_enhanced        = 'Импорт MeshEmu из Larp Enhanced рядом с папкой игры.'
        meshemu_missing           = 'MeshEmu v10/v11 отсутствует или неполон. Используйте series-x.cmd -InstallOnly -MeshEmuFrom "ПУТЬ\meshemu\tools". См. LEIA-ME.txt.'
        core_ready                = 'Core готов в {0}'
        check_ok                  = 'Пакет и папка игры проверены: {0}'
        game_path                 = 'Игра: {0}'
        log_path                  = 'Лог: {0}'
    }
}[$Lang]
function T([string]$Key) {
    if ($script:LauncherText.ContainsKey($Key)) { return $script:LauncherText[$Key] }
    return $Key
}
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
        throw (T 'portable_missing')
    }
    $hashes = @{}
    foreach ($line in Get-Content -LiteralPath $manifest) {
        if ($line -notmatch '^([a-f0-9]{64})  (larp\.exe|d3d12\.dll)$' -or $hashes.ContainsKey($Matches[2])) {
            throw (T 'manifest_invalid')
        }
        $hashes[$Matches[2]] = $Matches[1]
    }
    if ($hashes.Count -ne 2) {
        throw (T 'manifest_incomplete')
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
        throw (T 'portable_binaries_invalid')
    }
    if (Test-Path -LiteralPath $release) {
        throw (T 'release_exists')
    }
    $expected = '7D7FC12420317E2D10DA1C9EB35A8C1C26BBCE66A524D4CB1426084AB1DB27B1'
    $work = Join-Path $PSScriptRoot ('.setup-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($work) | Out-Null
    try {
        if (-not $CoreZip) {
            $CoreZip = Join-Path $PSScriptRoot 'Larp-Fall-v1.0.0-Core.zip'
            if (-not (Test-Path -LiteralPath $CoreZip -PathType Leaf)) {
                $CoreZip = Join-Path $work 'core.zip'
                Write-Host (T 'downloading_core')
                $ProgressPreference = 'SilentlyContinue'
                Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/Fall3D2/Larp-Fall/releases/download/v1.0.0/Larp-Fall-v1.0.0-Core.zip' -OutFile $CoreZip
            }
        }
        if ((Get-FileHash -LiteralPath $CoreZip -Algorithm SHA256).Hash -ne $expected) {
            throw (T 'core_hash_mismatch')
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
                throw ((T 'core_file_missing') -f $file)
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
        throw (T 'meshemu_from_invalid')
    }

    # Validate the pair before installing anything. An interrupted import can be retried.
    if (-not (Test-PortableBinaries $folder $verifiedMeshFiles)) {
        throw (T 'meshemu_incompatible')
    }
    foreach ($name in $verifiedMeshFiles.Keys) {
        $destination = Join-Path $meshTools $name
        if ((Test-Path -LiteralPath $destination) -and
            (Get-FileHash -LiteralPath $destination).Hash -ne $verifiedMeshFiles[$name]) {
            throw ((T 'meshemu_exists') -f $name, $meshTools)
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
                throw ((T 'meshemu_changed') -f $name)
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
    Write-Host ((T 'meshemu_imported') -f $meshTools)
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
    if ($InstallOnly -and $CheckOnly) { throw (T 'install_check_exclusive') }
    if ($CheckOnly -and $MeshEmuFrom) { throw (T 'check_meshemu_exclusive') }
    $hashes = Get-PortableHashes
    $missing = @($required | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $release $_) -PathType Leaf)
    })
    if ($missing.Count) {
        if ($CheckOnly) { throw ((T 'missing_files') -f ($missing -join ', ')) }
        Install-Core $hashes
    }
    if (-not (Test-PortableBinaries (Join-Path $release 'bin') $hashes)) {
        throw (T 'release_other_version')
    }

    if ($GameDir) {
        $folder = Find-GameFolder $GameDir
        if (-not $folder) { throw (T 'game_folder_invalid') }
    } elseif (Test-Path -LiteralPath $config -PathType Leaf) {
        $folder = Find-GameFolder (Get-Content -LiteralPath $config -TotalCount 1)
    }
    if (-not $folder -and -not $CheckOnly -and -not $InstallOnly) {
        $folder = Find-GameFolder (Read-Host (T 'prompt_game_folder'))
    }
    if (-not $folder -and -not $InstallOnly) {
        throw (T 'select_folder')
    }

    if (-not $CheckOnly) {
        if ($MeshEmuFrom) {
            Import-MeshEmu $MeshEmuFrom
        } elseif ($folder -and -not (Test-Path -LiteralPath (Join-Path $meshTools 'meshemu-conv.exe'))) {
            $enhancedTools = Join-Path $folder 'larp-enhanced-v1.2.0\Larp\bin\meshemu\tools'
            if (Test-PortableBinaries $enhancedTools $verifiedMeshFiles) {
                Write-Host (T 'importing_enhanced')
                Import-MeshEmu $enhancedTools
            }
        }
    }
    if ($RequireMeshEmu -or (-not $InstallOnly -and (Test-Rdna1Only))) {
        if (-not (Test-PortableBinaries $meshTools $verifiedMeshFiles) -or
            -not (Test-Path -LiteralPath (Join-Path $meshRoot 'corner.txt') -PathType Leaf)) {
            throw (T 'meshemu_missing')
        }
    }
    if ($InstallOnly) {
        Write-Host ((T 'core_ready') -f $release)
        exit 0
    }

    if ($CheckOnly) {
        Write-Host ((T 'check_ok') -f $folder)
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
    Write-Host ((T 'game_path') -f $gameFolder)
    Write-Host ((T 'log_path') -f (Join-Path $release 'logs\play.log'))
    & (Join-Path $release 'bin\launch.ps1') -Intro:$Intro
    exit $LASTEXITCODE
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}