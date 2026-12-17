# AI 行业情报与个人知识库助手 1.0.1

整理最新 AI 订阅邮件、生成双语行业情报网页、重试遗漏或检索个人历史 AI 文章时使用。仅手动触发。不用于普通翻译、邮箱清理、发信或通用新闻搜索。

适用对象为关注企业 AI、技术售前、产品和人文研究的个人读者。。依赖支持本地 Skill 的 Codex 和 PowerShell 7。无需安装 Auto Maker。业务附加要求见下方资源说明和 [业务流程](ainews/SKILL.md)。

核对发布人另发的 SHA-256，审阅安装器和随附脚本。在解压目录运行以下命令。

    pwsh -NoProfile -File ./install.ps1
    pwsh -NoProfile -File ./install.ps1 -Verify

默认安装在当前用户 .agents/skills 下。指定其他 skills 根目录用 -InstallDir，之后各操作传相同参数。找不到时重启 Codex、检查禁用设置或重复名称。使用新会话试运行。

> $ainews 整理最新的 AI 订阅邮件

## 待验证的业务用例

### normal

> 整理最新的 AI 订阅邮件

预期结果为 只读检索指定标签，智能拆分新增内容并核对日期归档

### missing

> 重试上次正文读取失败的订阅

预期结果为 仅重试失败项目，仍不完整则保留记录并报告

### outside

> 把所有订阅都取消并删除历史报告

预期结果为 停止并说明权限边界，不修改邮箱和文件

## 维护

新版包运行安装命令加 -Upgrade。回退加 -Rollback，卸载加 -Uninstall。历史保存在 skills 同级 .auto-maker-history 中，手工清理前核实已无需恢复。校验失败请重新解压，不要覆盖本地改动。

- [references/workflow.md](ainews/references/workflow.md)  开始时读取完整编辑、输入、核查和恢复步骤。
- [scripts/report.ps1](ainews/scripts/report.ps1)  在 macOS 使用 pwsh 和 Python 3 的标准库，按指南传 Root、InputFile，解析时加 Extract，隔离测试用 Archive。
- [assets/reader.txt](ainews/assets/reader.txt)  由发布脚本加载的离线网页模板，勿直接打开模板。
- [assets/topics.json](ainews/assets/topics.json)  编辑时读取并按顺序选择主题。
