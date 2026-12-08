# macOS CTP frameworks（本地放置，不入库）

将官方包中的两个 framework 拷到本目录：

- `thostmduserapi_se.framework`
- `thosttraderapi_se.framework`

```bash
# 示例：从本机 Stabx 参考树拷贝（保留符号链接）
cp -a /path/to/official/ctp/lib/thostmduserapi_se.framework .
cp -a /path/to/official/ctp/lib/thosttraderapi_se.framework .
```

二进制由根 `.gitignore` 忽略；仅本 README 入库。
