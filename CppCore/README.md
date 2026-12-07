# CppCore

C ABI / C++20 核心接入预留目录（尚未接入编译 target）。

预期内容：

- `include/`：对外 C 头（给 Bridge 用）
- `src/`：ABI 实现与按需引用的 C++ 源，或链接外部静态库

当前仓库已清空业务 C++ 树；重建 `engine` / `runtime` / `gateway` 等模块后再接到此处。
