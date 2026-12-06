[PROMPT]

**任务**　在 `lab5/lab5_new_final/kern/process/proc.c` 实现「创建加载第一个用户进程」。从 init 创建过渡内核线程开始，将镜像中的 ELF 装进该线程的新地址空间，经异常返回首次执行用户入口，最后由 init 等待并回收子进程。

**操作要求**　执行本提示词时直接修改该实际文件。在标有 `lab5 function2` 的位置安排下列八个定义。将使用 `KERNEL_EXECVE` 宏的函数放在宏定义之后，复用已有的 `proc_init` 和 `copy_thread`。保留模块注释，提交时将本模块的 `YOUR CODE` 换为本人学号。

**输出要求**　按下述接口和规格实现，列出修改文件，简述 ELF 何时进入内核镜像、何时装入用户页表，以及首次返回用户态时栈和特权级如何变化。无需编译、运行或评分。

[RELY]

- `proc_init` 建立 PID 0 的 idle 和 PID 1 的 init。`kernel_thread_entry` 从 `s0` 取入口、从 `s1` 取参数；线程函数返回后会调用 `do_exit`。模块三提供 `do_fork`，模块四处理退出。
- `set_links` 已维护子女、兄弟和全局链表及计数，`remove_links` 是对应的摘除操作。`unhash_proc`、`put_kstack`、`kfree` 用于最终回收。`wakeup_proc` 会清除等待原因。
- `mm_create`、`setup_pgdir`、`mm_map`、`pgdir_alloc_page` 建立地址空间。`mm->pgdir` 是内核虚拟地址，PCB 的 `pgdir` 及 `lsatp` 使用物理地址。用 `exit_mmap`、`put_pgdir`、`mm_destroy` 释放相应资源。
- `libs/elf.h` 定义 `elfhdr`、`proghdr` 和段权限。`Makefile` 提供测试程序的 `TEST`、`TESTSTART`、`TESTSIZE`。`forkrets(tf)` 以传入帧为栈进入 `__trapret`；返回 U 态时，汇编根据帧尾计算下次陷入使用的内核栈顶。

[GUARANTEE]

```c
static struct proc_struct *alloc_proc(void);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);
static int init_main(void *arg);
static int user_main(void *arg);
static int kernel_execve(const char *name, unsigned char *binary, size_t size);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
static int load_icode(unsigned char *binary, size_t size);
int do_wait(int pid, int *code_store);
```

[SPECIFICATION]

## alloc_proc

**Pre-Condition**　内核堆可用，分配的内存可能含有旧数据。

**Post-Condition**　成功时返回未登记的 PCB，状态为 `PROC_UNINIT`，PID 为 −1，页表根为 `boot_pgdir_pa`。清零上下文、名称、退出码、等待状态、标志及运行计数；内核栈、父指针、用户 mm、trapframe 和三个亲属指针均为空值。失败时返回 `NULL`，进程表和计数保持原值。

## kernel_thread

**Pre-Condition**　当前进程有效，`fn` 可调用。

**Post-Condition**　以清零的帧构造子线程的初始现场，保存入口和参数到 `s0/s1`，令 `epc` 指向 `kernel_thread_entry`。在当前状态字基础上设置 SPP、SPIE 并清除 SIE，使首次恢复到 S 态。以 `clone_flags | CLONE_VM` 和零栈参数交给 `do_fork`，原样返回子 PID 或错误码。

## init_main

**Pre-Condition**　init 在自己的内核栈上运行，用户进程尚未创建。

**Post-Condition**　创建运行 `user_main` 的线程，创建失败时报告启动错误。反复等待任意子进程，包含后来由 init 接管的后代，直到已无子进程。核对进程树、进程数量及启动前记录的可比内存资源，按框架约定输出 `all user-mode processes have quit.` 和 `init check memory pass.`。随后让出 CPU 并维持 init 存活，避免返回到线程入口的退出路径。

## user_main

