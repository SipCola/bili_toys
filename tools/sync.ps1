$ErrorActionPreference = 'Continue'

function Write-Failure([string]$Message) {
    [Console]::Error.WriteLine($Message)
}

try {
    Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot) -ErrorAction Stop

    Write-Host "[仓库] $((Get-Location).Path)"
    Write-Host '[1/2] 正在拉取远程更新...'
    & git pull
    if ($LASTEXITCODE -ne 0) {
        Write-Failure '[失败] 拉取失败，未执行推送。请查看上方错误。'
        exit 1
    }

    Write-Host '[2/2] 拉取成功，正在推送本地提交...'
    $pending = (& git rev-list --count '@{upstream}..HEAD' 2>$null | Out-String).Trim()
    $pendingCode = $LASTEXITCODE
    if ($pendingCode -eq 0 -and $pending -match '^\d+$') {
        Write-Host "[进度] 待推送的提交数：$pending"
        if ($pending -ne '0') {
            Write-Host '[提示] 百分比表示当前步骤的进度，请等候最终的同步结果。'
        }
    }

    & git push --progress
    if ($LASTEXITCODE -ne 0) {
        Write-Failure '[失败] 拉取成功，但推送失败。请查看上方错误。'
        exit 1
    }

    Write-Host '[成功] 推送完成，仓库已同步。'
    exit 0
} catch {
    Write-Failure "[失败] $($_.Exception.Message)"
    exit 1
}
