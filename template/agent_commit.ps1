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
function Expand-Records($items) {
    foreach ($item in $items) {
        if ($item.PSObject.Properties['id']) { $item }
        elseif ($item.PSObject.Properties['value']) { Expand-Records $item.value }
        else { throw '无法识别记忆记录，请检查 agent_mem.md。' }
    }
}
function Records {
    if (!(Test-Path -LiteralPath $memory)) {return}
    $body=[IO.File]::ReadAllText($memory,$utf8)
    $fence=([string][char]96)*3
    if ($body -match ('(?s)'+$fence+'json\s*(.*?)\s*'+$fence)) {
        $lastId = 0L
        foreach ($row in (Expand-Records (ConvertFrom-Json -InputObject $Matches[1]))) {
            $lastId++
            if ([string]$row.id -match '^(?:legacy-)?([0-9]+)$') {
                $lastId = [Math]::Max($lastId, [long]$Matches[1])
            }
            [pscustomobject]@{id=$lastId;res=$row.res;commit=$row.commit}
        }
        return
    }
    foreach ($m in [regex]::Matches($body,'(?m)^## id：(\d+)，res：“(.*)”$')) {
        $hash=@(Git log -1 --format=%H --fixed-strings "--grep=$($m.Groups[2].Value)" -- .)
        [pscustomobject]@{id=[long]$m.Groups[1].Value
            commit=if($hash.Count){$hash[0]}else{'unknown'};res=$m.Groups[2].Value}
    }
}
function Save-Memory($entry) {
    $rows=@(Records)
    $shortCommit=$entry.commit.Substring(0,7)
    $saved=$rows | Where-Object {
        $_.commit -eq $entry.commit -or ($_.id -eq $entry.id -and $_.commit -eq $shortCommit)
    } | Select-Object -Last 1
    if ($saved) { $entry.id=$saved.id }
    else { $entry.id=1L + [long]($rows | Select-Object -Last 1).id }
    $rows=@($rows | Where-Object { $_.id -ne $entry.id })
    $rows=@(@($rows+($entry | Select-Object id,res,commit)) | Select-Object -Last 5)
    foreach ($row in $rows) {
        if ($row.commit -match '^[0-9a-f]{8,}$') { $row.commit=$row.commit.Substring(0,7) }
    }
    $json=ConvertTo-Json -InputObject $rows -Depth 8
    $fence=([string][char]96)*3
    $body="# 项目进展`n`n保留最新 5 条。commit 指向业务提交。`n`n"+$fence+"json`n"+$json+"`n"+$fence+"`n"
    if ((Git status --porcelain -- agent_mem.md) -and [IO.File]::ReadAllText($memory,$utf8) -cne $body) {
        throw '记忆文件出现其他未提交修改，恢复前请先协调；未覆盖文件。'
    }
    [IO.File]::WriteAllText($memory,$body,$utf8)
    Git add -- agent_mem.md
    if (Git status --porcelain -- agent_mem.md) {
        Git commit --quiet --only -m "记录进展 $($entry.id)" -- agent_mem.md
    }
    Remove-Item -LiteralPath $pending
    Write-Host "ID=$($entry.id)"
}
try {
    $options=@{};$files=@()
    for($i=0;$i -lt $args.Count;$i++) {
        $key=$args[$i]
        if($key -in '--no-pause','--start','--recover') {$options[$key]=$true;continue}
        if (!$key.StartsWith('--')) { $files=@($args | Select-Object -Skip $i);break }
        if($key -eq '--files') {$files=@($args | Select-Object -Skip ($i+1));break}
        if($key -notin '--message' -or $i+1 -ge $args.Count) {
            throw '用法：agent_commit.cmd --no-pause --message "改动和结果" "文件1" "文件2"；查看用 --start，恢复用 --recover。'
        }
        $i++
        if($options.ContainsKey($key)){throw "重复参数 $key"}
        $options[$key]=$args[$i]
    }
    $prefix=Git rev-parse --show-prefix
    if(!$prefix){throw '请从共享仓库的项目子目录调用。'}
    if($options['--start']) {
        if(Test-Path -LiteralPath $memory){Write-Output ([IO.File]::ReadAllText($memory,$utf8))}
        Git -c core.quotepath=false status --short -- .
        if(Test-Path -LiteralPath $pending){Write-Host '[待恢复] 请执行 --recover'}
        exit 0
    }
    $gitDir=(Resolve-Path -LiteralPath (Git rev-parse --git-common-dir)).ProviderPath
    try{$lock=[IO.File]::Open((Join-Path $gitDir 'bili-agent-commit.lock'),'OpenOrCreate','ReadWrite','None')}
    catch{throw "无法取得仓库提交锁（其他 Agent 占用或路径不可写）：$_"}
    if($options['--recover']) {
        if(!(Test-Path -LiteralPath $pending)){throw '没有待恢复记录。'}
        $entry=[IO.File]::ReadAllText($pending,$utf8) | ConvertFrom-Json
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
    $message=[string]$options['--message']
    if(!$message.Trim() -or $message -match '[\r\n]'){throw '请提供单行改动和实际验证结果。'}
    if(!$files.Count){throw '请在提交说明后列出要提交的文件。'}
    if(Git status --porcelain -- agent_mem.md){throw '记忆有未提交修改，请先协调。'}
    $paths=@()
    foreach($file in $files) {
        $full=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot $file))
        if(!$full.StartsWith($PSScriptRoot+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw "文件超出项目：$file"}
        $rel=$full.Substring($PSScriptRoot.Length+1).Replace('\','/')
        if($rel -match '(^|/)\.git(/|$)' -or $rel -in 'agent_mem.md','.agent_commit.pending.json' -or (Test-Path -LiteralPath $full -PathType Container)){throw "只接受具体业务文件：$file"}
        if(!(Test-Path -LiteralPath $full) -and !(Git --literal-pathspecs ls-files -- $rel)){throw "文件不存在或不是已跟踪删除项：$file"}
        $paths+=$rel
    }
    $paths=@($paths | Select-Object -Unique)
    if(!(Git --literal-pathspecs status --porcelain --untracked-files=all -- @paths)){
        Write-Host '[完成] 指定文件无改动，未提交或追加记忆。';exit 0
    }
    $last = Records | Where-Object { [string]$_.id -match '^[1-9][0-9]*$' } | Select-Object -Last 1
    $entry=[pscustomobject]@{id=([long]$last.id + 1);base=(Git rev-parse HEAD)
        commit='';created=[datetime]::UtcNow.ToString('o');res=$message}
    [IO.File]::WriteAllText($pending,(ConvertTo-Json $entry -Depth 8),$utf8)
    Git --literal-pathspecs add -A -- @paths
    Git --literal-pathspecs commit --quiet --only -m $message -m "Bili-Memory-ID: $($entry.id)" -- @paths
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
