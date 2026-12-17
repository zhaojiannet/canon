# canon

> 讓 Claude Code 守規範。一個 marketplace 下 11 個插件：`lockstep-*` 系列管程式碼寫法（鎖定各框架官方最新穩定版的做法），`flow` 管工作流命令，`plain-chinese` 管中文表達（平實大白話、嚴禁網路黑話和 AI 腔）。

**Languages**: [简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

> 維護：[zhaoJian](https://www.zhaojian.net) · 倉庫：https://github.com/zhaojiannet/canon

## 這是什麼

一個 Claude Code 插件市場，名字叫 `canon`（取 canonical，「按正典/規範做法來」）。下面 11 個獨立插件，按職責分三類，各裝各的：

| 插件 | 管什麼 | 怎麼生效 |
|---|---|---|
| **`lockstep-*`**（9 個框架插件） | 程式碼寫法：一框架一插件，強制 Astro / Vue 3.5 / Nuxt UI v4 / Tailwind v4 / TypeScript / Echo v5 / sqlc / Fastify v5 / PostgreSQL 用各自官方最新穩定版的推薦做法，禁用已廢棄寫法 | 處理符合 `paths` 的檔案時自動啟用 |
| **`flow`** | 工作流命令 `go`/`cm`/`e2e`/`pin`/`ok`/`vet`/`chk`/`msg`/`oss` | 前四個手動呼叫 `/flow:go`、`/flow:cm`、`/flow:e2e`、`/flow:pin`；`ok` 可以手動敲，說「驗證你的方案」時也會自動呼叫；`vet` 由 `cm` 在提交前自動呼叫，`chk` 由 `go` 在收尾時、`cm` 在提交前自動呼叫；`msg`、`oss` 是規則參考，相關時自動載入 |
| **`plain-chinese`** | 中文表達：強制平實中文，禁網路黑話、職場黑話和 AI 腔，保留真正的專業術語 | 一個 output-style，啟用後一直生效 |

**為什麼框架拆成 9 個插件、而不是打包成一個**：插件是最小安裝單元，裝一個就把它的 skill 全帶來、裝的人挑不了。拆開後才能按專案技術棧單獨裝——寫 Astro 站的專案只裝 `lockstep-astro`，用不到的後端框架一個 token 不佔（每個 skill 的描述會佔 Claude 的 skill 清單預算）。

---

## lockstep-*（程式碼規範）

### 解決什麼問題

寫程式碼反覆遇到這種情形：Tailwind、Nuxt UI、Vue、TypeScript、Echo、Fastify、PostgreSQL 官方明明給了最直接的寫法，AI 在長會話之後轉頭就忘，自己造 CSS、繞過官方 API、寫上一代舊語法。每次發現都得手動糾正一遍。CLAUDE.md、全域 memory 這種軟約束在長會話後壓不住。

`lockstep-*` 用 Claude Code 官方的 [skill 機制](https://code.claude.com/docs/en/skills) 解決：每個 skill 是一份 markdown 規則文件，用 `paths` 按檔案類型限定何時啟用——處理 `.vue` 檔案時 Vue / Nuxt UI 規則進 context，處理 `.css` 時 Tailwind 規則進 context，處理 `.go` 時 Echo / sqlc 規則進 context，處理 `migrations/*.sql` 時 PostgreSQL 表設計與遷移安全規則進 context。規則只在處理匹配的檔案時才載入，不長期佔用 context；長會話自動壓縮後，每個 skill 只保留前 5,000 token，所有 skill 共用 25,000 token 預算，呼叫較早的可能被整個丟掉。

### 安裝

```bash
# 1. 註冊 marketplace
/plugin marketplace add zhaojiannet/canon

# 2. 按專案技術棧裝需要的框架插件（範例：Vue 前端）
/plugin install lockstep-vue@canon
/plugin install lockstep-nuxt-ui@canon
/plugin install lockstep-tailwind@canon
/plugin install lockstep-typescript@canon

# 3. 重新載入使其生效
/reload-plugins
```

**按場景的常見組合**：

| 場景 | 裝哪些 |
|---|---|
| Astro 企業站 | `lockstep-astro` + `lockstep-tailwind` + `lockstep-typescript` |
| Vue 前端 | `lockstep-vue` + `lockstep-nuxt-ui` + `lockstep-tailwind` + `lockstep-typescript` |
| Go 後端 | `lockstep-echo` + `lockstep-sqlc` + `lockstep-postgres` |
| Node 後端 | `lockstep-fastify` + `lockstep-typescript` + `lockstep-postgres` |
| 通用（建議都裝） | `flow` + `plain-chinese` |

驗證：輸入 `/plugin` 進 **Installed** 分頁，能看到裝的 `lockstep-*`。再用 `What skills are available?` 讓 Claude 列出 skill。

### 包含的框架插件

| 插件 | 觸發 paths | 功能 | 自動呼叫名 |
|---|---|---|---|
| `lockstep-astro` | `**/*.astro` | Astro 7 靜態優先：預設 zero JS、`client:visible`/`client:idle` 優於 `client:load`、`server:defer` 替代全頁 SSR、Content Collections 替代 `Astro.glob` | `/lockstep-astro:astro` |
| `lockstep-vue` | `**/*.vue` | Vue 3.5+ SFC：強制 `<script setup>` + 類型化 `defineProps`/`defineEmits` + `defineModel` + `useTemplateRef`；禁 Options API / mixins | `/lockstep-vue:vue` |
| `lockstep-nuxt-ui` | `**/*.vue` | 強制用 Nuxt UI v4 元件（U 前綴）而非手寫 raw `<button>` / `<input>` / `<dialog>` | `/lockstep-nuxt-ui:nuxt-ui` |
| `lockstep-tailwind` | `.vue/.astro/.html/.tsx/.jsx/.css` | Tailwind v4 utility-first：禁 `<style>` 區塊 / 舊 utility；強制 `oklch()` / 圓括號語法 / v4 語法 | `/lockstep-tailwind:tailwind` |
| `lockstep-typescript` | `.ts/.tsx` | TypeScript 7 strict：strict 在 7 裡是預設值、不許關；`unknown` + 收窄替代 `any`，const 物件替代 enum，ES module 替代 namespace；7 移除的 `baseUrl` / `target es5` / `outFile` 一律改寫 | `/lockstep-typescript:typescript` |
| `lockstep-echo` | `**/*.go` | Echo v5 錯誤處理：`HTTPError` + 集中 `HTTPErrorHandler`、`errors.Is`/`errors.As`、`%w` wrap、graceful shutdown | `/lockstep-echo:echo` |
| `lockstep-sqlc` | `queries/*.sql, sqlc.yaml` | sqlc codegen：SQL 為源、走產生的 `Querier`、禁手寫 `database/sql` | `/lockstep-sqlc:sqlc` |
| `lockstep-fastify` | `.ts/.tsx/.js/.mjs`（不區分是否 import fastify） | Fastify v5：封裝式 plugin、`fastify-plugin` (fp) 跨作用域、JSON schema 驗證替代手寫 | `/lockstep-fastify:fastify` |
| `lockstep-postgres` | `migrations/`、`schema/`、`migrate/`、`sqitch/` 下 `*.sql` | PostgreSQL 表設計 + 遷移安全（合併）：snake_case + BIGSERIAL/UUID + timestamptz + 外鍵 ON DELETE；交易包裹 + NOT NULL 加欄分三步 + `CREATE INDEX CONCURRENTLY` + 破壞性操作先審批 | `/lockstep-postgres:postgres` |

啟用方式：

- **自動**：處理匹配 `paths` 的檔案時 Claude 自動載入對應 skill 進 context（日常主要靠這個，幾乎不用手敲命令）
- **手動**：`/lockstep-<框架>:<skill>`，例如 `/lockstep-echo:echo`

### 工作流命令：flow（手動觸發）

`flow` 插件含四個手動觸發的工作流命令，設了 `disable-model-invocation: true`：只在你輸入 `/` 時手動呼叫，Claude 不會自動觸發，description 也不進 context、只當 `/` 選單裡的標籤。`vet` 和 `chk` 是兩個檢查器，在看不到對話的子代理裡跑，Claude 可以自己呼叫：`cm` 在每個 commit 前呼叫 `vet`，`go` 在收尾時、`cm` 在提交前呼叫 `chk`。`ok` 用來驗證方案，可以手動敲，你說「驗證你的方案」時 Claude 也會自己呼叫。`msg` 和 `oss` 是規則參考：前者是 commit message 的寫法，後者是調研開源專案的門檻，Claude 判斷相關時自動呼叫，也可以手動敲。

```bash
/plugin install flow@canon
/reload-plugins
```

| 命令 | 做什麼 | 呼叫 |
|---|---|---|
| `go` | 一套貫穿任務的工作紀律：開始幹活先查官方最新文件再動手、選最佳方案不選臨時做法，改動跨模組、動資料結構或對外介面時先寫方案等你看過；涉及安全時主動防護、不留已知漏洞；遇到問題不糊弄、不繞過；做錯時誠實承認；收尾時把改到的行為實際跑一遍，先呼叫 `chk` 按任務原話驗收，改了程式碼再跑 `/code-review`，會出錯的修掉、只是建議的列給你，然後才報告完成；e2e 報出這次改動引起的應用 bug 時提醒你用 `pin` 修；有遺留時如實交代、不謊報完成 | `/flow:go` |
| `cm` | 按規範提交當前改動：本會話沒驗收過就先呼叫 `chk`，程式碼沒跑過 `/code-review` 再提醒你；預設一個 commit，只有互不相干的兩件事才分開；每個 commit 前用 gitleaks 查暫存區的金鑰（本機沒裝就用 docker 映像），呼叫一次 `vet` 核對 message；提交完列出結果；敲 `/flow:cm push` 時提交完直接推送，不帶 `push` 就等你說了才推 | `/flow:cm` |
| `e2e` | 用現有帳號和環境給當前專案做全量端到端測試：先讀專案出畫像（入口、帳號、副作用分級、備份恢復、業務口徑）→ 出計畫等你審 → 按官方 `playwright-cli` skill 生成 Playwright spec → 每頁橫切面冒煙 → 獨立容器裡跑（映像檔和 Playwright 搭建時取當時的最新版；測試按檔案平行跑，會互相踩資料的測試用測試鎖排隊；幾個會話共用容器時排隊跑，每次執行有自己的輸出目錄）→ 重試才過的偶發和上次就失敗的只報告，新失敗先定性再修，改完一起複跑一次就收（應用 bug 只報不改）→ 出報告。平時改完程式碼用 `/flow:e2e run`：按畫像裡的「改動 → 測試」對照表只跑相關 spec 加全部 `@critical` 關鍵測試，`run all` 才跑全量；挑出超過 200 條或預計超過 15 分鐘先問你；登入狀態還在就跳過重新登入。計畫裡每條場景帶狀態，跨會話續做，收尾「待做」和「已生成」必須為 0。被測專案只多一個 `e2e/` 目錄和一行 `.gitignore`，宿主機不裝任何 Playwright 元件 | `/flow:e2e` |
| `pin` | 把一個肉眼難確認的介面 bug（時序、偶發、多步互動）釘住再修：先寫 Playwright spec 重現，按重現率決定跑幾次 → 縮到最少步驟、列假設 → 按 `error-context.md` 和 trace 定位 → 改應用程式碼 → 按對照表只跑相關 spec 和 `@critical`，不跑全量。spec 留在 `e2e/tests/repro/` 作回歸。改斷言、缺備份命令、連續 3 次修不好時停下問你。容器沿用 `e2e` 的搭法 | `/flow:pin` |
| `ok` | 驗證方案：把方案或結論裡可核實的說法逐條列出來（版本號、API、路徑、現狀、因果、引用），按實跑、讀程式碼、一手來源的先後核對，每條標已證實、被推翻或沒法驗證並附證據，最後寫出方案要跟著改的地方。只驗證，不實施。不帶參數時驗證本會話最近給出的那份方案。說「驗證你的方案」時 Claude 自動呼叫 | `/flow:ok` |
| `vet` | 提交前把關：交給插件自帶的 `vetter` 子代理，它看不到對話，只拿 diff 和 message 草稿逐句核對，標出指不到 diff 的句子、倉庫裡找不到的編號、講開發經過的句子、只複述程式碼的註解、非中文，還會讀改動所在的程式碼區塊，標出被改動弄得不再成立的舊註解、找不到呼叫方的新增相容或回退分支，每條附可直接照抄的改法。只報告不改檔案。`cm` 每個 commit 前自動呼叫；寫程式中途也可以直接敲它只查註解和分支 | `/flow:vet` |
| `chk` | 按任務驗收：不用輸入任務，它從 Claude Code 的會話記錄裡取你的原話（你打的字、帶參數命令的參數、提問框裡選的答案；會話壓縮過也還在），取當前會話；當前會話裡沒有原話時，才用本專案上次提交之後說過話的別的會話，有幾個就彈框讓你選。原話交給插件自帶的 `checker` 子代理，它看不到對話，只拿原話和當前改動（`git status`、`git diff HEAD`、未追蹤的新檔案），從原話裡挑出要求逐條核對（後說的推翻先說的），標出沒做的、做錯的、任務沒要求卻多做的行為，再彈框問你怎麼處理。沒有測試覆蓋的行為、別的會話留在工作區的改動、沒法核對的要求只在備註裡各寫一行，不算問題。不查風格和任務外的 bug，那些歸 `/code-review`。子代理沒有編輯工具，改不改由你選。需要 `jq`。`go` 收尾時、`cm` 提交前自動呼叫；也可以直接敲，不帶參數 | `/flow:chk` |
| `msg` | commit message 的格式和禁忌：subject 用 `<type>(<scope>): <desc>`，body 講 what 和 why 不講 how，一個 commit 只講一個問題；禁止品牌名、受眾化說教、文學修辭、失敗迭代敘事、對話殘留、PR 元語言；附對話殘留的反例和合格例。寫或審 message 時 Claude 自動呼叫，`cm` 起草時按它寫 | `/flow:msg` |
| `oss` | 調研、選型、對比開源專案的門檻：star 少於 1k 不進候選；第 2、3 名與第 1 名差距不超 2k 或不低於一半，知名、大廠、官方推薦的例外要寫明；star 當場用 `gh api` 查並附數字；逐個核對冒名、刷 star、安裝要跑非官方腳本或索要憑證、混淆程式碼和來路不明的二進位、一年無提交，命中即剔除並寫明原因；報告先寫推薦哪個，再逐個寫數據、適合和不足。要調研、選型、推薦函式庫或工具時 Claude 自動呼叫 | `/flow:oss` |

所有命令給你的匯報用同一種排版：第一行寫結論，每個問題或每類內容一塊，粗體標題下面一行寫一項；不用表格、編號和豎線分隔，不寫排查經過和收尾總結；要你定的事，匯報完用提問框問。

> 這些是作者的個人工作流命令。`go` 是通用紀律，誰裝都能用；`cm` 的 commit message 格式由 `msg` 定義，改 `msg` 就能換成自己的提交規範；`e2e` 用官方 `playwright-cli` skill 做規劃 / 生成 / 修復（由容器裝進專案的 `e2e/` 內），執行環境搭法見 `plugins/flow/skills/e2e/references/runner.md`；`pin` 與 `e2e` 共用這個容器和 `references/` 下的定位、時序參考。

---

## plain-chinese（樸素中文）

### 做什麼

強制 Claude Code 用平實中文，禁網路黑話與職場黑話（根因、二開、兜底、對齊、抓手、閉環、賦能、沉澱、鏈路、落地……），同時保留真正的專業術語（解耦、冪等、並行、複用……），不矯枉過正。還專門管 AI 自造腔和口頭禪（底層邏輯、本質上、「不是 X 而是 Y」拉踩句式、「綜上所述」總結腔……）。

核心是一個 [output-style](https://code.claude.com/docs/en/output-styles)。output-style 直接改 Claude Code 的系統提示詞，比 CLAUDE.md（使用者訊息層）約束力更強，是目前唯一能穩定影響 Claude 措辭的官方手段。

需要說清楚：**沒有任何方法能 100% 杜絕**。模型是機率生成文字，提示詞約束是「強烈傾向」而非硬過濾。這個插件用的是約束力最強的軟辦法，能讓這類詞幾乎絕跡，但偶爾仍可能漏一兩個。

### 安裝

```bash
# marketplace 已註冊的話跳過這步
/plugin marketplace add zhaojiannet/canon

# 裝樸素中文插件
/plugin install plain-chinese@canon
/reload-plugins
```

### 啟用

這個插件的 output-style 設了 `force-for-plugin: true`，**裝完啟用就自動生效，不用手動選**。它會覆蓋你當前的 output-style 設定。

> 會話中途切換 output-style，從下一則訊息起就按新風格回覆（v2.1.251 之前要 `/clear` 或開新會話才生效）。改了插件裡的 output-style 檔案，要執行 `/reload-plugins` 或重新啟動 Claude Code。

想暫時關掉：在 `/plugin` 裡停用 `plain-chinese`。想自己手動管理 output-style（而不是自動強制）：把 `plugins/plain-chinese/output-styles/plain-chinese.md` 裡的 `force-for-plugin: true` 刪掉，改用 `/config` → Output style 手動選。

> 注意：`/output-style` 命令曾在 Claude Code v2.1.73 棄用、v2.1.91 移除，v2.1.269 又加回了 `/output-style [name]`，可以列出和切換風格；也可以用 `/config` → Output style。

---

## 從舊版遷移

### 從 v0.5（`canon` / `canon-chinese` 兩個合併插件）

v0.5 把框架 skill 全打包在 `canon` 一個插件裡。v0.6 拆成 `lockstep-*` 系列（一框架一插件，按場景單獨裝）、工作流獨立為 `flow`、中文改名 `plain-chinese`。

```bash
# 1. 重新整理 marketplace
/plugin marketplace update canon

# 2. 卸掉舊的合併插件
/plugin uninstall canon@canon
/plugin uninstall canon-chinese@canon

# 3. 按專案技術棧裝新插件（見上面「按場景的常見組合」）
/plugin install flow@canon
/plugin install plain-chinese@canon
/plugin install lockstep-vue@canon      # 按需，裝你專案用得上的框架
/reload-plugins
```

命令名變化：`/canon:vue` → `/lockstep-vue:vue`；`/canon:go` → `/flow:go`；`/canon:cm` → `/flow:cm`。`pg-schema` 和 `pg-migrate` 合併成了 `lockstep-postgres`（一個 `postgres` skill）。

### 從更舊的 `lockstep-run`

這個 repo 更早叫 `claude-skills`、marketplace 叫 `lockstep-run`。先 `/plugin uninstall lockstep-run@lockstep-run` + `/plugin marketplace remove lockstep-run`，再按上面註冊 `canon` 安裝。

## How it works

每個 `lockstep-*` 的 skill 是一份 markdown 規則文件，包含：核心原則、禁用項 + 簡短原因、舊 API → 新 API 對照表、表達不出來時報告而非繞過的 STOP 訊號、場景化規則、寫完自查的 grep 清單。Claude 在處理匹配 `paths` 的檔案時才把對應 SKILL.md 載入 context，按需載入而非長期佔用。

`plain-chinese` 的 output-style 把禁用詞對照表、AI 口頭禪清單、專業術語白名單、自檢清單加進系統提示，每輪回覆都生效。

## Development

本地載入（開發/除錯用，不需安裝）。每個插件是獨立目錄，按需 `--plugin-dir` 多個：

```bash
cd <你的專案>
claude --plugin-dir ~/Cores/Projects/canon/plugins/lockstep-vue \
       --plugin-dir ~/Cores/Projects/canon/plugins/flow \
       --plugin-dir ~/Cores/Projects/canon/plugins/plain-chinese
```

改完 SKILL.md 在當前會話裡立即生效；改了 output-style、hooks 等其他元件，要在已執行的 Claude Code 內執行 `/reload-plugins`。校驗結構：`claude plugin validate .`（校驗 marketplace.json）+ 對每個插件 `claude plugin validate ./plugins/<插件>`（校驗 plugin.json 和 skill frontmatter）。

> 注意：skill 的 `description` 裡不要出現 `": "`（冒號+空格），YAML 會把它當成巢狀對映、導致 frontmatter 整段解析失敗。

官方參考：[Skills](https://code.claude.com/docs/en/skills) / [Plugins](https://code.claude.com/docs/en/plugins) / [Plugin Marketplaces](https://code.claude.com/docs/en/plugin-marketplaces) / [Output styles](https://code.claude.com/docs/en/output-styles)。

## 名字由來

`canon` 取自 canonical——「按正典、規範的做法來」。程式碼按官方規範寫，中文按平實規範說。

框架系列的前綴 `lockstep`（「齊步走」）取意「跟官方版本步調一致」。這個名字還有段來歷：改名時想起我的好兄弟薛貴文（跑哥）。大學軍訓，教官一臉嚴肅讓他帶全系喊口號，他連續 N 次把「齊步走」喊成「齊步跑」，從此成為傳說中的跑哥。`lockstep` 一度要退休，最後留下來做了框架插件的前綴。

## License

MIT
