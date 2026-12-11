# LarpFall.Core — logica do Launcher 3.1 (sem interface).
# Usado por larp-fall-launcher.ps1 (WPF), launch.ps1 (inicio do jogo) e gpu-probe.ps1.
# Compativel com Windows PowerShell 5.1 e PowerShell 7 (os testes rodam no 7).

$script:LfVersion = '3.1.0'

# ---------------------------------------------------------------------------
# Caminhos e estado
# ---------------------------------------------------------------------------

function Get-LfVersion { $script:LfVersion }

function Get-LfPaths([string]$Root) {
    $bin = Join-Path $Root 'bin'
    [pscustomobject]@{
        Root      = $Root
        Bin       = $bin
        GameFile  = Join-Path $Root 'game-dir.txt'
        Options   = Join-Path $Root 'options.ini'
        State     = Join-Path $Root 'launcher.json'
        SetDir    = Join-Path $Root 'data\7952987A'
        Settings  = Join-Path $Root 'data\7952987A\settings.ini'
        Logs      = Join-Path $Root 'logs'
        PlayLog   = Join-Path $Root 'logs\play.log'
        Cache     = Join-Path $Root 'cache'
        Data      = Join-Path $Root 'data'
        Fsr       = Join-Path $bin 'fsr'
        Dlss      = Join-Path $bin 'dlss'
        Proxy     = Join-Path $bin 'd3d12.dll'
        ProxyOff  = Join-Path $bin 'd3d12.meshemu-off.dll'
        MeshTools = Join-Path $bin 'meshemu\tools'
        Larp      = Join-Path $bin 'larp.exe'
        Assets    = Join-Path $Root 'assets'
        DonateQr  = Join-Path $Root 'assets\apoio-qr.png'
        DonateCfg = Join-Path $Root 'assets\apoio.ini'
    }
}

function ConvertTo-LfHashtable($Object) {
    # ConvertFrom-Json -AsHashtable nao existe no PowerShell 5.1.
    if ($null -eq $Object) { return $null }
    if ($Object -is [System.Collections.IDictionary]) {
        $h = [ordered]@{}
        foreach ($k in $Object.Keys) { $h[$k] = ConvertTo-LfHashtable $Object[$k] }
        return $h
    }
    if ($Object -is [pscustomobject]) {
        $h = [ordered]@{}
        foreach ($p in $Object.PSObject.Properties) { $h[$p.Name] = ConvertTo-LfHashtable $p.Value }
        return $h
    }
    if ($Object -is [System.Collections.IEnumerable] -and $Object -isnot [string]) {
        return ,@($Object | ForEach-Object { ConvertTo-LfHashtable $_ })
    }
    return $Object
}

function Get-LfDefaultState {
    [ordered]@{
        version      = $script:LfVersion
        gameDir      = ''
        preset       = ''          # vazio = recomendado para a GPU
        console      = 'auto'      # auto | series-x | series-s
        displayMode  = 'fullscreen'
        intro        = $false
        frameGen     = $true
        meshEmu      = 'auto'      # auto | on | off
        giStrength   = '0.85'
        streamBudget = 'auto'      # auto | default | numero (MB)
        frameRate    = '60'
        dred         = $false
        hdr          = $false
        mfgUnlocker  = $false
        gpu          = $null       # ultimo resultado da deteccao (cache)
    }
}

function Read-LfState([string]$Path) {
    $state = Get-LfDefaultState
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        try {
            $saved = ConvertTo-LfHashtable (Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json)
            foreach ($k in @($saved.Keys)) { $state[$k] = $saved[$k] }
        } catch { }
    }
    $state['version'] = $script:LfVersion
    return $state
}

function Write-LfState([string]$Path, $State) {
    $json = $State | ConvertTo-Json -Depth 8
    Write-LfText $Path $json
}

function Write-LfText([string]$Path, [string]$Text) {
    $dir = Split-Path -Parent $Path
    if ($dir) { [IO.Directory]::CreateDirectory($dir) | Out-Null }
    [IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

# ---------------------------------------------------------------------------
# INI (mesma regra do larp: troca a ultima linha da chave e preserva comentarios)
# ---------------------------------------------------------------------------

function Get-LfIniEntry([string]$Line) {
    $t = $Line.Trim()
    if (-not $t -or $t.StartsWith(';') -or $t.StartsWith('#') -or $t.StartsWith('[')) { return $null }
    $i = $t.IndexOf('=')
    if ($i -lt 0) { return $null }
    $value = $t.Substring($i + 1)
    $cut = $value.IndexOfAny([char[]]@(';', '#'))
    if ($cut -ge 0) { $value = $value.Substring(0, $cut) }
    return @($t.Substring(0, $i).Trim(), $value.Trim())
}

function Read-LfIni([string]$Path) {
    $values = [ordered]@{}
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $values }
    foreach ($line in [IO.File]::ReadAllLines($Path)) {
        $e = Get-LfIniEntry ($line.TrimStart([char]0xFEFF))
        if ($e) { $values[$e[0]] = $e[1] }
    }
    return $values
}

function Get-LfIniValue([string]$Path, [string]$Key, [string]$Default) {
    $v = Read-LfIni $Path
    if ($v.Contains($Key)) { return $v[$Key] }
    return $Default
}

# Chaves que o larp grava em [picture]; o resto vai para [untested].
$script:PictureKeys = @('language', 'resolution', 'frame_rate', 'upscaler', 'upscaler_mode', 'upscaler_sharpening',
    'exposure', 'borderless', 'frame_generation', 'frame_generator', 'reflex', 'antilag2', 'texture_detail',
    'first_person', 'darner_mouse', 'scaling_mode', 'taa', 'motion_blur', 'motion_blur_limit',
    'motion_blur_scale', 'gamma', 'sync_interval')

function Get-LfIniSection([string]$Key) {
    if ($script:PictureKeys -contains $Key) { 'picture' } else { 'untested' }
}

function Set-LfIniValues {
    param([string]$Path, [System.Collections.IDictionary]$Values, [switch]$Flat)
    $lines = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        foreach ($l in [IO.File]::ReadAllLines($Path)) { $lines.Add($l.TrimStart([char]0xFEFF)) }
    }
    foreach ($key in $Values.Keys) {
        $text = "$key = $($Values[$key])"
        $at = -1
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            $e = Get-LfIniEntry $lines[$i]
            if ($e -and $e[0] -eq $key) { $at = $i; break }
        }
        if ($at -ge 0) { $lines[$at] = $text; continue }
        if ($Flat) { $lines.Add($text); continue }
        $header = '[' + (Get-LfIniSection $key) + ']'
        $start = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq $header) { $start = $i; break } }
        if ($start -lt 0) {
            if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
            $lines.Add($header); $lines.Add($text); continue
        }
        $end = $lines.Count
        for ($i = $start + 1; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim().StartsWith('[')) { $end = $i; break } }
        $after = $start
        for ($i = $end - 1; $i -gt $start; $i--) { if (Get-LfIniEntry $lines[$i]) { $after = $i; break } }
        $lines.Insert($after + 1, $text)
    }
    Write-LfText $Path (($lines -join "`r`n") + "`r`n")
}