**Pre-Condition**　过渡内核线程已开始执行，所选用户 ELF 已链接进内核镜像。

**Post-Condition**　默认通过 `KERNEL_EXECVE(exit)` 选择程序；指定测试程序时通过 `KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE)` 传递相应镜像。成功后从用户入口继续执行。如果启动调用意外返回，报告错误。

## kernel_execve

**Pre-Condition**　当前在 S 态执行，名称和二进制是有效的内核缓冲区。此路径可在 `current->tf` 尚为空时进入。

**Post-Condition**　在当前内核栈顶保留区建立稳定的 trapframe，使其末端与 `kstack + KSTACKSIZE` 一致，并让 `current->tf` 指向它。传入名称及长度、二进制和大小执行 `do_execve`。成功后交给 `forkrets`，由共同的恢复路径执行 `sret`。处理失败时遵循 exec 的错误语义，若向调用者返回则恢复此前有效的帧指针。构造帧及移交现场时保证活动的 C 调用栈和中断现场有效。

## do_execve

**Pre-Condition**　`current` 和用于返回的帧有效；调用来源可以是首个内核线程或持有旧 mm 的用户进程。

**Post-Condition**　在旧映射仍可读时校验参数，按 `PROC_NAME_LEN` 限长，将名称暂存到清零且足够大的内核缓冲区；保证装载期间二进制仍可读，用户来源的数据须先检查可读范围并保证跨地址空间切换后的生命周期。参数错误且尚未拆除旧映像时返回负错误码。

**替换映像**　有旧 mm 时先换回内核页表并同步 TLB，解除当前进程的引用，仅由最后一个引用者销毁旧地址空间。以无旧 mm 的状态进入 `load_icode`。成功时更新名称并返回 0，PID 和亲属关系保持原值；旧映像已失效后若装载失败，清理临时资源并以错误码退出。

## load_icode

**Pre-Condition**　当前进程无用户 mm，拥有可写的返回帧，`binary` 在装载期间有效，`size` 是可读上界。

**Post-Condition**　检查 ELF 魔数、程序头表范围和条目大小。对每个非空 `ELF_PT_LOAD` 段检查文件区间、用户地址区间及加法溢出，要求 `p_filesz <= p_memsz`。按段权限建立 VMA 和用户页，按实际段内偏移复制文件字节、清零 BSS，处理非页对齐起点、跨页和纯 BSS 段。

**用户入口**　在 `[USTACKTOP - USTACKSIZE, USTACKTOP)` 建立可读写的栈 VMA，预先映射顶部所需的初始栈页，保留栈底保护。发布新 mm 和页表根，建立引用并切换页表、同步 TLB。清理旧寄存器内容，令 `epc = e_entry`、`gpr.sp = USTACKTOP`；清除 SPP、SIE，设置 SPIE，保留内核后续访问用户内存所需的状态位。成功返回 0。

**装载失败**　格式错误返回 `-E_INVAL_ELF`，内存不足返回 `-E_NO_MEM`，映射操作的其他错误按接口传播。按已取得资源的层次释放部分映射、页表和 mm，保证当前进程不会持有已释放的页表。

## do_wait

**Pre-Condition**　调用者是等待方。`pid == 0` 表示任意直接子进程，其他 PID 按指定子进程匹配。`code_store` 可为空。

**Post-Condition**　非空退出码地址须对调用者可写，否则返回 `-E_INVAL`。找到匹配的僵尸时保存其退出码，摘除 PID 哈希、进程链表和亲属关系，释放子进程内核栈与 PCB，成功返回 0。没有匹配子进程时返回 `-E_BAD_PROC`。

**需要等待**　有匹配的活子进程时，协调检查条件与设置 `PROC_SLEEPING/WT_CHILD` 的时序，避免遗漏唤醒；调度恢复后重新查找。若等待方被标记 `PF_EXITING`，进入 `do_exit(-E_KILLED)`。保护共享索引的变更，使一个僵尸只被回收一次。
