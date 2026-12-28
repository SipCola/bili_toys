@echo off
setlocal DisableDelayedExpansion
for /f "tokens=2 delims=:" %%C in ('chcp') do set "originalCP=%%C"
chcp 65001 >nul
set "result=1"
set "waitForKey=yes"
if /i "%~1"=="--no-pause" (
    set "waitForKey="
    shift /1
)
pushd "%~dp0" || goto directory_failed
echo [仓库] %CD%
echo [1/2] 正在拉取远程更新...
git pull
if not "%errorlevel%"=="0" goto pull_failed
chcp 65001 >nul
echo [2/2] 拉取成功，正在推送本地提交...
for /f %%N in ('git rev-list --count "@{upstream}..HEAD" 2^>nul') do (
    echo [进度] 待推送的提交数：%%N
    if not "%%N"=="0" echo [提示] 百分比表示当前步骤的进度，请等候最终的同步结果。
)
git push --progress
if not "%errorlevel%"=="0" goto push_failed
echo [成功] 推送完成，仓库已同步。
set "result=0"
goto done

:pull_failed
echo [失败] 拉取失败，未执行推送。请查看上方错误。 1>&2
goto done

:push_failed
echo [失败] 拉取成功，但推送失败。请查看上方错误。 1>&2
goto done

:directory_failed
echo [失败] 无法进入仓库目录，未执行同步。 1>&2
goto finish

:done
popd
:finish
chcp %originalCP% >nul
if not defined waitForKey exit /b %result%
"%~dp0tools\finish.cmd" %result%
