# Kiko 1.8.3 持久签名与正式更新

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
