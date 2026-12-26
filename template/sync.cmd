@echo off
setlocal

rem Run Git commands from the parent repository, regardless of the current directory.
pushd "%~dp0.."
if errorlevel 1 goto directory_failed

echo Pulling from remote...
git pull
if errorlevel 1 goto pull_failed

echo Pushing to remote...
git push
if errorlevel 1 goto push_failed

echo Sync completed successfully.
popd
exit /b 0

:pull_failed
echo ERROR: git pull failed. Push was not attempted. 1>&2
popd
exit /b 1

:push_failed
echo ERROR: git push failed. 1>&2
popd
exit /b 1

:directory_failed
echo ERROR: Could not open the parent repository directory. 1>&2
exit /b 1
