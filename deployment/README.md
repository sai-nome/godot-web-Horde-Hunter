# Cloudflare Workers 公開手順

専用 Worker `godot-web-horde-hunter` の Cloudflare Workers Builds を GitHub リポジトリに接続し、`main` の push で自動ビルド・公開します。GitHub Actions は別途ビルドを検証し、公開しません。既存の `godot-web-test` や DNS は変更しません。

Cloudflare ダッシュボードの Worker → 設定 → ビルドで以下を設定します。

| 項目 | 値 |
| --- | --- |
| リポジトリ | `sai-nome/godot-web-Horde-Hunter` |
| 本番ブランチ | `main` |
| ビルドコマンド | `bash deployment/build-web.sh` |
| デプロイコマンド | `npx wrangler deploy` |
| ルートディレクトリ | `/` |
| ビルド変数 | `NODE_VERSION=22` |

ビルド時に Godot 4.7.2 をダウンロードし、公式ファイルの SHA-256 を確認した上で Web 版を書き出します。WASM を gzip 圧縮し、25 MiB の静的ファイル上限とローカルの Workers 配信を検査してから公開します。`dist/index.wasm` は事前圧縮済みであり、`worker/index.js` が適切な HTTP ヘッダーを付けて返します。

無料プランの利用状況は Cloudflare 側で確認してください。アカウントの利用枠は他の Workers と共有されます。Cloudflare Builds で初回実行が成功しても、公開 URL で描画・操作・音声・実績保存を実際に確認する必要があります。
