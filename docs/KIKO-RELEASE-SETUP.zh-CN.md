# Kiko 2.1.0 持久签名与正式更新

## 一次性准备

在自己信任的电脑安装 JDK 和 GitHub CLI。不要把密钥、密码放进仓库、聊天或 CI 日志。保留离线备份；密钥遗失将影响覆盖升级。

```sh
umask 077
keytool -genkeypair -v -keystore kiko-release.jks -storetype JKS -alias kiko -keyalg RSA -keysize 3072 -validity 10000
keytool -list -v -keystore kiko-release.jks -alias kiko
```

按交互提示设置强密码；第二条输出中的 SHA256 为证书指纹，去掉冒号。证书指纹可以公开，密钥和密码不可以。

仓库 Settings → Secrets and variables → Actions：设置四个 Repository secrets（KEYSTORE_B64 为 keystore 原始字节的标准 Base64，无换行；其余按实际口令和别名）。本地已认证 gh 可直接上传而无需显示 Base64，例如 Linux: `base64 -w0 kiko-release.jks | gh secret set KIKO_RELEASE_KEYSTORE_B64 --repo xbu080675-creator/dsh-Go-Kiko`。macOS: `base64 < kiko-release.jks | tr -d '\n' | gh secret set KIKO_RELEASE_KEYSTORE_B64 --repo xbu080675-creator/dsh-Go-Kiko`。

- KIKO_RELEASE_KEYSTORE_B64
- KIKO_RELEASE_STORE_PASSWORD
- KIKO_RELEASE_KEY_ALIAS（若沿用命令为 kiko）
- KIKO_RELEASE_KEY_PASSWORD

Repository variables 设置 KIKO_RELEASE_SIGNER_SHA256 为 64 位十六进制指纹。旧 KIKO_TEST_APK_PASSWORD 不再使用，可删除。以上仅配置签名，不代表授权公开发布。

## 每次正式发布

先关闭 KIKO-LICENSE-AUDIT.zh-CN.md 中的实际发行阻塞项，确认对应源码、素材和适用许可；核对确切 SHA 的 Flutter CI、Android 完整构建和真机。之后才在 Repository variables 设置 KIKO_RELEASE_COMMIT 为经批准的完整 SHA，重新运行该 SHA 的 Android workflow。流程再次校验 Flutter 成功、签名指纹、APK 资源和 ABI；生成裸 APK、SHA256SUMS、update.json 并发布到未占用的版本 tag。未批准只生成编译证据，不上传 APK。不要提前设置批准变量。

当前旧包是临时调试签名且正式更新关闭，不能保证原地覆盖。先导出/验证备份，正式签名包实际生成后再处理安装；后续保持同一 applicationId 和密钥并递增版本。当前版本仍未完成发行和真机升级验证。

## 不加密的个人真机 APK（独立于正式发行）

公开 Fork 的 Actions artifact 不是私有交付。仅在确有个人构建/使用权限、由仓库所有者本人测试、且不转发或公开分发的前提下，可把已通过同 SHA Flutter 检查、Android 编译、原生单测及资源回归的 APK 送到自己的私有 GitHub 仓库。此选项不替代任何素材授权或公开发行许可审计；不需要密码压缩包，不接入正式更新源。

1. 自己创建一个独立的、已初始化（例如有 README）的 Private 仓库作为下载存储，不邀请其他用户，不将其改为公开。无需把 Kiko 源码迁移过去。目标必须与本 Fork 同一所有者。
2. 在 GitHub 创建 fine-grained PAT，仅选择该私有下载仓库，授予 Contents: Read and write，使用合理到期时间。不要把 token 发到聊天或提交到源码。
3. 在本 Fork Settings → Secrets and variables → Actions 中，新增 Repository secret `KIKO_PERSONAL_DELIVERY_TOKEN`；新增 Repository variables `KIKO_PERSONAL_DELIVERY_REPO`（owner/repo，大小写与 GitHub 一致）和 `KIKO_PERSONAL_APK_COMMIT`（已通过 Flutter CI、且本人确认可作个人测试的完整 SHA）。重跑该 SHA 的 Android workflow。不要将其与公开发行批准变量混用。
4. 到私有下载仓库 Releases 下载裸 APK；同时提供 SHA256SUMS 和 COMMIT.txt。默认使用临时调试签名，不保证覆盖旧包；先备份，不强制卸载。正式签名与应用内更新仍按上文执行。完成测试可删除个人批准变量、撤销 token。

每次交付前均验证目的仓库确实为 private、同一所有者且可写。未配置、未批准或校验失败时不交付；不通过公开 artifact 绕过门禁。目标仓库尚未创建或配置时没有可下载 APK。

## 免 PAT 的首个安装包：独立私有 Actions

新增 `.github/workflows/kiko-private-apk.yml`，构建前检查 Flutter 回归结果，固定使用 2.1.0 源码 147b0301ef1d1ea018daba12797b509d717aed4d。仅允许本账户专用 Private 仓库 `xbu080675-creator/kiko-builds` 调用，并在构建前和上传前核对私有状态。无需跨库 PAT，不改旧 Kiko-ai 或其他仓库。原生回归、APK 签名校验、应用 ID、版本、ARM64、资产与 SHA256 校验成功后才上传私有 Actions artifact。GitHub 的下载为普通无密码 ZIP，解压即 APK；不是正式签名更新包。只供有相应权限的本人测试，不转发。首次运行需所有者创建该私有库并添加调用工作流；公共发行门禁不变。请勿将私有库公开。
