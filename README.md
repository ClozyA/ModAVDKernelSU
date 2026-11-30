# ModAVDKernelSU

**简体中文** | [English](README.en.md)

为 ModAVD 的 Android 14 API 34 Google APIs x86_64 r14 镜像构建 `kernelsu.ko`。该镜像的内核版本是 `6.1.23-android14-4-00257-g7e35917775b8-ab9964412`。同 KMI 的通用预编译模块不能保证在这份内核上加载。

`targets.json` 锁定 Google 内核 SHA-256、内核源码提交、KernelSU 源码提交和 DDK 镜像 digest。构建首先核对镜像归档里的 `kernel-ranchu` 与 Android CI 清单，再通过 Git 取对应源码。容器里根据 `IKCONFIG` 准备源码，构建后读取 ELF 的 `.modinfo` 并核对模块名和完整内核版本。

- `x86_64-seccomp-skip.patch` 保留内核已决定跳过的系统调用。后续重新读取系统调用号时仍保留这个结果。
- `x86_64-do_syscall_64-fallback.patch` 在 r14 缺少 `x64_sys_call` 时选用现有兼容入口，按顺序在前一份补丁之后应用。
- `disable-module-unload.patch` 禁止在线卸载。运行中的系统调用返回时仍可能经过模块代码，通过正常关闭客体移除模块。
- `observer-release-mount-reference.patch` 在注册包监听后释放 `/data/system` 的挂载引用，让 Android 关机时能卸载 `/data`。

在 Linux x86_64 上使用 Docker、Python 3 和 Git。准备一份完整克隆，能解析配置中 `ksu_commit` 的 KernelSU Git 仓库，将目标 ID、该仓库路径和工作目录传给 `build-target.sh`。输出在工作目录的 `<目标 ID>/out`，日志包含模块的 SHA-256 和 vermagic。

PR 构建用于验证。`targets.json` 里还没钉模块的 `lkm_sha256` 和 `lkm_size` 时，构建会把产物上传成名为 `UNVERIFIED-candidate-<目标 ID>-<提交短哈希>` 的制品，保留 5 天，只供上机验证，不是正式版。ModAVDManager 不会下载候选制品，界面里也导入不了；要上机验证，用 `modavd components import-ksu <文件或文件夹> --lkm-sha256 <SHA-256>` 显式信任后导入。正式制品只在官方仓库 `main` 的手动构建、并且输出和钉住的大小、SHA-256 都一致时上传，名字是 `verified-ksu-lkm-<目标 ID>`。安装包不包含模块。对应源码和许可证见 [THIRD_PARTY.md](THIRD_PARTY.md)。

## 发布标签和文件名

这个目标首次发布的标签是 `v3.3.1-a14-6.1`，附件名是 `a14-api34-6.1_kernelsu-v3.3.1_kernelsu.ko`。ModAVDManager 按固定的标签和文件名下载，再核对文件大小和 SHA-256。

- 首次发布用 `<ksu_version>-a<Android 版本>-<内核主次版本>`，将 `kmi` 里的 `android` 缩写成 `a`（`android14-6.1` → `a14-6.1`）。同一版本和目标重新构建时，追加 `-r2`，后续依次用 `-r3` 等。保留已发布的标签和附件，旧版管理器仍会按原地址下载并核对旧钉值。
- 文件名：`<目标 ID>_kernelsu-<ksu_version>_kernelsu.ko`，和 `verified-` 制品里的文件同名。

包含关机修复的 Android 14 r14 构建使用 `v3.3.1-a14-6.1-r2`，现有目标钉值是 259360 字节，SHA-256 为 `c7d4b83f60cb7b0b873ab3b56624de45777620af9a1c66fe64fdbb18be7090f4`。

## 维护者怎么出一个新版本

1. 改构建输入（`targets.json`、补丁、脚本）时，把 `lkm_sha256`、`lkm_size` 改回 `null`，开 PR。PR 构建通过后，在这次运行的 Actions 页面下载 `UNVERIFIED-candidate-…` 制品；step summary 里有它的大小和 SHA-256。
2. 在一次性的 r14 测试实例上验证这份候选模块：用 `modavd components import-ksu <解压出的 .ko 或文件夹> --lkm-sha256 <step summary 里的 SHA-256>` 导入，然后确认能加载，vermagic 是完整的内核版本串，卸载返回 EBUSY，客体能正常开机和关机。
3. 验证通过后，把 step summary 里的大小和 SHA-256 填进 `targets.json` 的 `lkm_size`、`lkm_sha256`，开 PR。这次 PR 构建会同时比对大小和哈希，不一致就失败。有条件时另做一次独立构建，确认哈希一致。
4. 合并后，在 `main` 上手动触发这个工作流（Actions → Build KernelSU LKM → Run workflow），得到 `verified-ksu-lkm-<目标 ID>` 制品，保留 14 天。
5. 在 verified 制品对应的构建提交上按上面的规则建标签和 Release，上传 `.ko`、`SHA256SUMS.txt` 和 `.env`。发布后从公开下载地址重新下载 `.ko`，核对大小和 SHA-256，再同步更新 ModAVDManager 的 `OfficialLKMDownloadURL`、`OfficialLKMSize` 和 `OfficialLKMSHA256`。
6. 在管理器发版说明提醒已启用 KernelSU 的用户先正常关闭实例，再下载新版组件。命令行可以对每个实例直接运行 `modavd ksu <i> install`。在管理器里先点「移除 KernelSU」并保持清理选项未勾选，再点「启用 KernelSU」。这样会重建 ramdisk 并保留已有模块数据。新版模块的哈希与旧 ramdisk 的校验记录不同，重建前开机会回退到原版 ramdisk。

## 许可证和来源

本目录脚本和配置按 Apache-2.0 发布。KernelSU 补丁按 GPL-2.0-only 发布。许可证全文见 [LICENSE](LICENSE)。x86_64 AVD 构建思路参考 [avd-kernelsu-x86_64-MultiSU](https://github.com/imkamaran/avd-kernelsu-x86_64-MultiSU)。`x86_64-seccomp-skip.patch` 和 `x86_64-do_syscall_64-fallback.patch` 取自 [avd-kernelsu-x86_64](https://github.com/leemikepop/avd-kernelsu-x86_64) 提交 `d82e42733f08a03220dbbe72d7d998c162ca74d6` 的 `patches/` 目录，按 GPL-2.0-only 授权。avd-kernelsu-x86_64-MultiSU 是它的 fork，提交 `c4c5f421ba74b58b49d0a9f47fed2da97a836e8c` 里的这两个文件和它相同。补丁内容没有改动，只在文件开头加了来源说明。
