import { CustomEditor, VERSION, type ExtensionAPI, type ExtensionContext } from "@earendil-works/pi-coding-agent";
import { truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";
import { basename, join } from "node:path";
import { readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";

// --- Pi-logo block spinners ---------------------------------------------
// Pi logo colours (pi.dev): salmon, blue, yellow.
const PI = { s: [240, 144, 130], b: [77, 154, 191], y: [241, 190, 88] } as const;
const TRACK: [number, number, number] = [74, 74, 74];   // dim track
const TERM_BG: [number, number, number] = [0, 0, 0]; // terminal bg (glide spinner edge)
type RGB = readonly [number, number, number];
const fg = (c: RGB, t: string) => `\x1b[38;2;${c[0]};${c[1]};${c[2]}m${t}\x1b[39m`;
const fgbg = (f: RGB, b: RGB, t: string) =>
  `\x1b[38;2;${f[0]};${f[1]};${f[2]};48;2;${b[0]};${b[1]};${b[2]}m${t}\x1b[39;49m`;
const CYCLE: RGB[] = [PI.s, PI.b, PI.y];
const dot = fg(TRACK, "·");

// 1. bounce: one block bounces across a track, changing colour at each wall.
function bounce(): string[] {
  const w = 6, out: string[] = [];
  const path = [...Array(w).keys(), ...[...Array(w - 2).keys()].map((i) => w - 2 - i)];
  for (let pass = 0; pass < 3; pass++)
    for (let i = 0; i < path.length; i++) {
      const col = CYCLE[(pass * 2 + (i >= w ? 1 : 0)) % 3];
      out.push([...Array(w).keys()].map((x) => (x === path[i] ? fg(col, "█") : dot)).join(""));
    }
  return out;
}
// 2. chase: salmon, blue and yellow blocks run in a line around a loop.
function chase(): string[] {
  const w = 7, out: string[] = [];
  for (let i = 0; i < w; i++)
    out.push([...Array(w).keys()].map((x) => {
      const d = (i - x + w) % w;
      return d === 0 ? fg(PI.y, "█") : d === 1 ? fg(PI.b, "█") : d === 2 ? fg(PI.s, "█") : dot;
    }).join(""));
  return out;
}
// 3. stack: blocks slide in from the right and stack up, Tetris-style.
function stack(): string[] {
  const w = 6, slots = 4, out: string[] = [];
  const colours = [PI.s, PI.b, PI.y, PI.s];
  for (let k = 0; k < slots; k++)
    for (let pos = w - 1; pos >= k; pos--)
      out.push([...Array(w).keys()].map((x) =>
        x < k ? fg(colours[x], "█") : x === pos ? fg(colours[k], "█") : dot).join(""));
  const full = [...Array(w).keys()].map((x) => (x < slots ? fg(colours[x], "█") : dot)).join("");
  out.push(full, full, full.replace(/█/g, "▓"), full.replace(/█/g, "░"));
  return out;
}
// 4. logo: the Pi logo (4x4 pixels, two per character) scrolls through.
function logo(): string[] {
  const N = null;
  const rows: (RGB | null)[][] = [
    [PI.s, PI.s, PI.s, N], [PI.b, N, PI.s, N], [PI.b, PI.b, N, PI.y], [PI.b, N, N, PI.y], [N, N, N, N],
  ];
  const cell = (t: RGB | null, b: RGB | null) =>
    t && b ? fgbg(t, b, "▀") : t ? fg(t, "▀") : b ? fg(b, "▄") : " ";
  const out: string[] = [];
  for (let r = 0; r < rows.length; r++) {
    const top = rows[r], bot = rows[(r + 1) % rows.length];
    const f = top.map((t, i) => cell(t, bot[i])).join("");
    out.push(f, f); // hold each step a little
  }
  return out;
}
// 5. glide: one block glides smoothly (1/8 cell steps), colour changes per lap.
function glide(): string[] {
  const w = 6, eighths = " ▏▎▍▌▋▊▉█", out: string[] = [];
  for (let lap = 0; lap < 3; lap++) {
    const col = CYCLE[lap];
    for (let p = 0; p <= (w - 1) * 8; p += 2) {
      const c = Math.floor(p / 8), o = p % 8;
      out.push([...Array(w).keys()].map((x) => {
        if (x === c) return o === 0 ? fg(col, "█") : fgbg(TERM_BG, col, eighths[o]);
        if (x === c + 1 && o > 0) return fg(col, eighths[o]);
        return dot;
      }).join(""));
    }
  }
  return out;
}

const SPINNERS: Record<string, { desc: string; interval: number; frames: string[] }> = {
  chase:  { desc: "three Pi-coloured blocks run around a loop", interval: 110, frames: chase() },
  bounce: { desc: "one block bounces, new colour at each wall", interval: 90, frames: bounce() },
  stack:  { desc: "blocks slide in and stack up, Tetris-style", interval: 70, frames: stack() },
  logo:   { desc: "the Pi logo scrolls through in pixels", interval: 150, frames: logo() },
  glide:  { desc: "one block glides smoothly, colour per lap", interval: 30, frames: glide() },
};
const SPINNER_FILE = join(homedir(), ".pi", "agent", "fx-spinner.json");
function loadSpinner(): string {
  try { const n = JSON.parse(readFileSync(SPINNER_FILE, "utf8")).spinner; if (SPINNERS[n]) return n; } catch {}
  return "chase";
}
function saveSpinner(name: string) { try { writeFileSync(SPINNER_FILE, JSON.stringify({ spinner: name }) + "\n"); } catch {} }

// Header: the Pi logo in 4x2 half-block pixels.
const LOGO_LINES = (() => {
  const N = null;
  const rows: (RGB | null)[][] = [[PI.s, PI.s, PI.s, N], [PI.b, N, PI.s, N], [PI.b, PI.b, N, PI.y], [PI.b, N, N, PI.y]];
  const cell = (t: RGB | null, b: RGB | null) =>
    t && b ? fgbg(t, b, "▀") : t ? fg(t, "▀") : b ? fg(b, "▄") : " ";
  return [0, 2].map((r) => rows[r].map((t, i) => cell(t, rows[r + 1][i])).join(""));
})();

// Keep the base editor's row geometry, cursor markers, autocomplete and mouse handling.
class FxEditor extends CustomEditor {
  private bottomRow = "\x1b[0m\x1b[0m";
  setPaddingX(padding: number): void {
    // Pi reapplies its default padding when installing a custom editor.
    super.setPaddingX(Math.max(2, padding));
  }
  renderTopBorder(_width: number, hidden: number): string {
    return hidden ? this.borderColor(`↑ ${hidden} more`) : "";
  }
  renderBottomBorder(_width: number, hidden: number): string {
    return this.bottomRow + (hidden ? this.borderColor(`↓ ${hidden} more`) : "");
  }
  render(width: number): string[] {
    const lines = super.render(width);
    let content = true;
    return lines.map((line, index) => {
      if (index === 0) return truncateToWidth(line, width);
      if (line.startsWith(this.bottomRow)) {
        content = false;
        return truncateToWidth(line.slice(this.bottomRow.length), width);
      }
      // Replace the existing left padding, without moving the text cursor.
      if (content && width >= 3 && line.startsWith(" ")) {
        return "\x1b[38;2;238;238;238m┃\x1b[39m" + line.slice(1);
      }
      return line;
    });
  }
}

export default function (pi: ExtensionAPI) {
  let enabled = true;
  let working = false;
  let spinner = loadSpinner();
  let refresh: (() => void) | undefined;
  let previousEditor: ReturnType<ExtensionContext["ui"]["getEditorComponent"]>;

  function install(ctx: ExtensionContext) {
    if (ctx.mode !== "tui") return;
    ctx.ui.setHeader((_tui, theme) => ({
      render: (width) => [
        truncateToWidth(LOGO_LINES[0] + "  " + theme.bold(theme.fg("accent", "pi")) + theme.fg("muted", ` v${VERSION}`), width),
        truncateToWidth(LOGO_LINES[1] + "  " + theme.fg("dim", "Run /help for commands · /spinner to change the spinner"), width),
      ],
      invalidate() {},
    }));
    previousEditor = ctx.ui.getEditorComponent();
    ctx.ui.setEditorComponent((tui, theme, keybindings) => new FxEditor(tui, theme, keybindings, { paddingX: 2 }));
    ctx.ui.setWorkingVisible(false);
    ctx.ui.setFooter((tui, theme, footerData) => {
      const previousHardwareCursor = tui.getShowHardwareCursor();
      tui.setShowHardwareCursor(true);
      // DECSCUSR: request a blinking block; the terminal controls the blink cadence.
      tui.terminal.write("\x1b[1 q");
      let frame = 0;
      let last = 0;
      refresh = () => tui.requestRender();
      const unsubscribe = footerData.onBranchChange(() => tui.requestRender());
      const timer = setInterval(() => {
        if (!working) { frame = 0; return; }
        const sp = SPINNERS[spinner];
        const now = Date.now();
        if (now - last < sp.interval) return;
        last = now;
        frame = (frame + 1) % sp.frames.length;
        tui.requestRender();
      }, 15);
      timer.unref();
      return {
        invalidate() {},
        dispose() {
          clearInterval(timer);
          unsubscribe();
          tui.setShowHardwareCursor(previousHardwareCursor);
          tui.terminal.write("\x1b[0 q");
          refresh = undefined;
        },
        render(width) {
          const level = pi.getThinkingLevel();
          const model = ctx.model?.id ?? "no model";
          const sp = SPINNERS[spinner].frames;
          const status = working ? sp[frame % sp.length] : theme.fg("accent", "■");
          const extras = [...footerData.getExtensionStatuses().values()].filter(Boolean);
          const tokens = ctx.getContextUsage()?.tokens;
          const context = tokens != null && tokens >= 120_000
            ? theme.fg("warning", ` · context ${Math.floor(tokens / 1000)}k`)
            : "";
          const left = theme.fg("text", level) + theme.fg("muted", ` · ${model} · `) + status
            + context + (extras.length ? ` · ${extras.join(" · ")}` : "");
          const project = basename(ctx.cwd) || ctx.cwd;
          const branch = footerData.getGitBranch();
          const right = theme.fg("muted", project + (branch ? ` · ${branch}` : ""));
          // Preserve status information on narrow terminals; omit location if it cannot fit.
          if (visibleWidth(left) + visibleWidth(right) + 2 > width) {
            return [truncateToWidth(left, width)];
          }
          const padding = " ".repeat(width - visibleWidth(left) - visibleWidth(right));
          return [left + padding + right];
        },
      };
    });
  }

  pi.on("session_start", (_event, ctx) => { working = !ctx.isIdle(); if (enabled) install(ctx); });
  pi.on("agent_start", () => { working = true; refresh?.(); });
  pi.on("agent_settled", () => { working = false; refresh?.(); });
  pi.on("model_select", () => refresh?.());
  pi.on("thinking_level_select", () => refresh?.());
  pi.on("session_shutdown", () => { refresh = undefined; });

  pi.registerCommand("spinner", {
    description: "Pick the working spinner: /spinner [chase|bounce|stack|logo|glide|preview]",
    handler: async (args, ctx) => {
      if (ctx.mode !== "tui") return;
      let name = args.trim().toLowerCase();
      if (name === "preview") {
        let tick = 0;
        ctx.ui.setWidget("spinner-preview", (tui) => {
          const t = setInterval(() => { tick += 10; tui.requestRender(); }, 10);
          t.unref();
          return {
            invalidate() {},
            dispose() { clearInterval(t); },
            render: (width) => [
              truncateToWidth("Spinner preview (8 s):", width),
              ...Object.entries(SPINNERS).map(([n, sp]) =>
                truncateToWidth(`  ${sp.frames[Math.floor(tick / sp.interval) % sp.frames.length]}  ${n.padEnd(7)} ${sp.desc}${n === spinner ? "  ◀ current" : ""}`, width)),
            ],
          };
        });
        setTimeout(() => ctx.ui.setWidget("spinner-preview", undefined), 8000).unref();
        return;
      }
      if (!name) {
        const picked = await ctx.ui.select("Working spinner",
          Object.entries(SPINNERS).map(([n, sp]) => `${n} — ${sp.desc}${n === spinner ? " (current)" : ""}`));
        if (!picked) return;
        name = picked.split(" ")[0];
      }
      if (!SPINNERS[name]) { ctx.ui.notify("Usage: /spinner [chase|bounce|stack|logo|glide|preview]", "info"); return; }
      spinner = name;
      saveSpinner(name);
      refresh?.();
      ctx.ui.notify(`Spinner: ${name}`, "info");
    },
  });

  pi.registerCommand("fx-ui", {
    description: "Toggle fx-inspired UI: /fx-ui on or /fx-ui off (session only)",
    handler: async (args, ctx) => {
      if (ctx.mode !== "tui") return;
      const next = args.trim() || (enabled ? "off" : "on");
      if (next !== "on" && next !== "off") { ctx.ui.notify("Usage: /fx-ui on|off", "info"); return; }
      if ((next === "on") === enabled) return;
      enabled = next === "on";
      if (enabled) { ctx.ui.setTheme("fx-dark"); install(ctx); }
      else {
        ctx.ui.setHeader(undefined);
        ctx.ui.setFooter(undefined);
        ctx.ui.setEditorComponent(previousEditor);
        ctx.ui.setWorkingVisible(true);
        ctx.ui.setTheme("bauhaus");
      }
    },
  });
}
