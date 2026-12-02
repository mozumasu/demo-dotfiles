#!/usr/bin/env python3
"""GitHub でリンクにならない issue / PR の参照（`repo#123`）を見つける Claude Code の hook。

GitHub がリンクにするのは `#123` と `owner/repo#123`（と URL）だけで、`platform-develop#123` のように
リポジトリ名だけを前に付けた形はリンクにならない。

- PreToolUse（Bash）: `gh pr` / `gh issue` / `gh api` で GitHub に送る文章（コマンドの引数と
  --body-file などで渡すファイル）を調べ、見つけたら止める（exit 2）
- PostToolUse（Write / Edit）: `.md` に書いた文章を調べ、見つけたら直すよう知らせる（exit 2）
"""

import json
import re
import shlex
import sys
from pathlib import Path

# `/` や英数字のあとに続く `name#123` は除く（`owner/repo#123`、URL の一部、単語の途中）
BARE_REF = re.compile(r"(?<![A-Za-z0-9_./-])([A-Za-z0-9][A-Za-z0-9_.-]*)#(\d+)\b")
FENCE = re.compile(r"```.*?```", re.S)
INLINE_CODE = re.compile(r"`[^`\n]*`")
GH_WRITE = re.compile(r"\bgh\s+(pr|issue|api)\b")
FIELD_FLAGS = ("-F", "--field", "-f", "--raw-field")


def find_refs(text: str) -> list[str]:
    text = FENCE.sub("", text)
    text = INLINE_CODE.sub("", text)
    return sorted({m.group(0) for m in BARE_REF.finditer(text)})


def body_files(command: str) -> list[Path]:
    try:
        tokens = shlex.split(command, posix=True)
    except ValueError:
        return []
    files = []
    for i, tok in enumerate(tokens):
        nxt = tokens[i + 1] if i + 1 < len(tokens) else ""
        if tok in ("--body-file", "--input"):
            value = nxt
        elif tok.startswith("--body-file="):
            value = tok.split("=", 1)[1]
        elif tok in FIELD_FLAGS and "=@" in nxt:
            # gh api の -F body=@file
            value = nxt.split("=@", 1)[1]
        else:
            continue
        if value and value != "-":
            files.append(Path(value).expanduser())
    return files


def report(refs: list[str], where: str) -> None:
    listed = "、".join(refs)
    print(
        f"{where}に、GitHub でリンクにならない issue / PR の参照があります: {listed}\n"
        "別のリポジトリを指すときは `owner/repo#番号`（例: partner-prop/platform-develop#1087）か URL で書き、"
        "同じリポジトリなら `#番号` で書いてください。",
        file=sys.stderr,
    )


def main() -> int:
    data = json.load(sys.stdin)
    event = data.get("hook_event_name", "")
    tool = data.get("tool_name", "")
    tool_input = data.get("tool_input") or {}

    if event == "PreToolUse" and tool == "Bash":
        command = tool_input.get("command", "")
        if not GH_WRITE.search(command):
            return 0
        texts = [command]
        for path in body_files(command):
            try:
                texts.append(path.read_text(encoding="utf-8"))
            except OSError:
                pass
        refs = find_refs("\n".join(texts))
        if refs:
            report(refs, "GitHub に送る文章")
            return 2
        return 0

    if event == "PostToolUse" and tool in ("Write", "Edit", "MultiEdit"):
        path = tool_input.get("file_path", "")
        if not path.endswith(".md"):
            return 0
        if tool == "Write":
            text = tool_input.get("content", "")
        elif tool == "Edit":
            text = tool_input.get("new_string", "")
        else:
            text = "\n".join(e.get("new_string", "") for e in tool_input.get("edits", []))
        refs = find_refs(text)
        if refs:
            report(refs, f"{path} に書いた文章")
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
