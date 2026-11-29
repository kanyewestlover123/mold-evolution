// Writes a subtitle file (.srt) for every short in the shorts folder, into out/.
// Upload it to YouTube with the video so the subtitles are also searchable text.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";

const stamp = (s) => {
  const ms = Math.round(s * 1000);
  const p = (n, w = 2) => String(n).padStart(w, "0");
  return `${p(Math.floor(ms / 3600000))}:${p(Math.floor(ms / 60000) % 60)}:${p(Math.floor(ms / 1000) % 60)},${p(ms % 1000, 3)}`;
};
const clean = (t) => t.replaceAll("*", "").replaceAll("\n", " ").trim();

mkdirSync("out", { recursive: true });
for (const file of readdirSync("shorts").filter((f) => f.endsWith(".json"))) {
  const short = JSON.parse(readFileSync(join("shorts", file), "utf8"));
  const cues = short.lines.map((l) => ({ start: l.start, end: l.end, text: clean(l.text) }));
  if (short.endSeconds > 0) {
    cues.push({
      start: short.seconds - short.endSeconds,
      end: short.seconds,
      text: `${clean(short.endQuestion)} ${clean(short.endLine)}`,
    });
  }
  const srt = cues
    .map((c, i) => `${i + 1}\n${stamp(c.start)} --> ${stamp(c.end)}\n${c.text}\n`)
    .join("\n");
  const name = basename(file, ".json");
  writeFileSync(join("out", `${name}.srt`), srt, "utf8");
  console.log(`out/${name}.srt`);
}