# ---------------------------------------------------------------------------
# Deteccao de GPU (ideia portada do cgz12345/larp-nomesh-patch v0.6.0:
# consultar o proprio D3D12 em vez de adivinhar pelo nome da placa)
# ---------------------------------------------------------------------------

$script:ProbeSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class LfAdapter {
    public int Index;
    public string Name;
    public uint VendorId;
    public uint DeviceId;
    public uint Revision;
    public ulong DedicatedVideoMemory;
    public ulong SharedSystemMemory;
    public bool Software;
    public bool D3D12;
    public string FeatureLevel = "";
    public int MeshShaderTier = -1;
    public int Barycentrics = -1;
    public int RaytracingTier = -1;
    public int ShaderModel = -1;
    public int WaveLaneMin = -1;
    public int WaveLaneMax = -1;
    public string Error = "";
}

public static class LfGpuProbe {
    [DllImport("dxgi.dll")] private static extern int CreateDXGIFactory1(ref Guid riid, out IntPtr factory);
    [DllImport("d3d12.dll", EntryPoint = "D3D12CreateDevice")] private static extern int CreateDevice(IntPtr adapter, int level, ref Guid riid, out IntPtr device);
    [DllImport("d3d12.dll", EntryPoint = "D3D12CreateDevice")] private static extern int TestDevice(IntPtr adapter, int level, ref Guid riid, IntPtr none);

    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int EnumAdapters1Fn(IntPtr self, uint index, out IntPtr adapter);
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int GetDesc1Fn(IntPtr self, IntPtr desc);
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int CheckFeatureFn(IntPtr self, int feature, IntPtr data, int size);
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate uint ReleaseFn(IntPtr self);

    private static T Slot<T>(IntPtr obj, int slot) where T : class {
        IntPtr table = Marshal.ReadIntPtr(obj);
        IntPtr fn = Marshal.ReadIntPtr(table, slot * IntPtr.Size);
        return (T)(object)Marshal.GetDelegateForFunctionPointer(fn, typeof(T));
    }

    private static void Release(IntPtr obj) {
        if (obj != IntPtr.Zero) { Slot<ReleaseFn>(obj, 2)(obj); }
    }

    private static int[] Query(IntPtr device, int feature, int[] input) {
        int size = input.Length * 4;
        IntPtr buf = Marshal.AllocHGlobal(size);
        try {
            Marshal.Copy(input, 0, buf, input.Length);
            int hr = Slot<CheckFeatureFn>(device, 13)(device, feature, buf, size);
            if (hr < 0) { return null; }
            int[] output = new int[input.Length];
            Marshal.Copy(buf, output, 0, output.Length);
            return output;
        } finally {
            Marshal.FreeHGlobal(buf);
        }
    }

    public static List<LfAdapter> Probe() {
        List<LfAdapter> list = new List<LfAdapter>();
        Guid factoryId = new Guid("770aae78-f26f-4dba-a829-253c83d1b387");
        Guid deviceId = new Guid("189819f1-1db6-4b57-be54-1821339b85f7");
        IntPtr factory;
        if (CreateDXGIFactory1(ref factoryId, out factory) < 0) { return list; }
        try {
            for (uint i = 0; i < 16; i++) {
                IntPtr adapter;
                if (Slot<EnumAdapters1Fn>(factory, 12)(factory, i, out adapter) < 0) { break; }
                LfAdapter a = new LfAdapter();
                a.Index = (int)i;
                IntPtr desc = Marshal.AllocHGlobal(320);
                try {
                    if (Slot<GetDesc1Fn>(adapter, 10)(adapter, desc) >= 0) {
                        a.Name = Marshal.PtrToStringUni(desc);
                        a.VendorId = (uint)Marshal.ReadInt32(desc, 256);
                        a.DeviceId = (uint)Marshal.ReadInt32(desc, 260);
                        a.Revision = (uint)Marshal.ReadInt32(desc, 268);
                        a.DedicatedVideoMemory = (ulong)Marshal.ReadInt64(desc, 272);
                        a.SharedSystemMemory = (ulong)Marshal.ReadInt64(desc, 288);
                        a.Software = (Marshal.ReadInt32(desc, 304) & 2) != 0;
                    }
                } finally {
                    Marshal.FreeHGlobal(desc);
                }
                if (!a.Software) { Inspect(adapter, a, deviceId); }
                Release(adapter);
                list.Add(a);
            }
        } finally {
            Release(factory);
        }
        return list;
    }

