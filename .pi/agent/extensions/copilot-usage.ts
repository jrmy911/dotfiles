/**
 * Copilot Usage — shows the GitHub Copilot premium-request usage as a footer
 * status, which fx-ui.ts renders right after its spinner, e.g.
 * "high · claude-opus-5.5 · ███···· · ✦ premium 51% · resets Jan 1".
 *
 * Data source: GET https://api.github.com/copilot_internal/user (undocumented;
 * the same numbers the Copilot clients show). Needs pi's Copilot login
 * (/login → GitHub Copilot): the GitHub OAuth token is the `refresh` field of
 * `github-copilot` in auth.json. ctx.modelRegistry.getApiKeyForProvider()
 * returns the short-lived Copilot session token, which this endpoint rejects.
 * On failure the reason is shown in the footer.
 */

import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { getAgentDir, type ExtensionAPI, type ExtensionContext } from "@earendil-works/pi-coding-agent";

const USAGE_URL = "https://api.github.com/copilot_internal/user";
const CACHE_MS = 60_000; // refetch at most once a minute
const TICK_MS = 60_000; // refresh while a long run is in progress
const STATUS_KEY = "copilot-usage";

// Copilot spark (✦) in Copilot purple; percentage in the Pi-logo yellow used by fx-ui.ts.
const rgb = (r: number, g: number, b: number, t: string) => `\x1b[38;2;${r};${g};${b}m${t}\x1b[39m`;
const LOGO = rgb(137, 87, 229, "✦");
const yellow = (t: string) => rgb(241, 190, 88, t);

type Quota = { unlimited: boolean; percent_remaining: number; overage_count?: number };
type User = { quota_reset_date_utc?: string; quota_reset_date?: string; quota_snapshots?: { premium_interactions?: Quota } };

let cache: { at: number; text: string } | undefined;
let timer: ReturnType<typeof setInterval> | undefined;

function fmtReset(iso: string | undefined): string {
	if (!iso) return "";
	const d = new Date(iso);
	if (Number.isNaN(d.getTime())) return "";
	return ` · resets ${d.toLocaleDateString("en-US", { month: "short", day: "numeric", timeZone: "UTC" })}`;
}

async function githubToken(): Promise<string | undefined> {
	try {
		const auth = JSON.parse(await readFile(join(getAgentDir(), "auth.json"), "utf8"));
		return auth?.["github-copilot"]?.refresh || undefined;
	} catch {
		return undefined;
	}
}

/** Returns the usage text, or throws with a short reason. Undefined = not applicable. */
async function fetchText(ctx: ExtensionContext): Promise<string | undefined> {
	if (cache && Date.now() - cache.at < CACHE_MS) return cache.text;
	if (ctx.model?.provider !== "github-copilot") return undefined;

	const token = await githubToken();
	if (!token) throw new Error("no token – use /login");

	const res = await fetch(USAGE_URL, {
		headers: {
			Authorization: `token ${token}`,
			Accept: "application/json",
			"Editor-Version": "vscode/1.96.2",
			"Editor-Plugin-Version": "copilot-chat/0.26.7",
			"User-Agent": "GitHubCopilotChat/0.26.7",
			"X-Github-Api-Version": "2025-04-01",
		},
		signal: AbortSignal.timeout(5_000),
	});
	if (res.status === 401) throw new Error("401 – use /login");
	if (!res.ok) throw new Error(`HTTP ${res.status}`);

	const user = (await res.json()) as User;
	const premium = user.quota_snapshots?.premium_interactions;
	if (!premium) throw new Error("no premium data");

	let text: string;
	if (premium.unlimited) {
		text = `${LOGO} premium ${yellow("∞")}`;
	} else {
		const used = Math.round(Math.min(100, Math.max(0, 100 - premium.percent_remaining)));
		const over = premium.overage_count ? ` +${premium.overage_count} over` : "";
		text = `${LOGO} premium ${yellow(`${used}%`)}${over}${fmtReset(user.quota_reset_date_utc ?? user.quota_reset_date)}`;
	}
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
