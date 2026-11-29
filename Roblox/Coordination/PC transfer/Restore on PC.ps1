param([string]$DestinationHome = $env:USERPROFILE, [switch]$SkipPluginInstall)
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'Files'
if (!(Test-Path -LiteralPath $source)) { throw 'Extract the entire ZIP first, then run this file from the extracted folder.' }
$vault = Join-Path $DestinationHome 'Desktop/Roblox'
$collab = Join-Path $DestinationHome 'Documents/Codex/Roblox-collaboration'
foreach ($target in @($vault, $collab)) {
    if (Test-Path -LiteralPath $target) { throw "Already exists: $target. Stop here and ask Codex to combine your files safely." }
}
foreach ($folder in @('Desktop','Documents/Codex')) {
    New-Item -ItemType Directory -Path (Join-Path $DestinationHome $folder) -Force | Out-Null
}
Copy-Item -LiteralPath (Join-Path $source 'Desktop/Roblox') -Destination $vault -Recurse -Force
Copy-Item -LiteralPath (Join-Path $source 'Documents/Codex/Roblox-collaboration') -Destination $collab -Recurse -Force
$oldHome = 'C:/Users/OPT'
$newHome = $DestinationHome.Replace('\','/').TrimEnd('/')
$utf8 = New-Object System.Text.UTF8Encoding($false)
# Update only routing files and current instructions; historical logs stay intact.
$routing = @()
foreach ($name in @('Repository','Codex','Claude','Integration')) {
    foreach ($file in @('COLLABORATION.local.json','AGENTS.md','CLAUDE.md')) {
        $p = Join-Path $collab "$name/$file"
        if (Test-Path -LiteralPath $p) { $routing += $p }
    }
}
$routing += Join-Path $vault 'Coordination/Current state.md'
foreach ($p in $routing) {
    $value = [IO.File]::ReadAllText($p)
    $value = $value.Replace('C:\\Users\\OPT', $newHome).Replace('C:\Users\OPT', $newHome).Replace($oldHome, $newHome)
    [IO.File]::WriteAllText($p, $value, $utf8)
}
$git = Get-Command git -ErrorAction SilentlyContinue
if ($git) {
    & $git.Source -C (Join-Path $collab 'Repository') worktree repair (Join-Path $collab 'Codex') (Join-Path $collab 'Claude') (Join-Path $collab 'Integration')
    if ($LASTEXITCODE -ne 0) { throw 'Git folder repair needs attention. Ask Codex to check this copy.' }
} else { Write-Warning 'Install Git, then ask Codex to repair the three collaboration folders before editing game code.' }
$configPath = Join-Path $collab 'Coordinator/config.json'
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
foreach ($prop in $config.PSObject.Properties) {
    if ($prop.Value -is [string]) { $prop.Value = $prop.Value.Replace('C:\Users\OPT', $DestinationHome).Replace($oldHome, $newHome) }
}
$config.workersEnabled = $false
foreach ($name in @('git','node','claude','codex')) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { $config.$name = $cmd.Source } else { $config.$name = '' }
}
[IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 20), $utf8)
$tools = Join-Path $collab 'TransferTools'
New-Item -ItemType Directory -Path $tools -Force | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'Tools/*') -Destination $tools -Recurse -Force
if (!$SkipPluginInstall) {
    $plugins = Join-Path $env:LOCALAPPDATA 'Roblox/Plugins'
    New-Item -ItemType Directory -Path $plugins -Force | Out-Null
    foreach ($p in Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'Studio plugins') -File) {
        $target = Join-Path $plugins $p.Name
        if (Test-Path -LiteralPath $target) { Write-Warning "Kept existing Studio plugin: $($p.Name)" }
        else { Copy-Item -LiteralPath $p.FullName -Destination $target }
    }
    $userPath = [Environment]::GetEnvironmentVariable('Path','User')
    if ($userPath -notlike "*$tools*") { [Environment]::SetEnvironmentVariable('Path', ($userPath.TrimEnd(';') + ';' + $tools), 'User') }
}
Write-Host "Restored vault: $vault"
Write-Host 'Coordinator workers remain disabled. Install/sign in to the apps, then ask Codex to check setup before continuing.'
