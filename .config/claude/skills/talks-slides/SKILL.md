---
name: talks-slides
description: mozumasu/talks リポジトリの Slidev デッキ (slides/<日付>-<slug>/) を作る・直すときの手順と落とし穴。デッキの追加と起動、図 (インライン SVG) とアニメーションの書き方、本番だけ表示が崩れるときの対処、内容の正しさの確かめ方と参考リンク、prebuilt の作り直しと PR までを扱う。「スライドを起動して」「スライドに図を足して」「このスライド直して」「デッキを追加して」「PR だして」など、talks リポジトリのスライドを触る依頼では、編集する前にこの skill を読むこと。
---

# talks リポジトリのスライドを作る・直す

デッキは `slides/<日付>-<slug>/` にあり、`slides.md` と `pages/*.md`、`components/*.vue`、`style.css` でできている。
会社の `partnerprop` テーマは `~/src/github.com/partner-prop/slides` を `link:` で参照する。CI からは読めないので、このテーマのデッキは手元のビルド結果 (`prebuilt/<slug>/`) を配信する。理由と仕組みは `docs/adr/0002-prebuilt-decks.md` にある。

## 1. ユーザーとの進め方

- 見た目の調整は手元で直して画像で確かめ、確認用の URL を伝える。コミットと push は「PR だして」と言われてからにする。ユーザーは画面で見比べながら何度も直すので、そのたびに push すると PR の履歴が細かく増える。
- 見た目の案で迷ったら、具体的な形を 1 つ勧めてから聞く。「どうしますか」だけだと、ユーザーが案を考えることになる。
- スライドの構成、文章、図を考えるときは、先に `references/content-guidelines.md` を読む。これまでユーザーから受けた指示 (話の組み立て、文章の長さ、図の出し方、文字の大きさなど) をまとめてある。
- スライドを足すと、後ろのページ番号がずれる。報告ではずれた後の番号と URL を伝える。

## 2. デッキを追加する

1. 同じテーマの既存のデッキ (partnerprop なら `slides/2026-12-17-kubernetes-intro/`) から、`package.json`、`setup/`、`style.css`、`slides.md` の headmatter を写す。`package.json` の `link:` のパスもそのまま使える。
2. ディレクトリは `slides/<YYYY-MM-DD>-<slug>/` にする。URL の slug はディレクトリ名から日付を外したもの (`scripts/build.mjs`)。英数字とハイフンだけにする。
3. イベントと日付が決まっていなければ、日付なしのディレクトリ名 (`slides/<slug>/`) にし、headmatter に `draft: true` を書く。決まったら日付を付けて、`date:`、`event:`、`tagline` を足し、`draft` の行を消す。
4. リポジトリの直下で `nix develop -c pnpm install` を実行する (`pnpm-workspace.yaml` が `slides/*` を含むので、新しいデッキも入る)。

## 3. 起動する

ghost と portless の使い方は、グローバルの決まり (background-process) に従う。このリポジトリで変わるのは次の点。

```sh
cd slides/<ディレクトリ>
ghost run -- nix develop ../.. -c portless <slug> pnpm dev
```

- pnpm は nix のシェルにしかないので、`nix develop ../..` を挟む。
- portless の名前には slug を使う。URL は `https://<slug>.localhost:1355/<ページ番号>` になる。
- 起動したかは、`ghost log <task_id>` に「public slide show」の行が出たことと、`portless list` のルートで確かめる。
- テーマやアドオンの import が解決できない (`slidev-theme-partnerprop/...`) ときは、`~/src/github.com/partner-prop/slides` でも `pnpm install` する。

## 4. 見た目を確かめる

直したら、報告の前に必ず画像に書き出して自分の目で見る。クリックごとの状態も見る。

```sh
cd slides/<ディレクトリ>
nix develop ../.. -c pnpm exec slidev export --format png --with-clicks --range <ページ番号> --output <scratchpad>/<名前>
```

- 出力は `<ページ>-<クリック数>.png` になる。Read で開いて、重なり、はみ出し、文字の詰まりを見る。
- 書き出すたびに出力先の名前を変える。同じ名前だと古い画像を見てしまう。

### 本番のビルドで確かめる

dev サーバーでは正しいのに、公開したページで崩れる (5 章の「本番だけ表示が崩れるとき」) ことがある。疑わしいときは、本番と同じ `--base` でビルドして見る。

```sh
cd slides/<ディレクトリ>
nix develop ../.. -c pnpm exec slidev build slides.md --base /<slug>/ --out ../../.cache/prodcheck/<slug>
cd ../../.cache/prodcheck
ghost run -- python3 -m http.server <空いているポート>
```

