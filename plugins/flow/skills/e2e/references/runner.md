# 运行环境

核对：Playwright 1.63.0，2026-09。实测环境 OrbStack + 官方镜像。

原则见 SKILL.md「三条底线」第 1 条：Playwright 相关的一切只在这个独立容器里，文件全部落在项目根 `e2e/` 内。`playwright-cli` 本身就在 `playwright-core` 里，`npx playwright cli` 就有它，不另装 `@playwright/cli`。

## 一次性搭建

```bash
P=<仓库目录名>              # 如 myshop
ENTRY=<入口容器名>           # 如 myshop-nginx；没有 nginx 就写前端 dev 容器
PORT=<入口容器内端口>        # nginx 80；Nuxt dev 3000；Astro dev 4321

cd <项目根>
mkdir -p e2e/tests
grep -qx '/e2e/' .gitignore || printf '\n# e2e 工作区：依赖、账号、报告，不入库\n/e2e/\n' >> .gitignore
V=$(docker run --rm node:lts-alpine npm view @playwright/test version)

docker run -d --name $P-e2e --init --ipc=host \
  --network container:$ENTRY \
  -v "$PWD/e2e:/work" -w /work \
  --env-file e2e/.env \
  -e BASE_URL=http://localhost:$PORT -e PLAYWRIGHT_HTML_OPEN=never \
  mcr.microsoft.com/playwright:v$V-noble sleep infinity

docker exec -w /work $P-e2e sh -c "npm init -y >/dev/null && npm i -D @playwright/test@$V --no-audit --no-fund"
# 装官方 skill 到 e2e/.claude/skills/playwright-cli/，并生成 e2e/.playwright/cli.config.json 指定用自带 chromium
# （CLI 默认找 Google Chrome，镜像里没有）。Playwright 升级后重跑一次。
docker exec -w /work $P-e2e npx playwright cli install --skills
```

画像里 `<exec>` 写 `docker exec -w /work $P-e2e`。`e2e/.env` 先建好再起容器（`--env-file` 要求文件存在），内容形如 `E2E_SHOP_EMAIL=...` / `E2E_SHOP_PASSWORD=...`；改了 `.env` 要 `docker restart $P-e2e`。

每个参数的理由：

- 镜像 tag 必须等于 `@playwright/test` 版本，差一位找不到浏览器。两处都用当场查到的最新版 `$V`，不写死；官方镜像的 `latest`、`noble` 标签停在 2024-08 不再更新，不能拿来代替。
- `--init`：官方推荐，否则常驻进程变僵尸。
- `--ipc=host`：官方推荐，否则 Chromium 撑爆 64MB `/dev/shm` 中途崩。
- `--network container:$ENTRY`：与入口容器共用网络命名空间，`http://localhost:$PORT` 就是被测站。这样绕开 Vite dev server 的 Host 头校验（用 OrbStack 域名或容器名访问 Nuxt dev 会 403 `Blocked request`），不用改项目的 `allowedHosts`。代价：入口容器被重建（不是重启）后，e2e 容器要 `docker rm -f` 再起一次。
- `node_modules` 直接落在 `e2e/node_modules/`：由容器安装，宿主机从不执行它，整个 `e2e/` 已被 gitignore。
- `sleep infinity`：CLI 的常驻进程和 socket 都在容器里，容器必须长驻；一次性 `docker run --rm` 每次调用进程都没了。

## 拆掉

```bash
docker rm -f $P-e2e
```

`e2e/` 目录留着（计划、报告、spec 还在），要彻底清就 `rm -rf e2e` 并删掉 `.gitignore` 那行。

## playwright.config.ts（放 `e2e/`）

```ts
import { defineConfig, devices } from '@playwright/test'

export default defineConfig({
  testDir: './tests',
  forbidOnly: !!process.env.CI,
  // 失败重试一次，重试通过记为 flaky：进报告，不当场查（SKILL.md 第 4 步）。
  // 靠同文件前面用例数据的文件要写 mode: 'serial' 才会整组重试，见 parallel.md
  retries: 1,
  // 不写 workers：默认逻辑核数一半、按文件并行；互相踩数据的测试靠测试锁排队，见 parallel.md
  reporter: 'list',
  use: {
    baseURL: process.env.BASE_URL,
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  projects: [
    { name: 'setup', testMatch: /.*\.setup\.ts/ },
    { name: 'chromium', use: { ...devices['Desktop Chrome'] }, dependencies: ['setup'] },
  ],
})
```

只跑 chromium。

## 登录态

官方 auth 文档的做法：`setup` project 登录一次存 `storageState`，每个角色一份，测试文件用 `test.use({ storageState })` 挑角色。

```ts
// e2e/tests/auth.setup.ts
import { test as setup, expect } from '@playwright/test'

setup('shop admin', async ({ page }) => {
  await page.goto('/dashboard/login')
  await page.getByRole('textbox', { name: 'Email' }).fill(process.env.E2E_SHOP_EMAIL!)
  await page.getByRole('textbox', { name: 'Password' }).fill(process.env.E2E_SHOP_PASSWORD!)
  await page.getByRole('button', { name: 'Sign In' }).click()
  await expect(page).toHaveURL(/\/dashboard\//)
  await page.context().storageState({ path: 'playwright/.auth/shop-admin.json' })
})
```

