# Writes windows\app\third-party\THIRD-PARTY-NOTICES.txt for a package run (SPEC section 26.2):
# Song2Vid's own lines, then the notice windows\ffmpeg\build.sh wrote beside the FFmpeg it built.
#   windows\release\notices.ps1 -FFmpegNotice <staging>\THIRD-PARTY-NOTICES.txt
# Run before "pnpm package:win". The written file is build output: the tracked copy stays the stub.
param([Parameter(Mandatory = $true)][string]$FFmpegNotice)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$app = Join-Path $repo 'windows\app'
$version = (Get-Content (Join-Path $app 'package.json') -Raw | ConvertFrom-Json).version
$ffmpeg = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $FFmpegNotice).Path)
$head = @"
Third-party notices for Song2Vid $version for Windows

Song2Vid itself is under the MIT License: https://github.com/devin-thomas/song2vid-app/blob/main/LICENSE

The song2vid command is built from Rust crates under the MIT or Apache-2.0 licenses; the list and versions are in windows/tool/Cargo.lock in the source repository.

The app runs on Electron (MIT). Its LICENSE and LICENSES.chromium.html are beside Song2Vid.exe.

FFmpeg and FFprobe (resources\bin\win32-x64\ffmpeg.exe and ffprobe.exe) were built from source by windows/ffmpeg/build.sh in the source repository. Their build notice follows.

========================================================================


"@
$out = Join-Path $app 'third-party\THIRD-PARTY-NOTICES.txt'
[IO.File]::WriteAllText($out, ($head -replace "`r?`n", "`n") + $ffmpeg, [Text.UTF8Encoding]::new($false))
Write-Host "wrote $out ($((Get-Item -LiteralPath $out).Length) bytes)"
