# CTP 原生 SDK（上期技术官方）

本目录存放上海期货信息技术有限公司（上期技术，SFIT）发行的官方 CTP API 原生类库，
供 `platform/ctp-gateway` 在开启 `MYSTABX_WITH_CTP` 时链接。**不是** vnpy 封装，也**不是** SimNow 配置。

## 版本与来源

| 项 | 内容 |
|---|---|
| 发行方 | 上海期货信息技术有限公司（上期技术） |
| 版本 | `v6.7.13_MacOS_20260529` |
| 宿主系统 | macOS 10.15 及以上（通用二进制 `x86_64` + `arm64`） |
| 原始包 | `TraderapiMduserapi_6.7.13_MacOS.zip` |
| 原始包 MD5 | `8e76dbe3eeed0744fb0edd8108efd891` |
| 官方说明 | 见 `README_官方.txt`（原文未改） |

官方下载：`http://www.sfit.com.cn/5_2_DocumentDown.htm`（需期货公司账号）。

## 目录约定

```text
third_party/ctp/
├── README.md                 # 本文件
├── README_官方.txt
├── include/                  # 头文件（可入库）
├── lib/                      # macOS framework（二进制默认不入库，本地放置）
│   ├── thosttraderapi_se.framework
│   └── thostmduserapi_se.framework
├── linux-x86_64/             # Linux 预留；当前仅占位
└── PrivacyNotice/            # 看穿式终端采集合规文件
```

## Git 与本地二进制

- **入库：** `include/`、本 README、`README_官方.txt`、`linux-x86_64/` 占位、合规说明。
- **默认不入库：** `lib/**` 下 framework 二进制（体积大、按机拷贝）；见仓库根 `.gitignore`。
- 本机开发：从官方包或只读参考树拷贝 `lib/`，保持 framework 内符号链接，勿解引用复制。

## CMake

```bash
cmake -S platform -B build/platform -DMYSTABX_WITH_CTP=ON
```

开启后 Gateway 会加入本目录 `include/`，并在 Apple 平台尝试链接 `lib/*.framework`。

## 渠道配置

宏源仿真连接参数见 `deploy/config/hongyuan.toml.example`；账号口令放本地
`deploy/config/hongyuan.local.toml`（已 gitignore）或环境变量，**勿提交密钥**。
本迁移**不包含** SimNow 渠道。