强制 TOTP 的端：问我要一个 secret 已知的测试账号，setup 里用 `otpauth` 算码；给不了就该端只跑匿名冒烟，写进报告。

## seed 与 attach 的实测行为

- `<exec> npx playwright test tests/seed.spec.ts --project=chromium --no-deps --debug=cli` 要后台跑并把输出写到文件（`docker exec -d -w /work $P-e2e sh -c '... > /tmp/debug.log 2>&1'`），从文件里取 `tw-xxxx`。**必须带 `--no-deps`**：否则 `setup` 依赖项目先跑，暂停停在登录用例上而不是 seed。seed 用 `test.use({ storageState })` 直接带登录态。
- attach 后测试暂停在第一步。**用 `step-over` 逐步走，不用 `resume`**——seed 只有 `goto` 一步时 `resume` 会直接跑完、浏览器关闭。走到「Paused - Close context」就是可探索状态。
- attach 后每条命令带 `-s=tw-xxxx`。
- 探索完 `resume` 让测试结束，或 `pkill -f "playwright test"`。一次只开一个 debug 会话。
- 排队和输出目录按下面「排队与输出目录」里 debug 运行那一条做。

## 排队与输出目录

一个 e2e 容器、一个库可能有几个会话同时在用。别的批次插进来会改掉这批依赖的数据。Playwright 每次开跑还会清空自己的输出目录（`TestConfig.outputDir` 文档原文 "This directory is cleaned at the start"），失败现场和 `--last-failed` 的记录就跟着没了。所以：

- 每条 `npx playwright test` 都套 `flock /work/.run.lock`，整批、单跑、带登录重跑、复跑都算，`--list` 和下面的 debug 运行不用。锁被占着时命令会等，等到前一个运行结束；要等的长运行放后台。
- 每次运行都有自己的名字 `<批>`，结果文件、进度文件、输出目录都按它起名。整批是 `<日期>-<时分>-<模块>`（如 `2026-12-17-1530-orders`），时分取开跑时间，同一天同一模块再跑、别的会话跑同一模块都不会重名。同一批后面的运行在后面加后缀：带登录重跑 `<批>-relogin`，单跑 `<批>-grep-<用例编号>`，第 4 步的复跑 `<批>-rerun`。
- 重跑上一次失败的用 `--last-failed --last-failed-file=results/<上一次的名字>/.last-run.json --output=results/<这一次的名字>`。实测 1.66.0：这样只跑上一次失败的，上一次的输出目录原样保留；不带 `--last-failed-file` 时它读的是 `--output` 目录里的 `.last-run.json`，那个目录没有这个文件就会把全部用例跑一遍。
- 别不带 `--output` 跑：默认目录 `test-results/` 是大家共用的。
- `--debug=cli`（seed 探索、diagnose.md 第 4 步）不套 `flock`：调试停着的时候会一直占着锁，挡住别的会话。开之前跑 `<exec> flock -n /work/.run.lock true`，返回非 0 说明有人在跑，等它跑完再开；用 `--output=results/debug`。

## 常用命令

```bash
B=$(date +%F-%H%M)-<模块>   # 整批的名字；带登录重跑、单跑、复跑在它后面加后缀
echo "$CLAUDE_CODE_SESSION_ID" > e2e/run-$B.session   # 状态栏只在本会话显示进度
<exec> flock /work/.run.lock sh -c "PLAYWRIGHT_JSON_OUTPUT_NAME=run-$B.json npx playwright test <模块> --output=results/$B --reporter=line,json > run-$B.txt 2>&1"
<exec> flock /work/.run.lock npx playwright test --grep "<测试名>" --output=results/$B-grep-<用例编号>      # 单跑一条
<exec> flock /work/.run.lock npx playwright test --last-failed --last-failed-file=results/$B/.last-run.json --output=results/$B-relogin   # 只重跑这一批失败的，会先重新登录
<exec> npx playwright test --grep 'dashboard/orders/[^ ]*\.spec\.ts|@critical' --list   # 按改动挑，先看选中多少条，见 select.md
<exec> sh -c 'curl -s -o /dev/null -w "%{http_code}\n" "$BASE_URL"'   # 开跑前查入口，在 e2e 容器里查，和测试看到的是同一个地址
<exec> npx playwright cli open <url> / snapshot / fill e5 "x" / click e6 / --raw generate-locator e6
<exec> npx playwright cli list / close / kill-all
```

带登录重跑和复跑要进报告、要当下一次的比对基线，也照整批那一行写 json、txt、session，只把 `$B` 换成带后缀的名字。

失败现场在 `e2e/results/<名字>/<用例>/`：`error-context.md` 和 `trace.zip`，重试过的还有 `<用例>-retry1/`。agent 用 `<exec> npx playwright trace ...` 在命令行读（顺序见 `diagnose.md`）；人要看就在宿主机浏览器打开 https://trace.playwright.dev 把 `trace.zip` 拖进去。
