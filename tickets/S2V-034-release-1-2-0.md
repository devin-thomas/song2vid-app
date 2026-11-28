# S2V-034 - Release 1.2.0 and the proofs

Status: open
Blocked by: S2V-033

## Goal

Song2Vid 1.2.0 is public for Mac and Windows and proven by a clean install and fresh agents (SPEC §31, §32).

## Scope

- Mac zip (universal, ad hoc signed) and Windows zip with SHA-256 sums; release notes with the unverified list.
- Merge, tag, publish the release, deploy the site from this repo.
- Release check on the DeskMini under a Windows user that never had Song2Vid, with the foreground sampler; the Mac release check of section 18.
- Windows agent proof on Titan; the separate-agent site proof with the new fact.

## Acceptance Criteria

- The live page's Windows download installs and makes a video on the clean DeskMini user, and the command works from PATH.
- The Mac download passes the section 18 release check at 1.2.0.
- The Windows agent proof reports real values, exit status 1 and `image_not_found` for the failing run; the owner confirms.
- The site proof answers 1.2.0 with both requirements and cites `/`.
- `--update` on a 1.1.0 Mac command reports 1.2.0 available.

## Dependencies

S2V-033.

## Comments

- 2026-11-28 (builder): Released. https://github.com/devin-thomas/song2vid-app/releases/tag/v1.2.0 with `Song2Vid-1.2.0.zip` (universal, ad hoc signed, built on mini3 by `scripts/build-release-zip.sh`) and `Song2Vid-1.2.0-windows-x64.zip`, each with its SHA-256 file and in the notes. `main` at the release, tag `v1.2.0`, site deployed to production from `main`; the live `index.html` and `agent.md` equal `main`, and both `releases/latest/download/` links answer 200.
  - Site checks on mini3: `check-site-ready.py site 1.2.0`, `check-site.sh` and `test-check-site.sh` with the 1.2.0 Mac command pass; the Mac `--skill` equals `site/agent.md`. The bounded page recheck passes 92 of 92 and every screenshot loads in Chromium and WebKit.
  - Windows agent proof on Titan: a new headless Claude Code session (Haiku, API key, clean environment) given only the page's prompt and two file names made a 480p 1:1 HEVC video with NVENC (exit 0; ffprobe: hevc Main, hvc1, 480x480, 137.2 s) and reported exit 1 and `image_not_found` for the missing image. Song2Vid was already installed there, so the session skipped the install steps.
  - Not done: the DeskMini release check under a new Windows user, the Mac section 18 release check at 1.2.0, `--update` from a 1.1.0 command, and the separate-agent site proof.
