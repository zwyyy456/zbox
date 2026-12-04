# zento 全平台宣传稿与发布指南

本目录包含面向中国大陆与海外共 **8 个社区/内容平台** 的定制宣传稿，每篇均根据对应平台的内容规范、读者画像与防限流规则独立编写。

## 稿件清单

### 中国大陆平台
| 平台 | 文件 | 形式与调性 | 建议发布顺序 |
| --- | --- | --- | --- |
| **V2EX** | [v2ex.md](v2ex.md) | `/go/create` 极客坦诚分享，直给仓库、架构取舍与边界说明 | 第 1 批（冷启动收集早期反馈与 Bug） |
| **少数派 sspai** | [sspai.md](sspai.md) | Matrix 深度产品解析，聚焦工作流闭环与克制设计 | 第 1 批（建立高质量中文长文背书） |
| **知乎** | [zhihu.md](zhihu.md) | 专栏深度长文 + 效率工具高赞问答适配版 | 第 2 批（承接搜索长尾流量） |
| **小红书** | [xiaohongshu.md](xiaohongshu.md) | 7 页高信息密度图文卡片脚本 + 防外链限流置顶评论 | 第 2 批（破圈触达广谱 Mac 用户） |
| **Bilibili** | [bilibili.md](bilibili.md) | 3 分 40 秒实机高能演示分镜 + 完整口播稿 + 封面文案 | 第 2 批（视频形态转化率最高） |

### 海外平台
| 平台 | 文件 | 形式与调性 | 建议发布顺序 |
| --- | --- | --- | --- |
| **Hacker News** | [hackernews.md](hackernews.md) | `Show HN` 零营销事实型标题 + 作者首评 + 尖锐问答预案 | 第 1 批（周二至周四美东上午 9:00–11:00） |
| **Reddit** | [reddit.md](reddit.md) | 分别针对 `r/macapps`、`r/swift`、`r/opensource` 定制的 3 套版本 | 第 1 批（先发 `r/macapps` 图文，隔 1–2 天发其余板块） |
| **Dev.to** | [devto.md](devto.md) | 带架构图与 5 大工程硬核拆解的英文技术博客（含 YAML Frontmatter） | 第 2 批（沉淀英文 SEO 与开发者生态） |

## 发布前检查清单

1. **替换占位链接**：在 `website/` 部署上线后，将各稿件中 `（待填上线域名）` 替换为实际官网 URL。
2. **确认 GitHub Releases**：确保 `https://github.com/zwyyy456/zbox/releases` 下已挂载最新的 Developer ID 签名安装包（`.dmg` / `.zip`），并在仓库根目录补充 `LICENSE`（MIT）文件。
3. **准备配图**：优先使用 `website/public/assets/screenshots/`（整理自 `docs/ui-catalog/`）及 `zento/AppIcon.icon/Assets/zento-icon-clean-white.svg`；小红书与 B 站封面可直接在真实浅色/深色 macOS 桌面上重拍一套无录屏图标的 2× 高清图。
