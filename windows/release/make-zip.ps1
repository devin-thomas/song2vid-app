# Builds Song2Vid-<version>-windows-x64.zip from the packaged app (SPEC section 29).
#   windows\release\make-zip.ps1 -Out <folder>
# Run after "pnpm package:win" in windows\app. The folder must be outside the repo.
param([Parameter(Mandatory = $true)][string]$Out)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$app = Join-Path $repo 'windows\app'
$version = (Get-Content (Join-Path $app 'package.json') -Raw | ConvertFrom-Json).version
$packaged = Join-Path $app 'out\Song2Vid-win32-x64'
if (-not (Test-Path -LiteralPath (Join-Path $packaged 'Song2Vid.exe'))) { throw "No packaged app at $packaged. Run 'pnpm package:win' in windows\app first." }
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$Out = (Resolve-Path -LiteralPath $Out).Path
if ($Out.StartsWith($repo, [StringComparison]::OrdinalIgnoreCase)) { throw 'The output folder must be outside the repo.' }
$name = "Song2Vid-$version-windows-x64"
$stage = Join-Path $Out $name
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage | Out-Null
robocopy $packaged (Join-Path $stage 'Song2Vid') /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
$resources = Join-Path $stage 'Song2Vid\resources'
Copy-Item -LiteralPath (Join-Path $repo 'skills\song2vid\SKILL.md') -Destination (Join-Path $resources 'bin\win32-x64\SKILL.md')
New-Item -ItemType Directory -Path (Join-Path $resources 'setup') | Out-Null
foreach ($file in 'install.ps1', 'uninstall.ps1', 'Uninstall Song2Vid.cmd') {
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot "setup\$file") -Destination (Join-Path $resources "setup\$file")
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Install Song2Vid.cmd') -Destination $stage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'README.txt') -Destination $stage
$zip = Join-Path $Out "$name.zip"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Push-Location -LiteralPath $stage
try {
  & "$env:SystemRoot\System32\tar.exe" -a -c -f $zip 'Install Song2Vid.cmd' 'README.txt' 'Song2Vid'
  if ($LASTEXITCODE) { throw "tar failed ($LASTEXITCODE)" }
} finally { Pop-Location }
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath "$zip.sha256" -Value "$hash  $name.zip" -Encoding ASCII -NoNewline
Write-Host "$zip ($([math]::Round((Get-Item -LiteralPath $zip).Length / 1MB, 1)) MB)"
Write-Host "sha256 $hash"
