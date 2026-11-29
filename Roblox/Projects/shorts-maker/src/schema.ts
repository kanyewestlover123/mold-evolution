import { z } from "zod";

// One subtitle line. Times are seconds from the start of the short.
// Wrap words in *stars* to colour them yellow.
export const lineSchema = z.object({
  text: z.string(),
  start: z.number().min(0),
  end: z.number().min(0),
  hook: z.boolean().optional(), // the big first line
});

export const shortSchema = z.object({
  title: z.string(), // the post title (player voice), not shown in the video
  clip: z.string(), // file name inside public/clips
  clipWidth: z.number().min(1),
  clipHeight: z.number().min(1),
  trimStart: z.number().min(0), // seconds to skip at the start of the clip
  seconds: z.number().min(1), // how long the short is
  layout: z.enum(["fill", "fit"]), // fill = crop to full screen, fit = whole clip on a blurred copy
  focusX: z.number().min(0).max(1), // fill only: 0 = left edge, 0.5 = middle, 1 = right edge
  captionY: z.number().min(0).max(1920), // middle of the subtitles (px from the top; keep 400 to 1400)
  tag: z.string(), // name tag in the corner
  endSeconds: z.number().min(0), // how long the end card shows
  endQuestion: z.string(),
  endLine: z.string(),
  lines: z.array(lineSchema),
});

export type ShortProps = z.infer<typeof shortSchema>;
export type Line = z.infer<typeof lineSchema>;
