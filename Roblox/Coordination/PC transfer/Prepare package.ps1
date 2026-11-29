$ErrorActionPreference = 'Stop'
$homePath = 'C:/Users/OPT'
$vault = Join-Path $homePath 'Desktop/Roblox'
$collab = Join-Path $homePath 'Documents/Codex/Roblox-collaboration'
$stage = Join-Path $homePath 'Desktop/Roblox-PC-Transfer-2026-11-15'
$archive = "$stage.zip"
if ((Test-Path -LiteralPath $stage) -or (Test-Path -LiteralPath $archive)) { throw 'Transfer output already exists; preserve it and choose a new output name.' }
$files = Join-Path $stage 'Files'
New-Item -ItemType Directory -Path (Join-Path $files 'Desktop'),(Join-Path $files 'Documents/Codex'),(Join-Path $stage 'Tools'),(Join-Path $stage 'Studio plugins') -Force | Out-Null
Copy-Item -LiteralPath $vault -Destination (Join-Path $files 'Desktop/Roblox') -Recurse -Force
Copy-Item -LiteralPath $collab -Destination (Join-Path $files 'Documents/Codex/Roblox-collaboration') -Recurse -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Restore on PC.ps1') -Destination $stage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'PC transfer guide.md') -Destination (Join-Path $stage 'READ ME FIRST.md')
foreach ($name in @('rojo','lune')) {
    $exe = (Get-Command $name -ErrorAction Stop).Source
    Copy-Item -LiteralPath $exe -Destination (Join-Path $stage "Tools/$name.exe")
}
foreach ($name in @('Rojo.rbxm','SiegeTools.rbxm')) {
    Copy-Item -LiteralPath (Join-Path $env:LOCALAPPDATA "Roblox/Plugins/$name") -Destination (Join-Path $stage 'Studio plugins')
}
$manifest = foreach ($file in Get-ChildItem -LiteralPath $stage -Recurse -Force -File) {
    [pscustomobject]@{Path=$file.FullName.Substring($stage.Length+1).Replace('\','/');Bytes=$file.Length;SHA256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash}
}
$manifest | Export-Csv -LiteralPath (Join-Path $stage 'Manifest.csv') -NoTypeInformation -Encoding UTF8
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($stage, $archive, [IO.Compression.CompressionLevel]::Optimal, $false)
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
[IO.File]::WriteAllText("$archive.sha256.txt", "$hash  $([IO.Path]::GetFileName($archive))`r`n")
Write-Output "Created $archive"
Write-Output "SHA256 $hash"
Write-Output "Files $(@($manifest).Count)"
