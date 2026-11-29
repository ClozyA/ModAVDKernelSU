# Third-party source

| Artifact | License | Corresponding source |
|---|---|---|
| `a14-api34-6.1_kernelsu-v3.3.1_kernelsu.ko` | GPL-2.0-only | [KernelSU commit `0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d`](https://github.com/tiann/KernelSU/tree/0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d), [local patches](patches/) and [build scripts](README.en.md) |
| Android r14 kernel build input | See the pinned Android source tree | [Android kernel/common commit `7e35917775b8b3e3346a87f294e334e258bf15e6`](https://android.googlesource.com/kernel/common/+/7e35917775b8b3e3346a87f294e334e258bf15e6), with the configuration extracted from the r14 `kernel-ranchu` pinned in [targets.json](targets.json) |

Publish the matching repository commit and the source references alongside the verified Release asset. The build summary and target environment record the exact locked inputs and output digest.
