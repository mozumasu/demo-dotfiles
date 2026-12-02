# GitHub の issue と PR の参照

- **MUST**: GitHub に書く文章（PR、issue、コメント）とリポジトリの Markdown で、別のリポジトリの issue や PR を指すときは、`owner/repo#番号`（例: `partner-prop/platform-develop#1087`）か URL で書く。同じリポジトリなら `#番号` で書く。
- `repo#番号`（例: `platform-develop#1087`）の形は、GitHub ではリンクにならない。hook の `github-ref-guard` が、gh で送る前と `.md` に書いたあとに、この形を見つけて止める。
- **MUST**: commit のハッシュは、`[616bda8](https://github.com/owner/repo/commit/<40 桁のハッシュ>)` のように Markdown のリンクにする。バッククォートで囲んだり、全角の文字（「（」「、」など）に直接くっつけたりすると、GitHub はリンクにしない（GitHub の Markdown の API で変換して確かめた）。別のリポジトリの commit は、ハッシュだけではリンクにならない（platform-develop の文脈で partner-prop-infra の commit のハッシュを変換して確かめた）ので、URL で指す。`github-ref-guard` がこの 2 つの書き方も止める。
