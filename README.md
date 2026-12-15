# 🐧 Linux Web Emulators Collection

ブラウザだけで動作する x86/ARM エミュレータコレクション — インストール不要、リンク一つで起動

[![Deploy to Cloudflare Pages](https://img.shields.io/badge/Deploy-Cloudflare%20Pages-F38020?logo=cloudflare)](https://pages.cloudflare.com/)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=github-actions)](.github/workflows/deploy.yml)

## 📦 含まれるエミュレータ

| エミュレータ | 方式 | 対応アーキテクチャ | 状態 | 特徴 |
|------------|------|------------------|------|------|
| **[v86](https://github.com/copy/v86)** | WASM JIT | x86_64 | 🔨 ビルド必要 | 最も高速・実用的、Linux/Windows/BSD対応 |
| **[JSLinux](https://github.com/jslinux/jslinux)** | Pure JS | x86, ARM, RISC-V, MIPS | ✅ 即動作 | Fabrice Bellard作、スレッド不要、どこでも動く |
| **[WebVM](https://github.com/leaningtech/webvm)** | CheerpX (WASM) | x86_64 | 🔨 ビルド必要 | コンテナイメージ直接実行、Alpine/Debian/Ubuntu/Arch |
| **[PCjs](https://github.com/jeffpar/pcjs)** | JS | 8086-Pentium | 🔨 ビルド必要 | IBM PC互換機〜初期Windows、豊富なマシン定義 |

## 🚀 クイックスタート（JSLinuxのみ）

JSLinuxはビルド不要で即座に動作します：

```bash
# リポジトリクローン
git clone --recursive https://github.com/webemu-user/linux-web-emulators.git
cd linux-web-emulators

# JSLinuxを確認
ls public/jslinux/

# ローカルサーバーで起動（Python/PHP/Node等）
cd public && python3 -m http.server 8080
# → http://localhost:8080/jslinux/ でアクセス
```

## ☁️ Cloudflare Pages へのデプロイ

### 方法 1: GitHub Actions で自動デプロイ（推奨）

1. **Cloudflare API トークン作成**
   - [Cloudflare Dashboard](https://dash.cloudflare.com/profile/api-tokens) → "Create Token"
   - 権限: `Account > Cloudflare Pages > Edit`

2. **GitHub Secrets 設定**
   - Repository Settings → Secrets → Actions → New repository secret
   - `CLOUDFLARE_API_TOKEN`: 作成したトークン
   - `CLOUDFLARE_ACCOUNT_ID`: Cloudflare アカウントID（ダッシュボードURLから確認）

3. **Push するだけ**
   ```bash
   git push origin main
   ```
   GitHub Actions が全エミュレータをビルドし、Cloudflare Pages にデプロイします。

### 方法 2: ローカルビルド + 手動デプロイ

```bash
# 必要ツール: Rust (wasm32 target), Node.js 20+

# 全ビルド（数分〜数十分かかります）
./build.sh all

# public/ ディレクトリがデプロイ対象になります
# Cloudflare Pages ダッシュボードで "Upload assets" から public/ をアップロード
```

### 方法 3: Wrangler CLI でデプロイ

```bash
npm install -g wrangler
wrangler pages deploy public --project-name=linux-web-emulators
```

## 🛠️ ローカル開発・ビルド

### 前提条件

| ツール | バージョン | 用途 |
|--------|-----------|------|
| Rust | stable + wasm32-unknown-unknown | v86 ビルド |
| Node.js | 20+ | WebVM, PCjs ビルド |
| Python 3 | 任意 | ローカルサーバー |

```bash
# Rust インストール & WASM ターゲット追加
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
rustup target add wasm32-unknown-unknown

# 個別ビルド
./build.sh v86      # v86 のみビルド（数分）
./build.sh webvm    # WebVM のみビルド
./build.sh pcjs     # PCjs のみビルド
./build.sh jslinux  # JSLinux（コピーのみ）
```

### ローカルサーバー起動

```bash
# Python
cd public && python3 -m http.server 8080

# Node.js (serve)
npx serve public -p 8080

# PHP
cd public && php -S localhost:8080
```

→ `http://localhost:8080/` でランディングページ、`/jslinux/` で JSLinux 等にアクセス

## 📁 ディレクトリ構造

```
linux-web-emulators/
├── .github/workflows/deploy.yml   # GitHub Actions CI/CD
├── _headers                       # Cloudflare Pages ヘッダー (COOP/COEP)
├── _redirects                     # Cloudflare Pages リダイレクト
├── build.sh                       # ローカルビルドスクリプト
├── index.html                     # ランディングページ
├── public/                        # デプロイ対象（ビルド後生成）
│   ├── index.html
│   ├── _headers
│   ├── _redirects
│   ├── v86/                       # v86 ビルド成果物
│   ├── jslinux/                   # JSLinux (即動作)
│   ├── webvm/                     # WebVM ビルド成果物
│   └── pcjs/                      # PCjs ビルド成果物
└── submodules/
    ├── v86/                       # v86 ソース (git submodule)
    ├── jslinux/                   # JSLinux ソース (git submodule)
    ├── webvm/                     # WebVM ソース (git submodule)
    └── pcjs/                      # PCjs ソース (git submodule)
```

## ⚙️ Cloudflare Pages 設定のポイント

### `_headers` (SharedArrayBuffer 対応)

```text
/*
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  Cache-Control: public, max-age=31536000, immutable
```

これがないと **v86 (pthreads版)** と **WebVM** が動作しません。

### ディスクイメージの配置戦略

| サイズ | 推奨 | 理由 |
|--------|------|------|
| < 25 MB | リポジトリ同梱 | Pages のファイル制限内 |
| 25 MB - 500 MB | **Cloudflare R2** | CDN配信、署名付きURLでアクセス |
| > 500 MB | 外部ストレージ | コスト最適化 |

R2 連携例（v86）:
```javascript
const emulator = new V86({
  hda: {
    url: "https://your-bucket.r2.dev/ubuntu-22.04.img",
    async: true  // ストリーミング読み込み
  }
});
```

## 🔧 トラブルシューティング

### "SharedArrayBuffer is not defined"
- `_headers` が正しく配置されているか確認
- Cloudflare Pages のカスタムヘッダー設定を確認
- ブラウザコンソールで `crossOriginIsolated` が `true` か確認

### v86 が "Failed to load WASM" 
- `.wasm` ファイルが `application/wasm` MIME type で配信されているか
- Cloudflare Pages では自動対応だが、ローカルサーバーでは設定必要

### ビルドが失敗する
- v86: Rust toolchain と wasm32 target が入っているか
- WebVM/PCjs: Node.js 20+ か、`npm ci` が通るか

## 📄 ライセンス

各エミュレータはそれぞれのライセンスに従います：
- v86: BSD-2-Clause
- JSLinux: MIT (Bellard 版は独自ライセンス)
- WebVM: MIT
- PCjs: MIT

このリポジトリの統合コード（ランディングページ、ビルドスクリプト、CI/CD）は MIT License です。

## 🤝 コントリビュート

1. Fork する
2. Feature branch 作成 (`git checkout -b feature/amazing`)
3. Commit する (`git commit -m 'Add amazing feature'`)
4. Push する (`git push origin feature/amazing`)
5. Pull Request 作成

## 📚 参考リンク

- [v86 Documentation](https://github.com/copy/v86/blob/master/docs/)
- [JSLinux Original](https://bellard.org/jslinux/)
- [WebVM Docs](https://webvm.io/)
- [PCjs Machines](https://www.pcjs.org/)
- [Cloudflare Pages Headers](https://developers.cloudflare.com/pages/configuration/headers/)
- [SharedArrayBuffer on Cloudflare](https://community.cloudflare.com/t/how-could-i-make-the-html-support-sharedarraybuffer/581161)