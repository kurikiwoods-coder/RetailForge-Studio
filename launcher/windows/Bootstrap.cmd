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
  "$parent=(Get-Item -LiteralPath $root).Parent; $zipPath=@($root,$parent.FullName,(Join-Path $env:USERPROFILE 'Downloads')) | Where-Object { $_ } | ForEach-Object { Join-Path $_ $file } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1; " ^
  "if (!$zipPath) { $zipPath=(Read-Host 'Paste the full path to the original download ZIP').Trim([char]34) }; " ^
  "$zipFile=Get-Item -LiteralPath $zipPath -Force; $digest='sha256:'+(Get-FileHash -LiteralPath $zipPath).Hash; " ^
  "$uri='https://api.github.com/repos/kurikiwoods-coder/RetailForge-Studio/releases/tags/windows-launcher-v1.0'; $matched=$false; " ^
  "foreach ($suffix in '','-rc.1') { " ^
  "try { $release=Invoke-RestMethod -Uri ($uri+$suffix) -MaximumRedirection 0 -TimeoutSec 10 -OperationTimeoutSeconds 10 -Headers @{'Accept'='application/vnd.github+json'} } catch { continue }; " ^
  "$asset=@($release.assets | Where-Object name -CEQ $file); " ^
  "if ($asset.Count -eq 1 -and $asset[0].digest -match '^sha256:[a-fA-F0-9]{64}$' -and $asset[0].digest -eq $digest -and $asset[0].size -eq $zipFile.Length) { $matched=$true; break }; }; " ^
  "if (!$matched) { throw 'ZIP did not match an official launcher release checksum. Keep the ZIP and retry when connected.' }; " ^
  "$zip=[IO.Compression.ZipFile]::OpenRead($zipPath); " ^
  "try { $entry=$zip.GetEntry('SHA256SUMS.txt'); if (!$entry -or $entry.Length -gt 1048576) { throw 'Invalid ZIP manifest.' }; $reader=[IO.StreamReader]::new($entry.Open()); try { if ($reader.ReadToEnd() -cne $sums) { throw 'Extracted manifest differs from the verified ZIP.' } } finally { $reader.Dispose() } } finally { $zip.Dispose() }; " ^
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
