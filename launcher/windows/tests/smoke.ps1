param(
    [Parameter(Mandatory)]
    [string[]]$PackageRoots
)
$ErrorActionPreference = 'Stop'

function Invoke-LauncherCmd([string]$Root, [string]$Action) {
    & (Join-Path $Root "$Action.cmd")
    if ($LASTEXITCODE -ne 0) { throw "$Action.cmd returned $LASTEXITCODE." }
}

function Get-LauncherProfile([string]$Root) {
    $config = Get-Content -LiteralPath (Join-Path $Root 'launcher/windows/launcher.config.json') -Raw | ConvertFrom-Json
    $metadata = Get-Content -LiteralPath (Join-Path $Root 'PACKAGE-MANIFEST.json') -Raw | ConvertFrom-Json
    if ($config.edition -cne $metadata.edition -or $config.version -cne $metadata.launcherVersion) {
        throw 'Extracted package edition or version does not match its manifest.'
    }
    $data = Join-Path $Root $config.dataDirectory
    if (Test-Path -LiteralPath $data) { throw 'The smoke test requires a disposable extraction without an existing data directory.' }
    if ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains $config.port) {
        throw "The package port $($config.port) is occupied. Smoke test stopped before installation."
    }
    return @{
        Root = $Root
        Edition = $config.edition
        Origin = "http://127.0.0.1:$($config.port)"
        Port = $config.port
        Data = $data
        SourceCommit = $metadata.sourceCommit
        Fixture = "RetailForge launcher smoke $([guid]::NewGuid().ToString('N'))"
    }
}

function Get-ListenerPid($Profile) {
    $listeners = @(Get-NetTCPConnection -State Listen -LocalAddress '127.0.0.1' -LocalPort $Profile.Port -ErrorAction SilentlyContinue)
    if ($listeners.Count -ne 1) { throw "Expected one RetailForge listener on port $($Profile.Port)." }
    return $listeners[0].OwningProcess
}

function Assert-AppReady($Profile) {
    $health = Invoke-RestMethod -Uri "$($Profile.Origin)/api/v1/health" -TimeoutSec 10 -NoProxy
    if ($health.status -cne 'ok') { throw 'RetailForge health check failed.' }
    $page = Invoke-WebRequest -Uri "$($Profile.Origin)/" -TimeoutSec 10 -NoProxy
    if ($page.StatusCode -ne 200 -or $page.Content -notmatch 'RetailForge') { throw 'RetailForge did not serve its frontend.' }
}

function Assert-Projects($Profile) {
    $response = Invoke-RestMethod -Uri "$($Profile.Origin)/api/v1/projects" -TimeoutSec 10 -NoProxy
    $projects = @($response)
    if ($projects.Count -ne 1 -or $projects[0].name -cne $Profile.Fixture) {
        throw "The $($Profile.Edition) fixture is missing or the application contains unexpected cross-edition data."
    }
}

function Assert-Backup($Profile) {
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $Profile.Data 'backups') -Filter '*.sqlite3' -File)
    if ($backups.Count -ne 1) { throw 'Expected one new SQLite backup.' }
    $snapshot = $backups[0].FullName
    $sidecar = Get-Content -LiteralPath "$snapshot.sha256" -Raw
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $snapshot).Hash.ToLowerInvariant()
    if ($sidecar -notmatch "^$hash(?:\s|$)") { throw 'Backup SHA-256 sidecar does not match.' }

    $runtime = Join-Path $Profile.Root '.runtime/python/python.exe'
    $restored = Join-Path $Profile.Root '__launcher_smoke_restore'
    & $runtime -B -m apps.api restore --source $snapshot --data-dir $restored
    if ($LASTEXITCODE -ne 0) { throw 'The application could not restore its own backup.' }
    $check = & $runtime -B -m apps.api check --data-dir $restored | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0 -or $check.integrity -ne 'ok' -or $check.foreign_keys -ne 'ok') {
        throw 'Restored database integrity check failed.'
    }
}

$previousNoninteractive = $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE
$originalLocation = (Get-Location).Path
$profiles = @($PackageRoots | ForEach-Object { Get-LauncherProfile (Resolve-Path -LiteralPath $_).Path })
if (($profiles.Edition | Sort-Object -Unique).Count -ne $profiles.Count) { throw 'Supply at most one root for each edition.' }
$active = [Collections.Generic.List[hashtable]]::new()
try {
    $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE = '1'
    foreach ($profile in $profiles) {
        Set-Location -LiteralPath $profile.Root
        Invoke-LauncherCmd $profile.Root Install
        Invoke-LauncherCmd $profile.Root Install
        $active.Add($profile)
        Invoke-LauncherCmd $profile.Root Start
        Assert-AppReady $profile
        $processId = Get-ListenerPid $profile
        Invoke-LauncherCmd $profile.Root Start
        if ((Get-ListenerPid $profile) -ne $processId) { throw 'Duplicate Start.cmd replaced the current listener.' }
        $post = @{ name = $profile.Fixture } | ConvertTo-Json -Compress
        $headers = @{ 'Write-Operation-Id' = [guid]::NewGuid().ToString() }
        $created = Invoke-RestMethod -Uri "$($profile.Origin)/api/v1/projects" -Method Post -Body $post -Headers $headers -ContentType 'application/json' -NoProxy -TimeoutSec 10
        if ($created.name -cne $profile.Fixture) { throw 'The application did not create the fixture project.' }
    }
    foreach ($profile in $profiles) {
        Set-Location -LiteralPath $profile.Root
        Assert-Projects $profile
        Invoke-LauncherCmd $profile.Root Backup
        Assert-Backup $profile
        Invoke-LauncherCmd $profile.Root Repair
        Invoke-LauncherCmd $profile.Root Stop
        $active.Remove($profile) | Out-Null
        if ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains $profile.Port) {
            throw 'Stop.cmd returned before the listener closed.'
        }
        $active.Add($profile)
        Invoke-LauncherCmd $profile.Root Start
        Assert-AppReady $profile
        Assert-Projects $profile
        Invoke-LauncherCmd $profile.Root Stop
        $active.Remove($profile) | Out-Null
        Write-Host "CMD smoke PASS: $($profile.Edition) $($profile.SourceCommit)"
    }
}
finally {
    foreach ($profile in $active) {
        Set-Location -LiteralPath $profile.Root
        try { Invoke-LauncherCmd $profile.Root Stop }
        catch { Write-Warning "Unable to stop the smoke-test instance for $($profile.Edition)." }
    }
    Set-Location -LiteralPath $originalLocation
    $env:RETAILFORGE_LAUNCHER_NONINTERACTIVE = $previousNoninteractive
}
