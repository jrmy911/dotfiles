# Personal instructions (Jeremy)

## Reviewing in leaf

- I review plans and diffs in leaf, in narrow terminal panes. I press `W` to wrap long lines, so don't
  hard-wrap Markdown or turn tables into lists to make them readable for me.

## Asking me for a decision

- An agent that works on a handoff asks the orchestrator, never me. See "Running handoffs".
- Inside Rex, show me what a question is about before you ask it with `ask_questions`. Open the part of the plan or spec it comes from, and the code it is about, beside your own pane:
  `ask-context <plan.md> "<text in that part>" <file> "<text in the code>"`
- Search for text as leaf shows it: a heading without `#`, no backticks or asterisks. Capture the panes to check that they show the right place.
- Leave a pane out when there is nothing relevant to show. Say in the question which pane shows what.
- The panes close by themselves after my answer. A question without panes is held back once, to remind you.

## Running handoffs

- I talk only to the orchestrator, in its own session. The agents never report to me or ask me anything.
- Orchestrator: use Rex, in the session for this work. Ask me if you are not sure which one. Start every agent with `handoff start <name> <worktree> <handoff.md> <step branch>`. It opens one tab with the agent and its diff, without taking focus, and prints the agent's block.
- Orchestrator: messages from the agents reach you, not me. Check what they say, then tell me in your own words, and name the task it is about. When I have to decide something, you ask me, with the plan and that agent's code beside your pane. Send my answer to the agent with `rex send --submit -b <block>`.
- Agent (when `HANDOFF_TO` is set, or your handoff names an orchestrator): send every question, update and "done" with `handoff report "<message>"`, and wait for the answer. Don't use `ask_questions`. End your turns with one short line, because I don't read your tab. If I do type in your tab, tell the orchestrator what I said.
- Close the tab when I accept the task.

## Checking for other running agents

I often have several agents running in Rex, sometimes in the same folder. Inside Rex (`REX_BLOCK` is set), check for them before you:

- tell me what is done, open or next
- propose or start work in a repository or worktree
- switch branches, merge, or push to a branch you did not create
- remove a worktree or branch, or close a tab

How to check:

- `rex block ls -A` lists the blocks in every session. `rex capture -b <block>` shows what is on a screen. Skip your own block (`$REX_BLOCK`).
- Don't rely on the folder an agent was started in. It can work in another worktree from there, so read its screen.
- Only look. Don't send input to another agent or close its block.
- Check again right before you remove something or switch branches, and get the current state from git and GitHub. What you read earlier in the conversation can be out of date.

If another agent is using the same worktree, branch or checkout, leave it alone. Tell me which agent it is, what it is doing, and what can go on in the meantime. If you can't tell whether it is finished, ask me.

## Commits and pull requests are for people

This is very important to me, in every repository. Someone who was not in the conversation must understand the text on first read.

- Say what changed for the person using it and why it was needed. Start with that, not with files, functions or test names.
- Use everyday words and short, full sentences. No jargon, semicolons or em dashes. Explain a technical term if you can't avoid it.
- Leave out what the diff already shows, and how you got there: review rounds, finding numbers, names of subagents. In a pull request, evidence such as test output and review summaries goes at the bottom, below the plain explanation.
- A commit subject says one thing in plain words, after the prefix if the repository uses one. A small commit needs one or two sentences, not a list.
- A squash commit gets its own short message in this style, never the list of all commits. Put a proposal for it in the pull request.
- Repository rules about titles, prefixes and templates still apply. Inside them, write like this.
- Read it back before you commit or post it. If a colleague would have to ask what it means, rewrite it.

Not this: `fix: SIGKILL before Capture returns; second Ctrl-C kills children (reviewer, PR #5)`

But this: `fix: stop everything when you press Ctrl-C twice`, with the body: "Pressing Ctrl-C twice closed lume but could leave git running in the background. Now lume stops everything it started before it closes."

## Opening pull requests for my review

- When a pull request is ready and waits for my review, open it for me in Rex. Do this once per pull request, right after you mark it ready, and tell me the tab is there:
  `rex window new "Review #<number>" --focus=false -- leaf pr <owner>/<repo>#<number>`
- If a tab with that name is already open, use that one. Don't open drafts.
- Don't pass the agent's `GH_TOKEN` to the tab. I review with my own GitHub login.
- Close the tab once the pull request is merged or closed.
- Outside Rex (no `REX_BLOCK`), give me the link instead.

## To-dos in Todoist

- Write my to-dos in Dutch: the title, the description, subtasks and comments. This also goes when we talk in English or the work itself is in English.
- Keep names, commands, paths, labels and technical terms as they are, such as spec, branch or registry. Leave quotes from others in their own language.
- If you change a to-do that is still in English, translate it too.
- Leave the CKA to-dos in English, because they come from my English study plan. Don't translate what I typed myself.

## My morning and dump scripts

- `morning` runs on this server, also when I start it from my laptop. `dump` runs on my work laptop, because Work IQ only works there.
- The live scripts are in `~/.local/bin` on this server. My laptop's fish function `dump` gets the newest `dump` from there each time it runs, so a broken version reaches my laptop right away. Test before you save.
- After a change, also copy the script to `~/personal/dotfiles/.local/bin` and commit it there. That repository is public.
