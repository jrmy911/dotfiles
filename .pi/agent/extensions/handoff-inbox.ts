/**
 * Gives messages from handoff agents to the orchestrator (this session)
 * without showing them in the chat, so Jeremy only reads what the
 * orchestrator says. The agents send them with `handoff report`, see
 * ~/.local/bin/handoff.
 */
import * as fs from "node:fs";
import { tmpdir, userInfo } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
	const block = process.env.REX_BLOCK?.replace(/^block:/, "");
	if (!block) return;
	const root = join(process.env.XDG_RUNTIME_DIR ?? tmpdir(), `handoff-${userInfo().uid}`);
	const dir = join(root, block);
	const listening = join(dir, "listening");
	let watcher: fs.FSWatcher | undefined;

	const deliver = () => {
		for (const name of fs.readdirSync(dir).filter((n) => /^\d+\.json$/.test(n)).sort()) {
			const file = join(dir, name);
			let message: { from: string; text: string };
			try {
				message = JSON.parse(fs.readFileSync(file, "utf-8"));
				fs.rmSync(file);
			} catch {
				continue; // already taken
			}
			pi.sendMessage(
				{
					customType: "handoff",
					content:
						`Message from handoff agent ${message.from}, not from Jeremy. He does not see it: ` +
						`tell him in your own words what he needs to know. Answer the agent in its own block with rex send --submit.\n\n${message.text}`,
					display: false,
				},
				{ triggerTurn: true, deliverAs: "followUp" },
			);
		}
	};

	const stop = () => {
		if (!watcher) return;
		watcher.close();
		watcher = undefined;
		fs.rmSync(listening, { force: true });
	};

	pi.on("session_start", (_event, ctx) => {
		if (!ctx.hasUI) return; // a subagent in the same pane
		stop();
		fs.mkdirSync(root, { recursive: true, mode: 0o700 });
		fs.mkdirSync(dir, { recursive: true, mode: 0o700 });
		watcher = fs.watch(dir, deliver);
		fs.writeFileSync(listening, "");
		deliver(); // what came while nobody listened
	});
	pi.on("session_shutdown", stop);
}
