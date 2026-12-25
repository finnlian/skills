# 提测核对与发版校验

给 Codex 和 Claude Code 使用的两个中文技能。提测前，逐条核对需求在待测代码里是否生效。发版前，沿用同一份检查清单，确认哪些改动真正进入了发布版本。

| 想确认的问题 | 选择技能 | 准备材料 |
| --- | --- | --- |
| 需求做全了吗？哪些改动还只在本地？ | [提测核对](requirement-check/SKILL.md) | 需求文档、相关原型或设计图、待测工作区或提交 |
| 这个版本会带上哪些改动？线上修复会丢失吗？ | [发版校验](release-audit/SKILL.md) | 线上版本、候选版本。整版对账时再提供上线计划和需求文档 |

两个技能都可以单独使用。默认保留工作区，不修改源码、不合并、不提交、不推送。

## 安装

在 macOS 或 Linux 上，先将仓库克隆到本地。以下命令默认安装到当前用户的 Codex 技能目录。使用 Claude Code 时，将 `dest` 改为 `"$HOME/.claude/skills"`。

```sh
dest="$HOME/.codex/skills"
git clone https://github.com/finnlian/skills.git finnlian-skills &&
mkdir -p "$dest" &&
for skill in requirement-check release-audit; do
  if [ -e "$dest/$skill" ] || [ -L "$dest/$skill" ]; then
    echo "跳过已存在的技能 $dest/$skill"
  else
    ln -s "$PWD/finnlian-skills/$skill" "$dest/$skill"
  fi
done
```

安装使用符号链接，请保留 `finnlian-skills` 目录。以后在该目录执行 `git pull --ff-only` 即可更新链接指向的技能。安装或更新后，在**要检查的业务仓库**中开启新会话。

## 使用示例

下面以 Codex 为例。Claude Code 用户可将 `$requirement-check` 和 `$release-audit` 分别换成 `/requirement-check` 和 `/release-audit`。请将文档路径和版本名换成项目中的实际值。

### 提测前核对需求

```text
$requirement-check 对照 docs/分享需求.md 和关联原型，核对当前工作区。
分别检查列表和详情入口的参数、角色权限和取消操作。
标出仅在本地实现的内容，列出代码位置和未实测的边界场景。
```

默认范围包括暂存、未暂存和相关未跟踪文件。如果测试包来自某次提交，请提供对应的提交 SHA，避免把本地改动算进测试包。

### 发版前复核同一批检查点

```text
$release-audit 线上版本是 v1.4.0，待发布版本是 origin/release/1.5。
对照 docs/上线计划.md 和需求文档，沿用上次提测清单的编号。
检查计划内遗漏、计划外改动和线上热修复，给出阻断问题与重点回归场景。
```

如果换了会话，请附上提测清单。未指定版本时，默认以 `master` 为线上基准、`mirror` 为待发布版本。

### 只检查一次合并

```text
$release-audit 刚把 mirror 合入当前开发分支。只检查这次合并，
核对双方原有行为是否保留，列出需要回归的场景。
```

## 如何读报告

假设需求规定列表和详情都要上报来源，且只有所有者可以分享。下表演示同一组检查点在两个阶段可能出现的差异。

| 编号 | 验收条件 | 提测工作区 | 发布候选版本 |
| --- | --- | --- | --- |
| 1a | 列表请求包含 `source=list` | 符合 | 符合 |
| 1b | 详情请求包含 `source=detail` | 符合，仅本地实现 | 不符合，候选提交缺少该字段 |
| 2a | 非所有者无法分享 | 不符合 | 不符合，线上已有的权限校验未保留 |

报告会分别记录**需求结论**和**实测状态**。例如静态检查确认参数已传递，但尚未运行对应业务用例时，可以同时看到「符合」和「未执行」。需求口径冲突会标为「待确认」，材料或环境不足以判断时会标为「未验证」。

## 单独比较两个 Git 版本

无需启动 AI 工具，也可以在业务仓库中运行 [compare.sh](release-audit/scripts/compare.sh)。以下路径对应上面的 Codex 安装方式。

```sh
sh "$HOME/.codex/skills/release-audit/scripts/compare.sh" v1.4.0 origin/release/1.5
```

第一个参数是线上或合并前版本，第二个是候选或合并后版本。脚本只读取本地已有的 Git 对象，列出两端文件差异、双方独有的提交和共同祖先。使用远端跟踪分支前，请确认本地引用已更新。

某个提交只出现在一侧时，另一侧仍可能通过其他提交实现相同行为。判断是否漏合，还需要核对目标版本的实际代码和上线计划。
