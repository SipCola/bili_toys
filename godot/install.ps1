param([string]$Archive)

$ErrorActionPreference = 'Stop'
$release = 'Godot_v4.8-stable_win64'
$sha256 = 'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'
$url = "https://github.com/godotengine/godot/releases/download/4.8-stable/$release.exe.zip"
$download = !$Archive
if ($download) { $Archive = [IO.Path]::GetTempFileName() }
try {
    if ($download) {
        Write-Host '[Godot] 正在下载 Windows x64 标准版 4.8...'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $Archive
    }
    if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ne $sha256) {
        throw 'Godot 压缩包 SHA-256 与官方发布值不符，未安装。'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
    try {
        foreach ($suffix in '.exe', '_console.exe') {
            $entry = $zip.GetEntry("$release$suffix")
            $target = Join-Path $PSScriptRoot "Godot$suffix"
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
        }
    } finally {
        $zip.Dispose()
    }
    Write-Host '[成功] Godot 4.8 标准版已校验并解压。'
} finally {
    if ($download) { Remove-Item -LiteralPath $Archive }
}
