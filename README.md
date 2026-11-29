# ModAVDKernelSU

**简体中文** | [English](README.en.md)

为 ModAVD 的 Android 14 API 34 Google APIs x86_64 r14 镜像构建 `kernelsu.ko`。该镜像的内核版本是 `6.1.23-android14-4-00257-g7e35917775b8-ab9964412`。同 KMI 的通用预编译模块不能保证在这份内核上加载。

`targets.json` 锁定 Google 内核 SHA-256、内核源码提交、KernelSU 源码提交和 DDK 镜像 digest。构建首先核对镜像归档里的 `kernel-ranchu` 与 Android CI 清单，再通过 Git 取对应源码。容器里根据 `IKCONFIG` 准备源码，构建后读取 ELF 的 `.modinfo` 并核对模块名和完整内核版本。

- `x86_64-seccomp-skip.patch` 保留内核已决定跳过的系统调用。后续重新读取系统调用号时仍保留这个结果。
- `x86_64-do_syscall_64-fallback.patch` 在 r14 缺少 `x64_sys_call` 时选用现有兼容入口，按顺序在前一份补丁之后应用。
- `disable-module-unload.patch` 禁止在线卸载。运行中的系统调用返回时仍可能经过模块代码，通过正常关闭客体移除模块。

在 Linux x86_64 上使用 Docker、Python 3 和 Git。准备一份完整克隆，能解析配置中 `ksu_commit` 的 KernelSU Git 仓库，将目标 ID、该仓库路径和工作目录传给 `build-target.sh`。输出在工作目录的 `<目标 ID>/out`，日志包含模块的 SHA-256 和 vermagic。

PR 构建用于验证，制品只在官方仓库 `main` 的手动构建且输出 SHA-256 已固定并匹配时发布。修改构建输入后，维护者需要在 r14 测试实例上验证启动和内核状态，并在独立构建确认哈希一致后，把同一个模块哈希和大小填入本仓库和 ModAVDManager 的清单。维护者将核验后的模块作为本仓库 Release 的可选附件发布，例如标签 `v3.3.1-a14-6.1`。安装包不包含它。对应源码和许可证见 [THIRD_PARTY.md](THIRD_PARTY.md)。

本目录脚本和配置按 Apache-2.0 发布。KernelSU 补丁按 GPL-2.0-only 发布。许可证全文见 [LICENSE](LICENSE)。x86_64 AVD 构建思路参考 [avd-kernelsu-x86_64-MultiSU](https://github.com/imkamaran/avd-kernelsu-x86_64-MultiSU)。
