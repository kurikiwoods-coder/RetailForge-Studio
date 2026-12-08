param([switch]$RuntimeOnly)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$ProgressPreference = 'SilentlyContinue'

if (-not $IsWindows -or [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
    throw 'RetailForge Studio — 08J Bilingual Edition requires 64-bit Windows.'
}
if ($PSVersionTable.PSVersion -lt [version]'7.5' -or -not [Security.Cryptography.SHA3_256]::IsSupported) {
    throw 'PowerShell 7.5 or later with SHA3 support is required to verify the SQLite download.'
}

$project = Split-Path -Parent $PSScriptRoot
if ($project.Length -gt 120 -and (Get-ItemPropertyValue -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -ErrorAction SilentlyContinue) -ne 1) {
    throw "The installation path has $($project.Length) characters. On this Windows system, extract to a local path with at most 120 characters, such as C:\RetailForge. 当前安装路径长 $($project.Length) 个字符，请解压到不超过 120 个字符的本地路径。"
}
$runtime = Join-Path $project '.runtime'
$profilePath = Join-Path $runtime 'home'
if ([Text.Encoding]::UTF8.GetByteCount($profilePath) -gt 259) {
    throw 'The installation path is too long for the bundled Node.js runtime. Extract to a shorter local path, such as C:\RetailForge. 安装路径超过内置 Node.js 的字节长度限制，请解压到较短的本地路径。'
}
$versions = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'windows-runtime.lock.json') | ConvertFrom-Json
$downloads = Join-Path $runtime 'downloads'
$pythonPath = Join-Path $runtime 'python'
$nodePath = Join-Path $runtime "node-v$($versions.node.version)-win-x64"
$pnpmPath = Join-Path $runtime "pnpm-$($versions.pnpm.version)"
foreach ($folder in $downloads, $pythonPath, $pnpmPath) {
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
}

function Get-Digest([string]$Path, [string]$Algorithm) {
    if ($Algorithm -eq 'SHA3-256') {
        $stream = [IO.File]::OpenRead($Path)
        try { return [Convert]::ToHexString([Security.Cryptography.SHA3_256]::HashData($stream)).ToLowerInvariant() }
        finally { $stream.Dispose() }
    }
    return (Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash.ToLowerInvariant()
}

function Get-VerifiedDownload($Pin) {
    $name = [IO.Path]::GetFileName(([Uri]$Pin.url).AbsolutePath)
    $target = Join-Path $downloads $name
    if (!(Test-Path -LiteralPath $target) -or (Get-Digest $target $Pin.algorithm) -ne $Pin.digest) {
        Invoke-WebRequest -Uri $Pin.url -OutFile $target -TimeoutSec 180
    }
    if ((Get-Digest $target $Pin.algorithm) -ne $Pin.digest) {
        throw "The download hash for $name did not match the lock."
    }
    Write-Host "Verified $name"
    return $target
}

function Sync-VerifiedZip([string]$ArchivePath, [string]$Directory, [string[]]$Excluded = @()) {
    $archive = [IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName -in $Excluded -or !$entry.Name) { continue }
            if ($entry.FullName -cne $entry.Name) { throw 'Expected a flat runtime archive.' }
            $target = Join-Path $Directory $entry.FullName
            $stream = $entry.Open()
            try { $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)) }
            finally { $stream.Dispose() }
            if ((Test-Path -LiteralPath $target -PathType Leaf) -and (Get-Digest $target SHA256) -eq $digest) {
                continue
            }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
        }
    } finally { $archive.Dispose() }
}

