import { Action, ActionPanel, Icon, List, showToast, Toast } from "@raycast/api";
import { usePromise } from "@raycast/utils";
import { execFile } from "node:child_process";
import { open, readdir, readFile, stat } from "node:fs/promises";
import { homedir, userInfo } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { useState } from "react";

const execFileAsync = promisify(execFile);

const NOTES_DIR = join(homedir(), "src/github.com/mozumasu/nb/home");
// 数が多いと開くのが遅くなるので、新しいものから決まった数だけ出す
const LIMIT = 200;

// Raycast の最小 PATH では nix 管理のコマンドが見えないため、実体のパスを直接指す
const BIN = `/etc/profiles/per-user/${userInfo().username}/bin`;
const GHOST = `${BIN}/ghost`;
const MDECHO = `${BIN}/mdecho`;

type Note = {
  name: string;
  path: string;
  title: string;
  modifiedAt: Date;
};

// 先頭の数 KB だけ読み、最初の `# ` 見出しをタイトルにする。なければファイル名を使う
async function readTitle(path: string, fallback: string): Promise<string> {
  const handle = await open(path, "r");
  try {
    const buf = Buffer.alloc(4096);
    const { bytesRead } = await handle.read(buf, 0, buf.length, 0);
    const heading = buf
      .subarray(0, bytesRead)
      .toString("utf8")
      .split("\n")
      .find((line) => line.startsWith("# "));
    return heading ? heading.slice(2).trim() : fallback;
  } finally {
    await handle.close();
  }
}

async function loadNotes(): Promise<Note[]> {
  const names = (await readdir(NOTES_DIR)).filter((name) => name.endsWith(".md"));
  const stats = await Promise.all(
    names.map(async (name) => {
      const path = join(NOTES_DIR, name);
      return { name, path, modifiedAt: (await stat(path)).mtime };
    }),
  );
  const recent = stats.sort((a, b) => b.modifiedAt.getTime() - a.modifiedAt.getTime()).slice(0, LIMIT);
  return Promise.all(
    recent.map(async (note) => ({ ...note, title: await readTitle(note.path, note.name.replace(/\.md$/, "")) })),
  );
}

// mdecho はブラウザのタブをすべて閉じるまで動き続けるので、ghost でバックグラウンドに置く
async function openInMdecho(note: Note) {
  const toast = await showToast({ style: Toast.Style.Animated, title: "mdecho で開いています…" });
  try {
    await execFileAsync(GHOST, ["run", "--cwd", NOTES_DIR, "--", MDECHO, "-f", note.path], {
      cwd: NOTES_DIR,
      env: { ...process.env, PATH: `${BIN}:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin` },
    });
    toast.style = Toast.Style.Success;
    toast.title = "mdecho で開きました";
    toast.message = note.name;
  } catch (e) {
    toast.style = Toast.Style.Failure;
    toast.title = "mdecho で開けませんでした";
    toast.message = e instanceof Error ? e.message : String(e);
  }
}

function Preview({ note }: { note: Note }) {
  const { data, isLoading } = usePromise((path: string) => readFile(path, "utf8"), [note.path]);
  return <List.Item.Detail isLoading={isLoading} markdown={data} />;
}

export default function Command() {
  const { data, isLoading, revalidate } = usePromise(loadNotes);
  const [showingDetail, setShowingDetail] = useState(false);

  return (
    <List isLoading={isLoading} isShowingDetail={showingDetail} searchBarPlaceholder="タイトルやファイル名で絞り込む">
      {data?.map((note) => (
        <List.Item
          key={note.path}
          icon={Icon.Document}
          title={note.title}
          subtitle={showingDetail ? undefined : note.name}
          keywords={[note.name]}
          accessories={showingDetail ? undefined : [{ date: note.modifiedAt, tooltip: note.modifiedAt.toLocaleString() }]}
          detail={showingDetail ? <Preview note={note} /> : undefined}
          actions={
            <ActionPanel>
              <Action title="Open in mdecho" icon={Icon.Globe} onAction={() => openInMdecho(note)} />
              <Action
                title={showingDetail ? "Hide Preview" : "Show Preview"}
                icon={Icon.Sidebar}
                shortcut={{ modifiers: ["cmd"], key: "y" }}
                onAction={() => setShowingDetail((v) => !v)}
              />
              <Action.Open title="Open with Default App" target={note.path} shortcut={{ modifiers: ["cmd"], key: "o" }} />
              <Action.ShowInFinder path={note.path} />
              <Action.CopyToClipboard title="Copy Path" content={note.path} />
              <Action
                title="Reload"
                icon={Icon.ArrowClockwise}
                shortcut={{ modifiers: ["cmd"], key: "r" }}
                onAction={revalidate}
              />
            </ActionPanel>
          }
        />
      ))}
    </List>
  );
}
