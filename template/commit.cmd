@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" goto usage
if not "%~2"=="" goto usage

pushd "%~dp0" || exit /b 1
git add -A -- . || goto failed
git diff --cached --quiet -- .
if errorlevel 2 goto failed
if not errorlevel 1 goto unchanged

rem Keep staged changes from sibling projects out of this commit.
git commit --only -m "%~1" -- . || goto failed
popd
exit /b 0

:unchanged
echo No changes in this project.
popd
exit /b 0

:failed
echo ERROR: Project commit failed. 1>&2
popd
exit /b 1

:usage
echo Usage: commit.cmd "Commit message" 1>&2
exit /b 1
