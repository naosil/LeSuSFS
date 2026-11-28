#!/bin/bash
# Shell author: naosil <naosil@proton.me>
# Tested kernel: 3.10
# 20261127

patch_files=(
    KernelSU/kernel/Kconfig
    KernelSU/kernel/tools/inline_hook_check.mk
    KernelSU/kernel/compat/kernel_compat.c
)

PATCH_LEVEL="1.1"
echo "Current KernelSU fix version: $PATCH_LEVEL"

for i in "${patch_files[@]}"; do

    case $i in
    # KernelSU/kernel/ changes
    ## Kconfig
    KernelSU/kernel/Kconfig)
        sed -i '/^config KSU_SUSFS/,/^endchoice/{ s/depends on THREAD_INFO_IN_TASK && 64BIT/depends on 64BIT/; /Patch and Enable SUSFS to kernel with KernelSU\./d; /SuSFS Officially support kernel 5\.10+/d; /This KSU driver support it for 4\.3+ in KSU side,/d; /But the kernel side susfs compatibility MUST completed by yourself\./d; }' KernelSU/kernel/Kconfig

        if grep -q "depends on 64BIT" "KernelSU/kernel/Kconfig" && ! grep -q "THREAD_INFO_IN_TASK" "KernelSU/kernel/Kconfig"; then
            echo "[+] KernelSU/kernel/Kconfig Patched!"
            echo "[+] Count: $(grep -c "depends on 64BIT" "KernelSU/kernel/Kconfig")"
        else
            echo "[-] KernelSU/kernel/Kconfig patch failed."
        fi

        echo "======================================"
        ;;
    # tools/ changes
    ## inline_hook_check.mk
    KernelSU/kernel/tools/inline_hook_check.mk)
 
       sed -i 's/check_ksu_hook,ksu_handle_execveat,/check_ksu_hook,ksu_handle_execve_common,/' KernelSU/kernel/tools/inline_hook_check.mk
       sed -i 's/check_ksu_hook,ksu_handle_vfs_fstat,/check_ksu_hook,ksu_handle_newfstat_ret,/' KernelSU/kernel/tools/inline_hook_check.mk
       sed -i 's|$(srctree)/kernel/reboot.c|$(srctree)/kernel/sys.c|g' KernelSU/kernel/tools/inline_hook_check.mk
       
       if grep -q "ksu_handle_execve_common" "KernelSU/kernel/tools/inline_hook_check.mk" && grep -q "ksu_handle_newfstat_ret" "KernelSU/kernel/tools/inline_hook_check.mk"; then
           echo "[+] KernelSU/kernel/tools/inline_hook_check.mk Patched!"
           echo "[+] Count: $(grep -cE "ksu_handle_(execve_common|newfstat_ret|sys_reboot)" "KernelSU/kernel/tools/inline_hook_check.mk")"
       else
           echo "[-] KernelSU/kernel/tools/inline_hook_check.mk patch failed."
       fi
       
       echo "======================================"
       ;;
    # compat/ changes
    ## kernel_compat.c
    KernelSU/kernel/compat/kernel_compat.c)
        sed -i '/CONFIG_KSU_SUSFS/,/#error SUSFS is only support in kernel 4\.3+/s/KERNEL_VERSION(4, 3, 0)/KERNEL_VERSION(3, 10, 0)/' KernelSU/kernel/compat/kernel_compat.c

        if grep -q "KERNEL_VERSION(3, 10, 0)" "KernelSU/kernel/compat/kernel_compat.c"; then
            echo "[+] KernelSU/kernel/compat/kernel_compat.c Patched!"
            echo "[+] Count: $(grep -c "KERNEL_VERSION(3, 10, 0)" "KernelSU/kernel/compat/kernel_compat.c")"
        else
            echo "[-] KernelSU/kernel/compat/kernel_compat.c patch failed."
        fi

        echo "======================================"
        ;;
    esac
done
