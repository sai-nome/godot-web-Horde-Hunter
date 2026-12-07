# GitHub Actions / Cloudflare Workers 公開手順

`godot-web-test` と同様、GitHub Actions が `main` の push でビルド・gzip圧縮・25 MiB以内の検査・配信テストを実行し、専用 Worker `godot-web-horde-hunter` にデプロイします。既存の `godot-web-test` や DNS は変更しません。Cloudflare 側の Git 連携が有効な場合は、二重デプロイを避けるため、対象 Worker の Workers Builds の接続を無効にします。

Cloudflare の無料プランと利用枠を確認し、対象アカウントに限定した Workers Scripts: Edit の API トークンを作成します。秘密はチャットやファイルに貼りません。GitHub のこのリポジトリの Settings → Secrets and variables → Actions で次を登録します。

Secrets:
- `CLOUDFLARE_API_TOKEN`：対象 Worker にデプロイ可能なトークン
- `CLOUDFLARE_ACCOUNT_ID`：対象 Cloudflare アカウントの ID

Variables:
- `CLOUDFLARE_FREE_PLAN_CONFIRMED=true`：Free プランを確認した後に設定
- `CLOUDFLARE_DEPLOY_ENABLED=true`：デプロイを有効にする準備が整った後に設定
- `CLOUDFLARE_WORKER_CREATED_FOR_THIS_REPO=true`：既存の `godot-web-horde-hunter` がこのゲーム専用だと確認した後に設定

現時点では二重公開を避けるため、GitHub Actions のデプロイ処理も無効です。Workers Builds の接続を無効化し、認証と変数が登録できたら、ワークフローのデプロイ条件を有効にして `main` で実行します。その後は `main` の push で自動デプロイします。ビルド成功後、公開 URL で描画・操作・音声・実績保存を確認してください。
