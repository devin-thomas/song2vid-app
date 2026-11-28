//! Which Encoder makes the video (SPEC sections 23, 24.2 and 26.3, ADR-025).
//!
//! The Encoder is chosen by the command, never by the person. On Windows the order is NVIDIA's
//! NVENC, then a hardware encoder through Media Foundation (AMD, Intel, or NVIDIA's own), then
//! Microsoft's software H.264 encoder. HEVC has no software step: Windows' software HEVC needs a
//! paid Store extension.
//!
//! Whether this computer has an Encoder is found out by opening it for a tiny test encode (256 by
//! 256 pixels, 2 frames, written to a pipe and thrown away), with the same arguments the real
//! encode uses. The whole of `song2vid encoders` finishes within 5 seconds; a candidate that takes
//! longer counts as unavailable.

use std::ffi::OsString;
use std::time::{Duration, Instant};

use crate::cancel::CancelToken;
use crate::context::Environment;
use crate::error::CommandError;
use crate::make_options::Codec;
use crate::process::{run_tool, RunLimits, ToolRun, Tools};

/// How many frames make one group of pictures: a key frame about every ten seconds at 30 frames
/// a second (the Mac's `EncodedStill.groupLength`).
pub const GROUP_LENGTH: i64 = 300;

/// How long one test encode may take before its Encoder counts as unavailable.
const PROBE_TIMEOUT: Duration = Duration::from_millis(2000);
/// After this long, no further candidate is tried, so the whole answer stays within 5 seconds.
const PROBE_BUDGET: Duration = Duration::from_millis(4500);

/// The Encoders, in the order they are tried.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Encoder {
    Nvenc,
    MediaFoundation,
    Software,
}

impl Encoder {
    pub const ORDER: [Encoder; 3] = [Encoder::Nvenc, Encoder::MediaFoundation, Encoder::Software];

    /// The value in JSON (SPEC section 24.2).
    pub fn json_name(self) -> &'static str {
        match self {
            Encoder::Nvenc => "nvenc",
            Encoder::MediaFoundation => "media_foundation",
            Encoder::Software => "software",
        }
    }

    /// The name in the text output.
    pub fn title(self) -> &'static str {
        match self {
            Encoder::Nvenc => "NVIDIA encoder",
            Encoder::MediaFoundation => "graphics hardware encoder",
            Encoder::Software => "software encoder",
        }
    }

    /// The word the test seam uses (`SONG2VID_TEST_ENCODER`).
    fn from_seam(word: &str) -> Option<Encoder> {
        Encoder::ORDER
            .into_iter()
            .find(|encoder: &Encoder| -> bool { encoder.json_name() == word })
    }

    /// FFmpeg's arguments for the video stream of the encoded group, or None when this Encoder
    /// can never make the Codec. Every Encoder makes one key frame per group and no B-frames
    /// (every frame after the first only refers back), H.264 in High profile and HEVC in Main.
    pub fn video_arguments(self, codec: Codec) -> Option<Vec<OsString>> {
        let group: String = GROUP_LENGTH.to_string();
        let words: Vec<&str> = match (self, codec) {
            // NVENC: constant quality. The picture is still, so the bits go to that one picture.
            (Encoder::Nvenc, Codec::H264) => vec![
                "-c:v",
                "h264_nvenc",
                "-profile:v",
                "high",
                "-preset",
                "p6",
                "-rc",
                "vbr",
                "-cq",
                NVENC_H264_QUALITY,
                "-b:v",
                "0",
                "-g",
                &group,
                "-bf",
                "0",
            ],
            (Encoder::Nvenc, Codec::Hevc) => vec![
                "-c:v",
                "hevc_nvenc",
                "-profile:v",
                "main",
                "-preset",
                "p6",
                "-rc",
                "vbr",
                "-cq",
                NVENC_HEVC_QUALITY,
                "-b:v",
                "0",
                "-g",
                &group,
                "-bf",
                "0",
            ],
            // Media Foundation's hardware encoders take NV12 frames: with 4:2:0 planar frames
            // NVIDIA's refuses to open ("format negotiation failed").
            (Encoder::MediaFoundation, Codec::H264) => vec![
                "-c:v",
                "h264_mf",
                "-hw_encoding",
                "1",
                "-pix_fmt",
                "nv12",
                // The numeric value of AV_PROFILE_H264_HIGH: h264_mf names no profiles.
                "-profile:v",
                "100",
                "-g",
                &group,
                "-bf",
                "0",
                "-rate_control",
                "quality",
                "-quality",
                MF_QUALITY,
            ],
            (Encoder::MediaFoundation, Codec::Hevc) => vec![
                "-c:v",
                "hevc_mf",
                "-hw_encoding",
                "1",
                "-pix_fmt",
                "nv12",
                "-g",
                &group,
                "-bf",
                "0",
                "-rate_control",
                "quality",
                "-quality",
                MF_QUALITY,
            ],
            // Microsoft's software H.264 encoder through FFmpeg's `h264_mf`.
            (Encoder::Software, Codec::H264) => vec![
                "-c:v",
                "h264_mf",
                "-profile:v",
                "100",
                "-g",
                &group,
                "-bf",
                "0",
                "-rate_control",
                "quality",
                "-quality",
                MF_QUALITY,
            ],
            (Encoder::Software, Codec::Hevc) => return None,
        };
        Some(words.into_iter().map(OsString::from).collect())
    }

    /// The test encode's arguments: 2 black frames at 256 by 256, written as fragmented MP4 to
    /// standard output, through the same video arguments the real encode uses.
    fn probe_arguments(self, codec: Codec) -> Option<Vec<OsString>> {
        let video: Vec<OsString> = self.video_arguments(codec)?;
        let mut arguments: Vec<OsString> = [
            "-hide_banner",
            "-v",
            "error",
            "-nostdin",
            "-filter_complex",
            "color=c=black:s=256x256:r=30,format=yuv420p[v]",
            "-map",
            "[v]",
            "-frames:v",
            "2",
        ]
        .into_iter()
        .map(OsString::from)
        .collect();
        arguments.extend(video);
        arguments.extend(
            [
                "-f",
                "mp4",
                "-movflags",
                "frag_keyframe+empty_moov",
                "pipe:1",
            ]
            .into_iter()
            .map(OsString::from),
        );
        Some(arguments)
    }

    /// True when a test encode with this Encoder and Codec succeeds on this computer.
    fn opens(self, codec: Codec, tools: &Tools) -> bool {
        let Some(arguments) = self.probe_arguments(codec) else {
            return false;
        };
        let limits: RunLimits = RunLimits {
            timeout: PROBE_TIMEOUT,
            max_stdout: 1024 * 1024,
        };
        matches!(
            run_tool(&tools.ffmpeg, &arguments, limits, &CancelToken::new()),
            Ok(ToolRun { exit_code: 0, ref stdout, .. }) if !stdout.is_empty()
        )
    }
}

