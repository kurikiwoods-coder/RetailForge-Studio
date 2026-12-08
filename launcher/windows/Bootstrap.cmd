@echo off
setlocal DisableDelayedExpansion
if not defined RETAILFORGE_LAUNCHER_ROOT exit /b 2
if not defined RETAILFORGE_LAUNCHER_ACTION exit /b 2
set "RF_PS=%ProgramFiles%\PowerShell\7\pwsh.exe"
if exist "%RF_PS%" goto run
set "RF_PS="
for /f "delims=" %%i in ('%SystemRoot%\System32\where.exe $PATH:pwsh.exe 2^>nul') do if not defined RF_PS set "RF_PS=%%i"
if defined RF_PS goto run
set "RF_PS=%LOCALAPPDATA%\Microsoft\WinGet\Links\pwsh.exe"
if exist "%RF_PS%" goto run
if /i not "%RETAILFORGE_LAUNCHER_ACTION%"=="Install" goto missing
if defined RETAILFORGE_LAUNCHER_NONINTERACTIVE goto missing
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command ^
  "$ErrorActionPreference='Stop'; $ErrorView='CategoryView'; $policy=Get-ExecutionPolicy -List; $policy | Out-Host; " ^
  "if ($policy.Where({$_.Scope -in 'MachinePolicy','UserPolicy' -and $_.ExecutionPolicy -in 'Restricted','AllSigned'})) { throw 'An organization policy requires IT approval for the launcher.' }; " ^
  "if (!(Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw 'WinGet is unavailable.' }; " ^
  "Write-Host 'Install PowerShell 7 for this user from the Microsoft.PowerShell package in the WinGet source?'; " ^
  "if ((Read-Host '[y/N]') -notmatch '^y$') { exit 3 }; " ^
  "& winget.exe install --id Microsoft.PowerShell --exact --source winget --scope user; exit $LASTEXITCODE"
if errorlevel 1 goto missing
if exist "%RF_PS%" goto run
set "RF_PS=%ProgramFiles%\PowerShell\7\pwsh.exe"
if exist "%RF_PS%" goto run
:missing
echo PowerShell 7.5 or newer is required. Install it using:
echo https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows
echo Then reopen Install.cmd.
set "RF_EXIT=3"
goto finish

