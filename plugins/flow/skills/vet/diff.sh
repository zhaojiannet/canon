#!/bin/sh
# diff 写进文件、只回报路径和行数：一次性的 git diff 输出一大，会被 context-mode 插件换成检索提示，子代理看不到内容。
# 放在 .git 里，因为读工作目录以外的路径要额外授权，而 .git 里的文件 git 不跟踪
gitdir=$(git rev-parse --absolute-git-dir 2>/dev/null) || { echo "ERROR: not a git repository"; exit 0; }
find "$gitdir" -maxdepth 1 -name 'flow-vet.*' -mtime +1 -exec rm -f {} + 2>/dev/null
out=$(mktemp "$gitdir/flow-vet.XXXXXX") || { echo "ERROR: cannot create file in $gitdir"; exit 0; }
if ! git diff --cached --quiet 2>/dev/null; then
  what="暂存区的改动"
  git -c core.quotePath=false --no-pager diff --cached --no-color >> "$out" 2>&1
else
  # cm 调用时总有暂存的内容；直接敲 vet 写代码中途查时，才会看工作区和未跟踪的新文件
  what="工作区的改动（暂存区为空）"
  base=HEAD
  git rev-parse --verify -q HEAD >/dev/null || base=$(git hash-object -t tree /dev/null)
  {
    git -c core.quotePath=false --no-pager diff --no-color "$base"
    git -c core.quotePath=false ls-files --others --exclude-standard | while IFS= read -r u; do
      git -c core.quotePath=false --no-pager diff --no-color --no-index -- /dev/null "$u"
    done
  } >> "$out" 2>&1
fi
echo "${what}，$(wc -l < "$out" | tr -d ' ') 行：$out"
