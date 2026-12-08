# Simply Filter SMS 中文短信规则订阅

中国大陆短信环境的开源订阅。普通营销归入「推广」，高置信度的诈骗和博彩归入「垃圾短信」。未命中本列表的短信沿用 App 的其余设置。使用 Simply Filter SMS 自带的订阅功能，规则在设备上匹配。

## 选择一个订阅

| 档位 | 规则 | 覆盖 | 订阅地址 |
| --- | ---: | --- | --- |
| Lite | 6（4 推广、2 垃圾） | 带明确退订尾缀的促销、会员、贷款及产品首发推销，明显博彩和冒充机构转账 | [复制 Lite 链接](https://github.com/u4f4o4/cn-sms-filter-rules/releases/latest/download/cn-sms-lite.sfsfilters) |
| **Standard（默认推荐）** | 20（16 推广、4 垃圾） | 累加电商购物节、零售会员、银行及信用卡、网贷、房产装修、教培、保险、运营商、招聘兼职、推广链接，以及刷单和中奖诈骗 | [复制 Standard 链接](https://github.com/u4f4o4/cn-sms-filter-rules/releases/latest/download/cn-sms-standard.sfsfilters) |
| Strict | 26（20 推广、6 垃圾） | 累加理财和隐晦额度营销、会员及奖品引流、贷款解冻费和索要密码或验证码的积分钓鱼 | [复制 Strict 链接](https://github.com/u4f4o4/cn-sms-filter-rules/releases/latest/download/cn-sms-strict.sfsfilters) |

如特别重视陌生号码发来的业务通知，可以从 Lite 开始。档位逐级包含，切换时先停用旧档，再启用新档。

## 在 iPhone 添加订阅

1. 从 App Store 安装或更新 Simply Filter SMS 至 4.0 或更新版本。打开 App，按首页的系统引导启用短信过滤。
2. 在 iOS 26 或更新版本中，打开系统「信息」，轻点对话列表的「过滤 → 管理过滤」，打开「筛选未知发件人」，再回到「短信过滤器」启用 Simply Filter SMS。iOS 18 可在「设置 → App → 信息 → 未知与垃圾信息」中查找过滤选项，更早版本从「设置 → 信息」进入。
3. 在上表长按一个档位的链接，选「拷贝链接」。打开 Simply Filter SMS，从首页「你的列表」进入「社区列表」，轻点「＋」与「通过 URL 订阅」，粘贴链接，轻点「预览」，再轻点「订阅」。返回列表确认该档位开关已打开。
4. 可用 App 的「测试过滤器」检查两条示例。Standard 应把「【示例购】双十一大促开抢，叠加优惠券享好价。」归入推广，并让「【示例账户】本次登录验证码为 123456，5 分钟内有效。」通过。结果还会受到个人规则、智能过滤器、AI 和其他已启用列表的影响。
5. 后续沿用同一地址。App 每个日历日首次打开时会尝试更新，社区列表页面下拉可主动刷新。后台刷新由 iOS 调度，更新暂时失败时 App 会继续使用已缓存规则。「过滤工具 → 导入过滤器」适用于一次性导入。

[App Store 中国区](https://apps.apple.com/cn/app/simply-filter-sms/id1603222959) · [Apple 短信筛选指南](https://support.apple.com/zh-cn/guide/iphone/-iph203ab0be4/ios) · [官方社区列表指南](https://adibendahan.github.io/SimplyFilterSMS-iOS/)

## 误拦与排查

规则使用多个正文信号，考虑了退订尾缀、全角字符、金额、广告动作和可疑上下文。106 号段、网址、银行、会员、优惠或验证码单独出现时，本项目不会凭该特征分类。验证码、账号变动、账单、物流外卖、出行、医院政务、缴费及安全提醒都纳入防误拦回归样本。本库的放行策略是让未命中的正常短信正常送达，避免营销短信仅凭伪造验证码获得放行。

同条短信既有业务通知又有符合规则的推广后缀时，仍可能进入推广。使用类似诈骗话术的转发或警示也可能命中垃圾。改写、短句、异体字或单独一个网址的广告可能漏过。测试样本均为虚构，无法估计实际误拦率或覆盖率。

排查时先用 App 测试查看命中来源。若结果来自本列表，可换用 Lite 或暂时关闭订阅，在「信息」内检查推广和垃圾短信文件夹，并提交脱敏反馈。通知方式、会话归类、运营商和地区可用性依赖 iOS。Apple 的公开接口文档说明短信和 MMS 过滤适用于未知发件人，通讯录联系人与 iMessage 不受这类扩展过滤。

[Apple IdentityLookup 文档](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering) · [提交规则反馈](https://github.com/u4f4o4/cn-sms-filter-rules/issues/new/choose)

## 维护与发布

- 在 `rules/promotion.json` 或 `rules/junk.json` 修改分类源规则，选择初次包含它的档位。每条规则都至少配一条虚构正例。涉及业务通知的变更，在 `tests/normal.json` 补充对应的易误拦样本。
- 用 Node.js 执行 `node scripts/build.mjs` 生成三个 `dist/` 文件，并用 `node scripts/build.mjs --check` 检查构建结果。新版本更新 `rules/list.json` 的 `exportedAt` 与 `CHANGELOG.md`。
- GitHub Actions 会检查 PR、主分支和版本标签。macOS 作业使用 Swift 编译官方解码和匹配代码，验证生成文件及分类样本。也可在装有 Swift 的 macOS 上执行以下命令。

```sh
node scripts/build.mjs --check
mkdir -p .build
swiftc tests/upstream/*.swift tests/main.swift -o .build/check-rules
.build/check-rules
```

- 向仓库推送主分支提交上的 `vX.Y.Z` 标签会自动发布。检查通过才创建 Release 和上传三个同名资产，随后公开下载并逐字节验证。若需重新发起发布，可在 Actions 手动运行工作流并填写已有标签。保持资产名不变，用户即可继续使用原链接。修复线上规则时，修正源文件并发一个更高版本。
- 本项目源码及原创规则使用 MIT。测试中引用的 Simply Filter SMS 代码保留原作者许可。规则设计参考、订阅结构和兼容性边界见 [技术调研](docs/compatibility.md)。版本记录见 [CHANGELOG](CHANGELOG.md)。
