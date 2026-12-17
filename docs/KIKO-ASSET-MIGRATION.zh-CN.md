# 资源继承与最小替换清单

## 2.1.0 更新（2026-12-17）

基于 [Chimney 的 DSH Go v2.1.0](https://github.com/ccch1mneyyy/dsh-go/releases/tag/v2.1.0)。按作者对本开源分支的非商用许可，保留鲸娘、Deepy、小粉鱼、鲸尾和贴纸。应用内许可页列明作者和原仓库。默认选择鲸娘，已选社区鲸娘的用户保留原选择。社区包继续附带署名和 CC BY-NC-SA 4.0 说明。Kiko 使用独立图标、包名和更新渠道，不内置外部 Live2D 压缩包。第三方条款保持不变。

## 历史记录（旧版素材替换方案已停用）

依据上游 [ASSETS.md](../ASSETS.md)、[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)。不改变原许可文本。

| 对象 | 策略 | 当前 |
|---|---|---|
| UI、Flutter 组件、动画、主题引擎、桌宠状态机、导入校验、工坊、精简模式 | 继承；保持接口 | 原代码保留 |
| DSH Go 品牌 SVG / brand_glyph / launcher mipmap/drawable / 跨平台图标 | 独立标识与原创资源 | 待替换 |
| Deepy、鲸娘、小粉鱼及生成源 | 不作为衍生产品发布素材；用授权明确的社区包替换 | 待接入，原素材仅保留上游历史/内部验证 |
| 大肥鱼 | PC2005-cloud/dsh-pet 固定源，CC BY-NC-SA 4.0 | 新转换器和独立资源 CI 已提交 |
| star 贴纸 / whale 尾巴 / 社群宣传 / 网站图像 / Live2D 专有资源 | 审核并替换或不打包；官方服务标识仅必要识别 | 待处理；内部编译不分发 APK |
| GPT、Claude、哈基米 | 只收录明确授权的独立二创包，保留署名、商标界限 | 尚未选定 |
| 语音模型、字体、第三方图标等 | 按各自许可继承，不做无依据删除 | 原声明保留 |

资源入口 tooling/kiko-art/build_whale_pack.py，来源及署名在 tooling/kiko-art/community-whale/。生成的 ZIP 可通过已有桌宠导入流程测试，不需要构建 Ubuntu。采用原生 schema 1、透明 PNG、16 MiB 解码上限、8 MiB 单 sheet、48 MiB 总量。六段动画按实际语义映射，缺失动作暂用现有动画回退；未进行 Flutter/Android 真机导入验证。包内及独立 artifact 附署名（现有导入器只保留 pack.json 与 sheets，author/license/source 字段亦包含署名）。后续接入默认内置宠物前，检查 Dart/Kotlin 默认 ID、picker 名称、浮窗、工坊及 Slim Mode，避免硬编码旧 ID。资源生成成功不等于所有受限资源已剔除。

首次基线 CI 48953903970 失败于 SDK 工具准备：sdkmanager command not found (127)。新增固定 Android setup action，重新触发内部编译。仍不分发含上游专属素材的 APK；品牌、签名、渠道及资产门禁完成前不能发布独立产品。

第二次基线 CI 48955518508 失败于 setup-android：默认 packages 为 `tools platform-tools`，Google SDK 已不提供 `tools`。按该固定 action 的 action.yml 显式设置 packages: platform-tools，保留后续精确 API/NDK/CMake 安装，去掉重复 license 检查。此次修复不改 runtime 源码或缓存 key，不重跑美术包。美术包 CI 48955518555 已通过转换、ZIP 完整性检查及 artifact 上传（16608484222），真机导入待验证。

### Kiko Android 打包资源第一批清理

一次性构建目录的 staging 不再把 Deepy、原鲸娘、小粉鱼列入 pubspec；保留社区大肥鱼（CC BY-NC-SA 4.0、署名及来源）和用户导入框架。原 upstream Star 两张贴纸及四档鲸尾活动精灵图替换为原创几何 K，沿用原有图像入口、帧数、帧时长、渐变和速度机制。此处更换的是提示图形，不是桌宠动画。APK gate 检查三个旧宠物目录、专有 companion ZIP、旧图像的固定 blob 身份、社区包署名及动画文件、活动图集约定；构建时额外比对实际 ZIP 与 staging 字节。CI 输出 asset-audit.json，候选打包也执行该门禁。原仓库素材、其他平台、启动动效及剩余服务仍须审计；该门禁只覆盖列明项目，不授权公开发行，也不保证 CC 非商业素材可用于商业发布。