function Invoke-Pinned([string]$Executable, [string[]]$Arguments, [string]$Directory) {
    $start = [Diagnostics.ProcessStartInfo]::new($Executable)
    $start.WorkingDirectory = $Directory
    $start.UseShellExecute = $false
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.Environment.Clear()
    foreach ($name in 'SystemRoot','WINDIR','ComSpec','PATHEXT','ProgramFiles','ProgramFiles(x86)','NUMBER_OF_PROCESSORS') {
        $value = [Environment]::GetEnvironmentVariable($name)
        if ($value) { $start.Environment[$name] = $value }
    }
    foreach ($name in 'home','appdata','localappdata') {
        New-Item -ItemType Directory -Force -Path (Join-Path $runtime $name) | Out-Null
    }
    $start.Environment['PATH'] = "$nodePath;$([Environment]::GetEnvironmentVariable('SystemRoot'))\System32"
    $start.Environment['USERPROFILE'] = $profilePath
    $start.Environment['HOME'] = $profilePath
    $start.Environment['LOCALAPPDATA'] = Join-Path $runtime 'localappdata'
    $start.Environment['APPDATA'] = Join-Path $runtime 'appdata'
    $start.Environment['PIP_CONFIG_FILE'] = 'NUL'
    $start.Environment['PIP_DISABLE_PIP_VERSION_CHECK'] = '1'
    $start.Environment['NPM_CONFIG_USERCONFIG'] = Join-Path $runtime 'home\.npmrc'
    $start.Environment['NPM_CONFIG_GLOBALCONFIG'] = Join-Path $runtime 'home\global.npmrc'
    $start.Environment['NPM_CONFIG_REGISTRY'] = 'https://registry.npmjs.org/'
    $start.Environment['CI'] = 'true'
    foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }
    $scratch = [IO.Directory]::CreateTempSubdirectory('rsw-')
    try {
        $start.Environment['TEMP'] = $scratch.FullName
        $start.Environment['TMP'] = $scratch.FullName
        $process = [Diagnostics.Process]::Start($start)
        try {
            $process.StandardInput.Close()
            $output = $process.StandardOutput.ReadToEndAsync()
            $errors = $process.StandardError.ReadToEndAsync()
            $process.WaitForExit()
            if ($output.Result) { Write-Host $output.Result.TrimEnd() }
            if ($errors.Result) { Write-Host $errors.Result.TrimEnd() }
            if ($process.ExitCode -ne 0) { throw "$([IO.Path]::GetFileName($Executable)) returned $($process.ExitCode)." }
        } finally { $process.Dispose() }
    } finally {
        $tempRoot = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath([IO.Path]::GetTempPath()))
        if ($scratch.Parent.FullName -eq $tempRoot -and $scratch.Exists) {
            Remove-Item -LiteralPath $scratch.FullName -Recurse -Force
        }
    }
}

$pythonZip = Get-VerifiedDownload $versions.python
$sqliteZip = Get-VerifiedDownload $versions.sqlite
$pipWheel = Get-VerifiedDownload $versions.pip
$nodeZip = Get-VerifiedDownload $versions.node
$pnpmTar = Get-VerifiedDownload $versions.pnpm

$pythonPathFile = "python$($versions.python.version.Split('.')[0])$($versions.python.version.Split('.')[1])._pth"
Sync-VerifiedZip $pythonZip $pythonPath @('sqlite3.dll', $pythonPathFile)
$sqlitePath = Join-Path $runtime "sqlite-$($versions.sqlite.version)"
New-Item -ItemType Directory -Force -Path $sqlitePath | Out-Null
Sync-VerifiedZip $sqliteZip $sqlitePath
$sqliteSource = Join-Path $sqlitePath 'sqlite3.dll'
$sqliteTarget = Join-Path $pythonPath 'sqlite3.dll'
if (!(Test-Path -LiteralPath $sqliteTarget -PathType Leaf) -or (Get-Digest $sqliteSource SHA256) -ne (Get-Digest $sqliteTarget SHA256)) {
    Copy-Item -LiteralPath $sqliteSource -Destination $sqliteTarget -Force
}
New-Item -Force -ItemType Directory -Path $nodePath | Out-Null
$nodeArchive = [IO.Compression.ZipFile]::OpenRead($nodeZip)
try {
    foreach ($file in 'node.exe', 'LICENSE') {
        $entry = $nodeArchive.GetEntry("node-v$($versions.node.version)-win-x64/$file")
        $target = Join-Path $nodePath $file
        $stream = $entry.Open()
        try { $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)).ToLowerInvariant() }
        finally { $stream.Dispose() }
        if (!(Test-Path -LiteralPath $target) -or (Get-Digest $target SHA256) -ne $digest) {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
        }
    }
} finally { $nodeArchive.Dispose() }
$python = Join-Path $pythonPath 'python.exe'
$node = Join-Path $nodePath 'node.exe'
$pnpm = Join-Path $pnpmPath 'package\pnpm.exe'
$verifiedPnpm = Join-Path $runtime ('pnpm-verify-' + [guid]::NewGuid().ToString('N') + '.tmp')
try {
    $compressed = [IO.Compression.GZipStream]::new([IO.File]::OpenRead($pnpmTar), [IO.Compression.CompressionMode]::Decompress)
    try {
        $archive = [System.Formats.Tar.TarReader]::new($compressed, $true)
        try {
            do { $entry = $archive.GetNextEntry() } while ($entry -and $entry.Name -cne 'package/pnpm.exe')
            if (!$entry -or $entry.EntryType -ne [System.Formats.Tar.TarEntryType]::RegularFile -or
                $entry.Length -le 0 -or $entry.Length -gt 256MB) {
                throw 'The verified pnpm archive does not contain a valid package/pnpm.exe.'
            }
            $binary = [IO.File]::Open($verifiedPnpm, [IO.FileMode]::CreateNew)
            try { $entry.DataStream.CopyTo($binary) }
            finally { $binary.Dispose() }
        } finally { $archive.Dispose() }
    } finally { $compressed.Dispose() }
    if (!(Test-Path -LiteralPath $pnpm -PathType Leaf) -or (Get-Digest $verifiedPnpm SHA256) -ne (Get-Digest $pnpm SHA256)) {
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($pnpm))
        [IO.File]::Move($verifiedPnpm, $pnpm, $true)
    }
} finally {
    [IO.File]::Delete($verifiedPnpm)
}
$site = Join-Path $pythonPath 'packages'
$pathFile = Join-Path $pythonPath $pythonPathFile
$archive = [IO.Compression.ZipFile]::OpenRead($pythonZip)
try {
    $expectedRuntimeEntries = @($archive.Entries | ForEach-Object Name) + 'packages'
    foreach ($entry in (Get-ChildItem -LiteralPath $pythonPath -Force)) {
        if ($entry.Name -cnotin $expectedRuntimeEntries -or ($entry.PSIsContainer -and $entry.Name -cne 'packages')) {
            throw 'The Python runtime contains unexpected files. Install in a fresh folder.'
        }
    }
    $reader = [IO.StreamReader]::new($archive.GetEntry($pythonPathFile).Open())
    try { $originalPaths = $reader.ReadToEnd() -split '\r?\n' }
    finally { $reader.Dispose() }
} finally { $archive.Dispose() }
$expectedPaths = @($originalPaths | Where-Object { $_ -and -not $_.StartsWith('#') }) + @('..\..', 'packages', "..\downloads\$([IO.Path]::GetFileName($pipWheel))")
if (!(Test-Path -LiteralPath $pathFile -PathType Leaf) -or
    (Get-Content -LiteralPath $pathFile -Raw) -ne (($expectedPaths -join [Environment]::NewLine) + [Environment]::NewLine)) {
    $expectedPaths | Set-Content -LiteralPath $pathFile -Encoding ascii
}

