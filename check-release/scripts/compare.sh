#!/bin/sh
# 在目标仓库中运行。参数 1 为线上或合并前引用，参数 2 为发布或合并后引用。
# 只读本地 Git 对象，不更新引用。建议传入完整引用名或提交 SHA。
set -eu
export GIT_OPTIONAL_LOCKS=0 GIT_NO_LAZY_FETCH=1 GIT_PAGER=cat

if [ "$#" -ne 2 ]; then
    echo "用法：sh compare.sh <线上或合并前引用> <发布或合并后引用>" >&2
    exit 2
fi

# 列出从参数 1 的提交到参数 2 的提交发生的变化，保留改名和子模块信息。
list_changed_files() {
    git -c core.quotePath=false diff --no-ext-diff --no-textconv \
        --ignore-submodules=none --name-status -M "$1" "$2" --
}

# 先解析两个提交，避免无效引用产生半份清单或后续分支移动改变比较结果。
base=$(git rev-parse --verify --end-of-options "$1^{commit}")
target=$(git rev-parse --verify --end-of-options "$2^{commit}")
printf '基准 %s = %s\n目标 %s = %s\n' "$1" "$base" "$2" "$target"
git show -s --format='目标父提交 %P' "$target" --

# 两端最终文件差异包含线上独有的改动。即使没有共同祖先，这一项也有意义。
printf '\n[最终文件差异：基准 → 目标]\n'
list_changed_files "$base" "$target"

shallow=$(git rev-parse --is-shallow-repository)
if [ "$shallow" = true ]; then
    echo "警告：浅克隆，以下历史和共同祖先可能不完整。" >&2
fi
if ancestors=$(git merge-base --all "$base" "$target"); then
    printf '\n[最佳共同祖先]\n%s\n' "$ancestors"
else
    status=$?
    if [ "$status" -ne 1 ]; then exit "$status"; fi
    echo "未找到共同祖先，仅比较最终文件。请核对仓库、引用和历史完整性。" >&2
    exit 0
fi

# 双向提交均保留完整 SHA 和父链，避免把合并标题误作唯一来源凭据。
printf '\n[仅基准可达的提交：SHA | 父提交 | 标题]\n'
git log --format='%H | %P | %s' "$target..$base" --
printf '\n[仅目标可达的提交：SHA | 父提交 | 标题]\n'
git log --format='%H | %P | %s' "$base..$target" --

# 多个最佳共同祖先时，三点 diff 可能任取其中一个，不能据此判定来源。
case "$ancestors" in
    *[[:space:]]*) echo "存在多个最佳共同祖先，跳过单一分叉点差异，需分别核实来源。" >&2 ;;
    "$base") echo "基准是目标的祖先，目标侧文件差异同最终文件差异。" ;;
    *)
        printf '\n[目标侧文件差异：共同祖先 → 目标]\n'
        list_changed_files "$ancestors" "$target"
        ;;
esac
