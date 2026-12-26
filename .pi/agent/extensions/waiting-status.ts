/**
 * Tells Rex that pi waits for Jeremy while a question or a leaf review is open.
 * Pi itself reports "working" then, because to pi it is a tool that runs. Rex
 * shows the status in its tabs, and ~/.local/bin/morning lists these sessions.
 * Protocol: https://www.superlogical.com/rex/docs/build/program-status.md
 */
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const describe: Record<string, (args: any) => { kind: string; msg: string }> = {
	ask_questions: (a) => ({ kind: "question", msg: a?.questions?.[0]?.question ?? "Pi has a question" }),
	leaf_review_plan: (a) => ({ kind: "permission", msg: `Review the plan ${String(a?.path ?? "").split("/").pop()}` }),
	leaf_review_changes: () => ({ kind: "permission", msg: "Review the changes" }),
};

export default function (pi: ExtensionAPI) {
	if (!process.env.REX_BLOCK) return;
	const open = new Map<string, { kind: string; msg: string }>();

	// A record of its own ("waiting"), so it doesn't overwrite what pi reports.
	const report = () => {
		const last = [...open.values()].at(-1);
		if (!last) return void process.stdout.write("\x1b]7501;state=clear:id=waiting\x1b\\");
		const text = last.msg.replace(/[\p{Cc}\s]+/gu, " ").trim().slice(0, 200);
		const msg = Buffer.from(text, "utf8").toString("base64");
		process.stdout.write(`\x1b]7501;state=blocked:kind=${last.kind}:id=waiting:app=pi:msg=${msg}\x1b\\`);
	};

	pi.on("tool_execution_start", (event, ctx) => {
		if (ctx.mode !== "tui" || !Object.hasOwn(describe, event.toolName)) return;
		open.set(event.toolCallId, describe[event.toolName](event.args));
		report();
	});
	pi.on("tool_execution_end", (event) => {
		if (open.delete(event.toolCallId)) report();
	});
	pi.on("session_shutdown", () => {
		if (!open.size) return;
		open.clear();
		report();
	});
}
