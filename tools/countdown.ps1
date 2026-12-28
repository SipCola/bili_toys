param([ValidateRange(1, 60)][int]$Seconds = 3)

for ($remaining = $Seconds; $remaining -ge 1; $remaining--) {
    Write-Host "一切正常还有${remaining}秒自动退出"
    Start-Sleep -Seconds 1
}
