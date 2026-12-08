function Get-LauncherServicePaths($Context) {
    @{
        Python = Join-Path $Context.Root '.runtime/python/python.exe'
        Script = Join-Path $PSScriptRoot 'service_supervisor.py'
        State = Join-Path $Context.StateDirectory 'service.json'
        Starting = Join-Path $Context.StateDirectory 'service-starting'
        Lease = Join-Path $Context.StateDirectory 'service.lease'
        Database = Join-Path $Context.DataDirectory 'workbench.sqlite3'
    }
}

function Enter-LauncherServiceLease($Context) {
    $path = (Get-LauncherServicePaths $Context).Lease
    Assert-LauncherLocalPath $path
    $lease = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'ReadWrite')
    try {
        $lease.Lock(0, 1)
        return $lease
    } catch [IO.IOException] {
        $lease.Dispose()
        return $null
    } catch {
        $lease.Dispose()
        throw
    }
}

function Get-LauncherServiceArguments($Context, [int]$Port) {
    @('-B', '-m', 'apps.api', 'serve', '--port', "$Port", '--data-dir', $Context.DataDirectory)
}

function Get-LauncherServiceCommandLine([string[]]$Parts) {
    ($Parts | ForEach-Object { if ($_ -match '[\t ]') { '"' + $_ + '"' } else { $_ } }) -join ' '
}

function Get-LauncherListener([int]$Port) {
    @(Get-NetTCPConnection -State Listen -ErrorAction Stop | Where-Object LocalPort -EQ $Port)
}

function Get-LauncherVerifiedProcess([int]$ProcessId, [long]$Creation, [string]$File, [string[]]$Arguments, [int]$Parent = 0) {
    $process = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    if (!$process) { return $null }
    $verified = $false
    try {
        $null = $process.Handle
        if ($process.HasExited -or $process.StartTime.ToFileTimeUtc() -ne $Creation) { return $null }
        $inspection = Get-CimInstance -ClassName Win32_Process -Filter "ProcessId = $ProcessId"
        if ($process.HasExited) { return $null }
        if (!$inspection.ExecutablePath -or !$inspection.CommandLine) {
            throw 'The process could not be inspected. No process was stopped. 无法检查进程，未停止任何进程。'
        }
        if ($inspection.ExecutablePath -ne $File -or
            $inspection.CommandLine -cne (Get-LauncherServiceCommandLine (@($File) + $Arguments)) -or
            ($Parent -and $inspection.ParentProcessId -ne $Parent)) { return $null }
        $verified = $true
        return $process
    } finally {
        if (!$verified) { $process.Dispose() }
    }
}

