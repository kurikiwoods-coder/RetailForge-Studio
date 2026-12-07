function Get-LauncherRuntime {
    param($Context)

    $runtime = Join-Path $Context.Root '.runtime'
    $pins = Get-Content -Raw -LiteralPath (Join-Path $Context.Root 'scripts/windows-runtime.lock.json') | ConvertFrom-Json
    [pscustomobject]@{
        Directory = $runtime
        Pins = $pins
        PythonDirectory = Join-Path $runtime 'python'
        Python = Join-Path $runtime 'python/python.exe'
        Node = Join-Path $runtime "node-v$($pins.node.version)-win-x64/node.exe"
        Pnpm = Join-Path $runtime "pnpm-$($pins.pnpm.version)/package/pnpm.exe"
        PipWheel = Join-Path $runtime "downloads/$([IO.Path]::GetFileName(([uri]$pins.pip.url).AbsolutePath))"
        Index = Join-Path $Context.Root 'apps/web/dist/index.html'
        Marker = Join-Path $runtime 'launcher-install.json'
    }
}

function Assert-LauncherLocalPath {
    param([string]$Path)

    $pathToCheck = [IO.Path]::GetFullPath($Path)
    while ($pathToCheck) {
        $item = Get-Item -LiteralPath $pathToCheck -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'A launcher path is redirected by a symbolic link or junction. Use a direct local path. 请使用未通过符号链接或目录联接重定向的本地路径。'
        }
        $pathToCheck = [IO.Path]::GetDirectoryName($pathToCheck)
    }
}

function Get-LauncherInputHash {
    param($Context)

    $inputs = @('scripts/setup-windows.ps1', 'scripts/windows-runtime.lock.json', 'requirements-windows.lock',
        'apps/web/package.json', 'apps/web/pnpm-lock.yaml', 'apps/web/index.html', 'apps/web/vite.config.ts', 'apps/web/tsconfig.json')
    $entries = foreach ($inputPath in $inputs) {
        $path = Join-Path $Context.Root $inputPath
        Assert-LauncherLocalPath $path
        "$inputPath $((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash)"
    }
    foreach ($relative in 'apps/web/src', 'apps/web/public') {
        $directory = Join-Path $Context.Root $relative
        Assert-LauncherLocalPath $directory
        $entries += Get-ChildItem -LiteralPath $directory -Recurse -File -Force | Sort-Object FullName | ForEach-Object {
            Assert-LauncherLocalPath $_.FullName
            "$([IO.Path]::GetRelativePath($Context.Root, $_.FullName)) $((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)"
        }
    }
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes(($entries -join "`n"))))
}

function Get-LauncherTreeHash {
    param([string]$Directory, [int]$MaxEntries, [long]$MaxBytes)

    Assert-LauncherLocalPath $Directory
    $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $pending.Push([IO.DirectoryInfo]::new($Directory))
    $files = [Collections.Generic.List[string]]::new()
    $entryCount = 0
    while ($pending.Count) {
        foreach ($item in $pending.Pop().EnumerateFileSystemInfos()) {
            $entryCount++
            if ($entryCount -gt $MaxEntries -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'The installed file tree exceeds its verification limits or contains a redirected path. 安装目录超出核验限制或含重定向路径。'
            }
            if ($item -is [IO.DirectoryInfo]) { $pending.Push($item) }
            else { $files.Add($item.FullName) }
        }
    }
    $files.Sort([StringComparer]::Ordinal)
    $manifest = [Text.StringBuilder]::new()
    $totalBytes = 0L
    foreach ($path in $files) {
        $stream = [IO.File]::OpenRead($path)
        try {
            $totalBytes += $stream.Length
            if ($totalBytes -gt $MaxBytes) { throw 'The installed file tree exceeds its verification size limit. 安装目录超出大小核验限制。' }
            $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))
        } finally { $stream.Dispose() }
        $relative = [IO.Path]::GetRelativePath($Directory, $path)
        $null = $manifest.Append($digest).Append(' ').Append($relative).Append("`n")
    }
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($manifest.ToString())))
}

