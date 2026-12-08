# Linux x86_64 CTP SDK（需自行放入官方库）

本目录存放上期技术官方 Linux 版 CTP 动态库。仓库默认**不包含** `.so`。

请尽量选择与 macOS 头文件同一大版本（当前头文件对应 `6.7.13`）。

## 放置

从 [上期技术文档下载](http://www.sfit.com.cn/5_2_DocumentDown.htm) 取得 Linux x86_64 包后：

```text
linux-x86_64/lib/
├── libthostmduserapi_se.so
└── libthosttraderapi_se.so
```

`MYSTABX_WITH_CTP=ON` 且在非 Apple 平台时，CMake 会尝试链接上述路径。
