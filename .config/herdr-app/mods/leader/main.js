// tmux-style leader key, mirroring ~/dotfiles/.tmux.conf.
// keys.json binds "ctrl-space" to "mod.open:leader". This popup grabs the
// next key, runs the matching herdr command and closes, like tmux's prefix.
// Esc or any unbound key cancels.
//
// tmux concepts -> herdr: window = tab, session = space.

import { View, div } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { run, props, closeOverlay, theme } from "herdr";

// [key (the typed character), label, command, args]
const BINDINGS = [
  // From your .tmux.conf
  ["|", "split right", "pane.split", { direction: "right" }],
  ["-", "split down", "pane.split", { direction: "down" }],
  ["h", "pane left", "pane.go", { direction: "left" }],
  ["j", "pane down", "pane.go", { direction: "down" }],
  ["k", "pane up", "pane.go", { direction: "up" }],
  ["l", "pane right", "pane.go", { direction: "right" }],
  // tmux defaults you still get under the prefix
  ["c", "new tab", "tab.new", {}],
  ["n", "next tab", "tab.next", {}],
  ["p", "prev tab", "tab.prev", {}],
  [",", "rename tab", "tab.rename", {}],
  ["&", "close tab", "tab.close", {}],
  ["x", "close pane", "pane.close", {}],
  ["z", "zoom pane", "pane.zoom", {}],
  ["(", "prev space", "space.prev", {}],
  [")", "next space", "space.next", {}],
  ["$", "rename space", "space.rename", {}],
  ["s", "go to…", "mod.open", { name: "picker" }],
  ["w", "switch space", "mod.open", { name: "picker" }],
  ["?", "help", "app.help", {}],
];
for (let i = 1; i <= 9; i++) BINDINGS.push([String(i), `tab ${i}`, "tab.select", { index: i }]);

const BY_KEY = Object.fromEntries(BINDINGS.map((b) => [b[0], b]));

export default class Leader extends View {
  init(_props, cx) {
    this.handle = cx.focus_handle();
    this.handle.focus();
    // Same safeguard as the shipped picker: take the keyboard again once shown.
    cx.timer.after(100, () => this.handle.focus());
  }

  close() {
    closeOverlay(props()?.overlay);
  }

  fire(binding) {
    this.close();
    if (binding) run(binding[2], binding[3]);
  }

  render() {
    const t = theme();
    const cell = ([key, label]) =>
      h_flex()
        .w(118)
        .gap(6)
        .items_center()
        .child(h_flex().min_w(18).px(4).flex_none().justify_center().rounded(4).bg(t.raised).text_color(t.accent).font_semibold().text_size(11.5).child(key))
        .child(div().truncate().text_color(t.muted).child(label));

    const visible = BINDINGS.filter((b) => !/^[2-9]$/.test(b[0])).map((b) => (b[0] === "1" ? ["1-9", "tab N"] : b));

    return v_flex()
      .id("leader")
      .track_focus(this.handle)
      .on_key_down((e, cx) => {
        cx.stop_propagation();
        if (e.key === "escape") return this.close();
        // key_char is what the key types ("|" for shift-\), so layouts just work.
        // Modifiers other than shift cancel, as unbound keys do in tmux.
        const m = e.modifiers;
        if (m.control || m.alt || m.platform) return this.close();
        this.fire(BY_KEY[e.key_char ?? e.key]);
      })
      .size_full()
      .p(14)
      .gap(10)
      .bg(t.popover)
      .text_size(12)
      .child(
        h_flex()
          .items_center()
          .child(div().flex_1().text_size(13.5).font_semibold().text_color(t.foreground).child("Ctrl-Space …"))
          .child(div().text_size(11).text_color(t.dim).child("Esc")),
      )
      .child(h_flex().flex_wrap().gap_x(10).gap_y(6).children(visible.map(cell)));
  }
}
