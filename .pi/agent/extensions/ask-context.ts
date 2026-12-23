/**
 * Before an agent asks Jeremy a question in Rex, make sure he sees what it is
 * about: the plan and the code, in panes beside the agent. The first try is
 * held back when no panes are open, with how to open them. The panes close
 * when the question is over. The work is done by ~/.local/bin/ask-context.
 */
import { homedir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const TOOL = "ask_questions";
const COMMAND = join(homedir(), ".local", "bin", "ask-context");

export default function (pi: ExtensionAPI) {
	if (!process.env.REX_BLOCK) return;

	pi.on("tool_call", async (event, ctx) => {
		if (event.toolName !== TOOL || !ctx.hasUI) return;
		const r = await pi.exec(COMMAND, ["--check"], { timeout: 10_000 });
		// Only 2 means "show it first". Anything else must not stop a question.
		if (r.code === 2) return { block: true, reason: r.stderr.trim() };
	});

	pi.on("tool_execution_end", async (event, ctx) => {
		if (event.toolName !== TOOL || !ctx.hasUI) return;
		await pi.exec(COMMAND, ["--close"], { timeout: 10_000 });
	});
}
