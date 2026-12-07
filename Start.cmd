@echo off
setlocal DisableDelayedExpansion
set "RETAILFORGE_LAUNCHER_ROOT=%~dp0"
set "RETAILFORGE_LAUNCHER_ACTION=Start"
"%~dp0launcher\windows\Bootstrap.cmd"
