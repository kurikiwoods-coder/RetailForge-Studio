$ErrorActionPreference = 'Stop'
$bootstrap = Get-Content -LiteralPath (Join-Path $PSScriptRoot '../Bootstrap.cmd')
$assignments = @($bootstrap | Where-Object { $_ -match '^set "RF_RELEASE_(REQUEST|VERIFY)=' })
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('RetailForge release ' + [guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($scratch)
try {
    $capture = Join-Path $scratch 'capture.cmd'
    Set-Content -LiteralPath $capture -Encoding ascii -Value (@(
        '@echo off'
        'setlocal DisableDelayedExpansion'
    ) + $assignments + 'set RF_RELEASE_')
    $expanded = @(& cmd.exe /d /c $capture)
    if ($LASTEXITCODE -or $expanded.Count -ne 2) { throw 'CMD did not load the release checks.' }
    foreach ($line in $expanded) {
        if ($line -notmatch '^RF_RELEASE_(REQUEST|VERIFY)=(.+)$' -or $line.Length -gt 8100) {
            throw 'Invalid CMD release-check definition.'
        }
        . ([scriptblock]::Create($Matches[2]))
    }
    $launcher = ($bootstrap -join "`n") -split '(?m)^:run$' | Select-Object -Last 1
    $command = [regex]::Match($launcher, '(?ms)^"%RF_PS%" -NoLogo .*?(?=^set "RF_EXIT=)').Value
    if (!$command -or ($command.Replace('%RF_PS%', ('p' * 260)) -replace '\^\n').Length -gt 8100) {
        throw 'Expanded launcher command exceeds the CMD budget.'
    }

    $file = 'RetailForge-Studio-Original-Windows-x64-V1.0.zip'
    $asset = @{ name=$file; state='uploaded'; size=128; digest='sha256:' + ('a' * 64) }
    $release = @{ tag_name='windows-launcher-v1.0-rc.2'; draft=$false; prerelease=$true; assets=@($asset) }
    $script:responses = @()
    $script:requests = 0
    $script:delays = @()
    function Invoke-RestMethod {
        param($Uri, $MaximumRedirection, $TimeoutSec, $OperationTimeoutSeconds, $Headers)
        if ($Uri -cne 'https://api.github.com/repos/kurikiwoods-coder/RetailForge-Studio/releases?per_page=100' -or
            $MaximumRedirection -ne 0 -or $TimeoutSec -ne 10 -or $OperationTimeoutSeconds -ne 10 -or
            $Headers.Count -ne 1 -or $Headers.Accept -cne 'application/vnd.github+json') {
            throw 'Unexpected release request configuration.'
        }
        if ($script:requests -ge $script:responses.Count) { throw 'Unexpected release retry.' }
        $response = $script:responses[$script:requests++]
        if ($response -is [Exception]) { throw $response }
        return $response
    }
    function Start-Sleep { param($Seconds) $script:delays += $Seconds }
    function New-HttpError($status, $header, $value) {
        $response = [Net.Http.HttpResponseMessage]::new([Net.HttpStatusCode]$status)
        if ($header) { [void]$response.Headers.TryAddWithoutValidation($header, $value) }
        return [Microsoft.PowerShell.Commands.HttpResponseException]::new("HTTP $status", $response)
    }
    function Test-Request($label, $responses, $expected, $requests, $delays='') {
        $script:responses = $responses
        $script:requests = 0
        $script:delays = @()
        $actual = try { [void]@(Get-ReleaseAssets $file); 'OK' } catch { $_.Exception.Message }
        if ($actual -notlike $expected -or $script:requests -ne $requests -or ($script:delays -join ',') -ne $delays) {
            throw "$label failed. Actual: $actual / $script:requests requests / $($script:delays -join ',') delays."
        }
        Write-Host "PASS $label"
    }
    Test-Request 'official RC.2' @($release) 'OK' 1
    Test-Request 'HTTP 401' @((New-HttpError 401)) '*401 authentication failed*' 1
    Test-Request 'HTTP 403 access denied' @((New-HttpError 403)) '*403 access denied*' 1
    Test-Request 'HTTP 403 rate limit' @((New-HttpError 403 'X-RateLimit-Remaining' '0')) '*rate-limited (HTTP 403)*' 1
    Test-Request 'HTTP 429 bounded Retry-After' @((New-HttpError 429 'Retry-After' '2'), $release) 'OK' 2 '2'
    Test-Request 'HTTP 429 long Retry-After' @((New-HttpError 429 'Retry-After' '60')) '*rate-limited (HTTP 429)*' 1
    Test-Request 'HTTP 404' @((New-HttpError 404)) '*not found (HTTP 404)*' 1
    $timeout = [OperationCanceledException]::new('test timeout')
    Test-Request 'timeout then success' @($timeout, $release) 'OK' 2 '1'
    Test-Request 'persistent timeout' @($timeout, $timeout, $timeout) '*timed out*' 3 '1,2'
    $dns = [Net.Http.HttpRequestException]::new([Net.Http.HttpRequestError]::NameResolutionError, 'test DNS', $null, $null)
    Test-Request 'DNS' @($dns, $dns, $dns) '*resolved (DNS)*' 3 '1,2'
    Test-Request 'HTTP 503 exhausted' @((New-HttpError 503), (New-HttpError 503), (New-HttpError 503)) '*HTTP 503*' 3 '1,2'
    Test-Request 'missing eligible release' @(@{tag_name='other'; assets=@()}) '*No published*' 1
    $release.assets = @()
    Test-Request 'missing asset' @($release) '*no uploaded asset*' 1
    $release.assets = @($asset)
    $asset.digest = 'invalid'
    Test-Request 'invalid digest' @($release) '*no valid SHA-256*' 1
    $asset.digest = 'sha256:' + ('a' * 64)
    $asset.size = -1
    Test-Request 'invalid size' @($release) '*no valid size*' 1

    $copy = Join-Path $scratch 'RetailForge-Studio-Original-Windows-x64-V1.0 (1).zip'
    $stale = Join-Path $scratch $file
    $pattern = '^RetailForge-Studio-Original-Windows-x64-V1\.0(?: \([1-9][0-9]*\))?\.zip$'
    $manifest = 'A synthetic checksum manifest for release selection.'
    $archive = [IO.Compression.ZipFile]::Open($copy, 'Create')
    try {
        $entry = $archive.CreateEntry('SHA256SUMS.txt')
        $writer = [IO.StreamWriter]::new($entry.Open())
        try { $writer.Write($manifest) } finally { $writer.Dispose() }
    } finally { $archive.Dispose() }
    $asset.digest = 'sha256:' + (Get-FileHash -LiteralPath $copy).Hash
    $asset.size = (Get-Item -LiteralPath $copy).Length
    $assets = @([pscustomobject]$asset)
    function Test-Zip($label, $candidates, $sums, $expected) {
        $result = Find-VerifiedZip $candidates $assets $sums $pattern
        $observed = if ($result.Path) { $result.Path } else { $result.Failure }
        if ($observed -cne $expected) { throw "$label failed. Actual: $observed" }
        Write-Host "PASS $label"
    }
    Set-Content -LiteralPath $stale -Value 'Old ZIP placeholder' -Encoding ascii
    Test-Zip 'no candidate' @() $manifest 'No local ZIP candidate was found.'
    Test-Zip 'wrong size' @($stale) $manifest 'ZIP size differs from the official asset.'
    Test-Zip 'correct duplicate after stale exact name' @($stale, $copy) $manifest $copy
    [IO.File]::WriteAllBytes($stale, [byte[]]::new($asset.size))
    Test-Zip 'wrong SHA-256 at correct size' @($stale) $manifest 'ZIP SHA-256 differs from the official asset.'
    Test-Zip 'correct duplicate after wrong digest' @($stale, $copy) $manifest $copy
    Test-Zip 'unmatched extracted manifest' @($copy) 'different manifest' 'Extracted manifest differs from the verified ZIP. Extract the matching download again.'
    Copy-Item -LiteralPath $copy -Destination $stale -Force
    Test-Zip 'deterministic choice between verified copies' @($stale, $copy) $manifest $stale
    $tree = Join-Path $scratch 'extracted'
    [void][IO.Directory]::CreateDirectory($tree)
    Set-Content -LiteralPath (Join-Path $tree $file) -Value 'stale' -Encoding ascii
    Remove-Item -LiteralPath $stale
    $script:responses = @($release)
    $script:requests = 0
    function Read-Host { throw 'The verified duplicate must be selected without an interactive path.' }
    Confirm-ReleaseZip $tree $file $manifest
    if ($script:requests -ne 1) { throw 'Selecting from both folders must request metadata once.' }
    Write-Host 'PASS automatic enumeration across extraction directory and parent'
    Write-Host 'Release verification regression PASS.'
} finally {
    [IO.Directory]::Delete($scratch, $true)
}
