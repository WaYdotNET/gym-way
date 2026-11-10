// Writes the muscle maps of assets/muscles from the MuscleMap body diagrams
// (https://github.com/Jsplice/MuscleMap, MIT). Each map shows the front and
// the back of the body side by side:
// - muscle_body.svg and muscle_body_female.svg: the grey body, every muscle
//   in the neutral fill.
// - muscle_<key>.svg and muscle_<key>_female.svg: only the muscles of one
//   catalog muscle group, in the color of its badge, on a transparent
//   background. The app draws them on top of the body.
// All the files have the same viewBox and transforms, so the layers align.
//
// Usage:
//   git clone --depth 1 https://github.com/Jsplice/MuscleMap /tmp/MuscleMap
//   bun tool/render_muscle_maps.ts /tmp/MuscleMap
//
// Needs bun.

import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

type MusclePath = { group: string; side: "LEFT" | "CENTER"; d: string };
type OutlinePath = { side: "LEFT" | "CENTER"; d: string };
type BodyDiagram = {
  centerX: number;
  outline: OutlinePath[];
  muscles: MusclePath[];
};

/** MuscleMap groups of each free-exercise-db muscle key. */
const GROUPS: Record<string, string[]> = {
  abdominals: ["CORE", "OBLIQUES"],
  abductors: ["ABDUCTORS"],
  adductors: ["ADDUCTORS"],
  biceps: ["BICEPS"],
  calves: ["CALVES"],
  chest: ["CHEST"],
  forearms: ["FOREARMS"],
  glutes: ["GLUTES"],
  hamstrings: ["HAMSTRINGS"],
  lats: ["LATS"],
  lower_back: ["BACK_LOWER"],
  middle_back: ["RHOMBOIDS"],
  // MuscleMap has no neck surface. The trapezius of the front view covers
  // the sides of the neck, so the neck uses it there and nothing on the back.
  neck: ["TRAPEZIUS@FRONT"],
  quadriceps: ["QUADS"],
  shoulders: ["SHOULDERS_FRONT", "SHOULDERS_SIDE", "SHOULDERS_REAR"],
  traps: ["TRAPEZIUS"],
  triceps: ["TRICEPS"],
};

/** Same values as `MuscleColors.muscleColorMap` in lib/theme/muscle_colors.dart. */
const COLORS: Record<string, string> = {
  abdominals: "#FF5722",
  abductors: "#FFB300",
  adductors: "#9E9D24",
  biceps: "#9C27B0",
  calves: "#607D8B",
  chest: "#2196F3",
  forearms: "#795548",
  glutes: "#E91E63",
  hamstrings: "#8BC34A",
  lats: "#00BCD4",
  lower_back: "#F44336",
  middle_back: "#009688",
  neck: "#880E4F",
  quadriceps: "#4CAF50",
  shoulders: "#FF9800",
  traps: "#3F51B5",
  triceps: "#673AB7",
};

const BODY_FILL = "#ECEFF1";
const BODY_STROKE = "#90A4AE";
const MUSCLE_FILL = "#CFD8DC";
const MUSCLE_STROKE = "#B0BEC5";

/** Part of the 1024×1536 diagram that holds the body, with a small margin. */
const CROP = { x: 160, y: 20, width: 704, height: 1470 };
const SIZE = 1024;
const GAP = 24;

type View = "FRONT" | "BACK";

function isHighlighted(group: string, view: View, wanted: string[]): boolean {
  return wanted.some((entry) => {
    const [name, onlyView] = entry.split("@");
    return name === group && (onlyView === undefined || onlyView === view);
  });
}

/**
 * Coordinates rounded to whole units of the 1024×1536 diagram. The map is
 * shown at about a third of that size, so the rounding does not show, and
 * the file gets much smaller.
 */
function rounded(d: string): string {
  return d.replace(/-?\d*\.\d+/g, (n) => String(Math.round(Number(n))));
}

/**
 * The path, plus a `<use>` that mirrors a LEFT-side path across the body
 * axis, so the path data is in the file once.
 */
function mirrored(path: { d: string; side: string }, id: string, centerX: number, style: string): string {
  const left = `<path id="${id}" d="${rounded(path.d)}" ${style}/>`;
  if (path.side !== "LEFT") return left;
  return `${left}<use href="#${id}" transform="matrix(-1 0 0 1 ${2 * centerX} 0)"/>`;
}

/** The body outline plus every muscle in the neutral fill. */
function bodyFigure(diagram: BodyDiagram, view: View): string {
  const prefix = view === "FRONT" ? "f" : "b";
  const body = `fill="${BODY_FILL}" stroke="${BODY_STROKE}" stroke-width="3"`;
  const muscle = `fill="${MUSCLE_FILL}" stroke="${MUSCLE_STROKE}" stroke-width="1.5"`;
  const outline = diagram.outline
    .map((p, i) => mirrored(p, `${prefix}o${i}`, diagram.centerX, body))
    .join("");
  const muscles = diagram.muscles
    .map((p, i) => mirrored(p, `${prefix}m${i}`, diagram.centerX, muscle))
    .join("");
  return outline + muscles;
}

/** Only the muscles of [key], in its color. */
function overlayFigure(diagram: BodyDiagram, view: View, key: string): string {
  const prefix = view === "FRONT" ? "f" : "b";
  const color = COLORS[key];
  const style = `fill="${color}" stroke="${color}" stroke-width="2"`;
  return diagram.muscles
    .map((p, i) => ({ p, i }))
    .filter(({ p }) => isHighlighted(p.group, view, GROUPS[key]))
    .map(({ p, i }) => mirrored(p, `${prefix}m${i}`, diagram.centerX, style))
    .join("");
}

function svg(front: string, back: string): string {
  const scale = ((SIZE - 2 * GAP) / CROP.height).toFixed(4);
  const figureWidth = CROP.width * Number(scale);
  const left = Math.round((SIZE - 2 * figureWidth - GAP) / 2);
  const right = Math.round(left + figureWidth + GAP);
  const place = (x: number) =>
    `translate(${x} ${GAP}) scale(${scale}) translate(${-CROP.x} ${-CROP.y})`;
  return [
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${SIZE} ${SIZE}">`,
    `<g transform="${place(left)}">${front}</g>`,
    `<g transform="${place(right)}">${back}</g>`,
    `</svg>`,
  ].join("");
}

function write(path: string, content: string): void {
  writeFileSync(path, content);
  console.log(path);
}

async function diagram(repo: string, name: string): Promise<BodyDiagram> {
  // The checkout path is a command-line argument, so the import is dynamic.
  const module = await import(join(repo, "packages/assets/src", `${name}.ts`));
  return Object.values(module)[0] as BodyDiagram;
}

async function main(): Promise<void> {
  const repo = process.argv[2];
  if (!repo) throw new Error("Usage: bun tool/render_muscle_maps.ts <MuscleMap checkout>");
  mkdirSync("assets/muscles", { recursive: true });
  const bodies = [
    { suffix: "", front: "male-front", back: "male-back" },
    { suffix: "_female", front: "female-front", back: "female-back" },
  ];
  for (const body of bodies) {
    const front = await diagram(repo, body.front);
    const back = await diagram(repo, body.back);
    write(
      `assets/muscles/muscle_body${body.suffix}.svg`,
      svg(bodyFigure(front, "FRONT"), bodyFigure(back, "BACK")),
    );
    for (const key of Object.keys(GROUPS)) {
      write(
        `assets/muscles/muscle_${key}${body.suffix}.svg`,
        svg(overlayFigure(front, "FRONT", key), overlayFigure(back, "BACK", key)),
      );
    }
  }
}

await main();
