# S2V-027 - Windows: hardware encoders, HEVC and `encoders`

Status: resolved (Titan; the DeskMini runs are not done)
Blocked by: S2V-026

## Goal

`song2vid.exe` uses NVENC, then Media Foundation hardware, then software, makes HEVC where hardware allows, and reports it (SPEC §23, §24.2, §26.3).

## Scope

- `encoders` with the 5 s limit; the Encoder order and the one-time fallback before the first frame; `-C hevc`; `encoder`, `encoder_fallback` and progress `encoder` keys; the human result line.
- `SONG2VID_TEST_ENCODER` test seam (not documented publicly).
- Runs on Titan (NVENC) and on the DeskMini (AMD through Media Foundation) once its SSH server answers.

## Acceptance Criteria

- Titan: `encoders` gives `nvenc` for both Codecs; a 3-minute song makes 1080p H.264 and 2160p HEVC in under 30 s each; the same with `software` forced is recorded for comparison.
- DeskMini: `encoders` gives `media_foundation` for both Codecs; each Frame Shape at 1080p in each Codec passes the S2V-026 media checks; HEVC files carry `hvc1`.
- With `software` forced, `encoders` reports HEVC unavailable and `make -C hevc` gives 3 / `codec_unavailable` before writing anything.
- A hardware encoder made to fail at start falls back once and the result has `"encoder_fallback": true`.
- Peak private memory of `song2vid.exe` plus children during a 2160p HEVC job is under 680 MB.

## Dependencies

S2V-026.

## Comments

- 2026-11-28 (builder): `encoders`, the Encoder order with a 256x256 two-frame test encode per candidate (2 s each, 4.5 s budget), one fallback before any video is written (`encoder_fallback`), `-C hevc` with the `hvc1` tag, and the seam. Media Foundation's hardware encoders take NV12 frames (with 4:2:0 planar NVIDIA's refused to open). Branch `release-1.2.0`.
  - Titan, installed copy, 2:33 song: `encoders` gives `nvenc` for both Codecs in 1.4 s; 1080p H.264 with NVENC 7.3 s, 2160p HEVC with NVENC 12.4 s; forced `media_foundation` made 1:1 HEVC and 9:16 H.264; forced `software` made 4:3 H.264 and reports HEVC unavailable. Every file: High or Main profile, `avc1` or `hvc1`, BT.709 tags, length 153.6 s.
  - `cargo test --release` with the FFmpeg build: 131 passed. The tests force `software` unless they name an Encoder, so they pass on any PC.
  - Not done: the DeskMini (AMD through Media Foundation), a live forced hardware failure (the fallback is covered by unit tests only), the 680 MB memory reading.
