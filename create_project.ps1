param([string]$Name)

$ErrorActionPreference = 'Stop'
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$template = Join-Path $PSScriptRoot 'template'

try {
    if (!$Name) { $Name = Read-Host '请输入项目名' }
    $Name = ([string]$Name).Trim()
    if (!$Name -or $Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
        $Name.EndsWith('.') -or $Name -in '.git','.godot' -or
        $Name -match '^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9¹²³]|LPT[1-9¹²³]) *(\.|$)') {
        throw '请输入有效的 Windows 文件夹名，不能使用路径、保留名称或空名称。'
    }
    $Name = 'AGP_' + ($Name -replace '^AGP_', '')
    $target = Join-Path $PSScriptRoot $Name
    if (Test-Path -LiteralPath $target) { throw "已存在同名文件或目录，未覆盖：$target" }

    # Prepare the complete project before making its final directory visible.
    $staging = Join-Path $PSScriptRoot ('.creating-' + [guid]::NewGuid().ToString('N'))
    $work = New-Item -ItemType Directory -Path $staging
    try {
        robocopy.exe $template $staging /E /XD .godot .git /XJ /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
        if ($LASTEXITCODE -ge 8) { throw "复制模板失败，Robocopy 错误码 $LASTEXITCODE。" }

        $config = Join-Path $staging 'project\project.godot'
        $source = [IO.File]::ReadAllText($config, $utf8)
        $field = [regex]::new('(?m)^config/name[ \t]*=[^\r\n]*')
        if ($field.Matches($source).Count -ne 1) { throw '模板中应恰好有一个 config/name 设置。' }
        $updated = $field.Replace($source, { 'config/name="' + $Name + '"' })
        [IO.File]::WriteAllText($config, $updated, $utf8)
        [IO.File]::WriteAllText((Join-Path $staging 'agent_mem.md'), "# 压缩区`n0-0`n`n`n# 实时区`n``````json`n[]`n```````n", $utf8)

        # Directory.Move refuses to replace a project created concurrently.
        if ($work.FullName -ne $staging -or $work.Parent.FullName -ne $PSScriptRoot) {
            throw '临时目录路径异常。'
        }
        [IO.Directory]::Move($staging, $target)
    } finally {
        if ($work.FullName -eq $staging -and $work.Parent.FullName -eq $PSScriptRoot -and
            (Test-Path -LiteralPath $staging)) {
            Remove-Item -LiteralPath $staging -Recurse -Force
        }
    }
    Write-Host "[成功] 已创建项目：$target"
    Write-Host "Godot 项目名已设置为「$Name」，工作记忆已重置。"
} catch {
    Write-Host "[失败] $_"
    exit 1
}
exit 0
