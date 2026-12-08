# Terraform と provider のバージョンを上げない（一時的な制限）

HashiCorp の CI が侵害された（[HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844)、[Flatt Security の解説](https://blog.flatt.tech/entry/hashicorp_repo_compromise)）。公開済みのリリースに改ざんは見つかっていないが、これから出る Terraform 本体や provider に影響が出るおそれがある。HashiCorp の調査が落ち着くまで、プラットフォームチームは Renovate をすべて止めている。この制限は解除の連絡があるまで続く。

- **MUST NOT**: Terraform 本体と provider のバージョンを上げない。ユーザーに頼まれても、まずこの制限を伝えて止まる。
  - `terraform init -upgrade`、`terragrunt init -upgrade`、`terragrunt run-all init -upgrade`、`make upgrade` を実行しない
  - `terraform providers lock` を実行しない。`.terraform.lock.hcl` を書き換えたり消したりしない
  - `required_version`、`required_providers` の `version`、`mise.toml` や `.terraform-version` の terraform と terragrunt のバージョンを変えない
  - Terraform や provider を上げる PR（Renovate のものを含む）をマージしない。マージを勧めない
- **MUST**: lock が無いと init が provider の最新版を取ってくるので、`.terraform.lock.hcl` の無いディレクトリでは init も plan もしない。必要になったら止まり、ユーザーに伝える
- init が lock ファイルと合わずに失敗したら、lock を直さずに止まる
- 判断に迷ったら、プラットフォームチームに相談するようユーザーに伝える
