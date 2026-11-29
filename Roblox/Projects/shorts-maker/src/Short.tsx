import { Video } from "@remotion/media";
import { loadFont } from "@remotion/google-fonts/Fredoka";
import React from "react";
import {
  AbsoluteFill,
  Easing,
  Freeze,
  interpolate,
  Sequence,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import type { Line, ShortProps } from "./schema";

// The game's own font is Fredoka One, so the subtitles match the in-game text.
const { fontFamily } = loadFont("normal", { weights: ["600", "700"] });

const W = 1080;
const H = 1920;
const SIDE = 80; // keep text this far from the sides
const YELLOW = "#FFE14D";

// Black outline drawn behind the fill, like TikTok and Roblox text.
const outlined = (size: number): React.CSSProperties => ({
  fontFamily,
  fontWeight: 700,
  fontSize: size,
  lineHeight: 1.08,
  color: "#ffffff",
  WebkitTextStroke: `${Math.round(size * 0.16)}px #000000`,
  paintOrder: "stroke fill",
  textShadow: `0 ${Math.round(size * 0.08)}px 0 rgba(0,0,0,0.85)`,
  textAlign: "center",
  textWrap: "balance",
  whiteSpace: "pre-line", // a \n in the text starts a new line
});

// "*2.76X* LUCK" -> 2.76X in yellow
const Words: React.FC<{ text: string }> = ({ text }) => (
  <>
    {text.split(/(\*[^*]+\*)/g).map((part, i) =>
      part.startsWith("*") && part.endsWith("*") ? (
        <span key={i} style={{ color: YELLOW }}>
          {part.slice(1, -1)}
        </span>
      ) : (
        <span key={i}>{part}</span>
      ),
    )}
  </>
);

const Subtitle: React.FC<{ line: Line; top: number }> = ({ line, top }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const size = line.hook ? 112 : 92;
  return (
    <div
      style={{
        // captionY is the middle of the subtitle, so two-line subtitles grow both ways
        position: "absolute",
        top,
        left: SIDE,
        width: W - SIDE * 2,
        translate: "0px -50%",
        display: "flex",
        justifyContent: "center",
      }}
    >
      <div
        style={{
          ...outlined(size),
          scale: interpolate(frame, [0, 0.12 * fps, 0.2 * fps], [0.6, 1.12, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.out(Easing.quad),
          }),
          rotate: line.hook ? "-2deg" : "0deg",
        }}
      >
        <Words text={line.text} />
      </div>
    </div>
  );
};

const NameTag: React.FC<{ text: string }> = ({ text }) => (
  <div
    style={{
      position: "absolute",
      top: 250,
      left: SIDE - 20,
      padding: "10px 26px 14px",
      borderRadius: 22,
      background: "#3CC63C",
      border: "6px solid #1E7A1E",
      boxShadow: "0 8px 0 #1E7A1E",
      ...outlined(44),
      textShadow: "none",
      WebkitTextStroke: "7px #145214",
    }}
  >
    {text}
  </div>
);

const EndCard: React.FC<{ question: string; line: string }> = ({
  question,
  line,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const pop = interpolate(frame, [0, 0.15 * fps, 0.25 * fps], [0.5, 1.1, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  return (
    <AbsoluteFill
      style={{
        background: "rgba(0,0,0,0.5)",
        alignItems: "center",
        justifyContent: "center",
        gap: 60,
        padding: SIDE,
      }}
    >
      <div style={{ ...outlined(96), scale: pop }}>
        <Words text={question} />
      </div>
      <div
        style={{
          scale: pop,
          padding: "26px 44px 34px",
          borderRadius: 34,
          background: "#3CC63C",
          border: "8px solid #1E7A1E",
          boxShadow: "0 12px 0 #1E7A1E",
          ...outlined(70),
          textShadow: "none",
          WebkitTextStroke: "10px #145214",
        }}
      >
        <Words text={line} />
      </div>
    </AbsoluteFill>
  );
};

const Footage: React.FC<ShortProps> = (p) => {
  const { fps } = useVideoConfig();
  const src = staticFile(`clips/${p.clip}`);
  const aspect = p.clipWidth / p.clipHeight;

  if (p.layout === "fill") {
    // Scale the clip to cover the whole phone screen, then slide it to focusX.
    const scale = Math.max(W / p.clipWidth, H / p.clipHeight);
    const vw = p.clipWidth * scale;
    const vh = p.clipHeight * scale;
    return (
      <AbsoluteFill style={{ overflow: "hidden", background: "#7FD35A" }}>
        <Video
          name="Gameplay"
          src={src}
          trimBefore={Math.round(p.trimStart * fps)}
          style={{
            position: "absolute",
            width: vw,
            height: vh,
            left: -(vw - W) * p.focusX,
            top: -(vh - H) / 2,
          }}
        />
      </AbsoluteFill>
    );
  }

  // fit: whole clip in the middle, a blurred zoomed copy fills the rest
  const fh = W / aspect;
  return (
    <AbsoluteFill style={{ overflow: "hidden", background: "#7FD35A" }}>
      <Video
        name="Blurred background"
        src={src}
        muted
        trimBefore={Math.round(p.trimStart * fps)}
        style={{
          position: "absolute",
          height: H * 1.15,
          width: H * 1.15 * aspect,
          left: (W - H * 1.15 * aspect) / 2,
          top: -H * 0.075,
          filter: "blur(40px) brightness(1.05) saturate(1.2)",
        }}
      />
      <Video
        name="Gameplay"
        src={src}
        trimBefore={Math.round(p.trimStart * fps)}
        style={{
          position: "absolute",
          width: W,
          height: fh,
          left: 0,
          top: (H - fh) / 2 + 120,
          borderTop: "8px solid #ffffff",
          borderBottom: "8px solid #ffffff",
        }}
      />
    </AbsoluteFill>
  );
};

export const Short: React.FC<ShortProps> = (p) => {
  const { fps } = useVideoConfig();
  const frame = useCurrentFrame();
  const endFrom = Math.max(0, p.seconds - p.endSeconds);
  const endFromFrame = Math.round(endFrom * fps);
  return (
    <AbsoluteFill style={{ background: "#7FD35A" }}>
      {/* The clip plays until the end card, then holds its last frame under it. */}
      {p.endSeconds > 0 && frame >= endFromFrame ? (
        <Freeze frame={Math.max(0, endFromFrame - 1)}>
          <Footage {...p} />
        </Freeze>
      ) : (
        <Footage {...p} />
      )}
      {/* An empty tag shows nothing: no game name, so people comment "game name?" */}
      {p.tag ? <NameTag text={p.tag} /> : null}
      {p.lines.map((line, i) => (
        <Sequence
          key={i}
          name={`Subtitle: ${line.text}`}
          from={Math.round(line.start * fps)}
          durationInFrames={Math.max(1, Math.round((line.end - line.start) * fps))}
          layout="none"
        >
          <Subtitle line={line} top={p.captionY} />
        </Sequence>
      ))}
      {p.endSeconds > 0 ? (
        <Sequence name="End card" from={Math.round(endFrom * fps)}>
          <EndCard question={p.endQuestion} line={p.endLine} />
        </Sequence>
      ) : null}
    </AbsoluteFill>
  );
};