- `http://localhost:<ポート>/<slug>/` を、Playwright (ヘッドレスの Chromium) で開いてスクリーンショットを撮る。
- `http.server` は SPA の途中のパスを返せないので、`/<slug>/` を開いてから `history.pushState` と `popstate` でページを移る。
- 見終わったら `ghost stop` でサーバーを止める。

## 5. 図と CSS の書き方

- 図はインライン SVG で描く。`viewBox` を決め、要素にクラスを付けて、色は `<style>` でテーマの変数 (`--theme-red`、`--theme-navy`、`--theme-gray-100` / `-500` / `-700`、`--theme-muted`) から取る。`role="img"` と、図の中身を文で書いた `aria-label` を付ける。
- 何枚かで使い回す図 (Kubernetes の構成図など) はコンポーネントにし、`step` などの props で出す部品を切り替える。前後のスライドで図の位置を動かしたくないときは、frontmatter に `transition: none` を書く。
- クリックで出すときは `v-click` を使う。SVG の `<g>` にも付けられる。
- フェードインは CSS の transition ではなく `@keyframes` のアニメーションで書く。先読みされたスライドは `display: none` から始まるので、transition は動かない。
- 参考リンクはデッキの共通の書き方 `<div class="refs">` (スライドの左下に固定) にそろえる。図に添えるときは、図の横か下に小さく置き、改行が入らない大きさにする。
- 文字の大きさはテーマの変数 (`--theme-font-size-body`、`--theme-font-size-caption`) を基準にする。

### 本番だけ表示が崩れるとき

- 本番のビルドでは、コンポーネントの一番外側の要素にスライドの scoped の属性が付かない。スライドの `<style>` からコンポーネントを上書きするときは `:deep()` を使うか、デッキの `style.css` でクラスを重ねて (`.k8s-arch.k8s-arch`) 強くする。
- テーマの `.slidev-layout p` などが勝つときは、`.slidev-layout .自分のクラス` のように書いて強くする。

## 6. 内容の正しさと参考リンク

- 仕組みの説明 (誰が何をするか、何がどこに保存されるか) は、公式ドキュメントで確かめてから書く。覚えている知識だけで断定しない。確かめられないことは、確かめられないと書くかユーザーに聞く。
- 参考リンクは公式のページを選び、開いて題名を確かめてから載せる。スライドに書く題名はページの題名に合わせる。
- 説明のために書いたコードや設定は例であることを報告で伝え、実際の設定に合わせるかをユーザーに聞く。
- 物語や比喩で説明するときも、図の中の動き (どの部品が何を書き込み、何が動かすか) は実際の仕組みに合わせる。

## 7. prebuilt を作り直して PR を出す

prebuilt の仕組みは `docs/adr/0002-prebuilt-decks.md` を読む。手順と落とし穴は次のとおり。

1. `main` にいたらブランチを切る。
2. **リポジトリの直下**で `nix develop -c pnpm build` を実行する。デッキのディレクトリの `pnpm build` では `prebuilt/` は更新されない。
3. コミットするのは、直したデッキのファイルと `prebuilt/<slug>/` だけにする。ビルドはほかのデッキの `prebuilt/` も書き換えるので、それが目的でなければ `git restore` で戻す。`prebuilt/<slug>/.source-hash` がソースと合わないと CI が止まる。
4. コミットメッセージと PR の説明は日本語で書き、yomiyasu スキルで推敲する。形は `feat: ✨ 〜` / `fix: 🐛 〜`。
5. `prebuilt/` がコンフリクトしたら、最新の `main` に rebase し、`prebuilt/` は `main` の側を取ってから、もう一度ビルドしてコミットする。force push はユーザーに確かめてからにする。
6. PR に画像を載せるときは、`gh` では添付をアップロードできないので、`pr-assets` ブランチ (orphan) に画像をコミットし、コミットに固定した `raw.githubusercontent.com` の URL を本文に貼る。
7. デプロイ (Cloudflare Workers) は `main` への push でだけ走る。マージ後に古い表示のままなら、CI の結果と `prebuilt/` の中身を確かめる。

## 8. デッキの公開範囲と headmatter

- `draft: true`: ビルドもせず一覧にも載せない。イベントと日付が決まっていないデッキに使う。
- `unlisted: true`: ビルドして URL では見られるが、一覧には載せない。
- 公開するときは、その行を消す。
- YAML の値に `#` を含むとき (`"TechBull mini LT &交流会! #5"`) は、コメントとして消えないように引用符で囲む。
