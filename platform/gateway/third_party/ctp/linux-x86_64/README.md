# Linux x86_64 CTP SDK（需自行放入官方库）

本目录用于存放上期技术官方 Linux 版 CTP 动态库，供 ECS 上的 prod 环境链接。仓库默认**不包含** `.so` 文件（官方 SDK 需从上海期货信息技术公司获取）。

当前本机开发使用的是 `_docs/ctp/` 下的 macOS 版 `v6.7.13_MacOS_20260529`。Linux 包请尽量选择**同一大版本**（6.7.13 或官方说明兼容的版本），避免头文件与库不一致。

## 获取与放置

1. 从[上期技术文档下载](http://www.sfit.com.cn/5_2_DocumentDown.htm)下载 Linux x86_64 版交易/行情 API（不要下载 ARM 版）。
2. 将下面两个库放到本目录的 `lib/` 下，文件名保持如下（若官方包名称不同，请改名或在解压后复制）：

```text
_docs/ctp/linux-x86_64/
├── README.md
├── include/                  # 可选；若提供则优先于 ../include
│   └── *.h
└── lib/
    ├── libthosttraderapi_se.so
    └── libthostmduserapi_se.so
```

3. 在 Ubuntu 22.04 / 24.04 x86_64 上构建：

```bash
sudo apt-get update
sudo apt-get install -y cmake g++ ninja-build libsqlite3-dev zlib1g-dev
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build --parallel
```

若 `lib/` 中缺少上述 `.so`，CMake 会报错并指向本说明，不会生成不完整的可执行文件。

生产部署步骤见 `_docs/deploy/README.md` 与 `_docs/deploy/ecs-linux.md`。
