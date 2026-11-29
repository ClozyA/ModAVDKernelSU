# ModAVDKernelSU

[简体中文](README.md) | **English**

Builds `kernelsu.ko` for ModAVD's Android 14 API 34 Google APIs x86_64 r14 image. Its kernel release is `6.1.23-android14-4-00257-g7e35917775b8-ab9964412`. A generic prebuilt module for the same KMI is not guaranteed to load on this kernel.

`targets.json` pins the Google kernel SHA-256, kernel source commit, KernelSU source commit, and DDK image digest. The build verifies `kernel-ranchu` and the Android CI manifest, then fetches the exact source with Git. The container prepares the kernel using its `IKCONFIG` and verifies the module name and full kernel release in the resulting ELF's `.modinfo`.

- `x86_64-seccomp-skip.patch` preserves the kernel's decision to skip a system call when the call number is read again.
- `x86_64-do_syscall_64-fallback.patch` selects the compatibility entry when r14 lacks `x64_sys_call`. It applies after the first patch.
- `disable-module-unload.patch` disables live unloading. In-flight system calls may return to module code. Shut down the guest normally to remove the module.

Use Docker, Python 3, and Git on Linux x86_64. Prepare a full KernelSU clone containing the configured `ksu_commit` and pass the target ID, checkout path, and working directory to `build-target.sh`. Outputs are in `<target ID>/out` under that directory. The log includes the module SHA-256 and vermagic.

PR builds validate changes. Only a manual build on the official repository's `main` can publish an artifact, and only when its output matches the pinned SHA-256. After changing build inputs, maintainers should validate boot and live kernel status on a disposable r14 instance. Once independent builds produce the same digest, pin the matching digest and size in this repository and the ModAVDManager manifest. A maintainer attaches the verified module to this repository's Release as an optional download, for example under `v3.3.1-a14-6.1`. It is excluded from the installer. See [THIRD_PARTY.md](THIRD_PARTY.md) for corresponding source and licensing.

Scripts and configuration are Apache-2.0. KernelSU patches are GPL-2.0-only. See [LICENSE](LICENSE) for the full terms. The x86_64 AVD build approach draws on [avd-kernelsu-x86_64-MultiSU](https://github.com/imkamaran/avd-kernelsu-x86_64-MultiSU).