    private static void Inspect(IntPtr adapter, LfAdapter a, Guid deviceId) {
        try {
            int[] levels = new int[] { 0xc200, 0xc100, 0xc000, 0xb100, 0xb000 };
            string[] names = new string[] { "12_2", "12_1", "12_0", "11_1", "11_0" };
            for (int k = 0; k < levels.Length; k++) {
                if (TestDevice(adapter, levels[k], ref deviceId, IntPtr.Zero) >= 0) { a.FeatureLevel = names[k]; break; }
            }
            IntPtr device;
            int hr = CreateDevice(adapter, 0xb000, ref deviceId, out device);
            if (hr < 0) { a.Error = "D3D12CreateDevice 0x" + hr.ToString("X8"); return; }
            a.D3D12 = true;
            try {
                int[] o7 = Query(device, 32, new int[2]);
                if (o7 != null) { a.MeshShaderTier = o7[0]; }
                int[] o3 = Query(device, 21, new int[5]);
                if (o3 != null) { a.Barycentrics = o3[4]; }
                int[] o5 = Query(device, 27, new int[3]);
                if (o5 != null) { a.RaytracingTier = o5[2]; }
                int[] o1 = Query(device, 8, new int[6]);
                if (o1 != null) { a.WaveLaneMin = o1[1]; a.WaveLaneMax = o1[2]; }
                for (int sm = 0x69; sm >= 0x60; sm--) {
                    int[] m = Query(device, 7, new int[] { sm });
                    if (m != null) { a.ShaderModel = m[0]; break; }
                }
            } finally {
                Release(device);
            }
        } catch (Exception e) {
            a.Error = e.Message;
        }
    }
}
'@

function Test-LfWindows {
    if ($PSVersionTable.PSVersion.Major -lt 6) { return $true }
    return [bool]$IsWindows
}

function Get-LfVramFromRegistry {
    # Win32_VideoController.AdapterRAM satura em 4 GB; o registro guarda o valor real.
    $out = @{}
    try {
        $base = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
        foreach ($k in Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue) {
            $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            if ($p -and $p.DriverDesc -and $p.'HardwareInformation.qwMemorySize') {
                $out[[string]$p.DriverDesc] = [uint64]$p.'HardwareInformation.qwMemorySize'
            }
        }
    } catch { }
    return $out
}

function Invoke-LfGpuProbe {
    <# Devolve a lista de adaptadores. Tenta o D3D12 real; se falhar, usa WMI (estimado). #>
    $adapters = @()
    $source = 'wmi'
    if (Test-LfWindows) {
        try {
            if (-not ('LfGpuProbe' -as [type])) { Add-Type -TypeDefinition $script:ProbeSource -Language CSharp }
            foreach ($a in [LfGpuProbe]::Probe()) {
                $adapters += [pscustomobject]@{
                    Index = $a.Index; Name = ([string]$a.Name).Trim(); VendorId = [int]$a.VendorId
                    DeviceId = [int]$a.DeviceId; VramMB = [int]($a.DedicatedVideoMemory / 1MB)
                    SharedMB = [int]($a.SharedSystemMemory / 1MB); Software = $a.Software; D3D12 = $a.D3D12
                    FeatureLevel = $a.FeatureLevel; MeshShaderTier = $a.MeshShaderTier
                    Barycentrics = $a.Barycentrics; RaytracingTier = $a.RaytracingTier
                    ShaderModel = $a.ShaderModel; WaveLaneMin = $a.WaveLaneMin; WaveLaneMax = $a.WaveLaneMax
                    Error = $a.Error; Measured = $a.D3D12
                }
            }
            if ($adapters.Count) { $source = 'd3d12' }
        } catch { $adapters = @() }
    }
    if (-not $adapters.Count -and (Test-LfWindows)) {
        $vram = Get-LfVramFromRegistry
        $i = 0
        foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)) {
            $vendor = 0; $dev = 0
            if ($g.PNPDeviceID -match 'VEN_([0-9A-F]{4})') { $vendor = [Convert]::ToInt32($Matches[1], 16) }
            if ($g.PNPDeviceID -match 'DEV_([0-9A-F]{4})') { $dev = [Convert]::ToInt32($Matches[1], 16) }
            $mb = 0
            if ($vram.ContainsKey([string]$g.Name)) { $mb = [int]($vram[[string]$g.Name] / 1MB) }
            elseif ($g.AdapterRAM -gt 0) { $mb = [int]([uint64]$g.AdapterRAM / 1MB) }
            $adapters += [pscustomobject]@{
                Index = $i; Name = ([string]$g.Name).Trim(); VendorId = $vendor; DeviceId = $dev; VramMB = $mb
                SharedMB = 0; Software = ($g.PNPDeviceID -notlike 'PCI\*'); D3D12 = $false; FeatureLevel = ''
                MeshShaderTier = -1; Barycentrics = -1; RaytracingTier = -1; ShaderModel = -1
                WaveLaneMin = -1; WaveLaneMax = -1; Error = ''; Measured = $false
            }
            $i++
        }
    }
    $driver = ''
    try {
        $primary = Select-LfPrimaryAdapter $adapters
        if ($primary -and (Test-LfWindows)) {
            $w = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq $primary.Name } | Select-Object -First 1
            if ($w) { $driver = [string]$w.DriverVersion }
        }
    } catch { }
    $ramGB = 16; $threads = [Environment]::ProcessorCount
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
        if ($cs) { $ramGB = [int][math]::Round($cs.TotalPhysicalMemory / 1GB) }
    } catch { }
    [pscustomobject]@{
        Source = $source; Adapters = @($adapters); Driver = $driver
        RamGB = $ramGB; Threads = $threads; When = (Get-Date).ToString('s')
    }
}

function Select-LfPrimaryAdapter($Adapters) {
    $hw = @($Adapters | Where-Object { -not $_.Software -and $_.VendorId -ne 0x1414 })
    if (-not $hw.Count) { return $null }
    return ($hw | Sort-Object -Property @{ Expression = 'VramMB'; Descending = $true }, @{ Expression = 'Index'; Descending = $false } | Select-Object -First 1)
}

