# Linux x86_64 CTP SDK（需自行放入官方库）

存放上期技术官方 Linux 版 CTP 动态库。仓库默认**不包含** `.so`。

请尽量与 macOS 头文件同一大版本（当前头文件对应 **6.7.13**）。

## 放置

```text
linux-x86_64/
├── README.md
└── lib/
    ├── libthosttraderapi_se.so
    └── libthostmduserapi_se.so
```

从[上期技术文档下载](http://www.sfit.com.cn/5_2_DocumentDown.htm)获取 Linux x86_64 包后复制到 `lib/`。

开启：`cmake -S . -B build -DMYSTABX_WITH_CTP=ON`
