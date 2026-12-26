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
if "%~1"=="" goto usage
if not "%~2"=="" goto usage
pushd "%~dp0" || goto directory_failed
echo [项目] %CD%
git add -A -- . || goto add_failed
git diff --cached --quiet -- .
if errorlevel 2 goto diff_failed
if not errorlevel 1 goto unchanged

rem Keep staged changes from sibling projects out of this commit.
git commit --only -m "%~1" -- . || goto failed
echo [成功] 当前项目已提交到本地仓库。
git log -1 --oneline
set "result=0"
goto done

:unchanged
echo [完成] 当前项目没有改动，未创建提交。
set "result=0"
goto done

:add_failed
echo [失败] 无法暂存项目改动，未提交。 1>&2
goto done

:diff_failed
echo [失败] 无法检查暂存的改动，未提交。 1>&2
goto done

:failed
echo [失败] Git 提交失败，请查看上方错误。 1>&2
goto done

:directory_failed
echo [失败] 无法进入项目目录。 1>&2
goto finish

:usage
echo [失败] 请提供一条提交说明。用法：commit.cmd [--no-pause] "提交说明" 1>&2
goto finish

:done
popd
:finish
if defined waitForKey pause
chcp %originalCP% >nul
exit /b %result%