Invoke-Pinned $python @('-B','-c',"import sqlite3,sys; assert sys.version.split()[0] == '$($versions.python.version)'; assert sqlite3.sqlite_version == '$($versions.sqlite.version)'; print(sys.version); print(sqlite3.sqlite_version)") $project
Invoke-Pinned $node @('--version') $project
Invoke-Pinned $pnpm @('--version') $project
if ($RuntimeOnly) { return }

$lockPath = Join-Path $project 'requirements-windows.lock'
$stagedSite = Join-Path $runtime ('python-packages-new-' + [guid]::NewGuid().ToString('N'))
$previousSite = Join-Path $runtime ('python-packages-old-' + [guid]::NewGuid().ToString('N'))
try {
    $pip = "import runpy,sys; excluded={sys.argv.pop(1).casefold(), sys.argv.pop(1).casefold()}; sys.path[:] = [path for path in sys.path if path.casefold() not in excluded]; runpy.run_module('pip', run_name='__main__')"
    Invoke-Pinned $python @('-B','-c',$pip,$site,$project,'install','--no-cache-dir','--only-binary=:all:','--require-hashes','--index-url','https://pypi.org/simple','--target',$stagedSite,'-r',$lockPath) $project
    if ([IO.Directory]::Exists($site)) { [IO.Directory]::Move($site, $previousSite) }
    try {
        [IO.Directory]::Move($stagedSite, $site)
        Invoke-Pinned $python @('-B','-m','pip','check') $project
    } catch {
        if ([IO.Directory]::Exists($site)) { [IO.Directory]::Move($site, $stagedSite) }
        if ([IO.Directory]::Exists($previousSite)) { [IO.Directory]::Move($previousSite, $site) }
        throw
    }
    if ([IO.Directory]::Exists($previousSite)) { [IO.Directory]::Delete($previousSite, $true) }
} finally {
    if ([IO.Directory]::Exists($stagedSite)) { [IO.Directory]::Delete($stagedSite, $true) }
}
$web = Join-Path $project 'apps\web'
Invoke-Pinned $pnpm @('install','--frozen-lockfile','--ignore-scripts',"--config.node-version=$($versions.node.version)") $web
Invoke-Pinned $pnpm @('run','build') $web
Write-Host 'RetailForge Studio — 08J Bilingual Edition setup complete.'