function Get-LauncherServiceStatus {
    param($Context, [switch]$ClearStale)
    $paths = Get-LauncherServicePaths $Context
    Assert-LauncherLocalPath $paths.State
    Assert-LauncherLocalPath $paths.Starting
    $state = Get-Item -LiteralPath $paths.State -Force -ErrorAction SilentlyContinue
    $starting = Get-Item -LiteralPath $paths.Starting -Force -ErrorAction SilentlyContinue
    $status = @{
        Status = 'Stopped'
        Port = [int]$Context.Port
        Server = $null
        Supervisor = $null
        Instance = $null
    }
    if (!$state) {
        if (!$starting) { return $status }
        $status.Status = 'Incomplete'
        $canClearStarting = $starting.Length -eq 32 -or (
            $starting.Length -eq 0 -and
            $starting.LastWriteTimeUtc -lt (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToUniversalTime()
        )
        if ($ClearStale -and !$starting.PSIsContainer -and $canClearStarting) {
            $lease = Enter-LauncherServiceLease $Context
            if ($lease) {
                try {
                    if (!(Test-Path -LiteralPath $paths.State)) {
                        [IO.File]::Delete($paths.Starting)
                        $status.Status = 'Stopped'
                        Write-LauncherLog 'Cleared an interrupted startup reservation. 已清理中断的启动记录。'
                    }
                } finally { $lease.Dispose() }
            }
        }
        return $status
    }
    if ($state.PSIsContainer -or $state.Length -gt 4096) {
        throw 'The service record is invalid. Preserve it for troubleshooting before starting again. 服务记录无效，请保留记录后排查。'
    }
    try { $record = Get-Content -Raw -LiteralPath $paths.State | ConvertFrom-Json }
    catch { throw 'The service record is unreadable. Preserve it for troubleshooting. 服务记录无法读取，请保留记录后排查。' }
    $worker = $record.mode -ceq 'worker'
    if ($record.instance -cnotmatch '\A[0-9a-f]{32}\z' -or
        $record.port -notin @($Context.Port, ($Context.Port + 10000)) -or
        $record.server -le 0 -or $record.serverCreated -le 0 -or
        (!$worker -and ($record.supervisor -le 0 -or $record.supervisorCreated -le 0))) {
        throw 'The service record is invalid. Preserve it for troubleshooting. 服务记录无效，请保留记录后排查。'
    }
    $status.Port = [int]$record.port
    $status.Instance = [string]$record.instance
    $status.Worker = $worker
    $workerArguments = @('-B', $paths.Script, 'serve', "$($status.Port)", $Context.DataDirectory, $Context.StateDirectory, $status.Instance)
    if ($worker) {
        $status.Server = Get-LauncherVerifiedProcess $record.server $record.serverCreated $paths.Python $workerArguments
    } else {
        $status.Server = Get-LauncherVerifiedProcess $record.server $record.serverCreated $paths.Python `
            (Get-LauncherServiceArguments $Context $status.Port) $record.supervisor
        $workerArguments[2] = 'supervise'
        $status.Supervisor = Get-LauncherVerifiedProcess $record.supervisor $record.supervisorCreated $paths.Python $workerArguments
    }
    if ($status.Server -and ($worker -or $status.Supervisor)) {
        $status.Status = 'Running'
    } elseif ($status.Server -or $status.Supervisor -or ($starting -and !$worker)) {
        $status.Status = 'Incomplete'
    } else {
        $status.Port = [int]$Context.Port
        if ($ClearStale) {
            $lease = Enter-LauncherServiceLease $Context
            if (!$lease) {
                $status.Status = 'Incomplete'
            } else {
                try {
                    Clear-LauncherServiceRecord $Context $status.Instance -Worker:$worker
                    Write-LauncherLog 'Removed a stale process record after identity verification. 已核对进程身份并清理失效记录。'
                } finally { $lease.Dispose() }
            }
        }
    }
    $status
}

function Clear-LauncherServiceRecord($Context, [string]$Instance, [switch]$Worker) {
    $paths = Get-LauncherServicePaths $Context
    $request = Join-Path $Context.StateDirectory "stop-$Instance"
    foreach ($path in $paths.State, $request) {
        Assert-LauncherLocalPath $path
        [IO.File]::Delete($path)
    }
    if ($Worker) {
        Assert-LauncherLocalPath $paths.Starting
        [IO.File]::Delete($paths.Starting)
    }
}

function Assert-LauncherDatabasePaths($Context, [string]$Database) {
    Assert-LauncherLocalPath $Context.DataDirectory
    foreach ($suffix in '', '-wal', '-shm', '-journal') {
        Assert-LauncherLocalPath ($Database + $suffix)
    }
}

function Test-LauncherServiceHealth($Status) {
    try {
        if ($Status.Status -ne 'Running' -or $Status.Server.HasExited) { return $false }
        $listeners = @(Get-LauncherListener $Status.Port)
        if (!$listeners.Count -or @($listeners.Where({
            $_.OwningProcess -ne $Status.Server.Id -or $_.LocalAddress -ne '127.0.0.1'
        })).Count) { return $false }
        $health = Invoke-RestMethod -Uri "http://127.0.0.1:$($Status.Port)/api/v1/health" -NoProxy `
            -MaximumRedirection 0 -ConnectionTimeoutSeconds 2 -OperationTimeoutSeconds 2
        return $health.status -ceq 'ok' -and !$Status.Server.HasExited
    } catch { return $false }
}

function Open-LauncherServiceBrowser([int]$Port) {
    $url = "http://127.0.0.1:$Port/"
    Write-LauncherLog "Healthy loopback server / 本地服务已就绪: $url"
    if ($env:RETAILFORGE_LAUNCHER_NONINTERACTIVE -eq '1') { return }
    try { Start-Process $url }
    catch { Write-LauncherLog 'Open the URL shown above in your browser. 请在浏览器中打开上述地址。' }
}

function Invoke-LauncherStart {
    param($Context)
    $paths = Get-LauncherServicePaths $Context
    Assert-LauncherLocalPath $paths.Python
    Assert-LauncherLocalPath $paths.Script
    Assert-LauncherDatabasePaths $Context $paths.Database
    $status = Get-LauncherServiceStatus $Context -ClearStale
    if ($status.Status -eq 'Running') {
        if (!(Test-LauncherServiceHealth $status)) {
            throw 'The recorded server is running but is not healthy. Run Stop.cmd before retrying. 已记录的服务未通过健康检查，请先运行 Stop.cmd。'
        }
        Open-LauncherServiceBrowser $status.Port
        return
    }
    if ($status.Status -eq 'Incomplete') {
        throw 'A partial service remains. Review the process record before restarting. 服务进程状态不完整，请先检查进程记录。'
    }
    $port = [int]$Context.Port
    $listeners = @(Get-LauncherListener $port)
    if ($listeners.Count) {
        $owners = ($listeners.OwningProcess | Sort-Object -Unique) -join ', '
        Write-LauncherLog "Port $port is occupied by PID $owners. 端口 $port 已被占用。"
        $alternative = $port + 10000
        if (@(Get-LauncherListener $alternative).Count -or $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE -eq '1') {
            throw 'The preferred port is unavailable. Close its owner and retry. 首选端口不可用，关闭占用程序后重试。'
        }
        if ((Read-Host "Use alternate local port $alternative? / 使用备用本地端口？ [y/N]") -ine 'y') {
            throw 'The preferred port is unavailable. 首选端口不可用。'
        }
        $port = $alternative
    }
    $instance = [guid]::NewGuid().ToString('N')
    Write-LauncherLog "Starting the existing application CLI on port $port / 正在启动。"
    $lease = Enter-LauncherServiceLease $Context
    if (!$lease) { throw 'Another service or repair is still active. 另一个服务或修复仍在运行。' }
    $pending = Join-Path $Context.StateDirectory "starting-$instance.tmp"
    try {
        $reservation = [IO.File]::Open($pending, 'CreateNew', 'Write', 'None')
        try { $reservation.Write([Text.Encoding]::ASCII.GetBytes($instance)) }
        finally { $reservation.Dispose() }
        [IO.File]::Move($pending, $paths.Starting)
        $null = Invoke-LauncherDependencyCheck $paths.Python @(
            '-B', $paths.Script, 'start', "$port", $Context.DataDirectory, $Context.StateDirectory, $instance
        ) $Context.Root
    } finally {
        $lease.Dispose()
        [IO.File]::Delete($pending)
    }
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    while ($deadline.Elapsed.TotalSeconds -lt 35) {
        $status = Get-LauncherServiceStatus $Context
        if ($status.Instance -eq $instance -and (Test-LauncherServiceHealth $status)) {
            Write-LauncherLog "Confirmed listener PID $($status.Server.Id) / 已确认监听进程。"
            Open-LauncherServiceBrowser $port
            return
        }
        if ($status.Instance -eq $instance -and $status.Status -eq 'Stopped') { break }
        Start-Sleep -Milliseconds 250
    }
    throw 'The service did not become healthy. Run Repair.cmd and confirm the configured port is free. 服务未通过健康检查，请运行 Repair.cmd 并确认端口空闲。'
}

function Invoke-LauncherStop {
    param($Context)
    $status = Get-LauncherServiceStatus $Context -ClearStale
    if ($status.Status -eq 'Stopped') {
        Write-LauncherLog 'No current launcher-owned server. 当前没有由启动器管理的服务。'
        return
    }
    if ($status.Status -eq 'Incomplete') {
        if (!$status.Server -or $status.Supervisor -or $status.Worker) {
            throw 'The complete process identity could not be verified. No process was stopped. 无法完整核对进程身份，未停止任何进程。'
        }
        if ($env:RETAILFORGE_LAUNCHER_NONINTERACTIVE -eq '1' -or
            (Read-Host 'The previous launcher server lost its supervisor. Stop this verified server? / 停止已核验的旧版服务？ [y/N]') -ine 'y') {
            throw 'Stopping the verified server requires approval. 停止已核验的服务需要确认。'
        }
        if (!$status.Server.HasExited) { $status.Server.Kill() }
        if (!$status.Server.WaitForExit(5000)) { throw 'The verified server is still running. 已核验的进程仍在运行。' }
        Clear-LauncherServiceRecord $Context $status.Instance
        Write-LauncherLog 'Stopped the verified previous launcher server. 已停止核验过的旧版启动器服务。'
        return
    }
    $request = Join-Path $Context.StateDirectory "stop-$($status.Instance)"
    Assert-LauncherLocalPath $request
    $signal = [IO.File]::Open($request, 'OpenOrCreate', 'Write', 'None')
    $signal.Dispose()
    if (!$status.Server.WaitForExit(15000)) {
        if ($env:RETAILFORGE_LAUNCHER_NONINTERACTIVE -eq '1' -or
            (Read-Host 'Graceful stop timed out. Force stop this verified server? / 是否强制停止已核验的实例？ [y/N]') -ine 'y') {
            throw 'Graceful shutdown is still pending. 优雅关闭仍在等待。'
        }
        if (!$status.Server.HasExited) { $status.Server.Kill() }
        if (!$status.Server.WaitForExit(5000)) { throw 'The verified server is still running. 已核验的进程仍在运行。' }
        Write-LauncherLog 'Stopped the verified process after explicit approval. 已确认并强制停止该进程。'
    } else {
        Write-LauncherLog 'The server exited following a console shutdown signal. 服务在收到关闭信号后退出。'
    }
    if ($status.Supervisor -and !$status.Supervisor.WaitForExit(5000)) { throw 'The service monitor has not exited. 服务监控进程尚未退出。' }
    Clear-LauncherServiceRecord $Context $status.Instance -Worker:$status.Worker
}

function Invoke-LauncherBackup {
    param($Context)
    $paths = Get-LauncherServicePaths $Context
    Assert-LauncherLocalPath $paths.Python
    Assert-LauncherDatabasePaths $Context $paths.Database
    if (!(Test-Path -LiteralPath $paths.Database -PathType Leaf)) {
        throw 'This edition has no database yet. Start it before making a backup. 此版本尚无数据库，请先启动应用。'
    }
    $directory = Join-Path $Context.DataDirectory 'backups'
    Assert-LauncherLocalPath $directory
    $stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss')
    $unique = [guid]::NewGuid().ToString('N').Substring(0, 8)
    $destination = Join-Path $directory "retailforge-$stamp-$unique.sqlite3"
    $result = Invoke-LauncherDependencyCheck $paths.Python @(
        '-B', '-m', 'apps.api', 'backup', '--data-dir', $Context.DataDirectory, '--destination', $destination
    ) $Context.Root 120000 | ConvertFrom-Json
    $sidecar = "$destination.sha256"
    Assert-LauncherLocalPath $destination
    Assert-LauncherLocalPath $sidecar
    $stream = [IO.File]::OpenRead($sidecar)
    try {
        $buffer = [byte[]]::new(129)
        $length = $stream.ReadAtLeast($buffer, $buffer.Length, $false)
    } finally { $stream.Dispose() }
    $checksum = [Text.Encoding]::ASCII.GetString($buffer, 0, $length).Trim()
    $observed = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($length -gt 128 -or $checksum -cnotmatch '\A[0-9a-f]{64}\z' -or
        $result.sha256 -cne $checksum -or $observed -cne $checksum -or
        $result.integrity -cne 'ok' -or $result.foreign_keys -cne 'ok') {
        throw 'Backup verification failed. Preserve the files for diagnosis. 备份校验失败，请保留文件供检查。'
    }
    Write-LauncherLog "Backup verified / 备份已核验: $destination"
    Write-LauncherLog "SHA-256: $checksum"
}
