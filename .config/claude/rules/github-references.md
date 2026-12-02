# GitHub の issue と PR の参照

- **MUST**: GitHub に書く文章（PR、issue、コメント）とリポジトリの Markdown で、別のリポジトリの issue や PR を指すときは、`owner/repo#番号`（例: `partner-prop/platform-develop#1087`）か URL で書く。同じリポジトリなら `#番号` で書く。
- `repo#番号`（例: `platform-develop#1087`）の形は、GitHub ではリンクにならない。hook の `github-ref-guard` が、gh で送る前と `.md` に書いたあとに、この形を見つけて止める。
