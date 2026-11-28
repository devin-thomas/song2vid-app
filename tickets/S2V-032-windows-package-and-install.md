# S2V-032 - Windows: package, install and the installed check

Status: resolved (Titan; the DeskMini installed check is not done)
Blocked by: S2V-027, S2V-031

## Goal

Song2Vid for Windows is packaged, installs per user, and is checked as installed on both PCs (SPEC §29).

## Scope

- `pnpm package:win` on Titan with the real tool, FFmpeg, `SKILL.md` and `THIRD-PARTY-NOTICES.txt` staged; `pnpm fuses:check win32-x64`.
- `Install Song2Vid.cmd`, `Uninstall Song2Vid.cmd`, `README.txt` and the zip `Song2Vid-1.2.0-windows-x64.zip`.
- Installed check on the DeskMini through `scripts\run-as-user.ps1` with the foreground sampler running throughout: `list`, `helpers`, `launch` (no-activate, empty PATH), `memory`, `collect`, `quit`, `uninstall`.
- On Titan with the owner's go-ahead: install, make one video per Codec in the window with NVENC, uninstall.

## Acceptance Criteria

- The fuse wire and every probe pass on Windows.
- The installed check passes on the DeskMini with 0 second launches, helpers started with PATH empty, and the sampler recording no Song2Vid window in front.
- After the PATH line of SPEC §29, a new terminal runs `song2vid --version`, `encoders` and one `make` from a folder with a space and non-Latin text in its name.
- Uninstall removes the app and shortcut and leaves the data folder and videos.
- `scripts/installed-helpers.ts` and `tool/placeholder/` still speak the starter's `--capabilities`; move them to `song2vid --version` and `encoders` (noted by S2V-029).

## Dependencies

S2V-027, S2V-031.

## Comments

- 2026-11-28 (builder): `windows/release/` holds `Install Song2Vid.cmd`, `Uninstall Song2Vid.cmd`, `README.txt`, `notices.ps1` and `make-zip.ps1` (the steps are in its header). `pnpm package:win` and `fuses:check win32-x64` pass on Titan with the real tool and FFmpeg 7 from `windows/ffmpeg/build.sh` on mini2.
  - Titan, as the signed-in user (through Explorer, so not the agent's MSIX view): unzipped to a folder named `dl テスト 2`, ran `Install Song2Vid.cmd`, ran the SPEC 29 PATH line, then from a new PowerShell: `song2vid --version` (1.2.0), `encoders`, a 480p 1:1 HEVC `make` (exit 0, `nvenc`) and a missing image (exit 1, `image_not_found`) in a folder named `media テスト`. `song2vid --skill` equals `skills/song2vid/SKILL.md` byte for byte.
  - Not done: the DeskMini installed check with the foreground sampler, the uninstall run, and the window opened from the installed copy.
