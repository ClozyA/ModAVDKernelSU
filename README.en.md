# ModAVDKernelSU

[简体中文](README.md) | **English**

Builds `kernelsu.ko` for ModAVD's Android 14 API 34 Google APIs x86_64 r14 image. Its kernel release is `6.1.23-android14-4-00257-g7e35917775b8-ab9964412`. A generic prebuilt module for the same KMI is not guaranteed to load on this kernel.

`targets.json` pins the Google kernel SHA-256, kernel source commit, KernelSU source commit, and DDK image digest. The build verifies `kernel-ranchu` and the Android CI manifest, then fetches the exact source with Git. The container prepares the kernel using its `IKCONFIG` and verifies the module name and full kernel release in the resulting ELF's `.modinfo`.

- `x86_64-seccomp-skip.patch` preserves the kernel's decision to skip a system call when the call number is read again.
- `x86_64-do_syscall_64-fallback.patch` selects the compatibility entry when r14 lacks `x64_sys_call`. It applies after the first patch.
- `disable-module-unload.patch` disables live unloading. In-flight system calls may return to module code. Shut down the guest normally to remove the module.

Use Docker, Python 3, and Git on Linux x86_64. Prepare a full KernelSU clone containing the configured `ksu_commit` and pass the target ID, checkout path, and working directory to `build-target.sh`. Outputs are in `<target ID>/out` under that directory. The log includes the module SHA-256 and vermagic.

PR builds validate changes. While `lkm_sha256` and `lkm_size` are not pinned in `targets.json`, the build uploads its output as an artifact named `UNVERIFIED-candidate-<target ID>-<short commit hash>`, kept for 5 days, for device testing only. It is not a release. ModAVDManager never downloads a candidate, and its UI cannot import one. For device testing, import it with `modavd components import-ksu <file or folder> --lkm-sha256 <SHA-256>`, which explicitly trusts that digest. The release artifact, `verified-ksu-lkm-<target ID>`, is uploaded only by a manual build on the official repository's `main`, and only when the output matches both the pinned size and SHA-256. The module is excluded from the installer. See [THIRD_PARTY.md](THIRD_PARTY.md) for corresponding source and licensing.

## Release tag and file name

This target's module is published in this repository's Release `v3.3.1-a14-6.1` as `a14-api34-6.1_kernelsu-v3.3.1_kernelsu.ko`. ModAVDManager's download URL hard-codes this tag and file name.

- Tag: `<ksu_version>-a<Android version>-<kernel major.minor>`, that is `ksu_version` followed by `kmi` with `android` shortened to `a` (`android14-6.1` → `a14-6.1`).
- File name: `<target ID>_kernelsu-<ksu_version>_kernelsu.ko`, the same name as the file in the `verified-` artifact.

Follow these rules when changing the KernelSU version or adding a target, and update ModAVDManager's download URL to match.

## How maintainers publish a new version

1. When changing build inputs (`targets.json`, patches, scripts), reset `lkm_sha256` and `lkm_size` to `null` and open a PR. Once the PR build passes, download the `UNVERIFIED-candidate-…` artifact from that run's Actions page. The step summary shows its size and SHA-256.
2. Validate the candidate on a disposable r14 test instance. Import it with `modavd components import-ksu <extracted .ko or folder> --lkm-sha256 <SHA-256 from the step summary>`, then check that it loads, its vermagic is the full kernel release, unloading returns EBUSY, and the guest boots and shuts down normally.
3. Once it passes, copy the size and SHA-256 from the step summary into `lkm_size` and `lkm_sha256` in `targets.json` and open a PR. That PR build checks both the size and the digest and fails on a mismatch. When possible, confirm the digest with an independent build.
4. After merging, run this workflow manually on `main` (Actions → Build KernelSU LKM → Run workflow) to get the `verified-ksu-lkm-<target ID>` artifact, kept for 14 days.
5. Create the tag and Release named by the rules above, attach the `.ko`, `SHA256SUMS.txt`, and `.env` from the `verified-` artifact, and pin the same size and SHA-256 in ModAVDManager's KernelSU manifest.

## License and sources

Scripts and configuration are Apache-2.0. KernelSU patches are GPL-2.0-only. See [LICENSE](LICENSE) for the full terms. The x86_64 AVD build approach draws on [avd-kernelsu-x86_64-MultiSU](https://github.com/imkamaran/avd-kernelsu-x86_64-MultiSU). `x86_64-seccomp-skip.patch` and `x86_64-do_syscall_64-fallback.patch` are taken from the `patches/` directory of [avd-kernelsu-x86_64](https://github.com/leemikepop/avd-kernelsu-x86_64) at commit `d82e42733f08a03220dbbe72d7d998c162ca74d6` and are licensed GPL-2.0-only. avd-kernelsu-x86_64-MultiSU is a fork of it and has the same two files at commit `c4c5f421ba74b58b49d0a9f47fed2da97a836e8c`. Their content is unchanged; only a source note was added at the top of each file.
