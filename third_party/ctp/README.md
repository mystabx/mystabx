# CTP 原生 SDK（上期技术官方）

本目录存放上海期货信息技术有限公司（上期技术，SFIT）发行的官方 CTP API 原生类库，
供 `gateway/`（目标名 `mystabx-gateway`）在开启 `MYSTABX_WITH_CTP` 时链接。**不是** vnpy 封装。

按 [docs/architecture.md](../../docs/architecture.md)，CTP 官方库与头文件放在仓库根 `third_party/`。

## 版本与来源

| 项 | 内容 |
| --- | --- |
| 发行方 | 上海期货信息技术有限公司（上期技术） |
| 版本 | `v6.7.13_MacOS_20260529` |
| 宿主系统 | macOS 10.15 及以上 |
| 架构 | **universal**：`x86_64` + `arm64`（`lipo` 已核实；故目录名 `macos-universal`，非 `macos-arm64`） |
| 原始包 | `TraderapiMduserapi_6.7.13_MacOS.zip` |
| 原始包 MD5 | `8e76dbe3eeed0744fb0edd8108efd891` |
| 官方说明 | 见 `README_官方.txt`（原文未改） |

官方下载：`http://www.sfit.com.cn/5_2_DocumentDown.htm`（需期货公司账号）。

## 目录约定

```text
third_party/ctp/
├── README.md
├── README_官方.txt
├── include/                     # 头文件（可入库）
├── macos-universal/             # macOS fat frameworks（与 linux-x86_64 同级）
│   ├── README.md
│   └── lib/
│       ├── thosttraderapi_se.framework
│       └── thostmduserapi_se.framework
├── linux-x86_64/                # Linux 预留；.so 放入 lib/
└── PrivacyNotice/               # 看穿式终端采集合规文件
```

## 本机缺什么 / 放哪里

| 需要 | 路径 | 入库？ |
| --- | --- | --- |
| 头文件 `ThostFtdc*.h` | `include/` | 是 |
| macOS frameworks | `macos-universal/lib/thostmduserapi_se.framework`、`thosttraderapi_se.framework` | **否**（gitignore；从官方包或本机 Stabx `_docs/ctp/lib` 拷贝） |
| Linux `.so` | `linux-x86_64/lib/libthostmduserapi_se.so`、`libthosttraderapi_se.so` | **否**（从官方 Linux 包放入） |

拷贝 framework 时保留目录内符号链接（`cp -a`），勿解引用复制。

```bash
cp -a /Users/x/Documents/Stabx/v-c++/mystabx/_docs/ctp/lib/*.framework \
  third_party/ctp/macos-universal/lib/
```

## CMake

```bash
cmake -S . -B build -DMYSTABX_WITH_CTP=OFF
cmake -S . -B build -DMYSTABX_WITH_CTP=ON   # 需 headers；frameworks 缺失时警告但不强制失败
cmake --build build --target mystabx-gateway
```

开启后 `gateway` 加入本目录 `include/`，Apple 上链接 `macos-universal/lib/*.framework`，Linux 上链接 `linux-x86_64/lib/*.so`。

## 渠道说明

柜台前置账号 / 口令 / 授权码属运行期凭证，勿提交仓库。宏源对接见 [docs/brokers/ctp-hongyuan.md](../../docs/brokers/ctp-hongyuan.md) 与 [deploy/config/hongyuan.toml.example](../../deploy/config/hongyuan.toml.example)。