:run
set "RF_RELEASE_REQUEST=function Get-ReleaseAssets($file) { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  $uri='https://api.github.com/repos/kurikiwoods-coder/RetailForge-Studio/releases?per_page=100'; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  for ($attempt=0; $attempt -lt 3; $attempt++) { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%    try { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $releases=Invoke-RestMethod -Uri $uri -MaximumRedirection 0 -TimeoutSec 10 -OperationTimeoutSeconds 10 -Headers @{'Accept'='application/vnd.github+json'}; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      break; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%    } catch { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $errorRecord=$_; $exception=$errorRecord.Exception; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $response=$exception.Response; $status=[int]$response.StatusCode; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $limited=$status -eq 429 -or ($status -eq 403 -and ($response.Headers.Contains('Retry-After') -or ($response.Headers.Contains('X-RateLimit-Remaining') -and '0' -in $response.Headers.GetValues('X-RateLimit-Remaining')) -or $errorRecord.ErrorDetails.Message -match 'rate limit')); "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $retry=$true; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $message=switch ($status) { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        401 { $retry=$false; 'GitHub release metadata: HTTP 401 authentication failed.' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        403 { if ($limited) { 'GitHub release metadata is rate-limited (HTTP 403).' } else { $retry=$false; 'GitHub release metadata: HTTP 403 access denied.' } }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        404 { $retry=$false; 'Official GitHub release metadata was not found (HTTP 404).' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        429 { 'GitHub release metadata is rate-limited (HTTP 429).' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        0 { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%          if ($exception -is [OperationCanceledException] -or $exception.InnerException -is [TimeoutException]) { 'GitHub release metadata request timed out.' } "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%          elseif ($exception.HttpRequestError -eq 'NameResolutionError' -or $exception.InnerException.HttpRequestError -eq 'NameResolutionError') { 'GitHub release metadata host could not be resolved (DNS).' } "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%          else { 'GitHub release metadata request failed before receiving a response.' } "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        default { $retry=$status -ge 500; 'GitHub release metadata request failed (HTTP '+$status+').' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      $delay=$attempt+1; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      if ($limited) { "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        $retry=$false; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        $after=$response.Headers.RetryAfter.Delta; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%        if ($null -ne $after -and $after.TotalSeconds -ge 0 -and $after.TotalSeconds -le 2) { $delay=[Math]::Max($delay,[Math]::Ceiling($after.TotalSeconds)); $retry=$true }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      if (!$retry -or $attempt -eq 2) { throw ($message+' Keep the ZIP and retry when GitHub is reachable.') }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%      Start-Sleep -Seconds $delay; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%    }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  $official=@($releases | Where-Object { !$_.draft -and ((!$_.prerelease -and $_.tag_name -ceq 'windows-launcher-v1.0') -or ($_.prerelease -and $_.tag_name -cmatch '^windows-launcher-v1\.0-rc\.[1-9][0-9]*$')) }); "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  if (!$official.Count) { throw 'No published Windows Launcher V1.0 release was found in the official GitHub release list.' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  $named=@($official.assets | Where-Object { $_.name -ceq $file -and $_.state -ceq 'uploaded' }); "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  if (!$named.Count) { throw ('GitHub release metadata has no uploaded asset named '+$file+'.') }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  $digests=@($named | Where-Object { $_.digest -match '^sha256:[a-f0-9]{64}$' }); "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  if (!$digests.Count) { throw 'GitHub release metadata has no valid SHA-256 digest for this asset.' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  $sizes=@($digests | Where-Object { ($_.size -is [long] -or $_.size -is [int]) -and $_.size -gt 0 -and $_.size -le 64MB }); "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  if (!$sizes.Count) { throw 'GitHub release metadata has no valid size for this asset.' }; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%  return $sizes; "
set "RF_RELEASE_REQUEST=%RF_RELEASE_REQUEST%}"
set "RF_RELEASE_VERIFY=function Find-VerifiedZip($candidates,$assets,$manifest,$namePattern) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $failure='No local ZIP candidate was found.'; $level=0; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  foreach ($path in $candidates) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    try { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      $item=Get-Item -LiteralPath $path -Force; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      if ($item -isnot [IO.FileInfo] -or $item.Name -notmatch $namePattern -or $item.FullName.StartsWith('\\')) { throw 'Use the downloaded ZIP at a local file path.' }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      for ($ancestor=$item; $ancestor; $ancestor=if ($ancestor -is [IO.FileInfo]) { $ancestor.Directory } else { $ancestor.Parent }) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'The ZIP path contains a link.' }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      $stream=[IO.File]::Open($item.FullName,'Open','Read','Read'); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      try { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        $sizes=@($assets | Where-Object size -eq $stream.Length); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        if (!$sizes.Count) { if ($level -lt 1) { $failure='ZIP size differs from the official asset.'; $level=1 }; continue }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        $digest='sha256:'+(Get-FileHash -InputStream $stream -Algorithm SHA256).Hash; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        if ($digest -notin $sizes.digest) { if ($level -lt 2) { $failure='ZIP SHA-256 differs from the official asset.'; $level=2 }; continue }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        $stream.Position=0; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        if ($level -lt 3) { $failure='The official ZIP manifest could not be read.'; $level=3 }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        $archive=[IO.Compression.ZipArchive]::new($stream,'Read',$true); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        try { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%          $entry=$archive.GetEntry('SHA256SUMS.txt'); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%          if (!$entry -or $entry.Length -gt 1048576) { if ($level -lt 3) { $failure='Invalid manifest in the official ZIP.'; $level=3 }; continue }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%          $reader=[IO.StreamReader]::new($entry.Open()); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%          try { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%            if ($reader.ReadToEnd() -ceq $manifest) { return @{Path=$item.FullName} }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%            $failure='Extracted manifest differs from the verified ZIP. Extract the matching download again.'; $level=4; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%          } finally { $reader.Dispose() }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%        } finally { $archive.Dispose() }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      } finally { $stream.Dispose() }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    } catch { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%      if (!$level) { $failure='A local ZIP candidate could not be opened or read. Use an accessible, local ZIP.' }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  return @{Failure=$failure}; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%}; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%function Confirm-ReleaseZip($root,$file,$manifest) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $base=[IO.Path]::GetFileNameWithoutExtension($file); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $pattern='^'+[regex]::Escape($base)+'(?: \([1-9][0-9]*\))?\.zip$'; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $parent=[IO.DirectoryInfo]::new($root).Parent; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $folders=@($root,$parent.FullName,(Join-Path $env:USERPROFILE 'Downloads')) | Where-Object { $_ } | Select-Object -Unique; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $candidates=@(foreach ($folder in $folders) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    Get-ChildItem -LiteralPath $folder -Filter ($base+'*.zip') -File -ErrorAction SilentlyContinue | Where-Object Name -Match $pattern | Sort-Object Name | ForEach-Object FullName; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  }); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $assets=@(Get-ReleaseAssets $file); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  $result=Find-VerifiedZip $candidates $assets $manifest $pattern; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  if (!$result.Path) { "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    Write-Host $result.Failure; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    $path=(Read-Host 'Paste the full path to the matching downloaded ZIP, or press Enter to cancel').Trim().Trim([char]34); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    if (!$path) { throw $result.Failure }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    if (![IO.Path]::IsPathFullyQualified($path)) { throw 'Enter the full path to the matching downloaded ZIP.' }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    $result=Find-VerifiedZip @($path) $assets $manifest $pattern; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%    if (!$result.Path) { throw $result.Failure }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  }; "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%  Write-Host ('Official ZIP verified: '+[IO.Path]::GetFileName($result.Path)); "
set "RF_RELEASE_VERIFY=%RF_RELEASE_VERIFY%}"
"%RF_PS%" -NoLogo -NoProfile -Command ^
  "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; $ErrorView='CategoryView'; " ^
  "if ($PSVersionTable.PSVersion -lt [version]'7.5') { throw 'PowerShell 7.5 or newer is required. See README-FIRST.txt.' }; " ^
  "if ([Environment]::OSVersion.Version.Build -lt 22000 -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64' -or (Get-CimInstance Win32_OperatingSystem).ProductType -ne 1) { throw 'RetailForge Launcher V1 supports Windows 11 x64.' }; " ^
  "$root=$env:RETAILFORGE_LAUNCHER_ROOT; $action=$env:RETAILFORGE_LAUNCHER_ACTION; $rootItem=Get-Item -LiteralPath $root -Force; " ^
  "if ($rootItem.FullName.StartsWith('\\')) { throw 'Extract to a local writable folder.' }; " ^
  "while ($rootItem) { if ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Do not run the launcher through a directory link.' }; $rootItem=$rootItem.Parent }; " ^
  "try { $policy=Get-ExecutionPolicy; $scopes=Get-ExecutionPolicy -List } catch { throw 'PowerShell policy inspection was blocked. Contact your administrator or IT.' }; $scopes | Out-Host; Write-Host ('Effective PowerShell policy: '+$policy); " ^
  "if ($policy -notin 'RemoteSigned','Unrestricted') { throw 'The launcher requires an effective policy allowing locally trusted scripts. Contact your administrator or IT.' }; " ^
  "$scripts=@('launcher/windows/Launcher.ps1','launcher/windows/Dependencies.ps1','launcher/windows/Service.ps1','scripts/setup-windows.ps1'); " ^
  "$marked=@(); foreach ($name in $scripts) { $path=Join-Path $root $name; $script=Get-Item -LiteralPath $path -Force; if ($script.PSIsContainer -or ($script.Attributes -band [IO.FileAttributes]::ReparsePoint) -or ($script.Directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Invalid launcher script path.' }; " ^
  "if (Get-Item -LiteralPath $path -Stream Zone.Identifier -ErrorAction SilentlyContinue) { $marked+= $path } }; " ^
  "$sumsPath=Join-Path $root 'SHA256SUMS.txt'; $hasSums=Test-Path -LiteralPath $sumsPath -PathType Leaf; " ^
  "if ($hasSums) { $sumsFile=Get-Item -LiteralPath $sumsPath -Force; if ($sumsFile.Length -gt 1048576 -or ($sumsFile.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Invalid checksum manifest.' }; $sums=Get-Content -LiteralPath $sumsPath -Raw -Encoding utf8 }; " ^
  "if (!$hasSums -and ($marked.Count -or !(Test-Path -LiteralPath (Join-Path $root '.git')))) { throw 'Package checksum manifest missing. Download or extract the complete package.' }; " ^
  "if ($marked.Count) { " ^
  "if ($scopes | Where-Object { $_.Scope -in 'MachinePolicy','UserPolicy' -and $_.ExecutionPolicy -ne 'Undefined' }) { throw 'The organization policy governs these Internet-marked scripts. Contact IT for approval.' }; " ^
  "if ($env:RETAILFORGE_LAUNCHER_NONINTERACTIVE) { throw 'Internet-marked scripts require interactive verification and approval.' }; " ^
  "Write-Host 'Internet-marked RetailForge scripts found. Keep the downloaded ZIP so the launcher can verify its official checksum.'; " ^
  "$edition=(Get-Content -Raw -LiteralPath (Join-Path $root 'launcher/windows/launcher.config.json') | ConvertFrom-Json).edition; " ^
  "$file=if ($edition -ceq 'original') {'RetailForge-Studio-Original-Windows-x64-V1.0.zip'} elseif ($edition -ceq '08j') {'RetailForge-Studio-08J-Bilingual-Windows-x64-V1.0.zip'} else { throw 'Unknown package edition.' }; " ^
  "try { . ([scriptblock]::Create($env:RF_RELEASE_REQUEST)); . ([scriptblock]::Create($env:RF_RELEASE_VERIFY)); Confirm-ReleaseZip $root $file $sums } catch { [Console]::Error.WriteLine($_.Exception.Message); exit 5 }; " ^
  "}; " ^
  "if ($hasSums) { $seen=@{}; foreach ($line in ($sums -split '\r?\n')) { if (!$line) { continue }; " ^
  "if ($line -notmatch '^([0-9a-fA-F]{64})  ((?:[A-Za-z0-9_.@+-]+/)*[A-Za-z0-9_.@+-]+)$') { throw 'Invalid checksum entry.' }; $hash=$Matches[1]; $name=$Matches[2]; " ^
  "if ($seen.ContainsKey($name) -or ($name -split '/') -contains '..' -or ($name -split '/') -contains '.') { throw 'Invalid or duplicate package path.' }; " ^
  "$path=Join-Path $root $name; $item=Get-Item -LiteralPath $path -Force; if ($item.PSIsContainer) { throw 'A package file is missing.' }; " ^
  "$ancestor=$item; while ($ancestor -and $ancestor.FullName.TrimEnd([char]92) -ne $root.TrimEnd([char]92)) { if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'A package path contains a link.' }; $ancestor=if ($ancestor.PSIsContainer) {$ancestor.Parent} else {$ancestor.Directory} }; " ^
  "if ((Get-FileHash -LiteralPath $path).Hash -ine $hash) { throw ('Package checksum failed: '+$name) }; $seen[$name]=$true }; " ^
  "foreach ($dir in @('.','apps','apps/web')) { $folder=Join-Path $root $dir; foreach ($item in (Get-ChildItem -LiteralPath $folder -Force -File)) { $name=[IO.Path]::GetRelativePath($root,$item.FullName).Replace([char]92,[char]47); if (!$seen.ContainsKey($name) -and $name -match '\.(py|pyd|dll|exe|cmd|ps1|psm1)$') { throw ('Unexpected executable source file: '+$name) } } }; " ^
  "$dirs=@('apps/api','apps/web/src','apps/web/public','core','migrations','scripts','launcher/windows'); foreach ($dir in $dirs) { $folder=Join-Path $root $dir; if (!(Test-Path -LiteralPath $folder -PathType Container)) { continue }; " ^
  "foreach ($item in (Get-ChildItem -LiteralPath $folder -Recurse -Force -File)) { $name=[IO.Path]::GetRelativePath($root,$item.FullName).Replace([char]92,[char]47); if (!$seen.ContainsKey($name)) { throw ('Unexpected source file: '+$name) } } }; " ^
  "foreach ($name in ($scripts+@('launcher/windows/launcher.config.json','scripts/windows-runtime.lock.json','requirements-windows.lock','apps/web/pnpm-lock.yaml','PACKAGE-MANIFEST.json'))) { if (!$seen.ContainsKey($name)) { throw 'A required file is not covered by the package checksum.' } }; Write-Host 'Package checksum OK.' }; " ^
  "if ($marked.Count) { $marked | Write-Host; if ((Read-Host 'Remove the Windows Internet marker only from these verified scripts? [y/N]') -notmatch '^y$') { exit 4 }; " ^
  "foreach ($path in $marked) { Unblock-File -LiteralPath $path -ErrorAction Stop }; Write-Host ('Removed Internet markers from '+$marked.Count+' verified scripts.'); }; " ^
  "$env:RETAILFORGE_LAUNCHER_POLICY=$policy; $env:RETAILFORGE_LAUNCHER_UNBLOCKED=[string]$marked.Count; " ^
  "& (Join-Path $root 'launcher/windows/Launcher.ps1') -Action $action; exit $LASTEXITCODE"
set "RF_EXIT=%errorlevel%"
:finish
if not defined RETAILFORGE_LAUNCHER_NONINTERACTIVE if /i not "%RETAILFORGE_LAUNCHER_ACTION%"=="Start" pause
if not "%RF_EXIT%"=="0" if not defined RETAILFORGE_LAUNCHER_NONINTERACTIVE if /i "%RETAILFORGE_LAUNCHER_ACTION%"=="Start" pause
exit /b %RF_EXIT%
