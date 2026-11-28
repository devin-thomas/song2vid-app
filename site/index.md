# Song2Vid

Turn one song and one image into a video. Drop them in, click once, and get an MP4.

[Download for Mac](https://github.com/devin-thomas/song2vid-app/releases/latest/download/Song2Vid-1.2.0.zip)

Requires macOS 14 or later

[Download for Windows](https://github.com/devin-thomas/song2vid-app/releases/latest/download/Song2Vid-1.2.0-windows-x64.zip)

Requires Windows 10 or 11, 64-bit

Free · Version 1.2.0

## Screenshots

Song2Vid 1.2.0 on a Mac.

[ ](https://song2vid.pages.dev/screenshots/mac12-main-16x9-fit-light.webp) Choose a song and an image, pick a frame shape, resolution and codec, and the preview shows the video's frame.

[ ](https://song2vid.pages.dev/screenshots/mac12-9x16-fit-light.webp) 9:16 for vertical video, with the whole image kept. [ ](https://song2vid.pages.dev/screenshots/mac12-codec-hevc-light.webp) HEVC makes smaller files on computers that can make it. [ ](https://song2vid.pages.dev/screenshots/mac12-video-saved-hevc-light.webp) Make Video saves an MP4 and offers to show it in Finder.

### The song2vid command

[](https://song2vid.pages.dev/screenshots/command-make-hevc.webp) Make a video from the terminal with `song2vid make`. See the [command docs](https://song2vid.pages.dev/docs/). [](https://song2vid.pages.dev/screenshots/command-frame-hevc.webp) A frame from the video it made.

### Song2Vid for Windows

The same app on Windows 10 or 11, 64-bit.

[ ](https://song2vid.pages.dev/screenshots/win-main-16x9-fit-light.webp) The same choices as on a Mac. [ ](https://song2vid.pages.dev/screenshots/win-9x16-fit-light.webp) 9:16 for vertical video. [ ](https://song2vid.pages.dev/screenshots/win-codec-hevc-light.webp) HEVC on computers that can make it. [ ](https://song2vid.pages.dev/screenshots/win-video-saved-light.webp) Saved, with Show in File Explorer.

[](https://song2vid.pages.dev/screenshots/command-make-win.webp) The same command on Windows uses the NVIDIA encoder when the PC has one. [](https://song2vid.pages.dev/screenshots/command-frame-win.webp) A frame from the video it made.

## Or ask your agent to do it

`Use Song2Vid to make a video from my song and image. Instructions: https://song2vid.pages.dev/agent.md`

## The Song2Vid skill

The skill teaches an agent to make a video with Song2Vid, by the command or by the app's window, on a Mac or on Windows. It is the same text as the Agent Guide the prompt above points to, and the installed command prints it with `song2vid --skill`.

[Download SKILL.md](https://song2vid.pages.dev/agent.md)

### Install it for your agent

Claude Code reads skills from `~/.claude/skills/song2vid/SKILL.md`, and Codex from `~/.codex/skills/song2vid/SKILL.md`. Save the file there, or let the installed command write it.

On a Mac, in Terminal:

```
mkdir -p ~/.claude/skills/song2vid && song2vid --skill > ~/.claude/skills/song2vid/SKILL.md
```

On Windows, in PowerShell:

```
New-Item -ItemType Directory -Force "$HOME\.claude\skills\song2vid" | Out-Null; cmd /c 'song2vid --skill > "%USERPROFILE%\.claude\skills\song2vid\SKILL.md"'
```

## How to get started

### On a Mac

1. Unzip the download and move Song2Vid to your Applications folder.
2. Open it. If macOS blocks it, go to System Settings → Privacy & Security and click **Open Anyway**.
3. Choose a song and an image, then click **Make Video**.

### On Windows

1. Unzip the download and run **Install Song2Vid.cmd**. It installs Song2Vid for your account, adds it to the Start menu and needs no administrator rights.
2. If Windows says it protected your PC, click **More info**, then **Run anyway**.
3. Open Song2Vid from the Start menu, choose a song and an image, then click **Make Video**.

Song2Vid makes H.264 videos, and HEVC videos on computers that can make them.

---

This is the Markdown copy of https://song2vid.pages.dev/. Updated 2026-11-28.
