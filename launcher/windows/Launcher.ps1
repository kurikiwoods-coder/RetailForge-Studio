param(
    [Parameter(Mandatory)]
    [ValidateSet('Install', 'Start', 'Stop', 'Backup', 'Repair')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Write-LauncherLog([string]$Message) {
    $line = '{0:o} {1}' -f [DateTimeOffset]::Now, $Message
    Write-Host $line
    Add-Content -LiteralPath $context.LogPath -Value $line -Encoding utf8
}

function Assert-LauncherDirectory([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
        throw 'A required directory is a link or a file. Use a normal local folder.'
    }
}

$lock = $null
$context = $null
try {
    $root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
    $ancestor = [IO.DirectoryInfo]::new($root)
    while ($ancestor) {
        Assert-LauncherDirectory $ancestor.FullName
        $ancestor = $ancestor.Parent
    }
    Set-Location -LiteralPath $root
    $config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'launcher.config.json') -Raw | ConvertFrom-Json
    $profile = switch -CaseSensitive ($config.edition) {
        'original' { @{ Name = 'Original Edition'; Data = 'data-original'; Port = 8764 } }
        '08j' { @{ Name = '08J Bilingual Edition'; Data = 'data-08j'; Port = 8765 } }
        default { throw 'Unknown launcher edition. Extract a fresh copy of the correct edition.' }
    }
    if ($config.version -cne '1.0' -or $config.dataDirectory -cne $profile.Data -or $config.port -ne $profile.Port) {
        throw 'Launcher configuration does not match this edition. Extract a fresh copy.'
    }
    $state = Join-Path $root '.launcher'
    $data = Join-Path $root $profile.Data
    Assert-LauncherDirectory $state
    Assert-LauncherDirectory $data
    [void][IO.Directory]::CreateDirectory($state)
    $lockPath = Join-Path $state 'action.lock'
    $lockItem = Get-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue
    if ($lockItem -and ($lockItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Launcher lock is a link. Use a fresh independent extraction.'
    }
    try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') }
    catch { throw 'Another launcher action is in progress, or this folder is not writable. Wait or extract to a writable local folder.' }

    $logs = Join-Path $state 'logs'
    Assert-LauncherDirectory $logs
    [void][IO.Directory]::CreateDirectory($logs)
    $logPath = Join-Path $logs ('{0}-{1}-{2}.log' -f $config.edition, $Action, [guid]::NewGuid())
    $context = @{
        Root = $root
        Edition = $config.edition
        Version = $config.version
        DisplayName = 'RetailForge Studio - ' + $profile.Name
        DataDirectory = $data
        Port = $profile.Port
        StateDirectory = $state
        LogPath = $logPath
    }

    Write-LauncherLog "$($context.DisplayName) | Launcher $($context.Version) | $Action | Windows $([Environment]::OSVersion.Version) | PowerShell $($PSVersionTable.PSVersion)"
    Write-LauncherLog "Effective PowerShell policy: $($env:RETAILFORGE_LAUNCHER_POLICY). Verified scripts unblocked: $($env:RETAILFORGE_LAUNCHER_UNBLOCKED)."
    . (Join-Path $PSScriptRoot 'Dependencies.ps1')
    . (Join-Path $PSScriptRoot 'Service.ps1')

    if ($Action -in @('Install','Repair','Start') -and !(Test-Path -LiteralPath $data)) {
        $legacyPaths = @((Join-Path $root 'workbench-data'), (Join-Path $env:LOCALAPPDATA 'RetailSolutionWorkbench'))
        if ($legacyPaths.Where({ Test-Path -LiteralPath $_ -PathType Container }).Count) {
            Write-LauncherLog "A legacy data location exists. This launcher uses $($profile.Data) and leaves existing data in place. See README-FIRST.txt to recover a verified backup into this edition."
        }
    }
    switch ($Action) {
        'Install' { Invoke-LauncherInstall -Context $context }
        'Start' {
            if (!(Test-LauncherInstalled -Context $context)) {
                throw 'The installation is incomplete or its runtime changed. Run Install.cmd or Repair.cmd.'
            }
            Invoke-LauncherStart -Context $context
        }
        'Stop' { Invoke-LauncherStop -Context $context }
        'Backup' { Invoke-LauncherBackup -Context $context }
        'Repair' { Invoke-LauncherRepair -Context $context }
    }
    Write-LauncherLog "$Action finished. Log / 日志: $logPath"
    exit 0
}
catch {
    $category = $_.CategoryInfo.Category
    if ($context) {
        try { Write-LauncherLog "$Action failed [$category]. See the console for the next step. Log: $($context.LogPath)" }
        catch { Write-Host 'Launcher could not write its diagnostic log.' }
    }
    if ($_.Exception.GetType() -eq [System.Management.Automation.RuntimeException]) {
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
    else { Write-Host "$Action failed [$category]. Check folder access, runtime and free disk space." -ForegroundColor Red }
    exit 1
}
finally {
    if ($lock) { $lock.Dispose() }
}
