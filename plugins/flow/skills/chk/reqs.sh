#!/bin/sh
command -v jq >/dev/null 2>&1 || { echo "ERROR: jq is required"; exit 0; }

PROJECTS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects"

# 提交、审查、切换模型这些命令的参数不是任务；算进原话的话，新会话里只敲 /flow:cm push 也会被当成有任务
# Claude 干活时插进来打的话只存成 queued_command 附件，不另存 user 条目；humanTurn 区分真人和后台通知
PROMPTS='
def strip_ms: sub("\\.[0-9]+Z$"; "Z");
def texts: if type == "string" then . else ([.[]? | select(.type == "text") | .text] | join("\n")) end;
select(.type == "user" or .type == "attachment")
| (.timestamp | strip_ms | fromdate) as $ts
| if .type == "attachment" and .attachment.type == "queued_command" and .attachment.humanTurn == true then
    (.attachment.prompt | texts) as $p
    | select($p | test("\\S")) | {ts: $ts, text: $p}
  elif .type == "user" and (.isMeta | not) and (.isCompactSummary | not) then
    if (.message.content | type) == "string" then
      .message.content as $c
      | if ($c | test("^\\s*<command-(name|message)>")) then
          ($c | capture("<command-name>(?<n>[^<]*)</command-name>").n // "") as $n
          | ($c | capture("<command-args>(?<a>[\\s\\S]*?)</command-args>").a // "") as $a
          | select(($a | test("\\S")) and ($n | test("^/?(flow:(cm|chk|vet)|code-review|model|effort)$") | not)) | {ts: $ts, text: ($n + " " + $a)}
        elif ($c | test("^\\s*<(task-notification|local-command-|bash-|agent-message)")) then empty
        elif ($c | startswith("[Request interrupted")) then empty
        else {ts: $ts, text: $c}
        end
    elif (.toolUseResult | type) == "object" and (.toolUseResult.answers | type) == "object" then
      {ts: $ts, text: ("（回答提问）\n" + ([.toolUseResult.answers | to_entries[] | "问：" + .key + "\n答：" + (.value | tostring)] | join("\n")))}
    elif (.toolUseResult | type) == "string" and (.toolUseResult | test("the user said:")) then
      .toolUseResult as $r
      | if ($r | test("Questions asked:")) then
          {ts: $ts, text: ("（回答提问，并要求先澄清）\n" + ($r | capture("Questions asked:\\s*(?<q>[\\s\\S]*?)(\\n\\s*Note:|$)").q))}
        else
          ($r | capture("the user said:\\s*(?<u>[\\s\\S]*)$").u) as $u
          | select($u | test("\\S")) | {ts: $ts, text: ("（拒绝操作时的反馈）\n" + $u)}
        end
    elif ([.message.content[]? | select(.type == "tool_result")] | length) > 0 then empty
    else
      (.message.content | texts) as $t
      | select(($t | test("\\S")) and ($t | startswith("[Request interrupted") | not))
      | {ts: $ts, text: $t}
    end
  else empty
  end
'

session_file() {
  ls "$PROJECTS"/*/"$1".jsonl 2>/dev/null | head -1
}

title_of() {
  jq -r 'select(.type == "ai-title") | .aiTitle' "$1" 2>/dev/null | tail -1
}

fmt_time() {
  jq -rn --argjson t "$1" '$t | strflocaltime("%m-%d %H:%M")'
}

summary_of() {
  jq -c "$PROMPTS" "$1" 2>/dev/null | jq -rs '
    if length == 0 then "0\t0\t"
    else "\(length)\t\(map(.ts) | max)\t\(.[0].text | gsub("\\s+"; " ") | .[0:40])"
    end'
}

case "$1" in
list)
  [ -n "$2" ] || { echo "ERROR: missing current session id"; exit 0; }
  cur_id=$2
  cur=$(session_file "$2")
  # 会话的第一句话还没写进记录时找不到当前会话文件，只能按 Claude Code 给项目目录起名的规则从当前路径推算
  if [ -n "$cur" ]; then
    dir=${cur%/*}
  elif [ -n "$CLAUDE_CODE_PROJECT_DIR_NAME" ]; then
    dir="$PROJECTS/$CLAUDE_CODE_PROJECT_DIR_NAME"
  else
    for p in "$(pwd)" "$(pwd -P)"; do
      dir="$PROJECTS/$(printf '%s' "$p" | sed 's/[^A-Za-z0-9-]/-/g')"
      [ -d "$dir" ] && break
    done
  fi
  [ -d "$dir" ] || { echo "ERROR: transcript directory not found: $dir"; exit 0; }
  since=$(git log -1 --format=%ct 2>/dev/null)
  [ -n "$since" ] || since=0
  if [ "$since" = 0 ]; then
    echo "上次提交：无"
  else
    echo "上次提交：$(fmt_time "$since")"
  fi
  if [ -n "$cur" ]; then
    IFS=$(printf '\t')
    set -- $(summary_of "$cur")
    unset IFS
    printf '当前会话 | %s | 原话 %s 条 | %s | %s\n' "$cur_id" "$1" "$(title_of "$cur")" "$3"
  else
    printf '当前会话 | %s | 原话 0 条 | | \n' "$cur_id"
  fi
  # 会话记录可能有上百个、合计几 GB，全部交给 jq 要几分钟；上次提交之后没写过的文件里不会有新的话，先按修改时间跳过。
  # 用参照文件加 -nt 比较：macOS 的 find -newermt 认不对带时区的时间，BusyBox 的 find 没有这个选项
  ref=
  if [ "$since" != 0 ]; then
    ref=$(mktemp) || { echo "ERROR: cannot create temp file"; exit 0; }
    trap 'rm -f "$ref"' EXIT
    touch -t "$(git log -1 --date=format-local:%Y%m%d%H%M.%S --format=%cd)" "$ref"
  fi
  n=0
  for f in $(ls -t "$dir"/*.jsonl 2>/dev/null); do
    [ -z "$ref" ] || [ "$f" -nt "$ref" ] || break
    [ "$f" = "$cur" ] && continue
    IFS=$(printf '\t')
    set -- $(summary_of "$f")
    unset IFS
    [ "$1" -gt 0 ] && [ "$2" -gt "$since" ] || continue
    n=$((n + 1))
    id=${f##*/}
    printf '其他会话 | %s | %s | 原话 %s 条 | %s | %s\n' "${id%.jsonl}" "$(fmt_time "$2")" "$1" "$(title_of "$f")" "$3"
  done
  [ "$n" -gt 0 ] || echo "其他会话：无"
  ;;
dump)
  shift
  [ $# -gt 0 ] || { echo "ERROR: missing session id"; exit 0; }
  # 原话和 diff 写进文件、只回报路径和行数：调用方看不到原话就没法转述；子代理用带 offset/limit 的 Read 分段读，
  # 一次性的 cat、git diff、不带 offset 的 Read 遇到大输出会被 context-mode 插件换成检索提示，子代理就看不到内容。
  # 放在 .git 里，因为读工作目录以外的路径要额外授权，而 .git 里的文件 git 不跟踪
  gitdir=$(git rev-parse --absolute-git-dir 2>/dev/null) || { echo "ERROR: not a git repository"; exit 0; }
  find "$gitdir" -maxdepth 1 -name 'flow-chk.*' -mtime +1 -exec rm -f {} + 2>/dev/null
  out=$(mktemp "$gitdir/flow-chk.XXXXXX") || { echo "ERROR: cannot create file in $gitdir"; exit 0; }
  diff=$(mktemp "$gitdir/flow-chk.XXXXXX") || { echo "ERROR: cannot create file in $gitdir"; exit 0; }
  # 还没有提交时和空树比，所有文件都算新增
  base=HEAD
  git rev-parse --verify -q HEAD >/dev/null || base=$(git hash-object -t tree /dev/null)
  {
    echo "==== git status --porcelain"
    git -c core.quotePath=false status --porcelain
    echo "==== git diff $base"
    git -c core.quotePath=false --no-pager diff --no-color "$base"
    git -c core.quotePath=false ls-files --others --exclude-standard | while IFS= read -r u; do
      git -c core.quotePath=false --no-pager diff --no-color --no-index -- /dev/null "$u"
    done
  } >> "$diff" 2>&1
  count=0
  for id in "$@"; do
    f=$(session_file "$id")
    if [ -z "$f" ]; then
      echo "==== 会话 ${id}：找不到记录" >> "$out"
      continue
    fi
    echo "==== 会话 ${id}（$(title_of "$f")）" >> "$out"
    lines=$(jq -c "$PROMPTS" "$f" 2>/dev/null)
    [ -n "$lines" ] || continue
    printf '%s\n' "$lines" | jq -r '"[\(.ts | strflocaltime("%m-%d %H:%M"))] \(.text)"' >> "$out"
    count=$((count + $(printf '%s\n' "$lines" | wc -l)))
  done
  echo "原话 $count 条，$(wc -l < "$out" | tr -d ' ') 行：$out"
  echo "改动 $(git status --porcelain | wc -l | tr -d ' ') 个文件，$(wc -l < "$diff" | tr -d ' ') 行：$diff"
  ;;
*)
  echo "ERROR: usage: reqs.sh list <current-session-id> | reqs.sh dump <session-id>..."
  ;;
esac