/// The NVENC constant-quality levels, 0 to 51, lower is better. HEVC holds the same picture at a
/// slightly higher number.
const NVENC_H264_QUALITY: &str = "19";
const NVENC_HEVC_QUALITY: &str = "21";

/// Media Foundation's quality, 0 to 100. 90 gave the same SSIM against the Mac's frame as 100 at
/// a quarter of the size (the Mac asks VideoToolbox for 0.75).
const MF_QUALITY: &str = "90";

/// The Encoders that may be tried for a Codec, in order: the one the test seam forces, or all.
fn candidates(environment: &Environment) -> Vec<Encoder> {
    match environment
        .test_encoder
        .as_deref()
        .and_then(Encoder::from_seam)
    {
        Some(forced) => vec![forced],
        None => Encoder::ORDER.to_vec(),
    }
}

/// The first candidate after `after` (or from the start) that `opens` accepts, trying no new
/// candidate once the budget is spent.
fn first_that_opens(
    candidates: &[Encoder],
    after: Option<Encoder>,
    started: Instant,
    opens: &mut dyn FnMut(Encoder) -> bool,
) -> Option<Encoder> {
    let skip: usize = match after {
        Some(previous) => candidates
            .iter()
            .position(|encoder: &Encoder| -> bool { *encoder == previous })
            .map_or(candidates.len(), |index: usize| -> usize { index + 1 }),
        None => 0,
    };
    for encoder in candidates.iter().skip(skip) {
        if started.elapsed() >= PROBE_BUDGET {
            return None;
        }
        if opens(*encoder) {
            return Some(*encoder);
        }
    }
    None
}

/// The Encoder for a Codec: the one the test seam forces, or the first in the order that opens.
/// A Codec no candidate can make is `codec_unavailable` (SPEC section 24.6), found before any
/// file is written.
pub fn choose(
    codec: Codec,
    environment: &Environment,
    tools: &Tools,
) -> Result<Encoder, CommandError> {
    let mut opens = |encoder: Encoder| -> bool { encoder.opens(codec, tools) };
    first_that_opens(&candidates(environment), None, Instant::now(), &mut opens)
        .ok_or_else(|| -> CommandError { CommandError::codec_unavailable(codec.title()) })
}

/// The Encoder to fall back to once when `failed` could not start encoding (SPEC section 23): the
/// next one in the order that opens. None when the seam forces an Encoder or none is left.
pub fn fallback(
    codec: Codec,
    failed: Encoder,
    environment: &Environment,
    tools: &Tools,
) -> Option<Encoder> {
    let mut opens = |encoder: Encoder| -> bool { encoder.opens(codec, tools) };
    first_that_opens(
        &candidates(environment),
        Some(failed),
        Instant::now(),
        &mut opens,
    )
}

/// What `song2vid encoders` found: the Encoder for each Codec, or None.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Found {
    pub h264: Option<Encoder>,
    pub hevc: Option<Encoder>,
}

