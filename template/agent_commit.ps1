$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$memory = Join-Path $PSScriptRoot 'agent_mem.md'
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$keepRecent = 5
$batchSize = 30
$threshold = $batchSize + $keepRecent

function Invoke-ProjectGit {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args[0]) 失败，请查看上方错误。" }
}

function Show-Context {
    if ($summary) { Write-Host "[历史摘要] $summary" }
    foreach ($line in $lines | Select-Object -Skip 1) {
        Write-Host ($line -replace '^## id：\d+，res：“(.*)”$', '- $1')
    }
    if (!$summary -and !$count) { Write-Host '[记忆] 暂无历史记录。' }
}

function Show-Reminder {
    $through = $base + $count - $keepRecent
    Write-Host "[下一步] 请将历史摘要与 id $base 至 $($through-1) 的旧记录合并为 400 字以内的单行中文摘要，保留关键决定、验证结果和待解决问题。最新 $keepRecent 条不要并入摘要，脚本会原样保留。"
    Write-Host '.\agent_commit.cmd --no-pause --compress "累计摘要"'
}

try {
    $text = ([string]$env:agentText).Trim()
    $compress = $env:agentMode -eq 'compress'
    if (!$text -or $text -match '[\r\n]') {
        throw '用法：agent_commit.cmd [--no-pause] "做了什么，结果如何" 或 agent_commit.cmd [--no-pause] --compress "累计摘要"'
    }
    Write-Host "[项目] $PSScriptRoot"
    $prefix = Invoke-ProjectGit rev-parse --show-prefix
    if (!$prefix) { throw '请在共享仓库的项目子目录中执行。' }
    $state = Invoke-ProjectGit status --short -- agent_mem.md
    if ($state -and $state -ne '?? agent_mem.md' -and $state -ne 'A  agent_mem.md') {
        throw 'agent_mem.md 有未提交的修改，请先核对，脚本未覆盖文件。'
    }
    $original = [IO.File]::ReadAllBytes($memory)
    $lines = @($utf8.GetString($original) -split '\r?\n' | Where-Object { $_.Trim() })
    if (!$lines.Count -or $lines[0] -notmatch '^# 0-(\d+)：“(.*)”$') {
        throw 'agent_mem.md 的摘要格式错误。'
    }
    $base = [long]$Matches[1]
    $summary = $Matches[2]
    $count = $lines.Count - 1
    for ($i = 0; $i -lt $count; $i++) {
        $id = $base + $i
        if ($lines[$i+1] -notmatch ('^## id：{0}，res：“.+”$' -f $id)) {
            throw "明细格式或编号错误，预期 id 为 $id。"
        }
    }
    $next = $base + $count
    if ($env:agentMode -eq 'start') {
        Show-Context
        $changes = Invoke-ProjectGit -c core.quotepath=false status --short --untracked-files=all -- .
        if ($changes) {
            Write-Host '[已有改动] 提交会包含本项目全部改动。请核对下列文件，若有无关改动，暂停提交并告知用户。'
            $changes | ForEach-Object { Write-Host $_ }
        } else {
            Write-Host '[项目] 工作区干净。'
        }
        if ($count -ge $threshold) { Show-Reminder }
        exit 0
    }
    if ($compress) {
        if ($count -lt $threshold) { throw "明细未达到 $threshold 条，无需压缩。" }
        if ([Globalization.StringInfo]::new($text).LengthInTextElements -gt 400) {
            throw '累计摘要超过 400 字，请精简后重试。'
        }
        $through = $next - $keepRecent
        $recent = @($lines | Select-Object -Last $keepRecent)
        $content = (@(('# 0-{0}：“{1}”' -f $through, $text)) + $recent) -join "`n"
        $message = "累计压缩至 0-$through，保留最新 $keepRecent 条完整记录"
        $scope = 'agent_mem.md'
    } else {
        if ($count -ge $threshold) { Show-Context; Show-Reminder; throw '请先完成压缩，再提交项目改动。' }
        if (!(Invoke-ProjectGit status --porcelain --untracked-files=all -- . ':(exclude)agent_mem.md')) {
            Write-Host '[完成] 项目没有改动，未创建提交或明细。'
            exit 0
        }
        $content = ($lines + ('## id：{0}，res：“{1}”' -f $next, $text)) -join "`n"
        $message = $text
        $scope = '.'
    }

    # Stage the original memory first. --only reads the updated working copy.
    Invoke-ProjectGit add -A -- $scope
    try {
        [IO.File]::WriteAllText($memory, "$content`n", $utf8)
        Invoke-ProjectGit commit --only -m $message -- $scope
    } catch {
        [IO.File]::WriteAllBytes($memory, $original)
        throw
    }
    Write-Host '[成功] 已提交到本地仓库。'
    git log -1 --oneline
    if (!$compress -and $count + 1 -ge $threshold) {
        $lines = $content -split "`n"
        $count += 1
        Show-Context
        Show-Reminder
    }
} catch {
    Write-Host "[失败] $_"
    exit 1
}