function Get-LauncherInstalledHashes {
    param($Runtime)

    $hashes = @{}
    foreach ($name in 'Node', 'Pnpm', 'PipWheel') {
        $path = $Runtime.$name
        Assert-LauncherLocalPath $path
        $stream = [IO.File]::OpenRead($path)
        try {
            if ($stream.Length -gt 256MB) { throw 'A runtime file exceeds its verification size limit. 运行时文件超出大小核验限制。' }
            $hashes[$name] = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))
        } finally { $stream.Dispose() }
    }
    if ($hashes.PipWheel -ne $Runtime.Pins.pip.digest) { throw 'The pip wheel does not match its lock. pip 安装包与锁文件不匹配。' }
    $hashes.Python = Get-LauncherTreeHash $Runtime.PythonDirectory 6000 256MB
    $dist = Split-Path -Parent $Runtime.Index
    if (!(Test-Path -LiteralPath $Runtime.Index -PathType Leaf)) { throw 'The frontend index is missing. 前端首页缺失。' }
    $assets = Join-Path $dist 'assets'
    Assert-LauncherLocalPath $assets
    if (!(Get-ChildItem -LiteralPath $assets -Filter '*.js' -File | Select-Object -First 1)) {
        throw 'The frontend build has no local Vite assets. 前端构建缺少本地资源。'
    }
    $hashes.Frontend = Get-LauncherTreeHash $dist 2000 128MB
    $hashes
}

function Test-LauncherInstalled {
    param($Context)

    try {
        $runtime = Get-LauncherRuntime $Context
        Assert-LauncherLocalPath $runtime.Marker
        $marker = Get-Item -LiteralPath $runtime.Marker -Force -ErrorAction Stop
        if ($marker.PSIsContainer -or $marker.Length -gt 64KB) { return $false }
        $state = Get-Content -Raw -LiteralPath $runtime.Marker | ConvertFrom-Json -AsHashtable
        if ($state.version -ne 2 -or $state.edition -ne $Context.Edition -or $state.inputs -ne (Get-LauncherInputHash $Context)) { return $false }
        $hashes = Get-LauncherInstalledHashes $runtime
        if ($hashes.Count -ne $state.files.Count) { return $false }
        foreach ($name in $hashes.Keys) {
            if ($state.files[$name] -ne $hashes[$name]) { return $false }
        }
        Assert-LauncherPythonVersion $Context $runtime
        return $true
    } catch {
        return $false
    }
}

function Invoke-LauncherDependencyCheck {
    param([string]$File, [string[]]$Arguments, [string]$Root, [int]$TimeoutMs = 15000)

    $start = [Diagnostics.ProcessStartInfo]::new($File)
    $start.WorkingDirectory = $Root
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($name in @($start.Environment.Keys)) {
        if ($name -match '^(PYTHON|PIP_|NODE_|NPM_|PNPM_)') { $null = $start.Environment.Remove($name) }
    }
    foreach ($argument in $Arguments) { $start.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::Start($start)
    try {
        $output = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit($TimeoutMs)) {
            $process.Kill()
            throw 'A local dependency or integrity check timed out. 本地依赖或完整性检查超时。'
        }
        $null = $errors.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) {
            throw "A local dependency or integrity check failed with exit code $($process.ExitCode). 本地依赖或完整性检查失败。"
        }
        $output.GetAwaiter().GetResult().Trim()
    } finally { $process.Dispose() }
}