/// Finds the Encoder for each Codec within the 5-second budget shared by both.
pub fn find_all(environment: &Environment, tools: &Tools) -> Found {
    let started: Instant = Instant::now();
    let list: Vec<Encoder> = candidates(environment);
    let find = |codec: Codec| -> Option<Encoder> {
        let mut opens = |encoder: Encoder| -> bool { encoder.opens(codec, tools) };
        first_that_opens(&list, None, started, &mut opens)
    };
    let h264: Option<Encoder> = find(Codec::H264);
    let hevc: Option<Encoder> = find(Codec::Hevc);
    Found { h264, hevc }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn environment(forced: Option<&str>) -> Environment {
        Environment {
            test_encoder: forced.map(String::from),
            ..Environment::default()
        }
    }

    fn joined(encoder: Encoder, codec: Codec) -> String {
        encoder
            .video_arguments(codec)
            .unwrap()
            .iter()
            .map(|word: &OsString| -> String { word.to_string_lossy().into_owned() })
            .collect::<Vec<String>>()
            .join(" ")
    }

    #[test]
    fn names_follow_the_contract() {
        assert_eq!(Encoder::Nvenc.json_name(), "nvenc");
        assert_eq!(Encoder::MediaFoundation.json_name(), "media_foundation");
        assert_eq!(Encoder::Software.json_name(), "software");
        assert_eq!(Encoder::Nvenc.title(), "NVIDIA encoder");
        assert_eq!(
            Encoder::MediaFoundation.title(),
            "graphics hardware encoder"
        );
        assert_eq!(Encoder::Software.title(), "software encoder");
    }

    #[test]
    fn every_encoder_has_arguments_except_software_hevc() {
        assert!(joined(Encoder::Nvenc, Codec::H264).starts_with("-c:v h264_nvenc -profile:v high"));
        assert!(joined(Encoder::Nvenc, Codec::Hevc).starts_with("-c:v hevc_nvenc -profile:v main"));
        assert!(joined(Encoder::MediaFoundation, Codec::H264)
            .contains("h264_mf -hw_encoding 1 -pix_fmt nv12"));
        assert!(joined(Encoder::MediaFoundation, Codec::Hevc)
            .contains("hevc_mf -hw_encoding 1 -pix_fmt nv12"));
        assert!(joined(Encoder::Software, Codec::H264)
            .contains("-c:v h264_mf -profile:v 100 -g 300 -bf 0"));
        assert!(Encoder::Software.video_arguments(Codec::Hevc).is_none());
        for encoder in Encoder::ORDER {
            for codec in [Codec::H264, Codec::Hevc] {
                if let Some(words) = encoder.video_arguments(codec) {
                    let text: String = joined(encoder, codec);
                    assert!(text.contains("-g 300") && text.contains("-bf 0"), "{text}");
                    assert!(!words.is_empty());
                }
            }
        }
    }

    #[test]
    fn the_first_that_opens_is_chosen_in_order() {
        let mut tried: Vec<Encoder> = Vec::new();
        let mut opens = |encoder: Encoder| -> bool {
            tried.push(encoder);
            encoder != Encoder::Nvenc
        };
        let chosen = first_that_opens(&Encoder::ORDER, None, Instant::now(), &mut opens);
        assert_eq!(chosen, Some(Encoder::MediaFoundation));
        assert_eq!(tried, vec![Encoder::Nvenc, Encoder::MediaFoundation]);
    }

    #[test]
    fn a_fallback_starts_after_the_failed_encoder() {
        let mut opens = |_encoder: Encoder| -> bool { true };
        assert_eq!(
            first_that_opens(
                &Encoder::ORDER,
                Some(Encoder::Nvenc),
                Instant::now(),
                &mut opens
            ),
            Some(Encoder::MediaFoundation)
        );
        assert_eq!(
            first_that_opens(
                &Encoder::ORDER,
                Some(Encoder::Software),
                Instant::now(),
                &mut opens
            ),
            None
        );
        // A forced Encoder has nothing after it.
        assert_eq!(
            first_that_opens(
                &[Encoder::Nvenc],
                Some(Encoder::Nvenc),
                Instant::now(),
                &mut opens
            ),
            None
        );
    }

    #[test]
    fn nothing_new_is_tried_once_the_budget_is_spent() {
        let long_ago: Instant = Instant::now() - PROBE_BUDGET - Duration::from_millis(1);
        let mut opens = |_encoder: Encoder| -> bool { panic!("tried after the budget") };
        assert_eq!(
            first_that_opens(&Encoder::ORDER, None, long_ago, &mut opens),
            None
        );
    }

    #[test]
    fn the_seam_forces_one_encoder_and_unknown_words_force_nothing() {
        assert_eq!(
            candidates(&environment(Some("software"))),
            vec![Encoder::Software]
        );
        assert_eq!(
            candidates(&environment(Some("nvenc"))),
            vec![Encoder::Nvenc]
        );
        assert_eq!(
            candidates(&environment(Some("quantum"))),
            Encoder::ORDER.to_vec()
        );
        assert_eq!(candidates(&environment(None)), Encoder::ORDER.to_vec());
    }

    #[test]
    fn hevc_has_no_software_step() {
        assert!(Encoder::Software.probe_arguments(Codec::Hevc).is_none());
    }
}
