$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$utf8=[Text.UTF8Encoding]::new($false,$true)
$memory=Join-Path $PSScriptRoot 'agent_mem.md'
$pending=Join-Path $PSScriptRoot '.agent_commit.pending.json'
$lock=$null
function Git {
    & git.exe @args
    if ($LASTEXITCODE) {throw "git $($args[0]) 失败。"}
}
function Read-Memory {
    $body=[IO.File]::ReadAllText($memory,$utf8)
    if ($body -notmatch '(?s)^# 压缩区\r?\n0-(\d+)\r?\n([^\r\n]*)\r?\n\s*# 实时区\s*```json\s*(\[.*\])\s*```\s*$') {
        throw '记忆格式异常，请检查 agent_mem.md。'
    }
    $through=[long]$Matches[1]
    $summary=$Matches[2]
    $rows=@()
    if ($Matches[3] -notmatch '^\[\s*\]$') {
        $rows=ConvertFrom-Json -InputObject $Matches[3]
        $rows=@($rows)
    }
    $next=$through
    foreach ($row in $rows) {
        $next++
        if ($row.id -ne $next -or !$row.res -or !$row.commit) {throw "记忆记录异常，预期 ID=$next。"}
    }
    if ($rows.Count -gt 30 -or $summary.Length -gt 400 -or ($through -and !$summary.Trim())) {
        throw '记忆条数或摘要异常。'
    }
    [pscustomobject]@{through=$through;summary=$summary;rows=$rows}
}
function Format-Memory($state) {
    $lines=foreach ($row in $state.rows) { ConvertTo-Json -InputObject $row -Compress }
    $json=if ($lines) { "[`n"+($lines -join ",`n")+"`n]" } else { "[]" }
    $fence=([string][char]96)*3
    "# 压缩区`n0-$($state.through)`n$($state.summary)`n`n# 实时区`n"+$fence+"json`n"+$json+"`n"+$fence+"`n"
}
function Write-Memory($state,$title) {
    $body=Format-Memory $state
    $dirty=Git status --porcelain -- agent_mem.md
    $existing=[IO.File]::ReadAllText($memory,$utf8)
    if ($dirty -and $existing -cne $body -and !($dirty.StartsWith('?? ') -and !$state.through -and $state.rows.Count -eq 1 -and $existing -eq $emptyMemory)) {
        throw '记忆文件出现其他未提交修改，未覆盖文件。'
    }
    [IO.File]::WriteAllText($memory,$body,$utf8)
    Git add -- agent_mem.md
    if (Git status --porcelain -- agent_mem.md) {
        Git commit --quiet --only -m $title -- agent_mem.md
    }
}
function Show-Reminder {
    Write-Host '[待压缩] 立即读取 agent_mem.md，将旧摘要和最早 25 条合并为 400 字以内的单行摘要，保留最新 5 条。'
    Write-Host '.\agent_commit.cmd --no-pause --compress "累计摘要"'
}
function Save-Compression($entry) {
    if ($state.rows.Count -eq 30 -and $state.rows[24].id -eq $entry.through) {
        $state.summary=$entry.summary
        $state.through=$state.rows[24].id
        $state.rows=$state.rows[25..29]
    } elseif ($state.rows.Count -ne 5 -or $state.through -ne $entry.through -or $state.summary -cne $entry.summary) {
        throw '待恢复压缩与当前记忆不匹配。'
    }
    Write-Memory $state "累计压缩至 0-$($state.through)，保留最新 5 条"
    Remove-Item -LiteralPath $pending
    Write-Host "[完成] 0-$($state.through)，保留 ID=$($state.rows[0].id) 至 $($state.rows[-1].id)"
}
function Save-Memory($entry) {
    $last=$state.through+$state.rows.Count
    $short=$entry.commit.Substring(0,7)
    if ($entry.id -eq $last+1) {
        $state.rows+= [pscustomobject]@{id=$entry.id;res=$entry.res;commit=$short}
    } elseif ($entry.id -ne $last -or $state.rows[-1].commit -ne $short) {
        throw '待恢复编号或提交不匹配。'
    }
    Write-Memory $state "记录进展 $($entry.id)"
    Remove-Item -LiteralPath $pending
    Write-Host "ID=$($entry.id)"
    if ($state.rows.Count -eq 30) {Show-Reminder}
}
$emptyMemory=Format-Memory ([pscustomobject]@{through=0;summary='';rows=@()})
try {
    $options=@{}
    for($i=0;$i -lt $args.Count;$i++) {
        $key=$args[$i]
        if($key -in '--no-pause','--start','--recover') {$options[$key]=$true;continue}
        if($key -notin '--message','--compress' -or $i+1 -ge $args.Count) {
            throw '用法：agent_commit.cmd --no-pause --message "改动和结果"；压缩用 --compress "累计摘要"，查看用 --start，恢复用 --recover。'
        }
        $i++
        if($options.ContainsKey($key)){throw "重复参数 $key"}
        $options[$key]=$args[$i]
    }
    $prefix=Git rev-parse --show-prefix
    if(!$prefix){throw '请从共享仓库的项目子目录调用。'}
    if (@($options.Keys | Where-Object {$_ -ne '--no-pause'}).Count -ne 1) {throw '请选择一个操作。'}
    if($options['--start']) {
        if(Test-Path -LiteralPath $memory){Write-Output ([IO.File]::ReadAllText($memory,$utf8))}
        Git -c core.quotepath=false status --short -- .
        if(Test-Path -LiteralPath $pending){Write-Host '[待恢复] 请执行 --recover'}
        elseif ((Read-Memory).rows.Count -eq 30) {Show-Reminder}
        exit 0
    }
    $gitDir=(Resolve-Path -LiteralPath (Git rev-parse --git-common-dir)).ProviderPath
    try{$lock=[IO.File]::Open((Join-Path $gitDir 'bili-agent-commit.lock'),'OpenOrCreate','ReadWrite','None')}
    catch{throw "无法取得仓库提交锁（其他 Agent 占用或路径不可写）：$_"}
    $state=Read-Memory
    if($options['--recover']) {
        if(!(Test-Path -LiteralPath $pending)){throw '没有待恢复记录。'}
        $entry=[IO.File]::ReadAllText($pending,$utf8) | ConvertFrom-Json
        if ($entry.summary) {Save-Compression $entry;exit 0}
        $range = if ($entry.base) { "$($entry.base)..HEAD" } else { 'HEAD' }
        $hash=@(Git log -1 --format=%H $range "--grep=^Bili-Memory-ID: $([regex]::Escape([string]$entry.id))$" -- .)
        if(!$hash.Count) {
            Remove-Item -LiteralPath $pending
            Write-Host '[恢复] 未找到业务提交，已清除标记；文件和暂存未修改，请核对后重新提交。'
            exit 0
        }
        if($entry.commit -and $entry.commit -ne $hash[0]){throw '恢复记录与提交不一致，请人工核对。'}
        $entry.commit=$hash[0]
        Save-Memory $entry
        exit 0
    }
    if(Test-Path -LiteralPath $pending){throw '请先执行 --recover，避免重复提交。'}
    $dirty=Git status --porcelain -- agent_mem.md
    if ($dirty -and !($dirty.StartsWith('?? ') -and [IO.File]::ReadAllText($memory,$utf8) -eq $emptyMemory)) {
        throw '记忆有未提交修改，请先协调。'
    }
    if ($options.ContainsKey('--compress')) {
        if ($state.rows.Count -ne 30) {throw '实时区未满 30 条，无需压缩。'}
        $summary=([string]$options['--compress']).Trim()
        if (!$summary -or $summary.Length -gt 400 -or $summary -match '[\r\n]') {throw '请提供 1 至 400 字的单行摘要。'}
        $entry=[pscustomobject]@{summary=$summary;through=$state.rows[24].id}
        [IO.File]::WriteAllText($pending,(ConvertTo-Json $entry),$utf8)
        Save-Compression $entry
        exit 0
    }
    if ($state.rows.Count -eq 30) {Show-Reminder;throw '上次提交尚未完成压缩。'}
    $message=[string]$options['--message']
    if(!$message.Trim() -or $message -match '[\r\n]'){throw '请提供单行改动和实际验证结果。'}
    $paths=@('.', ':(exclude)agent_mem.md', ':(exclude).agent_commit.pending.json')
    if(!(Git status --porcelain --untracked-files=all -- @paths)){
        Write-Host '[完成] 当前项目无改动，未提交或追加记忆。';exit 0
    }
    $entry=[pscustomobject]@{id=($state.through + $state.rows.Count + 1);base=(Git rev-parse HEAD)
        commit='';created=[datetime]::UtcNow.ToString('o');res=$message}
    [IO.File]::WriteAllText($pending,(ConvertTo-Json $entry -Depth 8),$utf8)
    Git add -A -- @paths
    Git commit --quiet --only -m $message -m "Bili-Memory-ID: $($entry.id)" -- @paths
    $entry.commit=Git rev-parse HEAD
    [IO.File]::WriteAllText($pending,(ConvertTo-Json $entry -Depth 8),$utf8)
    Save-Memory $entry
} catch {
    Write-Host "[失败] $_"
    if(Test-Path -LiteralPath $pending){Write-Host '[恢复] 请执行 agent_commit.cmd --no-pause --recover。'}
    exit 1
} finally {
    if($lock){$lock.Dispose()}
}
