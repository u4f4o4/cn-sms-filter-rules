# Simply Filter SMS 测试代码来源

源自 [Simply Filter SMS 4.0.3](https://github.com/adibendahan/SimplyFilterSMS-iOS/tree/76ef31bdf4cfa4df92368640fbd3f432cb7e618d)，MIT，Copyright (c) 2022 Adi Ben-Dahan，详见本目录 LICENSE。

- `FilterMatcher.swift` 保留官方匹配器，测试入口只替代日志和必要枚举。
- `FilterTransfer.swift` 从 `FilterTransferManagerProtocol.swift` 提取解码、记录和候选规则类型，移除文件选择及候选签名等无关代码。
- `ExportKeys.swift` 从 `SharedExtensions.swift` 提取五个枚举的导出键转换。

上游升级时核对格式、元数据校验和匹配顺序，再更新这些片段及测试。打包的订阅文件只包含本项目规则。
