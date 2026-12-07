# Cloudflare Workers 公開手順

`web-release` のpushでビルド・gzip圧縮・25 MiB制限検査・Workersローカル配信テストを行います。デプロイは既定で無効です。専用Worker `godot-web-horde-hunter` を使い、既存の `godot-web-test` やDNSは変更しません。

1. Cloudflare WorkersがFreeプランであること、無料リクエスト枠を既存Workerと共有すること、同名Workerが無関係な用途で存在しないことをCloudflareダッシュボードで確認します。有料プランへの変更は行いません。
2. 限定されたAPIトークンを作成します。対象アカウントのWorkers Scripts: Editを付与し、DNS権限は付けません。トークンをチャットやファイルに貼らないでください。
3. GitHubリポジトリのSettings → Secrets and variables → Actionsで、Secretsに `CLOUDFLARE_API_TOKEN` と `CLOUDFLARE_ACCOUNT_ID` を登録します。Variablesに `CLOUDFLARE_FREE_PLAN_CONFIRMED=true`、`CLOUDFLARE_DEPLOY_ENABLED=true` を設定します。
4. 次の `web-release` へのpushで公開します。事前検査はWorker一覧を確認し、同名Workerが既に存在する場合は停止します。
5. このリポジトリによって専用Workerが作成されたことを確認した後、Variablesに `CLOUDFLARE_WORKER_CREATED_FOR_THIS_REPO=true` を設定します。それ以降はpushで更新できます。

GitHub Actionsの成功だけではブラウザ操作を確認できません。公開URLでゲームの描画・操作・音声・保存を確認してください。大きなファイルが25 MiBを超えた場合、検査が停止しデプロイしません。
