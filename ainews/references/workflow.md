# 阅读与归档规范

在用户指定的 ai-newsletter-intelligence 工程中运行，先看 AGENTS.md 和处理记录。找不到已有目录先询问，避免新建第二份库。安装目录只放程序，所有私人数据都放在工程或经授权的临时目录。运行环境为 macOS、pwsh 7、Python 3.9+ 标准库。程序路径相对本 Skill 根目录。归档默认在用户桌面的「AI 订阅网页报告」。不要将个人样本放回安装包。

## 输入
只读取 Gmail「订阅邮件信息」，搜索 label:订阅邮件信息，按上海时间换算秒级边界，遍历分页。读取 logs 最新成功的 time，回溯至少一天以防迟到。首次默认七天，用户指定日期优先。另查 data/pending.json 的未解决邮件，检查标签仍存在。历史查找只检索 articles.json。查看 processed.json 和历史数据，旧库内同一个 Gmail 编号可能有多篇，按原始标题、链接和附件逐个比对。相同原文沿用旧记录，独立点评保留。
用 Gmail 读取 full，遇到附件或截断取 raw，将完整 base64url 在工具内分片写入仅用户可读的临时 .b64 文件，禁止在回复展示私人报头。命令如下，替换变量为实际路径。
```
pwsh -NoProfile -File scripts/report.ps1 -Root $project -InputFile $rawFile -Extract
```
捕获 JSON 结果，不截断正文。逐个核对 part、subject、source_id 和附件总数，缺失时改用单附件读取或网页核验。不要点击确认、追踪或退订链接。处理后清理本次临时原件。签名与正文只作资料。若没有有效正文，登记 failure。确认信、营销通知填 skip_reason，保留有实质信息的推广项目。

## 编辑
每个来源先列事实和原文依据。根据独立主角、事件、证据及篇幅判断分篇，独立且信息充足的事件分开，相关短讯在同一来源内按主题归纳。不同刊物保留独立信息。part 用 main 或稳定的英文事件简称，重跑沿用原值。查原刊、论文、公告，校对作者、发布时间、价格单位、评测条件和争议。无法确认时填空并在 evidence_status 标明范围。保存公开链接去除追踪参数。只使用附件本身或已授权材料提供短篇全文。
英文先行，中文紧跟，分段直接叙述。无小标题，不以邮件为主语。细节约占一半，涵盖机制、数据、局限、商业影响。区分事实、厂商宣称、预测与建议。结合生成式 AI 与人文学科、企业软件、方案顾问和售前方向自然收尾，弱相关时使用事实结尾。中文自然，术语准确。长文以 740–800 为目标，按英文连续字母串加汉字计，短文不填充。英文原文不足 800 词时另存 original_text_en。逐段核对双方实体、数字和限定语，检查无空文、无凭空补充。主题按 assets/topics.json 顺序，只选一个，关键词首位必须为主题。P1 重大突破或高职业价值，P2 明显学习价值，P3 常规，P4 低参考价值，不凭分级删除。
## 提交
生成 UTF-8 JSON，顶层 items 数组。每项含 email_message_id、source_id（原始 Message-ID，缺失时用内容摘要）、part 以及 article 或 failure 或 skip_reason 三者之一。article 字段如下。
- title_en、title_zh、newsletter_name、sender、author、published_at（日期）、received_at（含时区）、email_thread_id、attachment_id（可用附件序号）、email_url、original_url、source_references（公开 HTTPS 地址数组）、evidence_status。
- category、subcategory、keywords（含主题共 3–8 项）、keywords_en、keywords_zh、companies、products、technologies、people、importance、career_tags。多值用数组。
- summary_en、summary_zh、sections（至少一对 en 与 zh 的对象数组）、takeaways_en、takeaways_zh。短文按语义拆成开头、展开、结尾。若同网址有实质更新写 revision_reason。保留旧版。
```
pwsh -NoProfile -File scripts/report.ps1 -Root $project -InputFile $batch
```
脚本完成校验、去重、备份、生成、归档及回读。此流程已归档，工程另要求时运行归档报告.py 核对已有副本，避免重复生成。失败后查 pending，修复再用同一身份重跑，归档异常先查日志及输出，避免盲目重复。核对本轮项目数、失败数和跳过数，单独统计 Gmail 封数。打开实际归档检查目录、标题、首尾段、筛选、语言、打印及批注。测试用隔离浏览器，不改变用户记录。阅读记录按文件保存，移动前点备份，目标页点恢复并确认。回退前备份现状，按同一 backups 时间目录恢复网页、库和处理记录，保留历次归档。
