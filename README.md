# 最贵的 bug 叫『以为做完了』

> “分享时把入口来源传上去了吗？”
>
> “传了，刚测过。”

你测的是列表页。测试同学从详情页点了分享，请求里却没有 `source`。你补上字段，本地再测，一切正常。下一轮测试，同一个问题又回来了。

这次，修复留在了你的工作区，没进测试包。

这两个写给 Codex 和 Claude Code 的中文技能，帮你在提测和发版前查清两件事。

| 技能 | 要回答的问题 | 检查内容 |
| --- | --- | --- |
| [提测检查](check-test/SKILL.md) | **需求里的每个入口都做全了吗？** | 对照文档和原型，逐项核对入口、角色、状态和参数，标出只在本地生效的改动 |
| [发版检查](check-release/SKILL.md) | **测过的改动进了这个版本吗？** | 对照上线计划和候选代码，查漏合、误合，也检查线上已有的修复是否保留 |

两个技能可以单独使用，也可以共用一份带编号的提测清单。默认只做核对，保留工作区，不修改源码、不合并、不提交、不推送。

## 同一条需求，查两次有什么不同？

还是上面的分享需求。把两个入口分开编号，再对照工作区和候选版本，就能看出哪一步出了问题。

| 检查点 | 提测时 · 当前工作区 | 发版前 · 候选版本 |
| --- | --- | --- |
| 1a　列表页分享 | 请求带有 `source=list`，已提交 | 符合 |
| 1b　详情页分享 | 请求带有 `source=detail`，**仅本地实现** | **不符合**，请求缺少 `source` |

复测 1b 时，先确认打包所用的提交包含修复，再从详情页发起分享，检查实际请求里的 `source` 值。

报告会把**代码证据**和**实测结果**分开写。读代码确认字段已传递，可以标为「符合」。如果没跑过对应的业务用例，实测状态仍是「未执行」。需求口径冲突标为「待确认」，证据不足标为「未验证」。

## 安装

把本仓库的 `check-test` 或 `check-release` 整个目录放入下表中的技能目录。也可以从 [GitHub Releases](https://github.com/finnlian/skills/releases/latest) 下载对应的 ZIP 包，解压后保留包含 `SKILL.md` 的目录。

| 工具 | 技能目录 | 提测检查 | 发版检查 |
| --- | --- | --- | --- |
| Codex | `~/.codex/skills/` | `$check-test` | `$check-release` |
| Claude Code | `~/.claude/skills/` | `/check-test` | `/check-release` |

**v0.0.1 仍使用旧名** `requirement-check` 和 `release-audit`。要使用上表的新命令，请安装新版目录。若之前通过符号链接安装，更新仓库后需为新目录重新建立链接。

<details>
<summary>也可以通过 Git 安装，方便后续更新（macOS / Linux）</summary>

在希望保存仓库的位置执行以下命令。默认安装到 Codex，使用 Claude Code 时将第一行改为 `dest="$HOME/.claude/skills"`。已有同名目录或链接会自动跳过。

```sh
dest="$HOME/.codex/skills"
git clone https://github.com/finnlian/skills.git finnlian-skills &&
mkdir -p "$dest" &&
for skill in check-test check-release; do
  if [ -e "$dest/$skill" ] || [ -L "$dest/$skill" ]; then
    echo "跳过已存在的技能 $dest/$skill"
  else
    ln -s "$PWD/finnlian-skills/$skill" "$dest/$skill"
  fi
done
```

安装使用符号链接，请保留 `finnlian-skills` 目录。后续在该目录执行 `git pull --ff-only` 即可更新。

</details>

安装或更新后，在**要检查的业务仓库**中开启新会话。

## 试着这样问

以下示例使用 Codex。Claude Code 用户可将开头的 `$` 换成 `/`。文档路径和版本名请按项目实际情况替换。

### 提测前，找出容易漏掉的入口

```text
$check-test 对照 docs/分享需求.md 和原型，核对当前工作区。
分别检查列表页和详情页的分享来源、角色权限和取消操作。
按验收条件编号，列出代码位置、仅本地实现的改动和还没跑过的用例。
```

默认检查工作区，包括已暂存、未暂存和相关未跟踪文件。如果要核对某个测试包，请提供打包所用的提交 SHA。

### 发版前，沿用提测清单逐项复核

```text
$check-release 线上版本是 v1.4.0，候选版本是 origin/release/1.5。
对照 docs/上线计划.md 和 docs/分享需求.md，沿用提测清单的编号。
重点复查 1b，确认详情页的来源字段已进入候选版本。
再检查计划外改动和线上热修复，列出阻断问题和需要回归的场景。
```

如果换了会话，请附上提测清单。未指定版本时，默认用 `master` 代表线上版本、`mirror` 代表候选版本。

### 刚合完代码，只想检查这次合并

```text
$check-release 刚把 mirror 合入当前开发分支。只看这次合并，
检查双方原有行为是否保留，列出需要回归的场景。
```

## 单独比较两个 Git 版本

在业务仓库里也可以直接运行 [compare.sh](check-release/scripts/compare.sh)。下面以 Codex 的安装路径为例，第一个参数是线上版本，第二个是候选版本。

```sh
sh "$HOME/.codex/skills/check-release/scripts/compare.sh" v1.4.0 origin/release/1.5
```

脚本只读取本地 Git 对象，列出两端文件差异、双方独有的提交和共同祖先。使用远端跟踪分支前，请确认本地引用已更新。

某个修复提交只出现在线上分支时，候选版本里仍可能有等价实现。判断是否漏合，还要核对候选代码的实际行为和上线计划。
