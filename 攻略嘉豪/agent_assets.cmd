@echo off
setlocal DisableDelayedExpansion
set "BILI_ASSETS_PROJECT=%~dp0."
"%~dp0..\assets_library\agent_assets.cmd" %*
