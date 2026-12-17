# canon

> Claude Code に規範を守らせる。一つの marketplace に 11 個の plugin：`lockstep-*` シリーズがコードの書き方を管理し（各フレームワーク公式の最新安定版のパターンに固定）、`flow` がワークフローコマンドを提供し、`plain-chinese` が中国語の表現を管理します（平易な言葉、ネット隠語や AI 口調を禁止）。

**Languages**: [简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · **日本語**

> メンテナンス：[zhaoJian](https://www.zhaojian.net) · リポジトリ：https://github.com/zhaojiannet/canon

## これは何か

`canon`（canonical「正典・規範のやり方に従う」から）という名前の Claude Code プラグインマーケットプレイスです。下記の 11 個の独立した plugin が、役割別に 3 グループに分かれており、それぞれ別々にインストールできます：

| Plugin | 何を管理するか | どう効くか |
|---|---|---|
| **`lockstep-*`**（9 個のフレームワーク plugin） | コードの書き方：1 フレームワークにつき 1 plugin。Astro / Vue 3.5 / Nuxt UI v4 / Tailwind v4 / TypeScript / Echo v5 / sqlc / Fastify v5 / PostgreSQL をそれぞれの公式最新安定版の推奨パターンに強制し、deprecated な書き方を禁止 | `paths` に一致するファイルを扱うときに自動的に有効化 |
| **`flow`** | ワークフローコマンド `go`/`cm`/`e2e`/`pin`/`ok`/`vet`/`chk`/`msg`/`oss` | 前の 4 つは `/flow:go`、`/flow:cm`、`/flow:e2e`、`/flow:pin` で手動呼び出し。`ok` は手動でも呼べ、「方針を検証して」と言ったときにも自動で呼ばれる。`vet` は `cm` がコミット前に、`chk` は `go` が締めくくりに、`cm` がコミット前に自動で呼ぶ。`msg`、`oss` は参照ルールで、関連するときに自動で読み込まれる |
| **`plain-chinese`** | 中国語の表現：平易な中国語を強制し、ネット隠語・職場隠語・AI 口調を禁止しつつ、本物の専門用語は保持 | 一つの output-style で、有効にすると常に効く |

**なぜフレームワークを 1 つにまとめず 9 個の plugin に分けたか**：plugin はインストールの最小単位で、1 つ入れるとその skill が全部ついてきて、選べません。分けることで、プロジェクトの技術スタックに合わせて個別にインストールできます。Astro サイトなら `lockstep-astro` だけ入れればよく、使わないバックエンドのフレームワークは 1 token も消費しません（各 skill の description は Claude の skill 一覧予算を消費します）。

---

## lockstep-*（コード規範）

### 何を解決するか

コードを書いていると繰り返しこういう状況に出会います。Tailwind、Nuxt UI、Vue、TypeScript、Echo、Fastify、PostgreSQL は公式が一番直接的な書き方を提示しているのに、AI は長い会話のあと忘れて、独自 CSS を書き、公式 API を迂回し、一世代前の構文を書き始めます。気づくたびに手で直すしかありません。CLAUDE.md やグローバルメモリのようなソフトな制約は、長い会話のあとでは効きません。

`lockstep-*` は Claude Code 公式の [skill 機構](https://code.claude.com/docs/en/skills) でこれを解決します。各 skill は、有効化されるタイミングを `paths` でファイルタイプごとに限定した markdown のルール文書です。`.vue` ファイルを扱うときは Vue / Nuxt UI のルールが、`.css` を扱うときは Tailwind のルールが、`.go` を扱うときは Echo / sqlc のルールが、`migrations/*.sql` を扱うときは PostgreSQL の表設計と migration 安全のルールが context に入ります。ルールはマッチするファイルを扱うときだけ読み込まれ、context を常時占有しません。長い会話で自動 compaction が走ると、各 skill は先頭 5,000 token だけが残り、全 skill で 25,000 token の予算を共有するため、早い時点で呼ばれた skill は丸ごと落ちることがあります。

### インストール

```bash
# 1. marketplace を登録
/plugin marketplace add zhaojiannet/canon

# 2. プロジェクトの技術スタックに合わせて必要なフレームワーク plugin を入れる（例：Vue フロントエンド）
/plugin install lockstep-vue@canon
/plugin install lockstep-nuxt-ui@canon
/plugin install lockstep-tailwind@canon
/plugin install lockstep-typescript@canon

# 3. 再読み込みして有効化
/reload-plugins
```

**シナリオ別のよくある組み合わせ**：

| シナリオ | 入れるもの |
|---|---|
| Astro サイト | `lockstep-astro` + `lockstep-tailwind` + `lockstep-typescript` |
| Vue フロントエンド | `lockstep-vue` + `lockstep-nuxt-ui` + `lockstep-tailwind` + `lockstep-typescript` |
| Go バックエンド | `lockstep-echo` + `lockstep-sqlc` + `lockstep-postgres` |
| Node バックエンド | `lockstep-fastify` + `lockstep-typescript` + `lockstep-postgres` |
| 共通（全員に推奨） | `flow` + `plain-chinese` |

確認：`/plugin` を入力して **Installed** タブを開くと、入れた `lockstep-*` が見えます。さらに `What skills are available?` を Claude に聞けば skill 一覧が出ます。

### 含まれるフレームワーク plugin

| Plugin | トリガー paths | 機能 | 自動呼び出し名 |
|---|---|---|---|
| `lockstep-astro` | `**/*.astro` | Astro 7 静的優先：デフォルト zero JS、`client:visible`/`client:idle` を `client:load` より優先、`server:defer` で全ページ SSR を代替、Content Collections で `Astro.glob` を代替 | `/lockstep-astro:astro` |
| `lockstep-vue` | `**/*.vue` | Vue 3.5+ SFC：`<script setup>` + 型ベース `defineProps`/`defineEmits` + `defineModel` + `useTemplateRef` を強制。Options API / mixins を禁止 | `/lockstep-vue:vue` |
| `lockstep-nuxt-ui` | `**/*.vue` | Nuxt UI v4 コンポーネント（U 接頭辞）の使用を強制し、生の `<button>` / `<input>` / `<dialog>` の手書きを禁止 | `/lockstep-nuxt-ui:nuxt-ui` |
| `lockstep-tailwind` | `.vue/.astro/.html/.tsx/.jsx/.css` | Tailwind v4 utility-first：`<style>` ブロック / 旧 utility を禁止。`oklch()` / 括弧構文 / v4 構文を強制 | `/lockstep-tailwind:tailwind` |
| `lockstep-typescript` | `.ts/.tsx` | TypeScript 7 strict：strict は 7 のデフォルトで無効化しない。`unknown` + 絞り込みで `any` を代替、const オブジェクトで enum を代替、ES module で namespace を代替。7 で削除された `baseUrl` / `target es5` / `outFile` は書き換える | `/lockstep-typescript:typescript` |
| `lockstep-echo` | `**/*.go` | Echo v5 エラー処理：`HTTPError` + 集中型 `HTTPErrorHandler`、`errors.Is`/`errors.As`、`%w` wrap、graceful shutdown | `/lockstep-echo:echo` |
| `lockstep-sqlc` | `queries/*.sql, sqlc.yaml` | sqlc codegen：SQL を源とし、生成された `Querier` を通す。手書きの `database/sql` を禁止 | `/lockstep-sqlc:sqlc` |
| `lockstep-fastify` | `.ts/.tsx/.js/.mjs`（fastify を import しているかは問わない） | Fastify v5：カプセル化された plugin、`fastify-plugin` (fp) でスコープをまたぐ、JSON schema 検証で手書きを代替 | `/lockstep-fastify:fastify` |
| `lockstep-postgres` | `migrations/`、`schema/`、`migrate/`、`sqitch/` 下の `*.sql` | PostgreSQL 表設計 + migration 安全（統合）：snake_case + BIGSERIAL/UUID + timestamptz + 外部キー ON DELETE の明示；トランザクション包囲 + NOT NULL 追加は 3 ステップ + `CREATE INDEX CONCURRENTLY` + 破壊的操作は事前承認 | `/lockstep-postgres:postgres` |

有効化の方法：

- **自動**：`paths` にマッチするファイルを扱うとき、Claude が対応する skill を自動的に context に読み込みます（日常はほぼこれで、コマンドを手で打つことはまずありません）
- **手動**：`/lockstep-<フレームワーク>:<skill>`、例：`/lockstep-echo:echo`

### ワークフローコマンド：flow（手動トリガー）

`flow` plugin は手動トリガーのワークフローコマンドを 4 つ含みます。`disable-model-invocation: true` を設定しており、`/` を入力したときだけ呼び出され、Claude が自動トリガーすることはなく、description も context に入りません——`/` メニューのラベルでしかありません。`vet` と `chk` は会話が見えないサブエージェントで動くチェッカーで、Claude が自分で呼ぶことができます。`cm` は毎回のコミット前に `vet` を呼び、`chk` は `go` が締めくくりに、`cm` がコミット前に呼びます。`ok` は方針の検証用で、手動で呼ぶほか、「方針を検証して」と言ったときに Claude が自分で呼びます。`msg` と `oss` は参照ルールです。前者はコミットメッセージの書き方、後者はオープンソースプロジェクトを調査するときの基準で、Claude が関連すると判断したとき自動で読み込み、手動で呼ぶこともできます。

```bash
/plugin install flow@canon
/reload-plugins
```

| コマンド | 機能 | 呼び出し |
|---|---|---|
| `go` | タスク全体を貫く作業規律：着手前に公式の最新ドキュメントを確認し、その場しのぎより最善の方法を選ぶ。変更が複数のモジュールにまたがる、またはデータ構造や外部インターフェースに触れるときは、先に方針を書いて確認を待つ。セキュリティに関わるときは能動的に防御し、既知の脆弱性を残さない。何かが壊れたときはごまかしたり迂回したりしない。自分のミスは正直に引き受ける。締めくくりに変更した挙動を実際に動かし、`chk` でタスクの原文と照合し、コードを変更したら `/code-review` を実行して、実際に誤動作する指摘は直し提案だけの指摘は一覧で伝えてから完了を報告する。e2e が今回の変更によるアプリのバグを報告したら `pin` で直すよう促す。作業が未完了なら、成功を装わず正直に報告する | `/flow:go` |
| `cm` | 現在の変更を規約どおりにコミット：このセッションで受け入れ確認がまだなら先に `chk` を呼び、コードが `/code-review` を通っていなければ知らせる。既定では 1 コミットにまとめ、互いに無関係な 2 つの変更だけを分ける。各コミットの前に gitleaks でステージ済みの差分のシークレットを検査し（未インストールなら docker イメージを使う）、`vet` を 1 回呼んでメッセージを照合する。コミット後に結果を一覧する。`/flow:cm push` と入力したときはコミット後にそのまま push し、`push` を付けなければ指示があるまで push しない | `/flow:cm` |
| `e2e` | 既存のアカウントと環境で現在のプロジェクトを全量 E2E テスト：プロジェクトを読んでプロファイル化（入口、アカウント、副作用レベル、バックアップ／復元、業務ルール）→ 計画を書いてレビュー待ち → 公式 `playwright-cli` skill で Playwright spec を生成 → 全ページの横断スモーク → 独立コンテナで実行し（イメージと Playwright は構築時点の最新版；テストはファイル単位で並列実行し、同じ共有データに触れるテストはテストロックで順番待ち。複数のセッションがコンテナを共用するときは実行を順番待ちにし、実行ごとに出力ディレクトリを分ける）→ 再試行で通った不安定なテストと前回から失敗しているテストは報告のみ、新しい失敗は分類してから修正し、直したものをまとめて 1 回だけ再実行（アプリのバグは報告のみ、修正しない）→ レポート。普段のコード変更後は `/flow:e2e run`：プロファイルの「変更 → テスト」対応表を引いて関連 spec と全 `@critical` テストだけを実行し、全量は `run all` のときだけ。選ばれたテストが 200 件または 15 分を超えそうなら先に確認する。ログイン状態が有効なら再ログインを省く。計画の各シナリオに状態を持たせ、セッションをまたいで続行、終了時に「未着手」と「生成済み」は 0 でなければならない。対象プロジェクトに増えるのは `e2e/` ディレクトリと `.gitignore` の 1 行だけ；ホストには Playwright 関連を一切インストールしない | `/flow:e2e` |
| `pin` | 目視では確認しにくい UI バグ（タイミング、断続的、複数ステップの操作）を 1 つ固定してから修正：まず Playwright spec で再現し、再現率から実行回数を決める → 手順を最小化し仮説を挙げる → `error-context.md` と trace で原因を特定 → アプリのコードを修正 → 対応表から選んだ関連 spec と `@critical` だけを実行し、全量は流さない。spec は `e2e/tests/repro/` に回帰テストとして残す。アサーションの変更、バックアップコマンドがない場合、3 回続けて直らない場合は止まって確認する。コンテナは `e2e` と同じ構成を使う | `/flow:pin` |
| `ok` | 方針の検証：方針や結論に含まれる確認可能な主張（バージョン番号、API、パス、現状、因果関係、引用）を 1 つずつ挙げ、実行して確かめる、コードを読む、一次情報に当たる、の順で照合する。各項目に「確認済み」「誤り」「検証不能」のいずれかと根拠を付け、最後に方針のどこを直すべきかを書く。検証のみで、方針の実施はしない。引数なしのときは、このセッションで直近に出した方針を検証する。「方針を検証して」と言ったとき Claude が自動で呼ぶ | `/flow:ok` |
| `vet` | コミット前のチェック：プラグイン同梱の `vetter` サブエージェントに渡す。会話が見えず、diff とメッセージ草稿だけを受け取って一文ずつ照合する。diff に対応しない文、リポジトリで見つからない番号参照、開発の経緯を語る文、コードを言い換えただけのコメント、中国語以外の文に加え、変更箇所のブロックを読んで、変更で成り立たなくなった既存コメントと、呼び出し元が見つからない新規の互換・フォールバック分岐を指摘し、それぞれそのまま使える修正案を付ける。報告のみでファイルは変更しない。`cm` が毎コミット前に呼ぶほか、作業途中にコメントと分岐だけ確認したいときは直接呼べる | `/flow:vet` |
| `chk` | タスクに照らした受け入れ確認：タスクを入力する必要はなく、Claude Code のセッション記録からあなたの原文（入力した文、引数付きコマンドの引数、質問ダイアログで選んだ回答。コンパクト後も残る）を取り出す。対象は現在のセッションで、そこに原文がないときだけ、同じプロジェクトで前回のコミット以降に発言した別セッションを使い、複数あればダイアログで選ぶ。原文はプラグイン同梱の `checker` サブエージェントに渡る。サブエージェントは会話が見えず、原文と現在の変更（`git status`、`git diff HEAD`、未追跡の新規ファイル）だけを見て、原文から要求を拾って 1 つずつ照合し（後の発言が前の発言より優先）、未実施の要求、誤って実装された要求、タスクにない余分な挙動を指摘し、対応をダイアログで尋ねる。テストのない挙動、別セッションが作業ツリーに残した変更、確認できない要求は備考に 1 行ずつ書くだけで、問題には数えない。スタイルやタスク外のバグは対象外で、それらは `/code-review` が扱う。サブエージェントに編集ツールはなく、直すかどうかはあなたが選ぶ。`jq` が必要。`go` が締めくくりに、`cm` がコミット前に自動で呼ぶほか、引数なしで直接呼べる | `/flow:chk` |
| `msg` | コミットメッセージの書式と禁止事項：subject は `<type>(<scope>): <desc>`、body は what と why を書き how は書かない、1 コミットに 1 つの問題。ブランド名、読者への説教、文学的な修辞、失敗した試行の物語、会話の残滓、PR のメタ言語は禁止。会話の残滓の反例と合格例を添える。メッセージを書く・確認するとき Claude が自動で読み込み、`cm` はこれに従って起草する | `/flow:msg` |
| `oss` | オープンソースプロジェクトの調査・選定・比較の基準：star 1k 未満は候補外。2 位・3 位は 1 位との差が 2k 以内か 1 位の半分以上であること。著名・大手・公式推奨のプロジェクトは例外とし、その旨を明記する。star は `gh api` でその場で確認し数字を添える。候補ごとに、なりすまし、star の水増し、非公式スクリプトの実行や認証情報の入力を求めるインストール手順、難読化コードや出所不明のバイナリ、1 年以上コミットなしを確認し、該当すれば理由を明記して除外する。レポートはまず推薦を書き、候補ごとに数字・合う点・足りない点を書く。ライブラリやツールの調査・選定・推薦を求められたとき Claude が自動で読み込む | `/flow:oss` |

どのコマンドも同じレイアウトで報告します。1 行目に結論、その下に問題やテーマごとに 1 ブロック、太字の見出しの下に 1 行 1 項目。表・番号・縦線区切りは使わず、調査の経緯や締めのまとめも書きません。あなたに決めてもらうことは、報告のあとに質問ボックスで聞きます。

> これらは作者個人のワークフローコマンドです。`go` は誰でも使える一般的な規律です。`cm` のコミットメッセージ書式は `msg` で定義しているので、`msg` を書き換えれば自分のコミット規約に差し替えられます。`e2e` は計画・生成・修復に公式 `playwright-cli` skill（コンテナがプロジェクトの `e2e/` 内に導入）を使います。実行環境の構築は `plugins/flow/skills/e2e/references/runner.md` を参照。`pin` はこのコンテナと `references/` の原因特定・タイミングの資料を `e2e` と共用します。

---

## plain-chinese（平易な中国語）

### 何をするか

Claude Code に平易な中国語を強制し、ネット隠語と職場隠語（根因、二开、兜底、对齐、抓手、闭环、赋能、沉淀、链路、落地……）を禁止しつつ、本物の専門用語（解耦、幂等、并发、复用……）は保持して、行き過ぎないようにします。さらに AI 特有の作り口調や口癖（底层逻辑、本质上、「不是 X 而是 Y」というマウント構文、「综上所述」というまとめ口調……）も専門に管理します。

中核は一つの [output-style](https://code.claude.com/docs/en/output-styles) です。output-style は Claude Code のシステムプロンプトを直接書き換えるため、CLAUDE.md（ユーザーメッセージ層）より制約力が強く、現時点で Claude の言い回しを安定して左右できる唯一の公式手段です。

はっきり言っておくべきこと：**100% 根絶できる方法は存在しません**。モデルは確率的にテキストを生成するもので、プロンプトによる制約は「強い傾向」であって、ハードなフィルターではありません。この plugin は制約力が最も強いソフトな手段を使っており、この種の語をほぼ絶滅させられますが、たまに 1〜2 個漏れることはあり得ます。

### インストール

```bash
# marketplace を登録済みならこのステップは飛ばす
/plugin marketplace add zhaojiannet/canon

# 平易な中国語 plugin をインストール
/plugin install plain-chinese@canon
/reload-plugins
```

### 有効化

この plugin の output-style は `force-for-plugin: true` を設定しているので、**インストールして有効にすれば自動的に効き、手動で選ぶ必要はありません**。現在の output-style 設定を上書きします。

> 会話の途中で output-style を切り替えると、次のメッセージから新しいスタイルで応答します（v2.1.251 より前は `/clear` するか新しい会話を始めるまで反映されませんでした）。plugin の output-style ファイルを編集したら、`/reload-plugins` を実行するか Claude Code を再起動します。

一時的に切りたいとき：`/plugin` の中で `plain-chinese` を無効化します。自分で output-style を手動管理したいとき（自動強制ではなく）：`plugins/plain-chinese/output-styles/plain-chinese.md` の中の `force-for-plugin: true` を削除し、`/config` → Output style で手動選択に切り替えます。

> 注意：`/output-style` コマンドは Claude Code v2.1.73 で deprecated、v2.1.91 で削除されましたが、v2.1.269 で `/output-style [name]` として再追加され、スタイルの一覧表示と切り替えができます。`/config` → Output style でも選べます。

---

## 旧版からの移行

### v0.5（`canon` / `canon-chinese` の 2 つの統合 plugin）から

v0.5 ではフレームワーク skill を全部 `canon` という 1 つの plugin にまとめていました。v0.6 では `lockstep-*` シリーズ（1 フレームワーク 1 plugin、シナリオ別に個別インストール）に分割し、ワークフローを `flow` として独立させ、中国語 plugin を `plain-chinese` に改名しました。

```bash
# 1. marketplace を更新
/plugin marketplace update canon

# 2. 古い統合 plugin をアンインストール
/plugin uninstall canon@canon
/plugin uninstall canon-chinese@canon

# 3. プロジェクトの技術スタックに合わせて新 plugin をインストール（上記「シナリオ別のよくある組み合わせ」参照）
/plugin install flow@canon
/plugin install plain-chinese@canon
/plugin install lockstep-vue@canon      # 必要に応じて、プロジェクトで使うフレームワークを
/reload-plugins
```

コマンド名の変化：`/canon:vue` → `/lockstep-vue:vue`；`/canon:go` → `/flow:go`；`/canon:cm` → `/flow:cm`。`pg-schema` と `pg-migrate` は `lockstep-postgres`（1 つの `postgres` skill）に統合されました。

### さらに古い `lockstep-run` から

この repo はさらに以前 `claude-skills`、marketplace は `lockstep-run` という名前でした。まず `/plugin uninstall lockstep-run@lockstep-run` + `/plugin marketplace remove lockstep-run` を実行し、その後上記のように `canon` を登録してインストールします。

## How it works

各 `lockstep-*` の skill は markdown のルール文書で、次を含みます：核心原則、禁止項目 + 簡潔な理由、旧 API → 新 API の対応表、表現できないときは迂回せず報告する STOP シグナル、シナリオ別ルール、書き終えたあとの自己チェック用 grep リスト。Claude は `paths` にマッチするファイルを扱うときだけ該当する SKILL.md を context に読み込みます。常時占有するのではなく、必要なときに読み込みます。

`plain-chinese` の output-style は、禁止語の対応表、AI 口癖リスト、専門用語のホワイトリスト、セルフチェックリストをシステムプロンプトに追加し、毎ターンの返信で効きます。

## Development

ローカル読み込み（開発・デバッグ用、インストール不要）。各 plugin は独立したディレクトリなので、必要な分だけ `--plugin-dir` を渡します：

```bash
cd <あなたのプロジェクト>
claude --plugin-dir ~/Cores/Projects/canon/plugins/lockstep-vue \
       --plugin-dir ~/Cores/Projects/canon/plugins/flow \
       --plugin-dir ~/Cores/Projects/canon/plugins/plain-chinese
```

SKILL.md の編集は現在のセッションにすぐ反映されます。output-style や hooks など他のコンポーネントを編集したら、起動中の Claude Code で `/reload-plugins` を実行します。構造を検証するには：`claude plugin validate .`（marketplace.json を検証）+ 各 plugin に対して `claude plugin validate ./plugins/<plugin>`（plugin.json と skill frontmatter を検証）。

> 注意：skill の `description` に `": "`（コロン + 空白）を入れないでください。YAML がネストしたマッピングとして解釈し、frontmatter 全体のパースが失敗します。

公式リファレンス：[Skills](https://code.claude.com/docs/en/skills) / [Plugins](https://code.claude.com/docs/en/plugins) / [Plugin Marketplaces](https://code.claude.com/docs/en/plugin-marketplaces) / [Output styles](https://code.claude.com/docs/en/output-styles)。

## 名前の由来

`canon` は canonical——「正典・規範のやり方に従う」から取りました。コードは公式の規範どおりに書き、中国語は平易な規範どおりに話す。

フレームワークシリーズの接頭辞 `lockstep`（「歩調を揃えて進め」）は「公式バージョンと歩調を合わせる」という意味です。この名前には一つの来歴があります。改名するとき、私の親友、薛貴文（通称：跑哥／パオゴー）を思い出しました。大学の軍事訓練で、教官が真顔で彼に系全員の号令をかけさせたとき、彼は「齐步走（歩調をそろえて進め）」と言うべきところを N 回連続で「齐步跑（歩調をそろえて走れ）」と叫び、その日から伝説の跑哥（走る兄貴）になりました。`lockstep` は一度引退しかけましたが、最後はフレームワーク plugin の接頭辞として残りました。

## License

MIT
