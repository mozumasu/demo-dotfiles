#!/usr/bin/env bash
#
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Clipboard to Tech Scrap
# @raycast.mode fullOutput
#
# Optional parameters:
# @raycast.icon 📚
# @raycast.packageName Claude
# @raycast.argument1 { "type": "text", "placeholder": "追加の指示 (任意)", "optional": true }
# @raycast.description クリップボードの内容を固有名詞を除いた技術スクラップに要約し、nb の home ノートブックに保存してコピー
#
# Documentation:
# @raycast.author mozumasu
# @raycast.authorURL https://raycast.com/mozumasu

set -euo pipefail

# Raycast の最小 PATH では nix / mise 管理のバイナリが見えないため明示的に追加する
export PATH="$HOME/.local/share/mise/shims:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$HOME/.nix-profile/bin:$PATH"

# ロケール未設定だと pbpaste が日本語を Shift-JIS で出力し文字化けする
export LC_CTYPE=UTF-8

if ! command -v claude >/dev/null 2>&1; then
  echo "claude CLI が見つかりません。PATH を確認してください。"
  exit 1
fi

input=$(pbpaste)
if [ -z "$input" ]; then
  echo "クリップボードが空です。"
  exit 1
fi

extra="${1:-}"

# 執筆ルール (匿名化・構成・引用) は Claude Code の /tech-scrap スキルと共有する
# ~/.claude/skills/tech-scrap は home-manager で dotfiles へリンクしている
rules_file="$HOME/.claude/skills/tech-scrap/scrap-rules.md"
if [ ! -f "$rules_file" ]; then
  echo "執筆ルールが見つかりません: $rules_file"
  exit 1
fi

prompt="以下のテキストを、あとで見返せる汎用的な技術スクラップ (ナレッジノート) にマークダウンで要約してください。

$(<"$rules_file")

# 出力
- 1 行目には、トピックを表す英小文字とハイフンだけのファイル名を書く (例: \`crane.md\`, \`ecs-exec.md\`)。バッククォートで囲まない
- 2 行目以降はマークダウン本文のみ。前置きや説明、コードフェンスでの全体囲みは不要"
if [ -n "$extra" ]; then
  prompt="$prompt

# 追加の指示
$extra"
fi

# テキスト変換だけの用途。ツールとスキルを無効化し、スキルの誤発動やファイル作成を防ぐ
# 使い捨ての実行なのでセッションを保存せず /resume の一覧を汚さない
result=$(printf '%s' "$input" | claude -p "$prompt" --model sonnet --tools "" --disable-slash-commands --no-session-persistence)

if [ -z "$result" ]; then
  echo "claude から出力が得られませんでした。"
  exit 1
fi

filename=$(printf '%s\n' "$result" | head -n 1 | tr -d '[:space:]`')
body=$(printf '%s\n' "$result" | tail -n +2 | sed '/./,$!d')

if [ -z "${NO_PBCOPY:-}" ]; then
  printf '%s\n' "$body" | pbcopy
fi
printf '%s\n' "$body"
echo

# nb の home ノートブックに保存する。既存のノートは上書きせず、クリップボードの内容を手で追記してもらう
# nb は自動でコミットするので、ここでコミットはしない
if [[ ! "$filename" =~ ^[a-z0-9][a-z0-9-]*\.md$ ]]; then
  echo "ファイル名を取り出せなかったため、nb には保存していません (1 行目: $filename)"
  exit 1
fi
if nb home:show "$filename" --path >/dev/null 2>&1; then
  echo "home:$filename は既にあるため保存していません。クリップボードの内容を追記してください。"
  exit 1
fi
nb home:add "$filename" --content "$body"
