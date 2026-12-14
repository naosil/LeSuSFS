# LeSuSFS - Legacy SuSFS

> [!NOTE]
> **Current SUSFS version: 2.4.0**  
> **Target kernel: 3.10**
> 
## Introduction 
A kernel-based root hiding patch adapted and backported specifically for legacy **Linux 3.10** kernels, based on the **Linux&nbsp;4.4** SUSFS implementation by **[JackA1ltman](https://github.com/JackA1ltman)**. It aims to bring modern SUSFS capabilities to older Android devices running KernelSU.

> [!IMPORTANT]
> **Work in Progress (WIP):** This thing is still under active development and testing.
> 
> **Compatibility:** Currently, these patches are specifically tailored and tested for **[BakaSU](https://github.com/Baka-SU/BakaSU)** (though multiple `ksu` manager variants remain usable alongside the BakaSU kernel implementation)

## Implement

### Integrate BakaSU into kernel 
Run the setup script in the root directory of your kernel source

```bash
curl -LSs "https://raw.githubusercontent.com/Baka-SU/BakaSU/main/kernel/setup.sh" | bash -s main
```

### Apply patches

Clone this repository into your kernel root directory first, then apply the patches from the root of your kernel
```bash
git apply LeSuSFS/patch/susfs-patch-to-3.10.patch
git apply LeSuSFS/patch/backshim.patch
bash LeSuSFS/patch/compatibility.sh
bash LeSuSFS/patch/susfs-inline-hook-patches.sh
```

### Enable Kconfig options
Add to your kernel `defconfig`

```bash
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y
```

## Acknowledgements

* **[KernelSU](https://github.com/tiann/kernelSU)**: Upstream 
* **[BakaSU](https://github.com/Baka-SU/BakaSU)**: KernelSU fork 
* **[simonpunk](https://gitlab.com/simonpunk/)**: SUSFS
* **[JackA1ltman](https://github.com/JackA1ltman)**: Non-GKI adaptation
