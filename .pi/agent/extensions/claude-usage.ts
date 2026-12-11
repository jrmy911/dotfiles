/**
 * Claude Usage — shows the Anthropic subscription 5-hour usage as a footer
 * status, which fx-ui.ts renders right after its spinner, e.g.
 * "high · claude-opus-5-5 · ███···· · ✻ 5h 4% · resets 15:50".
 *
 * Data source: GET https://api.anthropic.com/api/oauth/usage (same numbers as
 * Claude's /usage page). Needs a full OAuth login (/login → Anthropic); a
 * `claude setup-token` key (sk-ant-oat01-…) lacks the user:profile scope and
 * gets HTTP 403. On failure the reason is shown in the footer.
 */

import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const USAGE_URL = "https://api.anthropic.com/api/oauth/usage";
const CACHE_MS = 60_000; // refetch at most once a minute
const TICK_MS = 60_000; // refresh while a long run is in progress
const STATUS_KEY = "claude-usage";

// Claude spark (✻) in Claude orange; percentage in the Pi-logo yellow used by fx-ui.ts.
const rgb = (r: number, g: number, b: number, t: string) => `\x1b[38;2;${r};${g};${b}m${t}\x1b[39m`;
const LOGO = rgb(217, 119, 87, "✻");
const yellow = (t: string) => rgb(241, 190, 88, t);

type Window = { utilization: number | null; resets_at: string | null };
type Usage = { five_hour?: Window | null };

let cache: { at: number; text: string } | undefined;
let timer: ReturnType<typeof setInterval> | undefined;

function fmtReset(iso: string | null): string {
	if (!iso) return "";
	const d = new Date(iso);
	if (Number.isNaN(d.getTime())) return "";
	const hh = String(d.getHours()).padStart(2, "0");
	const mm = String(d.getMinutes()).padStart(2, "0");
	return ` · resets ${hh}:${mm}`;
}

/** Returns the usage text, or throws with a short reason. Undefined = not applicable. */
async function fetchText(ctx: ExtensionContext): Promise<string | undefined> {
	if (cache && Date.now() - cache.at < CACHE_MS) return cache.text;
	if (ctx.model?.provider !== "anthropic") return undefined;

	const token = await ctx.modelRegistry.getApiKeyForProvider("anthropic");
	if (!token) throw new Error("no token");

	const res = await fetch(USAGE_URL, {
		headers: { Authorization: `Bearer ${token}`, "anthropic-beta": "oauth-2025-04-20" },
		signal: AbortSignal.timeout(5_000),
	});
	if (res.status === 403) throw new Error("403 – use /login (setup tokens can't read usage)");
	if (!res.ok) throw new Error(`HTTP ${res.status}`);

	const five = ((await res.json()) as Usage).five_hour;
	if (!five || five.utilization == null) throw new Error("no 5h data");

	const text = `${LOGO} 5h ${yellow(`${Math.round(five.utilization)}%`)}${fmtReset(five.resets_at)}`;
	cache = { at: Date.now(), text };
	return text;
}

async function update(ctx: ExtensionContext): Promise<void> {
	if (!ctx.hasUI) return;
	try {
		const text = await fetchText(ctx);
		// fx-ui.ts hides pi's working loader and renders extension statuses
		// right after its own spinner, so the status slot is what's visible.
		ctx.ui.setStatus(STATUS_KEY, text);
	} catch (e) {
		ctx.ui.setStatus(STATUS_KEY, `usage: ${e instanceof Error ? e.message : e}`);
	}
}

export default function (pi: ExtensionAPI) {
	pi.on("agent_start", async (_event, ctx) => {
		void update(ctx);
		clearInterval(timer);
		timer = setInterval(() => void update(ctx), TICK_MS);
	});

	pi.on("agent_settled", async (_event, ctx) => {
		clearInterval(timer);
		timer = undefined;
		cache = undefined; // fresh numbers on the next prompt
	});
}
