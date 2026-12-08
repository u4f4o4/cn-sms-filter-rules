# Simply Filter SMS 社区订阅兼容性

依据上游 4.0.3（`76ef31bdf4cfa4df92368640fbd3f432cb7e618d`）、官方社区列表指南和真实社区订阅检查。3.3 的导入支持与 4.0 的社区订阅是两个不同入口。项目以 4.0+ 为订阅要求，4.0.3 为测试代码基线。

[4.0.3 源码](https://github.com/adibendahan/SimplyFilterSMS-iOS/tree/76ef31bdf4cfa4df92368640fbd3f432cb7e618d) · [官方指南及格式检查器](https://adibendahan.github.io/SimplyFilterSMS-iOS/)

## 文件结构

UTF-8 JSON 对象，扩展名采用 `.sfsfilters`。下表说明 4.0.3 正常解码的字段。

| 根字段 | 类型与含义 |
| --- | --- |
| `format` | 必填字符串，固定为 `simply-filter-sms-filters` |
| `version` | 必填整数，4.0.3 接受 1 和 2，本项目用 2 |
| `exportedAt` | 必填 ISO 8601 时间，如 `2026-12-08T00:00:00Z` |
| `appVersion` | 必填字符串，本项目填写经过核对的上游版本 |
| `filters` | 必填数组，元素字段见下表 |
| `name` | 解码可选，自定义 URL 预览必填，非空且宽度不超过 28 |
| `description` | 解码可选，自定义 URL 预览必填，须非空 |
| `author` | 解码可选，自定义 URL 预览必填，非空且宽度不超过 25 |
| `homepage` | 解码可选，自定义 URL 预览必填，须为带主机名的 HTTPS URL |
| `locale` | 解码可选，自定义 URL 预览必填，语言代码须为 ISO 语言，若有地区代码须合法，本项目使用 `zh-CN` |
| `forceClearBeforeImport` | 可选字符串数组，用于导入时清除指定个人规则类型，社区订阅忽略该字段 |

中文全宽字符在列表名称和作者的显示宽度按 2 计。官方目录中的精选列表由目录提供展示字段。

| 每条规则的字段 | 值与语义 |
| --- | --- |
| `text` | 字符串，首尾空白去除后至少一个字符 |
| `type` | `allow` 或 `deny`，`denyLanguage` 属于个人设置 |
| `folder` | `deny` 使用 `junk`、`transaction` 或 `promotion`。`allow` 省略 |
| `target` | `sender` 发件人、`body` 正文、`all` 任一字段 |
| `matching` | `contains` 子串、`exact` 独立词、`regex` 正则 |
| `case` | 非正则使用 `insensitive` 或 `sensitive`。正则省略该项，大小写由表达式控制 |

记录字段在底层解码类型中声明为可选，运行时按表转换，无法转换的记录跳过。字段值类型错误仍可能使整个 JSON 解码失败。`exact` 检查匹配位置前后是否为字母或数字，连续汉字之间通常没有这个词边界。发件人与正文分别传入匹配器，`all` 表达「或」。没有跨字段「且」、多条记录组合或分类子字段可用。需要完整匹配一个号码时，可使用锚定的发件人正则。鉴于国内同一 106 号段可承载正常短信，本库只匹配正文。

[格式及执行文档](https://github.com/adibendahan/SimplyFilterSMS-iOS/blob/76ef31bdf4cfa4df92368640fbd3f432cb7e618d/docs/FRAMEWORK.md) · [匹配器实现](https://github.com/adibendahan/SimplyFilterSMS-iOS/blob/76ef31bdf4cfa4df92368640fbd3f432cb7e618d/Simply%20Filter%20SMS/Framework%20Layer/Shared%20with%20Extension/FilterMatcher.swift)

## 正则与分类

官方使用 Swift 原生 `Regex(pattern)` 和 `String.contains(regex)`。正文含有匹配片段即可命中，整条匹配需显式使用锚点。非法表达式不会命中。官方网页格式检查器能检查结构，但 App 的 Swift 运行时才决定实际语法。Python、JavaScript 和 ICU 的通过结果均不能替代 Swift。本库的中文、全角字符、大小写标记、边界和断言通过 macOS 上的 Swift 回归作业检验。

4.0.3 的顺序如下。命中即停止。

1. 用户允许规则。
2. 屏蔽所有未知发件人。
3. 用户屏蔽规则。同一短信命中多条个人屏蔽规则时，垃圾优先，其次交易，最后推广。
4. 屏蔽语言规则，再到智能规则。
5. 已启用列表的允许项。先查 AI 列表，再查社区列表。
6. 已启用列表的屏蔽项。先查 AI 列表，再查社区列表。每个列表内按文件顺序，首个命中决定去向。
7. 缺少匹配时放行。

所以本库把垃圾规则排在推广规则前，便于处理同时符合两类的短信。正常业务短信靠收窄规则来保护。本库未将业务短信写成交易规则或全局白名单，从而保留 App 自身对未匹配信息的默认流程。

## 订阅与更新

- 自定义订阅入口验证 HTTPS 与主机名，预览会下载并检查展示元数据。订阅将 URL、启用状态及下载缓存保存到 App 的数据存储。官方精选目录与自定义 URL 并存，自定义 URL 可以直接订阅。订阅更新替换列表快照。
- App 通过 `URLSession` GET 下载，接受 2xx 响应并从正文解码，使用 ETag 发出 `If-None-Match`，收到 304 则保留对应列表。单个列表刷新失败时保留已有缓存。应用启动、下拉刷新和 iOS 调度的后台任务会触发检查。后台最小间隔常量为 3 天，实际时点由系统决定。短信扩展读取缓存。
- 官方指南使用 GitHub `releases/latest/download/<文件名>.sfsfilters`。该 URL 跟随稳定 Release 的同名资产。固定版本 Release 地址与固定提交的 Raw 地址适合复查历史内容。从源码看，Raw 分支地址也符合 App 的 URL 接口，只要 GET 能取得有效文件，下载逻辑没有域名或内容类型白名单。实际连通性随网络而变化。项目以 Release 为对外订阅地址。
- 检查过真实精选订阅 Simply Filter Rules v2.2.0 的 Release 文件，格式版本为 1，包含完整自定义 URL 元数据。该资产的项目说明明确支持 4.0+ 社区列表。历史文件中的 `forceClearBeforeImport` 与正则的 `case` 是实际兼容输入，本项目发布文件省略这些字段。

[官方订阅指南](https://adibendahan.github.io/SimplyFilterSMS-iOS/) · [真实社区 Release 文件](https://github.com/ooqua/simply-filter-rules/releases/download/v2.2.0/simply.sfsfilters) · [公开 Standard Raw 文件](https://raw.githubusercontent.com/u4f4o4/cn-sms-filter-rules/main/dist/cn-sms-standard.sfsfilters)

## 调研来源与许可

- Simply Filter SMS（MIT）提供目标格式、规则引擎和社区订阅实现。用于测试的代码保留 Adi Ben-Dahan 的原版权、MIT 许可和提取说明。 [上游许可证](https://github.com/adibendahan/SimplyFilterSMS-iOS/blob/76ef31bdf4cfa4df92368640fbd3f432cb7e618d/LICENSE)
- SMS Guard（MIT）提供退订尾缀、中文诈骗话术和防误拦场景参考。其单关键词和 106 前缀预设没有直接移植，本项目重新编写面向组合信号的表达式和样本。 [中文预设与许可](https://github.com/boommanpro/ios-sms-guard/tree/ebd0131d872fe35435aa64d16ada1d8a95d71a0a)
- Simply Filter Rules（MIT）提供真实社区文件与规则排序参考。其英文规则未并入中文订阅。 [社区规则许可](https://github.com/ooqua/simply-filter-rules/blob/4bf4ca3596a419cd9114965f2248e15dd11401e9/LICENSE)
- 调研了 MIT 的 iOS 项目 Bouncer，以及中国伪基站垃圾短信研究集 FBS SMS Dataset。Bouncer 用于比较规则思路，未找到适合直接复用的成熟中文规则。FBS 数据集的公开仓库未找到明确的再分发许可，未纳入样本。公安部公开反诈材料仅用于核对安全账户、刷单和积分清零等场景。测试短信由本项目独立编写。 [Bouncer](https://github.com/afterxleep/Bouncer) · [FBS SMS Dataset](https://github.com/Cypher-Z/FBS_SMS_Dataset) · [公安机关防诈关键词](https://legalinfo.moj.gov.cn/zhfxfzzx/fzzxyw/202506/t20250620_521303.html)

## 需要 iPhone 验证

请在中国区 App Store 安装的版本上验证社区列表预览、系统筛选开关、陌生号码实际短信的文件夹归类，以及开启列表后的跨版本刷新。若涉及 RCS、不同 iOS 版本通知或大陆网络访问 Release，需在对应设备和网络验证。macOS 作业运行官方解析与匹配代码，并复现单列表顺序，未运行 iOS 信息扩展。
