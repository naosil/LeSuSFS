#!/bin/bash
# Patches author: simonpunk @ GitLab
#                 backslashxx @ GitHub
# Shell author: JackA1ltman <cs2dtzq@163.com>
# Adapted for Linux 3.10.108
# Scope: execve, faccessat, sys_read, stat, input, sys_reboot, setresuid ONLY

patch_files=(
    fs/exec.c
    fs/open.c
    fs/read_write.c
    fs/stat.c
    drivers/input/input.c
    kernel/sys.c
)

PATCH_LEVEL="1.0"
echo "Current susfs patch version: $PATCH_LEVEL"

for i in "${patch_files[@]}"; do

    if grep -q "ksu_handle" "$i"; then
        echo "[-] Warning: $i contains KernelSU"
        echo "[+] Code in here:"
        grep -n "ksu_handle" "$i"
        echo "[-] End of file."
        echo "======================================"
        continue
    fi

    case $i in
    # fs/ changes
    ## exec.c
    fs/exec.c)
        sed -i 's/^static int do_execve_common(/#ifdef CONFIG_KSU_SUSFS\n__attribute__((hot))\nextern int ksu_handle_execve_common(int *fd, const char **filename_ptr,\n\t\t\t\tvoid *argv, void *envp, int *flags);\n__attribute__((hot))\nextern int ksu_handle_post_execve_common(int *fd, const char **filename_ptr,\n\t\t\t\tvoid *argv, void *envp, int *flags, int *retval);\n#endif\n\n&/' fs/exec.c
        sed -i '/^static int do_execve_common(/,/^}/s/^\([[:space:]]*\)bool is_su;/&\n\n#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_execve_common((int *)AT_FDCWD, \&filename, \&argv, \&envp, 0);\n#endif/' fs/exec.c
        sed -i '/^static int do_execve_common(/,/^}/s/^out_ret:/&\n#ifdef CONFIG_KSU_SUSFS\n\tksu_handle_post_execve_common((int *)AT_FDCWD, \&filename, \&argv, \&envp, 0, \&retval);\n#endif/' fs/exec.c

        if grep -q "ksu_handle_execve_common" "fs/exec.c" && grep -q "ksu_handle_post_execve_common" "fs/exec.c"; then
            echo "[+] fs/exec.c Patched!"
            echo "[+] Count: $(grep -cE "ksu_handle_(post_)?execve_common" "fs/exec.c")"
        else
            echo "[-] fs/exec.c patch failed."
        fi

        echo "======================================"
        ;;
    ## open.c
    fs/open.c)
        sed -i '/^SYSCALL_DEFINE4(fallocate,/,/^}/s/^}/}\n\n#ifdef CONFIG_KSU_SUSFS\n__attribute__((hot))\nextern int ksu_handle_faccessat(int *dfd, const char __user **filename_user,\n\t\t\t\tint *mode, int *flags);\n#endif/' fs/open.c
        sed -i '/^SYSCALL_DEFINE3(faccessat,/,/^}/s/\([[:blank:]]*\)if (mode & ~S_IRWXO)/#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_faccessat(\&dfd, \&filename, \&mode, NULL);\n#endif\n\n\1if (mode \& ~S_IRWXO)/' fs/open.c

        if grep -q "ksu_handle_faccessat" "fs/open.c"; then
            echo "[+] fs/open.c Patched!"
            echo "[+] Count: $(grep -c "ksu_handle_faccessat" "fs/open.c")"
        else
            echo "[-] fs/open.c patch failed."
        fi

        echo "======================================"
        ;;
    ## read_write.c
    fs/read_write.c)
        sed -i 's/^SYSCALL_DEFINE3(read,/#ifdef CONFIG_KSU_SUSFS\nextern struct static_key_true ksu_is_init_rc_hook_enabled;\nextern __attribute__((cold)) int ksu_handle_sys_read(unsigned int fd,\n\t\t\t\tchar __user **buf_ptr, size_t *count_ptr);\n#endif\n\n&/' fs/read_write.c
        sed -i '/^SYSCALL_DEFINE3(read,/,/^}/s/^\([[:space:]]*\)if (f.file) {/#ifdef CONFIG_KSU_SUSFS\n\1if (static_branch_unlikely(\&ksu_is_init_rc_hook_enabled))\n\1\tksu_handle_sys_read(fd, \&buf, \&count);\n#endif\n&/' fs/read_write.c

        if grep -q "ksu_handle_sys_read" "fs/read_write.c"; then
            echo "[+] fs/read_write.c Patched!"
            echo "[+] Count: $(grep -c "ksu_handle_sys_read" "fs/read_write.c")"
        else
            echo "[-] fs/read_write.c patch failed."
        fi

        echo "======================================"
        ;;
    ## stat.c
    fs/stat.c)
        sed -i 's/^#if !defined(__ARCH_WANT_STAT64) || defined(__ARCH_WANT_SYS_NEWFSTATAT)/#ifdef CONFIG_KSU_SUSFS\n__attribute__((hot))\nextern int ksu_handle_stat(int *dfd, const char __user **filename_user,\n\t\t\t\tint *flags);\n\nextern void ksu_handle_newfstat_ret(unsigned int *fd, struct stat __user **statbuf_ptr);\n#if defined(__ARCH_WANT_STAT64) || defined(__ARCH_WANT_COMPAT_STAT64)\nextern void ksu_handle_fstat64_ret(unsigned long *fd, struct stat64 __user **statbuf_ptr);\n#endif\n#endif\n\n&/' fs/stat.c
        sed -i 's/^\([[:space:]]*\)error = vfs_fstatat(dfd, filename, &stat, flag);/#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_stat(\&dfd, \&filename, \&flag);\n#endif\n&/' fs/stat.c
        sed -i '/^SYSCALL_DEFINE2(newfstat,/,/^}/s/^\([[:space:]]*\)error = cp_new_stat(&stat, statbuf);/&\n\n#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_newfstat_ret(\&fd, \&statbuf);\n#endif/' fs/stat.c
        sed -i '/^SYSCALL_DEFINE2(fstat64,/,/^}/s/^\([[:space:]]*\)error = cp_new_stat64(&stat, statbuf);/&\n\n#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_fstat64_ret(\&fd, \&statbuf);\n#endif/' fs/stat.c

        if grep -q "ksu_handle_stat" "fs/stat.c" && grep -q "ksu_handle_newfstat_ret" "fs/stat.c" && grep -q "ksu_handle_fstat64_ret" "fs/stat.c"; then
            echo "[+] fs/stat.c Patched!"
            echo "[+] Count: $(grep -cE "ksu_handle_(stat|newfstat_ret|fstat64_ret)" "fs/stat.c")"
        else
            echo "[-] fs/stat.c patch failed."
        fi

        echo "======================================"
        ;;
    # drivers/ changes
    ## input/input.c
    drivers/input/input.c)
        sed -i 's/^void input_event(/#ifdef CONFIG_KSU_SUSFS\nextern struct static_key_true ksu_is_input_hook_enabled;\nextern __attribute__((cold)) int ksu_handle_input_handle_event(\n\t\t\tunsigned int *type, unsigned int *code, int *value);\n#endif\n\n&/' drivers/input/input.c
        sed -i '/^void input_event(/,/^}/s/^\([[:space:]]*\)if (is_event_supported(type, dev->evbit, EV_MAX)) {/#ifdef CONFIG_KSU_SUSFS\n\1if (static_branch_unlikely(\&ksu_is_input_hook_enabled))\n\1\tksu_handle_input_handle_event(\&type, \&code, \&value);\n#endif\n\n&/' drivers/input/input.c

        if grep -q "ksu_handle_input_handle_event" "drivers/input/input.c"; then
            echo "[+] drivers/input/input.c Patched!"
            echo "[+] Count: $(grep -c "ksu_handle_input_handle_event" "drivers/input/input.c")"
        else
            echo "[-] drivers/input/input.c patch failed."
        fi

        echo "======================================"
        ;; 
    # kernel/ changes
    ## sys.c
    kernel/sys.c)
        # sys_reboot
        if grep -Rq --include="*.c" --include="*.h" "ksu_handle_sys_reboot" "KernelSU/kernel/" >/dev/null 2>&1; then
            if ! grep -q "ksu_handle_sys_reboot" "kernel/sys.c"; then
                sed -i 's/^static DEFINE_MUTEX(reboot_mutex);/&\n\n#ifdef CONFIG_KSU_SUSFS\nextern int ksu_handle_sys_reboot(int magic1, int magic2, unsigned int cmd, void __user **arg);\n#endif/' kernel/sys.c
                sed -i '/^SYSCALL_DEFINE4(reboot,/,/^}/s/^\([[:space:]]*\)int ret = 0;/&\n\n#ifdef CONFIG_KSU_SUSFS\n\1ksu_handle_sys_reboot(magic1, magic2, cmd, \&arg);\n#endif/' kernel/sys.c
            fi

            if grep -q "ksu_handle_sys_reboot" "kernel/sys.c"; then
                echo "[+] kernel/sys.c (sys_reboot) Patched!"
                echo "[+] Count: $(grep -c "ksu_handle_sys_reboot" "kernel/sys.c")"
            else
                echo "[-] kernel/sys.c (sys_reboot) patch failed for unknown reasons, please provide feedback in time."
            fi
        else
            echo "[-] KernelSU have no ksu_handle_sys_reboot, Skipped."
        fi

        echo "--------------------------------------"

        # setresuid
        if grep -Rq --include="*.c" --include="*.h" "ksu_handle_setresuid" "KernelSU/kernel/" >/dev/null 2>&1; then
            if ! grep -q "ksu_handle_setresuid" "kernel/sys.c"; then
                sed -i '/^SYSCALL_DEFINE1(setuid,/,/^}/s/^}/}\n\n#ifdef CONFIG_KSU_SUSFS\nextern int ksu_handle_setresuid(uid_t ruid, uid_t euid, uid_t suid);\n#endif/' kernel/sys.c
                sed -i '/^SYSCALL_DEFINE3(setresuid,/,/^}/s/^\([[:space:]]*\)kruid = make_kuid(ns, ruid);/#ifdef CONFIG_KSU_SUSFS\n\1(void)ksu_handle_setresuid(ruid, euid, suid);\n#endif\n\n&/' kernel/sys.c
            fi

            if grep -q "ksu_handle_setresuid" "kernel/sys.c"; then
                echo "[+] kernel/sys.c (setresuid) Patched!"
                echo "[+] Count: $(grep -c "ksu_handle_setresuid" "kernel/sys.c")"
            else
                echo "[-] kernel/sys.c (setresuid) patch failed for unknown reasons, please provide feedback in time."
            fi
        else
            echo "[-] KernelSU have no ksu_handle_setresuid, Skipped."
        fi

        echo "======================================"
        ;;
    esac
done
