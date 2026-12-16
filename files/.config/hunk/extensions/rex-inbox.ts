import { mkdirSync, renameSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import type { HunkExtensionAPI } from "hunkdiff/extension";

// Sends review notes to a Rex inbox (HUNK_INBOX). A note containing "??" goes
// out on save; `finish` sends every other note as one review, then quits.
export default function (hunk: HunkExtensionAPI) {
  const inbox = process.env.HUNK_INBOX;
  const notes = new Map<string, any>();
  const sent = new Set<string>();
  let seq = 0;

  const send = (name: string, body: string) => {
    if (!inbox) return;
    mkdirSync(inbox, { recursive: true });
    const file = join(inbox, `${name}-${Date.now()}-${seq++}.md`);
    writeFileSync(`${file}.tmp`, body);
    renameSync(`${file}.tmp`, file);
  };

  const where = (note: any, paths: Map<string, string>) => {
    const { newRange, oldRange } = note.anchor;
    const [range, side] = newRange ? [newRange, "+"] : [oldRange, "-"];
    const lines = range ? (range[0] === range[1] ? `${range[0]}` : `${range[0]}-${range[1]}`) : "";
    return `${paths.get(note.fileKey) ?? note.fileKey}:${lines} (${side})`;
  };

  const record = (note: any, paths: Map<string, string>) => {
    const reply = note.parentId ? ` (reply to ${note.parentId})` : "";
    return `## ${where(note, paths)}${reply}\nid: ${note.id}\n\n${note.summary}\n`;
  };

  hunk.on("note_changed", (event: any) => {
    const note = event.note;
    if (note?.source !== "user") return;
    if (event.kind === "removed") return void notes.delete(note.id);
    notes.set(note.id, note);
    if (event.kind === "created" && note.summary.includes("??")) {
      sent.add(note.id);
      send(
        "user-review-question",
        `Question from the user in the live Hunk review (cwd ${process.cwd()}). Answer it, don't change code. ` +
          "Find it with `hunk session comment list --repo . --type all --json` and reply with " +
          "`hunk session comment add --repo . --reply-to <id> --author <you> --summary <answer>`.\n\n" +
          record(note, new Map()),
      );
    }
  });

  hunk.registerCommand({ id: "finish", title: "Send review to agent and quit" }, (ctx: any) => {
    const snap = ctx.review.snapshot();
    const paths = new Map<string, string>(snap?.files.map((f: any) => [f.fileKey, f.path]) ?? []);
    const pending = [...notes.values()].filter((n) => !sent.has(n.id));
    if (pending.length) {
      send("user-review", `User review from Hunk:\n\n${pending.map((n) => record(n, paths)).join("\n")}`);
    } else if (!sent.size) {
      send("user-review", "User review: no comments, carry on.\n");
    } else {
      send("user-review", "User finished the Hunk review; nothing beyond the questions already sent.\n");
    }
    pending.forEach((n) => sent.add(n.id));
    ctx.commands.execute("hunk.app.quit");
  });

  // Quit without `finish` (Q, Ctrl+C, tab closed): send leftovers without file paths.
  hunk.on("shutdown", () => {
    const pending = [...notes.values()].filter((n) => !sent.has(n.id));
    if (pending.length) {
      send(
        "user-review",
        `User closed Hunk without sending; unsent notes (file shown as Hunk fileKey):\n\n${pending.map((n) => record(n, new Map())).join("\n")}`,
      );
    }
  });
}
