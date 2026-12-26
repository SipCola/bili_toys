param([string]$Project, [string]$Action)

$ErrorActionPreference = 'Stop'
$engine = Join-Path $PSScriptRoot 'Godot.exe'
$root = (Resolve-Path -LiteralPath $Project).Path

function Show-Help {
    Write-Host @'
在项目目录执行 .\agent_godot.cmd <命令>
  check   导入资源，检查 GDScript、场景和资源文件
  test    执行 check 后无窗口运行主场景 60 帧，检查启动错误
  run     打开游戏窗口
  editor  用公共 Godot 编辑器打开本项目
  help    查看命令
修改游戏后执行 test。若失败，请根据错误位置修复并重试。画面和交互需用 run 验证。
复制项目后，按需更改 project.godot 的 config/name，以免多个项目共用存档。
'@
}

function Invoke-Headless([string]$Step, [string]$Options) {
    Write-Host "[Godot] $Step"
    $proc = New-Object System.Diagnostics.Process
    $info = $proc.StartInfo
    $info.FileName = $engine
    $info.WorkingDirectory = $root
    $info.Arguments = "--headless --no-header --path . --log-file .godot/agent.log $Options"
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    try {
        [void]$proc.Start()
        $stdout = $proc.StandardOutput.ReadToEndAsync()
        $stderr = $proc.StandardError.ReadToEndAsync()
        if (!$proc.WaitForExit(120000)) {
            $proc.Kill()
            throw "$Step 超时，请检查资源导入或启动逻辑。"
        }
        $output = $stdout.Result + "`n" + $stderr.Result
        # The Windows sandbox can deny access to the certificate store even for offline tests.
        $certError = '(?m)^ERROR: Failed to read the root certificate store\.\r?\n(?: +at: get_system_ca_certificates [^\n]*\n)?'
        if ($output -match $certError) {
            if (!$script:reportedCertError) {
                Write-Host '[环境警告] Godot 无法读取系统根证书，仅验证离线运行。'
                $script:reportedCertError = $true
            }
            $output = $output -replace $certError, ''
        }
        if ($output.Trim()) { Write-Host $output.Trim() }
        # Godot can report script errors even with a zero exit code.
        if ($proc.ExitCode -ne 0 -or $output -match '(?m)^\s*(?:SCRIPT |USER |SHADER )?ERROR:') {
            throw "$Step 失败，请检查上方日志。"
        }
    } finally {
        $proc.Dispose()
    }
}

try {
    if (!$Action -or $Action -eq 'help') { Show-Help; exit 0 }
    if ($Action -notin 'run', 'editor', 'check', 'test') { Show-Help; throw "未知命令 $Action" }
    if (!(Test-Path -LiteralPath $engine)) {
        throw '未找到公共引擎。请在项目目录执行 powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File ..\godot\install.ps1'
    }
    if (!(Test-Path -LiteralPath (Join-Path $root 'project.godot'))) { throw "未找到 $root\project.godot" }
    if ($Action -ne 'editor') {
        [void][IO.Directory]::CreateDirectory((Join-Path $root '.godot'))
        Invoke-Headless '导入资源' '--import --quiet'
    }
    if ($Action -in 'run', 'editor') {
        $options = if ($Action -eq 'editor') { '--editor --path .' } else { '--path .' }
        $window = Start-Process -FilePath $engine -WorkingDirectory $root -ArgumentList $options -PassThru
        Write-Host "[启动] $Action  进程 $($window.Id)  项目 $root"
        exit 0
    }
    Invoke-Headless '检查脚本和资源' "--script `"$PSScriptRoot\check.gd`""
    if ($Action -eq 'test') {
        Invoke-Headless '无窗口启动主场景' '--fixed-fps 60 --quit-after 60'
    }
    Write-Host "[通过] $Action  项目 $root"
} catch {
    Write-Host "[失败] $_"
    exit 1
}