function Assert-LauncherInstallPaths {
    param($Context, $Runtime)

    $locations = @($Runtime.Directory, $Runtime.Marker, $Runtime.Index,
        (Join-Path $Context.Root 'apps/web/node_modules'),
        (Join-Path $Context.Root 'apps/web/node_modules/.pnpm'))
    foreach ($location in $locations) { Assert-LauncherLocalPath $location }
    $web = Join-Path $Context.Root 'apps/web'
    foreach ($directory in $Runtime.Directory, (Join-Path $web 'node_modules'), (Join-Path $web 'dist')) {
        if (!(Test-Path -LiteralPath $directory -PathType Container)) { continue }
        foreach ($link in (Get-ChildItem -LiteralPath $directory -Recurse -Force -Attributes ReparsePoint)) {
            $relative = [IO.Path]::GetRelativePath($Context.Root, $link.FullName)
            $target = $link.LinkTarget
            if ($target) {
                $resolved = [IO.Path]::GetFullPath($target, $link.DirectoryName ?? (Split-Path -Parent $link.FullName))
                if ($relative -match '^\.runtime\\home\\AppData\\Local\\pnpm\\store\\v[0-9]+\\projects\\[a-z0-9]+$' -and
                    $resolved -eq $web) { continue }
                if ($relative -match '^apps\\web\\node_modules\\' -and
                    $resolved.StartsWith((Join-Path $web 'node_modules') + '\', [StringComparison]::OrdinalIgnoreCase)) { continue }
            }
            throw 'The package runtime or frontend output has a link to an unexpected location. Install in a fresh folder. 运行时或前端目录含意外的重定向链接，请使用新的解压目录。'
        }
    }
}

function Assert-LauncherPythonVersion {
    param($Context, $Runtime)

    $probe = 'import fastapi, sqlite3, sys, uvicorn; print(sys.version.split()[0] + " " + sqlite3.sqlite_version)'
    $version = Invoke-LauncherDependencyCheck $Runtime.Python @('-B', '-c', $probe) $Context.Root
    if ($version -ne "$($Runtime.Pins.python.version) $($Runtime.Pins.sqlite.version)") {
        throw 'Python or SQLite did not match the package lock. Python 或 SQLite 版本与锁文件不匹配。'
    }
}

function Assert-LauncherInstallEnvironment {
    param($Context)

    if (!$IsWindows -or [Environment]::OSVersion.Version.Build -lt 22000 -or
        [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64' -or
        $PSVersionTable.PSVersion -lt [version]'7.5' -or ![Security.Cryptography.SHA3_256]::IsSupported) {
        throw 'Use Windows 11 x64 and PowerShell 7.5 or later with SHA3-256. 需要 Windows 11 x64 和支持 SHA3-256 的 PowerShell 7.5 或更新版本。'
    }
    $disk = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($Context.Root))
    if ($disk.DriveType -ne [IO.DriveType]::Fixed -or $disk.AvailableFreeSpace -lt 1GB) {
        throw 'Extract to a writable local drive with at least 1 GB free. 请解压至至少有 1 GB 可用空间的本地固定磁盘。'
    }
    if (!(Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32/tar.exe') -PathType Leaf)) {
        throw 'Windows tar.exe is missing. Restore the Windows component and retry. Windows tar.exe 缺失，请恢复系统组件后重试。'
    }
}

function Write-LauncherNetworkStatus {
    param($Runtime)

    $endpoints = @('https://pypi.org/simple/', 'https://registry.npmjs.org/')
    foreach ($name in 'python', 'sqlite', 'pip', 'node', 'pnpm') {
        $url = [uri]$Runtime.Pins.$name.url
        if ($url.Scheme -ne 'https' -or !$url.IsDefaultPort -or $url.UserInfo -or
            $url.DnsSafeHost -notin @('www.python.org', 'www.sqlite.org', 'files.pythonhosted.org', 'nodejs.org', 'registry.npmjs.org')) {
            throw 'The runtime lock contains an unsupported download address. 运行时锁文件中的下载地址不受支持。'
        }
        $cached = Join-Path $Runtime.Directory "downloads/$([IO.Path]::GetFileName($url.AbsolutePath))"
        if (!(Test-Path -LiteralPath $cached -PathType Leaf)) { $endpoints += $url.AbsoluteUri }
    }
    foreach ($endpoint in ($endpoints | Select-Object -Unique)) {
        $hostName = ([uri]$endpoint).DnsSafeHost
        try {
            $null = Invoke-WebRequest -Uri $endpoint -Method Head -MaximumRedirection 0 -TimeoutSec 5 -ErrorAction Stop
            Write-LauncherLog "Network HEAD reachable at $hostName."
        } catch {
            Write-LauncherLog "Network HEAD unconfirmed at $hostName. Setup will attempt its verified download."
        }
    }
}

function Invoke-LauncherInstall {
    param($Context)

    if (Test-LauncherInstalled $Context) {
        Write-LauncherLog 'Existing installation verified. 现有安装已通过核验。'
        return
    }
    $service = Get-LauncherServiceStatus $Context -ClearStale
    if ($service.Status -ne 'Stopped') {
        throw 'Stop or recover the current launcher instance before updating the runtime. 更新运行时前，请停止或恢复当前启动器实例。'
    }
    $lease = Enter-LauncherServiceLease $Context
    if (!$lease) { throw 'The runtime is in use by a launcher service. Stop it before updating. 启动器服务正在使用运行时，请先停止服务。' }
    try {
        Assert-LauncherInstallEnvironment $Context
        $runtime = Get-LauncherRuntime $Context
        Assert-LauncherInstallPaths $Context $runtime
        $inputs = Get-LauncherInputHash $Context
        Write-LauncherLog "Windows build $([Environment]::OSVersion.Version.Build), PowerShell $($PSVersionTable.PSVersion)."
        Write-LauncherLog "Pinned runtime versions: Python $($runtime.Pins.python.version), SQLite $($runtime.Pins.sqlite.version), pip $($runtime.Pins.pip.version), Node.js $($runtime.Pins.node.version), pnpm $($runtime.Pins.pnpm.version)."
        Write-LauncherNetworkStatus $runtime
        & (Join-Path $Context.Root 'scripts/setup-windows.ps1')
        Assert-LauncherPythonVersion $Context $runtime
        $nodeVersion = Invoke-LauncherDependencyCheck $runtime.Node @('--version') $Context.Root
        $pnpmVersion = Invoke-LauncherDependencyCheck $runtime.Pnpm @('--version') $Context.Root
        if ($nodeVersion -ne "v$($runtime.Pins.node.version)" -or $pnpmVersion -ne $runtime.Pins.pnpm.version) {
            throw 'Runtime versions did not match the package lock. 运行时版本与锁文件不匹配。'
        }
        if ($inputs -ne (Get-LauncherInputHash $Context)) {
            throw 'Installation inputs changed while setup was running. 安装过程中源文件发生更改。'
        }
        $state = @{ version = 2; edition = $Context.Edition; inputs = $inputs; files = (Get-LauncherInstalledHashes $runtime) }
        $pending = Join-Path $runtime.Directory ('launcher-install-' + [guid]::NewGuid().ToString('N') + '.tmp')
        [IO.File]::WriteAllText($pending, ($state | ConvertTo-Json -Depth 5))
        try { [IO.File]::Move($pending, $runtime.Marker, $true) }
        finally { [IO.File]::Delete($pending) }
        Write-LauncherLog 'Installation verified. Open Start.cmd to use the application. 安装已通过核验，请双击 Start.cmd 启动。'
    } catch {
        Write-LauncherLog "Installation failed ($($_.Exception.GetType().Name)). 安装失败。"
        throw
    } finally { $lease.Dispose() }
}

function Invoke-LauncherRepair {
    param($Context)

    Assert-LauncherInstallEnvironment $Context
    $runtime = Get-LauncherRuntime $Context
    $database = Join-Path $Context.DataDirectory 'workbench.sqlite3'
    Assert-LauncherDatabasePaths $Context $database
    $service = Get-LauncherServiceStatus $Context -ClearStale
    Write-LauncherLog "Launcher service state: $($service.Status). 启动器服务状态已检查。"
    $portInUse = [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains $service.Port
    if ($portInUse) {
        Write-LauncherLog "Port $($service.Port) is already listening. Use Stop.cmd for a launcher-owned instance. 端口已被占用，由启动器启动的实例可用 Stop.cmd 停止。"
    } else {
        Write-LauncherLog "Port $($service.Port) is free. 端口当前空闲。"
    }
    if (!(Test-LauncherInstalled $Context)) {
        if ($portInUse) { throw 'Free the configured port before repairing the runtime. 修复运行时前请先释放配置的端口。' }
        Write-LauncherLog 'Installation files need verification or repair. 正在核验或修复安装文件。'
        Invoke-LauncherInstall $Context
    }
    if (!(Test-Path -LiteralPath $database -PathType Leaf)) {
        Write-LauncherLog 'No existing database found in the edition data folder. 此版本的数据目录中尚无数据库。'
        return
    }
    $result = Invoke-LauncherDependencyCheck $runtime.Python @('-B', '-m', 'apps.api', 'check', '--data-dir', $Context.DataDirectory) $Context.Root 120000 | ConvertFrom-Json
    if ($result.integrity -ne 'ok' -or $result.foreign_keys -ne 'ok') {
        throw 'The existing database did not pass its read-only check. 现有数据库未通过只读检查。'
    }
    Write-LauncherLog "Existing database passed the read-only integrity check (schema $($result.schema_version)). 现有数据库已通过只读完整性检查。"
}
