# macOS CTP frameworks（通用二进制，本地放置，不入库）

目录名 `macos-universal` 与同级的 `linux-x86_64` 对齐（`平台-架构`）。

官方 `v6.7.13_MacOS_20260529` 包内 framework 经 `lipo` 确认为 **fat / universal**：同时含 `x86_64` 与 `arm64`，故不用 `macos-arm64` 或 `macos-x86_64`。

将两个 framework 放入本目录 `lib/`：

- `lib/thostmduserapi_se.framework`
- `lib/thosttraderapi_se.framework`

```bash
# 示例：从本机 Stabx 参考树拷贝（保留符号链接）
cp -a /path/to/official/ctp/lib/thostmduserapi_se.framework \
  third_party/ctp/macos-universal/lib/
cp -a /path/to/official/ctp/lib/thosttraderapi_se.framework \
  third_party/ctp/macos-universal/lib/
```

二进制由根 `.gitignore` 忽略；本 README 入库。
