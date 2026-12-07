# macOS CTP frameworks（本地放置）

本目录默认 **gitignore**。放入官方 SDK 中的：

- `thostmduserapi_se.framework`
- `thosttraderapi_se.framework`

来源：上期技术 `TraderapiMduserapi_6.7.13_MacOS.zip`，或本机参考树  
`/Users/x/Documents/Stabx/v-c++/mystabx/_docs/ctp/lib/`。

```bash
cp -a /path/to/thostmduserapi_se.framework gateway/third_party/ctp/lib/
cp -a /path/to/thosttraderapi_se.framework gateway/third_party/ctp/lib/
```

然后：`cmake -S . -B build -DMYSTABX_WITH_CTP=ON`
