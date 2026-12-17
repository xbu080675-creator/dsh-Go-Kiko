# Kiko 移动 AI 工作站｜新底座开发总纲（2026-12-12）

## 2.1.0 更新（2026-12-17）

基于 [Chimney 的 DSH Go v2.1.0](https://github.com/ccch1mneyyy/dsh-go/releases/tag/v2.1.0)。按作者对本开源分支的非商用许可，保留鲸娘、Deepy、小粉鱼、鲸尾和贴纸。应用内许可页列明作者和原仓库。默认选择鲸娘，已选社区鲸娘的用户保留原选择。社区包继续附带署名和 CC BY-NC-SA 4.0 说明。Kiko 使用独立图标、包名和更新渠道，不内置外部 Live2D 压缩包。第三方条款保持不变。

## 历史记录（旧版素材替换方案已停用）

> Kiko 暂为 Fork 仓库代称，不是已定稿产品名，不是旧 Kiko-ai 项目。
> 开发仓库：https://github.com/xbu080675-creator/dsh-Go-Kiko
> 开发分支：development/kiko；main 保留上游跟踪，不直接修改。
> 上游：ccch1mneyyy/dsh-Go v1.8.2，提交 2a5a8514ca31769e064af496e60042e4b87600f0。

## 1. 路线决议

用户确认与原作者群、管理团队沟通后，允许遵守协议进行二次开发。继承 DSH Go 成熟 Flutter/Android Kotlin、Harness bridge/runtime、插件、酒馆、手机操控、远程及更新能力，停止旧工程重复实现。此为用户提供的沟通事实，不替代素材授权。旧 React/Capacitor 仓库保留：[迁移决议](https://github.com/xbu080675-creator/chat-demo-deepseek-android/blob/92a38256ae171e9b8ec91aa5314eacd0b9ac6da7/docs/DSH-GO-MIGRATION.zh-CN.md)、[旧全量需求总纲](https://github.com/xbu080675-creator/chat-demo-deepseek-android/blob/33eef85712dcc137ddcb7d791620eba5315a3ed4/docs/DEVELOPMENT.zh-CN.md)。不覆盖旧数据或签名、不强制卸载。

## 2. 上游基线与版本

- v1.8.2 是正式 tag 对应提交；Fork 的 main 比该版本领先39个提交，不把 main 的未验代码直接当正式底座。该 commit 已可从 Fork 访问，独立开发分支从它开始。
- Flutter 3.47.7 / Dart ^3.13.4 / JDK 17 / Android API26+ / ARM64 优先。runtime/build-runtime.sh 默认 DSH 0.2.2-rc.1、Node 24.22.1、runtime revision r15。保留原补丁、锁、ABI 和运行时安装/恢复路径；不因旧工程使用更新 SDK 就直接替换。
- 下一引擎候选 0.3.0-alpha.1，官方提交 741a7ae1a55f760398cf93ae3fd9dbd97cb07e90。对照现有 runtime/patches、Web/RPC、session projection、插件、设备与事件恢复逐项适配。旧项目 Linux 兼容通过并不证明本底座能用；新候选单独构建/测试/回退。

## 3. 合规、品牌和发布门

保留 LICENSE（AGPL-3.0）、原作者署名、提交历史、THIRD_PARTY_NOTICES，sdk/ 与 examples/ 原 MIT 许可。再分发时提供对应源码及必要构建资料，并遵守适用 AGPL 网络交互条款。品牌、美术单独按 ASSETS.md，原仓库仅构建/测试许可不等于衍生产品再发行。公开发布前，替换品牌 glyph、图标、桌宠、贴纸、社群二维码及页面展示资源，或取得明确单独授权。大肥鱼与酒馆角色分离；旧大肥鱼资源另核 CC BY-NC-SA 4.0 授权链，不把非商业素材默认纳入 AGPL。

建立独立 appId、签名、更新源、社区与服务配置。保留 Kotlin namespace 等内部接口直至审计完成；包名、快捷方式、intent/provider authority、Shizuku/ADB、文件/bridge、deeplink 均须回归。未明确授权使用上游内测 token、签名、远程服务或品牌，不嵌入；不冒充官方。首次独立 APK 与原 DSHGo、旧工程并行安装，用户显式导入数据，禁止自动搬取私有凭据。产品名、版本号和永久 package 尚未定。

### 3.1 资源替换执行规则（用户确认）

继承原 UI、主题、布局、动效、插件、工坊、精简模式及桌宠框架，不进行无意义的换皮。按 ASSETS.md 仅替换受限品牌和专属艺术，保留许可允许的素材和完整技术能力。社区大肥鱼已核对原仓库固定版本 README 的 CC BY-NC-SA 4.0 形象授权；使用独立的非商业素材包，署名与衍生素材同许可。第一批转换 6 段原始透明动画；睡眠、唤醒等无专门源素材的状态暂回退待机，不伪造新动画。GPT、Claude、哈基米等以后逐项确认素材授权与商标使用范围后引入，不因角色流行而默认许可。详见 [资源替换清单](KIKO-ASSET-MIGRATION.zh-CN.md)。

## 4. 构建策略

新 workflow .github/workflows/kiko-baseline.yml 使用 GitHub hosted Linux x86_64，不使用原作者 self-hosted release runner 或任何签名 secret。首次只编译上游 side-by-side baseline（仍是上游测试包名，不能作为独立发行包），关闭 companion、beta token 和 star prompt；不上传 APK、不创建 Release，只保留编译报告、APK 字节数/hash、commit、runtime manifest。上游 CI 不自动迁入发布流程。Fork 的 Actions 需启用；没有实际工作流结果就不能宣称通过。

完整 ARM64 guest 按 runtime 源码及固定工具参数精确缓存；校验不省略，普通 UI/业务修改命中缓存时不重新构建 Linux。cache miss 才构建；hash 不匹配失败，不使用旧缓存降级。缓存的首次生成、命中率及空间效果均待 CI 证据。后续独立 runtime/artifact 发布与缓存有效期策略、签名与增量 APK、分层升级另行验证。用户端继承首次引导后台安装、就绪检查、同版本复用与恢复，不要求每次运行全量验收。

## 5. 功能优先级

P0：原版基线编译/真机、品牌及数据隔离、独立 CI 与签名、Harness 新版适配、保留动态 composer/dock/桌宠/后台引导。
P1：全面梳理已有模型档案、费用统计、消息/代码渲染、持久工作区、真实会话/工具、插件、手机操作与更新；继承现成实现，只改缺口；必要功能不得退化。
P2：增强 SillyTavern 角色卡/世界书/预设/变量/扩展运行兼容，角色与 Agent 双向授权协作；长期记忆、跨模型编排、工作流、定时自动化、智能家居。完整多模态生成长期后置，图片和文档读取正常推进。伙伴社交玩法不作为核心发布门槛。

## 6. 证据与接续

D=设计、C=代码、T=测试、V=真机、R=可发行。继承不等于 V/R。当前已创建 Fork、独立分支、基线编译工作流（C），无新 APK、无新真机证据。先检查 Actions 是否启用、运行日志与失败步骤；再审计应用标识和资源、建立独立发行包。不自行修改上游 main，不强推，不将旧工程用户数据直接迁移。文档随着实际提交更新，不用计划冒充结果。

## 7. 第一批差异化功能：插件开发与诊断中心

已确认的产品路线：原 UI/动画/Slim Mode 保留，最小替换受限资源，大肥鱼按 CC BY-NC-SA 4.0，GPT/Claude/哈基米等候选须逐项授权。保留现有 ASR/LLM/TTS 流式通话、打断与本地 ASR；扩展按职责配置模型、服务商、角色音色、费用（Token/缓存/语音）独立核算。酒馆兼容、角色-Agent 协作、长期记忆、跨模型工作流、智能家居、独立更新与签名均继续保留，完整多模态生成后置。

插件中心阶段 1：市场和已安装详情（能从市场/来源解析出 GitHub 仓库时）增加原生 GitHub Issues 页；公开 HTTPS 只读、显式点击才请求、按开放/关闭筛选、已加载内容本地搜索、作者关联、评论分页、原始链接、限流/网络错误。当前不上传本机日志、不登录、不执行远端文本、不把关闭状态当修复证明。源码浏览、文件级搜索、安装版本与 Git 源码对应、Release/PR/提交、错误匹配与带来源 AI 摘要为下一批。后续本地修改只在隔离副本，明确 diff/批准/验证/回滚；第三方 Web 插件故障隔离、禁用/安全模式恢复（上游已有引擎安全模式，Web 专项仍待验证）。案例 LingMowen/dshgo-context-panel#1，注册 ID 大小写及座位不兼容，不将个案硬编码为修复。

CI 48957311124 已通过 SDK 初始化，失败于 Termux 下架 PRoot .104（HTTP 404）。同步上游 9b8313aebc4b383b0465953786260e20e392c933 的 .105 两 ABI、源码 zip 三个 SHA256 与配套说明/测试；Harness/Node 保持原 pin。普通 Flutter 改动由独立 feature workflow 检查，不重新构建 guest；Android 基线改为运行时/相关构建脚本变更触发或手动执行，保留完整 guest 缓存。首轮 Android 仍未通过，新的 Dart 实现尚未真机测试，不发行 APK。

CI 补充：48960873838 已成功构建并校验 ARM64 guest（rootfs 148.4 MiB 压缩、745.5 MiB 解包），完整运行时和下载输入缓存保存成功；Android 与 Flutter 检查 48960874014 都仅因新 GitHub 页面三处 curly_braces_in_flow_control_structures lint 失败，尚未执行 APK 编译与单测。本次修复三处大括号，保留 lint 门禁，把 Dart analyze 提前到 guest 恢复/构建之前。运行时源码、固定版本和缓存键不变，后续实际命中与测试结果以 CI 为准。

CI 补充（66951c7）：48963881806 全量 analyze 通过，完整 ARM64 guest 缓存命中且校验通过，跳过运行时重建；APK 停在 tawcroot 固定 NDK 28.2.13676358 与 hosted runner 默认 NDK 不一致。48963881775 定向 analyze 通过，单测在全局字体加载器因 NotoSansCJK-Light.ttc 缺失而未执行。修复：SDK 并装 Flutter 与 tawcroot 固定 NDK，显式 ANDROID_NDK_HOME 指向后者并验证版本；Flutter CI 安装 CJK 正常及扩展字体、设置 DSH_TEST_FONT_DIR 并检查三字重。未修改运行时、未放宽测试、未移除原生组件。待新 CI 验证。

## 8. 首次编译基线与第二批功能

82490142db3042662539d530b9ed23de317d3428 是首次成功 ARM64 APK 基线（48964745704，235.4 MB，Gradle 990.6s，总 20m54s，guest 命中、tawcroot/JNI 校验通过）；48964745697 GitHub API 三项单测全部通过。仅报告 artifact 16613900201，不分发含受限素材 APK，未真机。

本批保持 runtime 与缓存 key 不变：海外 CI 临时改官方 Gradle distribution、DSH_MAVEN_MIRRORS=0、缓存 Gradle wrapper/依赖、编译步骤 40 分钟上限；国内本地默认镜像不动。源码浏览用 GitHub 默认分支当前 commit SHA 固定目录与文件，明确不同于安装包版本，原生只读目录搜索/UTF-8/复制（256 KiB），不执行、不自动读取本机源码、不宣称版本对应。公开 API 直连优先，网络异常/5xx 时仅使用用户主动保存的 HTTPS API base（/repos/... 路径拼接），不带凭据，不跟随重定向；Issue/源码共用。无内置反代运营方，离线持久缓存、ETag、真正安装包源码、语法高亮/行级复制、Release/PR、APK 与 npm 加速接入仍待后续。品牌/包名及桌宠合规迁移独立推进，不改变当前内测身份。用户端基础可用性不以 VPN 为前提。测试/编译待复验。

本批提交后回读发现源码 SHA 正则在字符串替换时被错误展开，已在 2964d15 修正；此前触发的 d8bdb51 工作流不代表当前代码。补充 Android 原生目录变更触发基线，Flutter 同分支取消旧任务；以最新提交 CI 为准。暂不将已安装包与上游快照混同，不承诺未测试功能。

## 9. 独立内测身份（第一阶段）

新增 tooling/build-apk.sh --kiko-internal：临时 applicationId io.github.xbu080675.kiko.internal、启动器名称 Kiko 内测、静态快捷方式目标包随 applicationId 生成；Kotlin namespace 保留。独立 scheme kiko-internal 仅隔离上游系统 intent 注册，Dart 路由/分享/ADB/Shizuku/远程与通知尚待专项验收。该模式禁止 --side/--run/--beta 和额外 Flutter 参数，强制关闭 companion/star，要求 aapt2 回读 APK 包名。KIKO_INTERNAL_BUILD 编译 define 关闭上游更新元数据源（含 GitHub、镜像、beta）；暂不配置独立服务或自动下载。Flutter CI 增加 update 源隔离单测，Android baseline 切换为此内测模式，仍只上传编译报告。尚未改永久产品名/包名、资源、独立签名或发布渠道；内部构建不等于可分发 APK。原 --side/--run 行为保持。以新 CI 和后续真机证据为准。

CI 48969912214 在 Android SDK/Linux 工具准备阶段因 hosted runner 的 Microsoft APT 源 InRelease HTTP 403（exit 100）失败，尚未运行 APK 编译；48969912195 定向 analyze 已通过，单测当时运行中。两个工作流安装的工具/字体只使用 Ubuntu 24.04 官方 ubuntu.sources，显式排除无关的第三方 sourceparts，保留 APT 签名校验、重试和失败门禁；不更改 SDK/NDK 版本、runtime 或其缓存键。以新 CI 为准。

## 10. 第一批独立资源（编译内测，不发行）

Kiko 内测构建通过 prepare_internal_assets.py 在一次性工作树生成四套独立 K 字形 Android 启动器资源（含五密度、圆形、adaptive foreground、Android 13 monochrome）；保留原背景与主题框架。调用固定源转换器，校验 SHA1、尺寸、透明通道及 ZIP，解包社区大肥鱼到独立 ID community-whale-girl，附署名及来源；临时 pubspec 增加该目录。Dart 内测 define 默认选中且 picker 仅显示该内置宠物，其他构建默认行为不变。原桌宠资源仍在 APK 中以兼容未审计的入口；原 Flutter brand glyph、星标贴纸、鲸尾、社群资源、跨平台标识仍未清理。新内测资源为临时方案，不是正式品牌，不上传 APK、不创建 Release；不宣称真机、浮窗或完整授权验收通过。Linux runtime 缓存键不变。脚本明确修改一次性 checkout（不要在主工作树运行）；CI 每次可重现生成，非商业素材独立保留许可。待 CI 验证。


### Kiko 独立签名与本地发行候选

当前内测包名保持 `io.github.xbu080675.kiko.internal`；正式包名和版本命名仍待确认。使用自己持久保存的 release keystore，在本机按 Gradle 原有 key.properties 配置；不要将私钥、密码或 key.properties 提交仓库。先在一次性 checkout 执行素材准备，再构建 `bash tooling/build-apk.sh -f arm64 --kiko-signed-updates --no-companion --no-star`。签名未配置时拒绝构建。普通 `--kiko-internal` 仍关闭更新。

候选打包：`python3 tooling/release_assets.py --channel kiko --delta-from 0 --signer-sha256 <固定发布证书SHA256> --out dist-kiko`。指纹从自己已确认的发布证书获取，不从待验 APK 自证；工具验证签名、唯一签名者、非 Android Debug、包名、版本、ABI、JNI，生成 kiko 命名 APK、SHA256SUMS 和 update.json。输出目录须为空；该通道不查询上游 release、不生成 delta、不自动上传、不打印发布命令。客户端识别 kiko 命名的 APK，旧内测清单仍可解析。

应用名称和 BrandMark 在 Kiko 内测定义下使用独立 K 字形，原作者署名保留。仍有上游受限资源、默认服务及界面文字待审，不能把本地候选等同于可分发发行包。签名连续性、真机覆盖安装和首次正式 Release 均未验证。

Kiko 社区入口使用独立内置 `assets/community/kiko.json`，暂不自动拉取社区远程公告；反馈指向 Fork Issues，缓存键独立。保留精选插件与本地提示词，社区页不展示上游论坛快捷入口；关于页和设置页的鲸屿入口暂隐藏，Star 数量不再通过上游 share host 代理查询。原作者署名不动。论坛其他入口、分享托管、工坊/市场服务、受限资源剔除仍需逐项审计；本轮不宣称发行门禁完成。

### 首次真机内测交付

公开 Fork 不上传明文 APK。仓库所有者可在 Settings → Secrets and variables → Actions 新建 Repository secret `KIKO_TEST_APK_PASSWORD`（至少 24 字符的随机密码，勿提交源码、勿在聊天中发送）。Android baseline 的 development/kiko 构建完成资源门禁后，仅在该 secret 存在时生成 AES-256、加密文件名的 7z，验证归档完整性后上传 `kiko-arm64-private-test` artifact（保留 3 天）。其中包含 APK、SHA256SUMS 和 COMMIT.txt。下载 Actions artifact ZIP、解开外层 ZIP，再用本地支持 7z 的工具输入密码；限仓库所有者个人构建测试，不得公开传播。未设置 secret 时仍只上传编译证据；不创建 Release，不自动启用更新。现阶段 APK 仍为临时内测包名及 CI 默认调试签名，跨 runner 覆盖更新不保证；稳定测试签名需要独立密钥，不能把调试签名当正式签名。以实际 CI 结果和真机验收为准。

### 真机验收后的知识产权清理与 UI 优化

基线 ad10eac：用户真机对比 DSHGo v1.8.2 后反馈除计划内鲸屿入口隐藏及共同存在的第三方 API 首次选模问题外，其余所测正常。Kiko 桌宠预设 30/54/69dp（原 22/30/40），同步 Android 原生浮窗，已有自定义数值及范围 15–90dp 保留。默认启动改为独立 K 弹性缩放、光晕、字标，1.8s，沿用跳过/减少动态/自定义启动及就绪状态机；原鲸鱼音画不在 Kiko 默认启动调用。新增 AGPL 全文、上游第三方声明及社区素材署名的随包与应用内许可页展示。更新 Harness Android 默认版本声明；旧锁定文件核验记录保留为历史，实际运行时依赖对应源码未验完。公开发行仍未放行；具体待办见 KIKO-LICENSE-AUDIT.zh-CN.md。此版不升级 Harness，不修 BUG-001，不改签名。

### Kiko 1.8.3 编辑与正式更新渠道准备

Kiko 消息气泡下增加独立编辑按钮，使用原有玻璃弹层，在确认前不分叉；普通文字与原图可走原重发机制，生成模式沿用输入框恢复路径；文件因主机不能回读内容仍需重新添加，原会话保留。取消不创建分支，主机/会话/连接更换时停止操作。正式名称 Kiko，保留原 applicationId 以免额外迁移；停止密码压缩包输出。旧 CI 调试签名且更新源关闭，无法保证覆盖升级，首个持久签名版本需备份后手动安装。新发布流程必须在剩余许可审计完成后，设置精确批准提交 `KIKO_RELEASE_COMMIT`、证书 SHA256 `KIKO_RELEASE_SIGNER_SHA256`（Repository variables）和四个 Actions secrets `KIKO_RELEASE_KEYSTORE_B64`, `KIKO_RELEASE_STORE_PASSWORD`, `KIKO_RELEASE_KEY_ALIAS`, `KIKO_RELEASE_KEY_PASSWORD`；本地生成和备份持久密钥，不在聊天或源码中传递。只在精确批准 SHA 构建正式更新包并发布裸 APK、SHA256SUMS、update.json；未批准只编译报告。暂不设置批准变量，未完成的授权见 KIKO-LICENSE-AUDIT.zh-CN.md。后续发布需更新版本号并保留同一密钥。

### BUG-002 读屏完成时抢前台

上游 `PhoneReturnPrefController` 默认 true，native exact run-end 和 legacy turn-end 均可调用 `finishTask(reopen: true)` 把 APP 拉回前台。Kiko 将默认值改为 false；已明确保存的用户选项不覆盖，设置 → 手机操控可随时打开或关闭。保持任务关闭和权限管理，不屏蔽显式返回、点击通知或授权界面。该修改针对每轮结束返回机制，不能代替真机连续读屏验证（需另确认悬浮窗、ROM 与权限导致的焦点变化）。修复编辑面板测试使用完整主题的 harness。签名发行前要求精确提交 Flutter 检查成功；参见 KIKO-RELEASE-SETUP.zh-CN.md。

### BUG-003 运行时 / 悬浮层在前台时读屏不完整

2026-12-13 用户补充：DSH Go 或相关运行界面处于前台时，通常无法读取整个屏幕。静态核实 `phone/SafetyGate.kt` 的 `checkRead` 与 `filterScreen`：自身包名（含上游及安装包）默认拒绝读取；若截图来源集合包含不允许读取的包，整张截图会被省略。`a11y/MainScreenDriver.kt` 的 `observeCaptured` / `ocrAllowed` 也限制自身截图及 OCR；OCR 要求 API 34+、单一完整内容窗口、无键盘等。`TreeCapture.kt` 与 `ControlOverlay.kt` 已有自身无障碍悬浮层分类、截图前配对隐藏和来源核验，但尚无真机证据证明外部 APP 被哪个窗口影响。后台 runtime 正在运行本身不等于前台窗口。

- 保留自身页面拒读/写、拒读名单、凭据遮罩、系统安全窗口及用户授权边界；不通过改包名、忽略未知来源或读取被遮挡窗口绕过。
- 区分三类结果：本 APP 真正前台（明确提示用户切换目标）、外部 APP 前台但自身控制悬浮层出现（检查可验证的隐藏回执、窗口稳定性及正确截图范围）、Android 本身不提供完整树/截图（明确报告部分读取）。
- 真机矩阵：外部 APP + runtime 停止/运行 + 悬浮球/桌宠/任务胶囊开启或关闭；自身前台及切换目标后连续三次读屏；单窗口、分屏、键盘、系统授权和安全页面；记录前台包名、窗口类型/ID、截图范围、拒绝规则及是否有图，诊断不记录屏幕正文、密钥或截图。结合 BUG-002 检验中间答案不触发回前台。
- 不将上述静态发现当作修复完成；先复现误判，再针对真实窗口来源修复并回归。正式发布前确认。


## 11. Android 宿主权限边界（2026-12-13 社区决议）

近期不提供 Android 宿主 Root、Sui/Root 模式 Shizuku 或 Root ADB 执行支持，不新增隐藏开关或通过插件主动提权。原生 Android Shell 与虚拟显示 UserService/自连 ADB 入口只接受 UID 2000；未知身份与 UID 0 拒绝，Shizuku 权限请求及绑定前检查服务身份，自更新继续使用原 UID 2000、包名和签名门禁。PRoot 内部模拟 root 不属于 Android 宿主提权，Linux/runtime 保持不变。已经 Root 的设备可以按普通权限使用；第三方侧载扩展不是 Kiko 的安全承诺，不主动连接或信任其提权能力。本限制针对内置原生桥接，不代表能够隔离已被 Root 修改的系统或任意外部插件。现有 Shell/无障碍确认与拒绝规则不得放宽。

本轮增加原生协议 UID 拒绝测试；需 CI 编译、原生单测与普通 Shizuku/ADB、Root 模式拒绝、PRoot 正常运行的真机验证。发布仍受许可、签名及精确 SHA 回归门禁限制。

### 12月13日构建与版本接续

实际开发基线为 7757d70 合入的 DSH 0.3.0-rc.1 / 1.9.0 Preview，68e7e77 的 Android ARM64 编译（49095323931）成功但只产生编译报告，20f4900 的 Flutter 定向回归（49091541027）成功。原 pubspec 1.8.2+1 为上游保留值，Kiko 工作流显式 --build-name 1.9.0；不是已经发布的版本。361e44b 加固内置宿主权限入口后，在 Android CI 加入 ShellProtocolTest 与 SelfUpdatePolicyTest，原生改动也触发同 SHA 的 Flutter 检查。保留签名与许可门禁；不把编译成功当作正式发布或真机通过。仍需审计已 Root 系统上第三方 su 授权/外部插件、所有桥接与工具的间接提权路径；UID 检查不等于整个系统沙箱。

### CI 49117301129 依赖解析修复

Flutter 回归 49117301127 成功，ARM64 guest 缓存命中、校验成功；Android 在 mergeArm64ReleaseNativeLibs 解析 bcpkix 1.81 的 bcutil-jdk15to18:[1.81,1.82) 时失败（MavenRepo disabled，日志未给出最初的网络错误）。新增仅匹配该范围的 bcutil/bcprov 1.81 固定解析，维持已有加密库系列，不删除依赖、不降低签名或安全门禁、不变更 runtime。原生 UID 单测尚未执行，待新 CI 验证；该修复不保证 Maven 仓库完全不可达时仍可构建。


## 12. 同步上游正式修复版 1.9.2（2026-12-14）

上游固定 tag v1.9.2 / a043d6d，以上一次 7d5a225 为共同基线：完整 Git 树比对 590 个上游变动路径、63 个 Kiko 独立变动路径，3 个重叠文件（app_info.dart、chat_list.dart、plugin_detail_sheet.dart）逐项合并；保留独立品牌、插件 Issue/源码、编辑确认，编辑重发增加上游未知队列不自动发送保护。同步上游 1.9.0/1.9.1/1.9.2 的全部树变更（含引擎锁迁移、远程重连、MCP 原生编辑、连接器账号、手机任务恢复），原生 UID 2000 边界、依赖固定和独立发行门禁保留。版本、个人测试及正式发行命名切换到 1.9.2。新增锁/配置迁移、MCP、远程及安全模式回归测试。新基线待实际 CI 和真机验证；尚无发行 APK。上轮 f3cbc6a Android 49131402598、Flutter 49131402525 成功，仅报告产物，个人交付仍需授权的私有下载库和凭据，正式签名与许可门禁不变。
