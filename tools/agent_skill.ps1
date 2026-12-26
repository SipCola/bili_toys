param([string]$Action, [string]$Name)

$ErrorActionPreference = 'Stop'
$skills = Join-Path (Split-Path -Parent $PSScriptRoot) 'skills'
try {
    if ($args.Count) { throw 'Usage: agent_skill.cmd list | get <skill-name>' }
    switch ($Action) {
        'list' {
            foreach ($folder in Get-ChildItem -LiteralPath $skills -Directory | Sort-Object Name) {
                $file = Join-Path $folder.FullName 'SKILL.md'
                if (!(Test-Path -LiteralPath $file -PathType Leaf)) { continue }
                $body = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8)
                $description = [regex]::Match($body, '(?m)^description:\s*(.+)$').Groups[1].Value.Trim()
                Write-Output ($folder.Name + ' | ' + $description)
            }
        }
        'get' {
            if ($Name -notmatch '^[a-z0-9][a-z0-9-]{0,63}$') { throw 'Invalid skill name. Run agent_skill.cmd list.' }
            $folder = Join-Path $skills $Name
            $file = Join-Path $folder 'SKILL.md'
            if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Skill not found: $Name" }
            Write-Output "Skill: $Name"
            Write-Output "Source: $file"
            Write-Output "Resolve relative resource links against: $folder"
            Write-Output 'For another shared skill, use agent_skill.cmd get <skill-name>.'
            Write-Output ''
            Write-Output ([IO.File]::ReadAllText($file, [Text.Encoding]::UTF8))
        }
        default { throw 'Usage: agent_skill.cmd list | get <skill-name>' }
    }
} catch {
    Write-Output "ERROR: $_"
    exit 1
}