function Get-LfVendorName([int]$VendorId) {
    switch ($VendorId) {
        0x10DE { 'NVIDIA' }
        0x1002 { 'AMD' }
        0x1022 { 'AMD' }
        0x8086 { 'Intel' }
        0x1414 { 'Microsoft' }
        0x5143 { 'Qualcomm' }
        default { 'Outro' }
    }
}

function Get-LfArchitecture([int]$VendorId, [string]$Name, [int]$VramMB) {
    <# Familia pelo nome: so rotulo e plano B. As capacidades medidas no D3D12 mandam. #>
    $n = (' ' + $Name.ToUpperInvariant() + ' ') -replace '\(TM\)|\(R\)', ''
    $r = @{ Family = 'Desconhecida'; Label = $Name; Mesh = $null; Dxr = $null; Integrated = $false }
    switch (Get-LfVendorName $VendorId) {
        'NVIDIA' {
            if ($n -match 'RTX\s*50\d\d') { $r.Family = 'Blackwell'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RTX\s*40\d\d|\bRTX\s*\d{4}\s*ADA|\bL40') { $r.Family = 'Ada Lovelace'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RTX\s*30\d\d|RTX\s*A\d{4}|\bA[1-9]0{2,3}\b') { $r.Family = 'Ampere'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RTX\s*20\d\d|TITAN RTX|QUADRO RTX') { $r.Family = 'Turing (RTX)'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'GTX\s*16\d\d|MX\s*[45]50') { $r.Family = 'Turing (GTX 16)'; $r.Mesh = $true; $r.Dxr = 0 }
            elseif ($n -match 'TITAN V|V100') { $r.Family = 'Volta'; $r.Mesh = $false; $r.Dxr = 0 }
            elseif ($n -match 'GTX\s*10\d\d|TITAN XP?\b|MX\s*[1-3]\d0|\bP\d{3,4}\b|\bP40\b|\bP100\b') { $r.Family = 'Pascal'; $r.Mesh = $false; $r.Dxr = 0 }
            elseif ($n -match 'GTX\s*9\d\d|GTX\s*7[45]0') { $r.Family = 'Maxwell'; $r.Mesh = $false; $r.Dxr = 0 }
        }
        'AMD' {
            if ($n -match 'RX\s*9\d{3}') { $r.Family = 'RDNA 4'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RX\s*7\d{3}|\b7[4-9]0M\b|\b8[0-9]0M\b') { $r.Family = 'RDNA 3'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RX\s*6\d{3}|\b6[0-9]0M\b') { $r.Family = 'RDNA 2'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'RX\s*5[3-7]\d{2}|\bW5[57]00\b') { $r.Family = 'RDNA 1'; $r.Mesh = $false; $r.Dxr = 0 }
            elseif ($n -match 'VEGA|RADEON VII') { $r.Family = 'Vega (GCN 5)'; $r.Mesh = $false; $r.Dxr = 0 }
            elseif ($n -match 'RX\s*(4[6-8]0|5[0-9]0)\b') { $r.Family = 'Polaris (GCN 4)'; $r.Mesh = $false; $r.Dxr = 0 }
            elseif ($n -match 'RADEON\s*GRAPHICS|RADEON\s*\d{3}M') { $r.Family = 'Radeon integrada'; $r.Integrated = $true }
        }
        'Intel' {
            if ($n -match 'ARC.*\bB\d{3}') { $r.Family = 'Arc B (Battlemage)'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'ARC.*\bA\d{3}') { $r.Family = 'Arc A (Alchemist)'; $r.Mesh = $true; $r.Dxr = 11 }
            elseif ($n -match 'ARC') { $r.Family = 'Arc integrada'; $r.Mesh = $true; $r.Dxr = 11; $r.Integrated = $true }
            else { $r.Family = 'Intel integrada'; $r.Integrated = $true; $r.Mesh = $false; $r.Dxr = 0 }
        }
    }
    if ($VramMB -gt 0 -and $VramMB -lt 1024) { $r.Integrated = $true }
    return [pscustomobject]$r
}

function Get-LfVramTier([int]$VramMB) {
    if ($VramMB -le 0) { return 'desconhecida' }
    if ($VramMB -lt 4600) { return '4gb' }
    if ($VramMB -lt 6700) { return '6gb' }
    if ($VramMB -lt 8800) { return '8gb' }
    if ($VramMB -lt 12800) { return '12gb' }
    return '16gb'
}

function Get-LfCompatProfile($Probe) {
    <#
      Traduz a deteccao em um perfil de compatibilidade:
        nativo   -> Mesh Shaders e DXR 1.1 no hardware: MeshEmu desligado, sem fallback de RT.
        hibrido  -> Mesh Shaders nativos, sem DXR 1.1: MeshEmu desligado, iluminacao sem RT.
        emulado  -> sem Mesh Shaders: MeshEmu ligado + iluminacao sem RT (RX 5000, GTX 10, Vega...).
    #>
    $gpu = $null
    if ($Probe) { $gpu = Select-LfPrimaryAdapter $Probe.Adapters }
    $warnings = New-Object System.Collections.Generic.List[string]
    if (-not $gpu) {
        $warnings.Add('Nenhuma GPU detectada. Usando o perfil seguro (MeshEmu ligado).')
        return [pscustomobject]@{
            Found = $false; Name = 'GPU nao detectada'; Vendor = 'Outro'; Family = 'Desconhecida'; VramMB = 0
            VramTier = 'desconhecida'; Measured = $false; MeshNative = $false; Barycentrics = $null; DxrTier = 0
            ShaderModel = ''; Mode = 'emulado'; MeshEmu = $true; RtFallback = $true; Integrated = $false
            HybridLaptop = $false; Warnings = @($warnings); Driver = ''; RamGB = 16; Threads = [Environment]::ProcessorCount
        }
    }
    $arch = Get-LfArchitecture $gpu.VendorId $gpu.Name $gpu.VramMB
    $measured = [bool]($gpu.Measured -and $gpu.MeshShaderTier -ge 0)
    if ($measured) {
        $sm66 = $gpu.ShaderModel -ge 0x66
        $mesh = ($gpu.MeshShaderTier -ge 10) -and $sm66
        $bary = $null
        if ($gpu.Barycentrics -ge 0) { $bary = ($gpu.Barycentrics -eq 1) }
        $dxr = [math]::Max(0, [int]$gpu.RaytracingTier)
        $sm = ''
        if ($gpu.ShaderModel -ge 0) { $sm = '{0}.{1}' -f ($gpu.ShaderModel -shr 4), ($gpu.ShaderModel -band 15) }
        if ($gpu.ShaderModel -ge 0 -and -not $sm66) {
            $warnings.Add("Shader Model ${sm}: abaixo de 6.6. A GPU pode nao conseguir rodar o Larp-Fall.")
        }
    } else {
        $mesh = [bool]$arch.Mesh
        $bary = $null
        $dxr = 0; if ($arch.Dxr) { $dxr = [int]$arch.Dxr }
        $sm = ''
        $warnings.Add('Capacidades estimadas pelo nome da placa (a consulta ao D3D12 nao respondeu).')
    }
    if ($mesh -and $dxr -ge 11) { $mode = 'nativo' } elseif ($mesh) { $mode = 'hibrido' } else { $mode = 'emulado' }
    if ($bary -eq $false) {
        $warnings.Add('A GPU nao expoe SV_Barycentrics. O Larp-Fall ainda nao traz o fallback de baricentricas do fork cgz12345; podem surgir artefatos.')
    }
    if ($arch.Family -eq 'Maxwell') { $warnings.Add('Maxwell (GTX 900) esta abaixo do minimo testado (Pascal / RX 400).') }
    if ($arch.Integrated) { $warnings.Add('GPU integrada: use o perfil Estavel e feche outros programas.') }
    if ($gpu.VramMB -gt 0 -and $gpu.VramMB -lt 3800) { $warnings.Add('Menos de 4 GB de VRAM: espere carregamentos longos e texturas reduzidas.') }
    $hw = @($Probe.Adapters | Where-Object { -not $_.Software -and $_.VendorId -ne 0x1414 })
    $hybrid = ($hw.Count -gt 1 -and $gpu.Index -ne ($hw | Sort-Object Index | Select-Object -First 1).Index)
    if ($hybrid) { $warnings.Add('Notebook/multi-GPU: a placa dedicada nao e a primeira do Windows. Use "Forcar GPU dedicada" na aba Compatibilidade.') }
    [pscustomobject]@{
        Found = $true; Name = $gpu.Name; Vendor = (Get-LfVendorName $gpu.VendorId); Family = $arch.Family
        VramMB = [int]$gpu.VramMB; VramTier = (Get-LfVramTier $gpu.VramMB); Measured = $measured
        MeshNative = $mesh; Barycentrics = $bary; DxrTier = $dxr; ShaderModel = $sm; Mode = $mode
        MeshEmu = (-not $mesh); RtFallback = ($dxr -lt 11); Integrated = [bool]$arch.Integrated
        HybridLaptop = $hybrid; Warnings = @($warnings); Driver = $Probe.Driver
        RamGB = [int]$Probe.RamGB; Threads = [int]$Probe.Threads
    }
}

function Get-LfModeText([string]$Mode) {
    switch ($Mode) {
        'nativo'  { 'Nativo: Mesh Shaders + DXR 1.1 no hardware' }
        'hibrido' { 'Hibrido: Mesh Shaders nativos, iluminacao sem RT' }
        default   { 'Compatibilidade: MeshEmu + iluminacao sem RT' }
    }
}

# ---------------------------------------------------------------------------
# Presets
# ---------------------------------------------------------------------------

function Get-LfPresets {
    @(
        [pscustomobject]@{
            Id = 'estavel'; Name = 'Estavel'; Tag = 'Seguro'
            Blurb = '720p, 30 FPS, sem Frame Gen. Para 4 GB, integradas e para isolar travamentos.'
            Resolution = '1280x720'; Mode = 'quality'; Sharpen = '0.4'; FrameGen = $false; FrameRate = '30'
            Settings = [ordered]@{
                lod_scale = '0.5'; grass_lod = '0.25'; small_cull_threshold = '4'; vehicle_hd_count = '1'
                directional_shadow_quality = 'low'; shadow_soft_shadows = 'low'; reflection_quality = 'low'
                volumetrics_lighting_quality = 'low'; water_reflection_ssr = 'off'; max_tex_upgrades_per_frame = '10'
                manual_mip_bias = '0'
            }
            MinTexture = 1
        }
        [pscustomobject]@{
            Id = 'desempenho'; Name = 'Maximo FPS'; Tag = 'Rapido'
            Blurb = '936p + FSR Desempenho + Frame Gen 2x. README: 40-50+ FPS exibidos na RX 5700 XT.'
            Resolution = '1664x936'; Mode = 'performance'; Sharpen = '0.4'; FrameGen = $true; FrameRate = '60'
            Settings = [ordered]@{
                lod_scale = '0.5'; grass_lod = '0.25'; small_cull_threshold = '4'; vehicle_hd_count = '1'
                directional_shadow_quality = 'medium'; shadow_soft_shadows = 'low'; reflection_quality = 'low'
                volumetrics_lighting_quality = 'low'; water_reflection_ssr = 'off'; max_tex_upgrades_per_frame = '20'
                manual_mip_bias = '-1'
            }
            MinTexture = 0
        }
        [pscustomobject]@{
            Id = 'equilibrado'; Name = 'Equilibrado'; Tag = 'Padrao'
            Blurb = '1080p + FSR Equilibrado + Frame Gen 2x. README: 32-39 FPS exibidos na RX 5700 XT.'
            Resolution = '1920x1080'; Mode = 'balanced'; Sharpen = '0.3'; FrameGen = $true; FrameRate = '60'
            Settings = [ordered]@{
                lod_scale = '0.75'; grass_lod = '0.5'; small_cull_threshold = '2'; vehicle_hd_count = '2'
                directional_shadow_quality = 'medium'; shadow_soft_shadows = 'medium'; reflection_quality = 'medium'
                volumetrics_lighting_quality = 'medium'; water_reflection_ssr = 'on'; max_tex_upgrades_per_frame = '20'
                manual_mip_bias = '-0.5'
            }
            MinTexture = 0
        }
        [pscustomobject]@{
            Id = 'qualidade'; Name = 'Alta Nitidez'; Tag = 'Bonito'
            Blurb = '1080p + FSR Qualidade, mais distancia de detalhe. Para 8 GB+ ou GPUs nativas.'
            Resolution = '1920x1080'; Mode = 'quality'; Sharpen = '0.2'; FrameGen = $true; FrameRate = '60'
            Settings = [ordered]@{
                lod_scale = '1'; grass_lod = '0.75'; small_cull_threshold = '1'; vehicle_hd_count = '3'
                directional_shadow_quality = 'high'; shadow_soft_shadows = 'medium'; reflection_quality = 'medium'
                volumetrics_lighting_quality = 'medium'; water_reflection_ssr = 'on'; max_tex_upgrades_per_frame = '20'
                manual_mip_bias = '-0.5'
            }
            MinTexture = 0
        }
        [pscustomobject]@{
            Id = 'ultra'; Name = 'Ultra 1440p'; Tag = 'Topo'
            Blurb = '1440p + FSR Qualidade, sombras e reflexos altos. Para RDNA 2+/RTX com 10 GB+.'
            Resolution = '2560x1440'; Mode = 'quality'; Sharpen = '0.2'; FrameGen = $true; FrameRate = '60'
            Settings = [ordered]@{
                lod_scale = '1.5'; grass_lod = '1'; small_cull_threshold = '0.5'; vehicle_hd_count = '4'
                directional_shadow_quality = 'ultra'; shadow_soft_shadows = 'high'; reflection_quality = 'high'
                volumetrics_lighting_quality = 'high'; water_reflection_ssr = 'on'; max_tex_upgrades_per_frame = '40'
                manual_mip_bias = '-0.5'
            }
            MinTexture = 0
        }
    )
}

function Get-LfPreset([string]$Id) {
    Get-LfPresets | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
}

function Get-LfRecommendedPresetId($Compat) {
    if (-not $Compat -or -not $Compat.Found) { return 'estavel' }
    $tier = $Compat.VramTier
    if ($Compat.Integrated -or $tier -eq '4gb') { return 'estavel' }
    if ($Compat.Mode -eq 'nativo') {
        if ($tier -eq '16gb' -or $tier -eq '12gb') { return 'ultra' }
        if ($tier -eq '8gb') { return 'qualidade' }
        return 'equilibrado'
    }
    if ($tier -eq '6gb') { return 'desempenho' }
    if ($tier -eq '12gb' -or $tier -eq '16gb') { return 'qualidade' }
    return 'equilibrado'
}

function Get-LfVramPolicy([string]$Tier) {
    # Orcamentos de streaming: 3000 MB em 6-8 GB (calibrado no Larp-Fall v3 e recomendado
    # pelo fork para 6 GB contra telas de carregamento infinitas).
    switch ($Tier) {
        '4gb'  { [pscustomobject]@{ StreamBudget = '2000'; KeptMips = '192'; Texture = 2; Console = 'series-s' } }
        '6gb'  { [pscustomobject]@{ StreamBudget = '3000'; KeptMips = '256'; Texture = 1; Console = 'series-s' } }
        '8gb'  { [pscustomobject]@{ StreamBudget = '3000'; KeptMips = '384'; Texture = 0; Console = 'series-x' } }
        '12gb' { [pscustomobject]@{ StreamBudget = '4500'; KeptMips = '512'; Texture = 0; Console = 'series-x' } }
        '16gb' { [pscustomobject]@{ StreamBudget = 'default'; KeptMips = ''; Texture = 0; Console = 'series-x' } }
        default { [pscustomobject]@{ StreamBudget = '3000'; KeptMips = '384'; Texture = 0; Console = 'series-x' } }
    }
}

function Get-LfFsrStatus([string]$Root) {
    $p = Get-LfPaths $Root
    $up = (Test-Path -LiteralPath (Join-Path $p.Fsr 'amd_fidelityfx_loader_dx12.dll')) -and
          (Test-Path -LiteralPath (Join-Path $p.Fsr 'amd_fidelityfx_upscaler_dx12.dll'))
    $fg = $up -and (Test-Path -LiteralPath (Join-Path $p.Fsr 'amd_fidelityfx_framegeneration_dx12.dll'))
    [pscustomobject]@{ Upscaler = [bool]$up; FrameGen = [bool]$fg }
}

function Resolve-LfPresetValues {
    <# Valores de settings.ini para um preset, ajustados a VRAM e aos runtimes presentes. #>
    param($Preset, $Compat, $Fsr, [bool]$FrameGen = $true)
    $policy = Get-LfVramPolicy $Compat.VramTier
    $texLevel = [math]::Max($Preset.MinTexture, $policy.Texture)
    $texture = @('full', '1 level down', '2 levels down')[$texLevel]
    $v = [ordered]@{}
    $v['resolution'] = $Preset.Resolution
    if ($Fsr.Upscaler) {
        $v['upscaler'] = 'fsr'
        $v['upscaler_mode'] = $Preset.Mode
        $v['upscaler_sharpening'] = $Preset.Sharpen
    } else {
        $v['upscaler'] = 'off'
    }
    $fg = $Preset.FrameGen -and $FrameGen -and $Fsr.FrameGen
    if ($fg) { $v['frame_generation'] = '2x'; $v['frame_generator'] = 'fsr' } else { $v['frame_generation'] = 'off' }
    $v['frame_rate'] = $Preset.FrameRate
    $v['texture_detail'] = $texture
    if ($Compat.Vendor -eq 'AMD') { $v['antilag2'] = 'on' }
    foreach ($k in $Preset.Settings.Keys) { $v[$k] = $Preset.Settings[$k] }
    return $v
}

function Get-LfConsole($State, $Compat) {
    if ($State.console -in @('series-x', 'series-s')) { return $State.console }
    return (Get-LfVramPolicy $Compat.VramTier).Console
}

function Get-LfStreamBudget($State, $Compat) {
    $b = [string]$State.streamBudget
    if ($b -and $b -ne 'auto') { return $b }
    return (Get-LfVramPolicy $Compat.VramTier).StreamBudget
}

function Test-LfMeshEmuWanted($State, $Compat) {
    switch ([string]$State.meshEmu) {
        'on'  { return $true }
        'off' { return $false }
        default { return [bool]$Compat.MeshEmu }
    }
}

# ---------------------------------------------------------------------------
# Ambiente do jogo
# ---------------------------------------------------------------------------

function Get-LfLaunchEnvironment {
    <#
      Variaveis LARP_* / MESHEMU_* do inicio do jogo. A base e o launch.ps1 da v3.0 (calibrado na
      RX 5700 XT); a deteccao decide o que e especifico de AMD, de GPU sem Mesh Shaders e de GPU sem DXR 1.1.
    #>
    param([string]$Root, $State, $Compat)
    $p = Get-LfPaths $Root
    $e = [ordered]@{}
    $threads = [math]::Max(2, [int]$Compat.Threads)
    $e['LARP_CACHE_DIR'] = $p.Cache
    $e['LARP_DATA_DIR'] = $p.Data
    $e['LARP_FRAME_RATE'] = [string]$State.frameRate
    $e['LARP_DLSS_PATH'] = $p.Dlss
    $e['LARP_FSR_PATH'] = $p.Fsr
    $e['LARP_XESS_PATH'] = Join-Path $p.Bin 'xess'
    $e['LARP_DS_TRIGGERS'] = '1'
    $e['LARP_PROMPTS'] = 'auto'
    $e['LARP_TRAINER'] = '1'

    $meshEmu = Test-LfMeshEmuWanted $State $Compat
    if ($meshEmu) {
        # MeshEmu seguro (zero arvores explodidas) — valores da v3.0.
        $e['MESHEMU_BATCH'] = '0'
        $e['MESHEMU_IND_BATCH'] = '0'
        $e['MESHEMU_FAST_INDIRECT'] = '0'
        $e['LARP_MESHEMU_QUEUES'] = '1'
        $e['LARP_MESH_CORNER'] = '0'
    }
    if ($Compat.RtFallback -or $meshEmu) {
        # Substituicoes de shader calibradas para GPUs pre-RDNA 2 (sem RT em hardware).
        $e['LARP_SHADER_REPLACE'] = Join-Path $p.Bin 'shader-replace'
    }
    if ($Compat.RtFallback) {
        $e['LARP_RAY_MISS'] = '1'
        $gi = [string]$State.giStrength
        if ($gi -and $gi -ne 'off') {
            $e['LARP_RDNA1_AMBIENT'] = $gi
            $e['LARP_RDNA1_AMBIENT_AIR'] = '1.5'
            $e['LARP_RDNA1_AMBIENT_REFLECT'] = '2.2'
            $e['LARP_RDNA1_AMBIENT_SHADE'] = '0.55,0.35'
        }
    }

    # Pipelines: compute pre-aquecido; graficos sob demanda (16 GB de RAM).
    $e['LARP_PIPELINES_ON_DEMAND'] = 'compute'
    if ($Compat.RamGB -ge 32) { $e['LARP_KEEP_DRAWN_PIPELINES'] = '1' } else { $e['LARP_KEEP_DRAWN_PIPELINES'] = '0' }
    $preload = [math]::Min(8, [math]::Max(2, [int][math]::Floor($threads / 2)))
    # v3.0: 4 workers com 16 GB de RAM (commit do Windows); 3 abaixo disso; mais so com 24 GB+.
    if ($Compat.RamGB -lt 16) { $preload = [math]::Min($preload, 3) } elseif ($Compat.RamGB -lt 24) { $preload = [math]::Min($preload, 4) }
    $e['LARP_PRELOAD_THREADS'] = [string]$preload

    if ($Compat.Vendor -eq 'AMD') {
        if ($Compat.Mode -eq 'nativo') {
            # RDNA 2+: a lista padrao do larp para NO_LIVE_QUADS ja cobre os crashes conhecidos.
            $e['LARP_ANTILAG2'] = '1'
        } else {
            $e['LARP_NO_LIVE_QUADS'] = 'all'
            $e['LARP_HEAP_NONUNIFORM'] = '3e28ebd6128bd351,8a5351822b1a4929,4e35b816f2f91d68,659fe9cae59dbd88'
            $e['LARP_ANTILAG2'] = '1'
        }
    }

    $e['LARP_WAIT_SPIN_US'] = '50'
    $e['LARP_DESCRIPTOR_STRIPES'] = '1'
    $e['LARP_DSTORAGE_WORKERS'] = [string]([math]::Min(6, [math]::Max(2, $threads - 2)))
    $e['LARP_DSTORAGE_STAGING_MB'] = '64'
    $e['LARP_SUBRENDER_WORKERS'] = [string]([math]::Min(5, [math]::Max(2, $threads - 3)))
    $e['LARP_TEXTURE_AT_CACHE'] = '1'
    $e['LARP_HOST_RAM_FLOOR_MB'] = '1280'
    $kept = (Get-LfVramPolicy $Compat.VramTier).KeptMips
    if ($kept) { $e['LARP_KEPT_MIPS_MB'] = $kept }
    $e['LARP_RESIDENCY_PRIORITY'] = '1'
    $e['LARP_EVEN_PACING'] = '1'
    $e['LARP_PRIORITY_BOOST'] = '1'
    $e['LARP_WC_KEEP_MB'] = '64'
    $e['LARP_DISPLAY_MODE'] = [string]$State.displayMode
    if ($State.dred) { $e['LARP_D3D12_DRED'] = '1' }
    if ($State.hdr) { $e['LARP_HDR'] = '1' }
    if ($State.mfgUnlocker) { $e['LARP_MFG_UNLOCKER'] = '1' }
    $e['LARP_LOG'] = 'warn,larp_gpu::host=info,larp_gpu::draw=info,larp_gpu::shadow=info,larp_gpu::antilag=info'
    return $e
}

function Set-LfMeshEmuProxy([string]$Root, [bool]$Enabled) {
    <# Liga/desliga o proxy MeshEmu renomeando bin\d3d12.dll. Devolve o estado final. #>
    $p = Get-LfPaths $Root
    $on = Test-Path -LiteralPath $p.Proxy -PathType Leaf
    $off = Test-Path -LiteralPath $p.ProxyOff -PathType Leaf
    if ($Enabled -and -not $on -and $off) { Move-Item -LiteralPath $p.ProxyOff -Destination $p.Proxy }
    elseif (-not $Enabled -and $on) {
        if ($off) { Remove-Item -LiteralPath $p.ProxyOff -Force }
        Move-Item -LiteralPath $p.Proxy -Destination $p.ProxyOff
    }
    return (Test-Path -LiteralPath $p.Proxy -PathType Leaf)
}

function Get-LfMeshEmuInstalled([string]$Root) {
    $p = Get-LfPaths $Root
    ((Test-Path -LiteralPath $p.Proxy) -or (Test-Path -LiteralPath $p.ProxyOff)) -and
        (Test-Path -LiteralPath (Join-Path $p.MeshTools 'meshemu-conv.exe'))
}

# ---------------------------------------------------------------------------
# Utilidades do sistema
# ---------------------------------------------------------------------------

function Test-LfGameDir([string]$Dir) {
    if (-not $Dir) { return $false }
    Test-Path -LiteralPath (Join-Path $Dir.Trim().Trim('"') 'game_scarlett_master.exe') -PathType Leaf
}

function Find-LfGameDir([string]$Root) {
    <# Procura o jogo em locais comuns (XboxGames, Games, pasta vizinha). #>
    $candidates = New-Object System.Collections.Generic.List[string]
    $parent = Split-Path -Parent $Root
    if ($parent) { $candidates.Add($parent) }
    try {
        foreach ($d in [IO.DriveInfo]::GetDrives()) {
            if ($d.DriveType -ne 'Fixed' -or -not $d.IsReady) { continue }
            foreach ($top in 'XboxGames', 'Games', 'Jogos') {
                $base = Join-Path $d.RootDirectory.FullName $top
                if (-not (Test-Path -LiteralPath $base)) { continue }
                foreach ($g in Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue) {
                    $candidates.Add($g.FullName)
                    $candidates.Add((Join-Path $g.FullName 'Content'))
                }
            }
        }
    } catch { }
    foreach ($c in $candidates) { if (Test-LfGameDir $c) { return $c } }
    return ''
}

function Get-LfAntivirus {
    $known = [ordered]@{
        'avp' = 'Kaspersky'; 'avpui' = 'Kaspersky'; 'AvastSvc' = 'Avast'; 'AVGSvc' = 'AVG'; 'bdagent' = 'Bitdefender'
        'vsserv' = 'Bitdefender'; 'ekrn' = 'ESET'; 'NortonSecurity' = 'Norton'; 'mcshield' = 'McAfee'; 'MsMpEng' = ''
    }
    $found = @()
    foreach ($name in $known.Keys) {
        if ($known[$name] -and (Get-Process -Name $name -ErrorAction SilentlyContinue)) { $found += $known[$name] }
    }
    return @($found | Select-Object -Unique)
}

function Set-LfGpuPreference([string]$ExePath) {
    <# Configuracoes > Sistema > Tela > Graficos: "Alto desempenho" para o larp.exe (por usuario). #>
    $key = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    New-ItemProperty -Path $key -Name $ExePath -Value 'GpuPreference=2;' -PropertyType String -Force | Out-Null
}

function New-LfDiagnosticZip([string]$Root, $Compat) {
    $p = Get-LfPaths $Root
    $work = Join-Path ([IO.Path]::GetTempPath()) ('larp-fall-diag-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($work) | Out-Null
    try {
        $user = [Environment]::UserName
        foreach ($f in @($p.PlayLog, $p.Options, $p.Settings, $p.State, (Join-Path $p.Bin 'meshemu\meshemu.log'))) {
            if (Test-Path -LiteralPath $f -PathType Leaf) {
                $text = [IO.File]::ReadAllText($f)
                if ($user) { $text = $text -replace [regex]::Escape($user), '<usuario>' }
                Write-LfText (Join-Path $work (Split-Path -Leaf $f)) $text
            }
        }
        $report = [ordered]@{ launcher = $script:LfVersion; os = [Environment]::OSVersion.VersionString; gpu = $Compat }
        Write-LfText (Join-Path $work 'gpu-report.json') ($report | ConvertTo-Json -Depth 6)
        $zip = Join-Path $Root ('larp-fall-diagnostico-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip')
        Compress-Archive -Path (Join-Path $work '*') -DestinationPath $zip -Force
        return $zip
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Read-LfDonateConfig([string]$Root) {
    <# assets\apoio.ini: pix = <chave ou copia-e-cola>, link = <url>, texto = <mensagem> #>
    $p = Get-LfPaths $Root
    $v = Read-LfIni $p.DonateCfg
    [pscustomobject]@{
        Pix  = [string]$v['pix']
        Link = [string]$v['link']
        Text = [string]$v['texto']
        Qr   = $(if (Test-Path -LiteralPath $p.DonateQr -PathType Leaf) { $p.DonateQr } else { '' })
    }
}

Export-ModuleMember -Function *-Lf*
