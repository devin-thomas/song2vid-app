# Builds Song2Vid-<version>-windows-x64.zip from the packaged app (SPEC section 29).
#   windows\release\make-zip.ps1 -Out <folder>
# The folder must be outside the repo. The whole Windows release, on Titan:
#   1. windows/ffmpeg/build.sh on the Mac with Docker; copy its staging folder here.
#   2. in windows\app: pnpm install; then
#      windows\release\notices.ps1 -FFmpegNotice <staging>\THIRD-PARTY-NOTICES.txt
#   3. cargo build --release in windows\tool
#   4. in windows\app: pnpm build, pnpm icon, node scripts/stage.ts tool win32-x64
#      ..\tool\target\release\song2vid.exe, and stage.ts helper for ffmpeg and ffprobe
#   5. pnpm package:win, then pnpm fuses:check win32-x64
#   6. this script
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
