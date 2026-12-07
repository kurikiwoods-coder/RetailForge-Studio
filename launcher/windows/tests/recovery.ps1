param(
    [Parameter(Mandatory)]
    [string]$InstalledRoot,
    [Parameter(Mandatory)]
    [ValidateRange(1024, 55535)]
    [int]$Port
)
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot '../Dependencies.ps1')
. (Join-Path $PSScriptRoot '../Service.ps1')

function Write-LauncherLog([string]$Message) { Write-Host $Message }

$root = (Resolve-Path -LiteralPath $InstalledRoot).Path
$scratch = Join-Path ([IO.Path]::GetTempPath()) "rf-recovery 中文 $([guid]::NewGuid().ToString('N'))"
$context = @{
    Root = $root
    StateDirectory = Join-Path $scratch 'state'
    DataDirectory = Join-Path $scratch 'data'
    Port = $Port
}
$paths = Get-LauncherServicePaths $context
if (!(Test-Path -LiteralPath $paths.Python -PathType Leaf)) { throw 'Install the application runtime before the recovery test.' }
if (@(Get-LauncherListener $Port).Count) { throw "The dedicated recovery test port $Port is occupied." }
[void][IO.Directory]::CreateDirectory($context.StateDirectory)
$savedLocation = (Get-Location).Path
$savedMode = $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE
$job = $null
try {
    Set-Location -LiteralPath $root
    $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE = '1'
    Write-Host "Recovery evidence directory / 恢复测试目录: $scratch"

    [IO.File]::WriteAllText($paths.Starting, [guid]::NewGuid().ToString('N'))
    $ready = Join-Path $scratch 'lease-acquired'
    $release = Join-Path $scratch 'lease-release'
    $job = Start-Job -ArgumentList $paths.Lease, $ready, $release -ScriptBlock {
        param($LeasePath, $Ready, $Release)
        $lease = [IO.File]::Open($LeasePath, 'OpenOrCreate', 'ReadWrite', 'ReadWrite')
        try {
            $lease.Lock(0, 1)
            [IO.File]::WriteAllText($Ready, '')
            $timer = [Diagnostics.Stopwatch]::StartNew()
            while (!(Test-Path -LiteralPath $Release) -and $timer.Elapsed.TotalSeconds -lt 25) {
                Start-Sleep -Milliseconds 100
            }
        } finally { $lease.Dispose() }
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while (!(Test-Path -LiteralPath $ready) -and $job.State -in 'NotStarted', 'Running' -and $timer.Elapsed.TotalSeconds -lt 10) {
        Start-Sleep -Milliseconds 100
    }
    if (!(Test-Path -LiteralPath $ready)) { throw 'The independent lease holder did not start.' }
    if ((Get-LauncherServiceStatus $context -ClearStale).Status -ne 'Incomplete' -or
        !(Test-Path -LiteralPath $paths.Starting)) {
        throw 'The service reservation was cleared while another process held the lease.'
    }
    [IO.File]::WriteAllText($release, '')
    $null = Wait-Job -Job $job -Timeout 10
    Receive-Job -Job $job -ErrorAction Stop
    if ($job.State -ne 'Completed') { throw 'The independent service lease was not released.' }
    if ((Get-LauncherServiceStatus $context -ClearStale).Status -ne 'Stopped' -or
        (Test-Path -LiteralPath $paths.Starting)) {
        throw 'An abandoned service reservation prevented recovery after the lease was released.'
    }
    Write-Host 'PASS: held reservation preserved and abandoned reservation cleared.'

    [IO.File]::WriteAllText($paths.Starting, '')
    if ((Get-LauncherServiceStatus $context -ClearStale).Status -ne 'Incomplete' -or
        !(Test-Path -LiteralPath $paths.Starting)) {
        throw 'The launcher cleared a current-boot legacy record without knowing its process identity.'
    }
    [IO.File]::SetLastWriteTimeUtc($paths.Starting, [datetime]::UnixEpoch.AddDays(1))
    if ((Get-LauncherServiceStatus $context -ClearStale).Status -ne 'Stopped' -or
        (Test-Path -LiteralPath $paths.Starting)) {
        throw 'An abandoned legacy reservation remained after reboot.'
    }
    Write-Host 'PASS: legacy reservation kept during the current boot and cleared after reboot.'

    Invoke-LauncherStart $context
    $running = Get-LauncherServiceStatus $context
    if (!(Test-LauncherServiceHealth $running)) { throw 'The disposable worker was not healthy.' }
    $running.Server.Kill()
    if (!$running.Server.WaitForExit(5000)) { throw 'The disposable worker did not terminate.' }
    if (!(Test-Path -LiteralPath $paths.State) -or
        (Get-LauncherServiceStatus $context -ClearStale).Status -ne 'Stopped' -or
        (Test-Path -LiteralPath $paths.State)) {
        throw 'The process record was not reconciled after an unexpected shutdown.'
    }
    Invoke-LauncherStart $context
    $running = Get-LauncherServiceStatus $context
    if (!(Test-LauncherServiceHealth $running)) { throw 'The worker did not recover after abrupt shutdown.' }
    Invoke-LauncherStop $context
    if ((Get-LauncherServiceStatus $context).Status -ne 'Stopped' -or
        @(Get-LauncherListener $Port).Count) {
        throw 'The recovered worker did not stop cleanly.'
    }
    $integrity = Invoke-LauncherDependencyCheck $paths.Python @('-B', '-m', 'apps.api', 'check', '--data-dir', $context.DataDirectory) $root |
        ConvertFrom-Json
    if ($integrity.integrity -ne 'ok' -or $integrity.foreign_keys -ne 'ok') {
        throw 'The disposable database failed the integrity check after recovery.'
    }
    Write-Host 'PASS: worker restart, verified shutdown and SQLite integrity after interruption.'
} finally {
    if ($job) {
        if ($job.State -in 'NotStarted', 'Running') { Stop-Job -Job $job }
        Remove-Job -Job $job
    }
    try { Invoke-LauncherStop $context }
    catch { Write-Warning "Could not clean up the disposable recovery worker: $_" }
    $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE = $savedMode
    Set-Location -LiteralPath $savedLocation
}
