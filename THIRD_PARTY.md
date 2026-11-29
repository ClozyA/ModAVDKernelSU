# Third-party source

| Artifact | License | Corresponding source |
|---|---|---|
| `a14-api34-6.1_kernelsu-v3.3.1_kernelsu.ko` | GPL-2.0-only | [KernelSU commit `0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d`](https://github.com/tiann/KernelSU/tree/0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d), [local patches](patches/) and [build scripts](README.en.md) |
| `patches/x86_64-seccomp-skip.patch`, `patches/x86_64-do_syscall_64-fallback.patch` | GPL-2.0-only | Taken unchanged from [avd-kernelsu-x86_64 commit `d82e42733f08a03220dbbe72d7d998c162ca74d6`](https://github.com/leemikepop/avd-kernelsu-x86_64/tree/d82e42733f08a03220dbbe72d7d998c162ca74d6/patches) (`patches/`, licensed GPL-2.0-only by its [patches/LICENSE](https://github.com/leemikepop/avd-kernelsu-x86_64/blob/d82e42733f08a03220dbbe72d7d998c162ca74d6/patches/LICENSE)); identical in its fork [avd-kernelsu-x86_64-MultiSU commit `c4c5f421ba74b58b49d0a9f47fed2da97a836e8c`](https://github.com/imkamaran/avd-kernelsu-x86_64-MultiSU/tree/c4c5f421ba74b58b49d0a9f47fed2da97a836e8c/patches). A source note was added at the top of each file |
| Android r14 kernel build input | See the pinned Android source tree | [Android kernel/common commit `7e35917775b8b3e3346a87f294e334e258bf15e6`](https://android.googlesource.com/kernel/common/+/7e35917775b8b3e3346a87f294e334e258bf15e6), with the configuration extracted from the r14 `kernel-ranchu` pinned in [targets.json](targets.json) |

Publish the matching repository commit and the source references alongside the verified Release asset. The build summary and target environment record the exact locked inputs and output digest.
