# Installs Song2Vid for the current Windows user (SPEC section 29).
# Copies the Song2Vid folder beside "Install Song2Vid.cmd" to %LOCALAPPDATA%\Programs\Song2Vid,
# writes a Start menu shortcut and puts "Uninstall Song2Vid.cmd" in the installed folder.
# No administrator rights. PATH is never changed; the line that adds the command is printed.
#   -Log <file>   also write what was printed to <file>
param([string]$Log)
$ErrorActionPreference = 'Stop'
$lines = [System.Collections.Generic.List[string]]::new()
function Say([string]$text) { Write-Host $text; $lines.Add($text) }
$code = 0
try {
  $source = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
  if (-not (Test-Path -LiteralPath (Join-Path $source 'Song2Vid.exe'))) {
    throw 'Song2Vid.exe is not beside this installer. Unzip the whole download, then run Install Song2Vid.cmd again.'
  }
  $target = Join-Path $env:LOCALAPPDATA 'Programs\Song2Vid'
  if ($source.TrimEnd('\') -ieq $target.TrimEnd('\')) { throw 'This copy is already the installed one.' }
  $running = @(Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith("$target\", [StringComparison]::OrdinalIgnoreCase) })
  if ($running.Count -gt 0) { throw 'Song2Vid is running. Close it, then run Install Song2Vid.cmd again.' }

  New-Item -ItemType Directory -Force -Path $target | Out-Null
  robocopy $source $target /MIR /NFL /NDL /NJH /NJS /NP /R:2 /W:1 | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "Copying the app failed (robocopy exit code $LASTEXITCODE)." }
  Copy-Item -LiteralPath (Join-Path $target 'resources\setup\Uninstall Song2Vid.cmd') -Destination (Join-Path $target 'Uninstall Song2Vid.cmd') -Force

  $exe = Join-Path $target 'Song2Vid.exe'
  $shortcutPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'Song2Vid.lnk'
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($shortcutPath)
  $shortcut.TargetPath = $exe
  $shortcut.WorkingDirectory = $target
  $shortcut.IconLocation = "$exe,0"
  $shortcut.Description = 'Turn one song and one image into an MP4 video'
  $shortcut.Save()

  $bin = Join-Path $target 'resources\bin\win32-x64'
  foreach ($name in 'song2vid.exe', 'ffmpeg.exe', 'ffprobe.exe', 'SKILL.md') {
    if (-not (Test-Path -LiteralPath (Join-Path $bin $name))) { throw "The installed copy is missing $name. Unzip the download again and rerun the installer." }
  }

  Say "Song2Vid is installed in $target."
  Say 'Open it from the Start menu: Song2Vid.'
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($userPath -split ';') -contains $bin) {
    Say "The song2vid command is on your PATH: $bin\song2vid.exe"
  } else {
    Say ''
    Say 'To use the song2vid command, run this line once in PowerShell, then open a new terminal:'
    Say ('[Environment]::SetEnvironmentVariable(''Path'', [Environment]::GetEnvironmentVariable(''Path'',''User'') + ";$env:LOCALAPPDATA\Programs\Song2Vid\resources\bin\win32-x64", ''User'')')
  }
} catch {
  $code = 1
  Say "Song2Vid was not installed: $($_.Exception.Message)"
}
if ($Log) { $lines | Set-Content -LiteralPath $Log -Encoding UTF8 }
exit $code
