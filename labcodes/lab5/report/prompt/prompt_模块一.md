[PROMPT]

**任务**：在 `kern/trap/trap.c` 的 `//lab5 function1 YOUR CODE update exception_handler` 处扩展 `exception_handler()`，使用户态 `ecall` 能进入系统调用；在 `kern/syscall/syscall.c` 的 `//lab5 function1 YOUR CODE` 处实现 `syscall()` 以及 `sys_exit`、`sys_fork`、`sys_wait`、`sys_exec`、`sys_yield`、`sys_kill`、`sys_getpid`、`sys_putc`、`sys_pgdir` 九个处理函数。其中 `sys_pgdir()` 只返回 0，不调用 `print_pgdir()`。完成后，用户程序执行 `ecall` 时，内核应能从 `current->tf` 取出系统调用号和参数，调用对应处理函数，并把返回值写回 `tf->gpr.a0`。

**操作要求**：必须修改项目中的实际文件，而不是只展示代码。只允许修改 `kern/trap/trap.c` 和 `kern/syscall/syscall.c`；保留这两个文件中已有的 `print_trapframe()`、`print_regs()`、`trap_dispatch()`、`trap()`、`syscalls[]` 表和 `NUM_SYSCALLS`，不要删除或改写既有逻辑。不得修改 `kern/process/proc.c`、`kern/process/proc.h`、`kern/schedule/sched.c`、`kern/process/switch.S`、`kern/trap/trapentry.S`、`kern/mm/*`、`tools/*`、`Makefile`、`CMakeLists.txt`；不得实现 lab5 的进程创建、内存复制、`do_exit()`/`do_wait()` 等后续模块，只做本模块的系统调用入口与分发。保留 `//lab5 function1` 标记，并把标记中的 `YOUR CODE` 替换为学号 `2411248`。

**输出要求**：直接在指定文件写入完整实现，保证 `make` 能编译；模块一的自测应能输出 `[Test Syscall] PASS`。完整 `make grade` 还依赖模块二/三/四，不要因为完整评分尚未全绿而修改本模块之外的文件。使用下面 `[RELY]`、`[GUARANTEE]`、`[SPECIFICATION]` 中的信息，以工程真实代码为准；模块一完成后不得破坏已有的 lab2/lab3/lab4 基线。

[RELY]

**Trap 框架与 trapframe 布局**（`kern/trap/trap.h`）

```c
struct pushregs {
    uintptr_t zero, ra, sp, gp, tp;
    uintptr_t t0, t1, t2;
    uintptr_t s0, s1;
    uintptr_t a0, a1, a2, a3, a4, a5, a6, a7;
    uintptr_t s2, s3, s4, s5, s6, s7, s8, s9, s10, s11;
    uintptr_t t3, t4, t5, t6;
};

struct trapframe {
    struct pushregs gpr;
    uintptr_t status;   // sstatus
    uintptr_t epc;      // sepc
    uintptr_t tval;     // stval
    uintptr_t cause;    // scause
};
```

- `a0` 同时是系统调用号入口和返回值出口；`a1`–`a5` 是第 1–5 个参数。
- `trap()` 在分发前执行 `current->tf = tf`，分发后恢复旧 `tf`；因此 `syscall()` 必须通过 `current->tf` 访问当前 trapframe，不能假设参数一直保存在某个全局变量中。
- `test_lab5_syscall()` 会手动构造 `struct trapframe`、把它挂到 `current->tf`，然后直接调用 `exception_handler(&tf)`；它不经过汇编入口，所以 `exception_handler()` 不能依赖 `trap()` 已经替它做过 `current->tf` 赋值。
- `riscv.h` 定义 `CAUSE_USER_ECALL = 0x8`；用户态 `ecall` 是 4 字节指令，处理完必须让 `tf->epc += 4`，否则 `sret` 会重复执行同一条 `ecall`。
- `trap_dispatch()` 已按 `cause` 的最高位区分中断/异常；异常路径会调用 `exception_handler(tf)`，不需要你修改 `trap()`。

**系统调用号与现有表**（`libs/unistd.h`、`kern/syscall/syscall.c`）

```c
#define SYS_exit   1
#define SYS_fork   2
#define SYS_wait   3
#define SYS_exec   4
#define SYS_clone  5
#define SYS_yield  10
#define SYS_kill   12
#define SYS_getpid 18
#define SYS_putc   30
#define SYS_pgdir  31
```

`syscall.c` 已有：

```c
static int (*syscalls[])(uint64_t arg[]) = {
    [SYS_exit]   sys_exit,
    [SYS_fork]   sys_fork,
    [SYS_wait]   sys_wait,
    [SYS_exec]   sys_exec,
    [SYS_yield]  sys_yield,
    [SYS_kill]   sys_kill,
    [SYS_getpid] sys_getpid,
    [SYS_putc]   sys_putc,
    [SYS_pgdir]  sys_pgdir,
};
#define NUM_SYSCALLS ((sizeof(syscalls)) / (sizeof(syscalls[0])))
```

注意：数组使用指定下标初始化，`SYS_clone`(5)、`SYS_sleep`(11) 等未登记项以及下标 0 都是空指针；`NUM_SYSCALLS` 由最大下标 `SYS_pgdir=31` 决定，不能假设它等于 9。

**可调用的内核接口**

```c
/* kern/process/proc.h */
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
int do_exit(int error_code);
int do_yield(void);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
int do_wait(int pid, int *code_store);
int do_kill(int pid);
extern struct proc_struct *current;

/* kern/mm/vmm.h */
bool user_mem_check(struct mm_struct *mm, uintptr_t start, size_t len, bool write);

/* kern/libs/stdio.h */
void cputchar(int c);

```

- `do_fork()` 的 `tf` 参数传入当前进程的 trapframe；用户进程 fork 使用 `do_fork(0, 0, current->tf)`。
- `do_wait()` 的 `code_store` 是用户空间地址；若 `current->mm != NULL`，在调用前必须用 `user_mem_check(current->mm, arg[1], sizeof(int), true)` 校验可写，否则返回 `-E_INVAL`。
- `do_execve()` 的 `name`/`binary` 是用户空间指针；若 `current->mm != NULL`，应分别校验字符串/二进制区间，长度由 `arg[1]`、`arg[3]` 给出。不要在本模块内重新实现 `do_execve()`。
- `sys_putc()` 只输出一个字符；`sys_pgdir()` 只返回 0，不调用 `print_pgdir()`，也不在本模块实现页目录打印。
- `error.h` 提供 `E_INVAL`、`E_BAD_PROC`、`E_NO_MEM` 等错误码；`syscall.c` 若尚未包含 `<error.h>`，可以补上该 include。

**测试行为**（`tools/test_lab5.c` 的 `test_lab5_syscall()`）

测试执行以下步骤：

1. 保存旧 `current->tf`，构造全零 `tf`；
2. 设置 `tf.cause = CAUSE_USER_ECALL`、`tf.epc = 0x1000`、`tf.gpr.a0 = SYS_getpid`，令 `current->tf = &tf`；
3. 调用 `exception_handler(&tf)`，断言 `tf.epc == 0x1004` 且 `(int)tf.gpr.a0 == current->pid`；
4. 再把 `tf.gpr.a0 = 0` 调用一次，断言返回值为 `-E_INVAL`；
5. 恢复 `current->tf`，打印 `[Test Syscall] PASS`。

因此：合法系统调用必须把结果写回 `tf->gpr.a0`；非法系统调用号（包括 0）必须返回 `-E_INVAL`，不能崩溃、不能打印后继续执行未定义函数指针。

**当前基线状态**

- `kern/trap/trap.c` 中已有 lab3 版 `exception_handler()`，只处理非法指令和断点；本模块要在它前面增加 `CAUSE_USER_ECALL` 分支，保留原有分支。
- `kern/syscall/syscall.c` 只有上面的表和 `NUM_SYSCALLS`，所有 `sys_*` 与 `syscall()` 都未定义。
- `kern/trap/trapentry.S` 已完成用户/内核 trap 返回的上下文恢复；本模块不要修改它。
- `kern/process/proc.c` 已有 lab4 基线的 `do_fork()`、`do_exit()` 等；本模块只调用它们，不修改它们。

[GUARANTEE]

必须实现以下函数/符号，签名不可改：

```c
/* kern/trap/trap.c */
void exception_handler(struct trapframe *tf);

/* kern/syscall/syscall.c */
void syscall(void);

static int sys_exit(uint64_t arg[]);
static int sys_fork(uint64_t arg[]);
static int sys_wait(uint64_t arg[]);
static int sys_exec(uint64_t arg[]);
static int sys_yield(uint64_t arg[]);
static int sys_kill(uint64_t arg[]);
static int sys_getpid(uint64_t arg[]);
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);
```

- `exception_handler()` 写在 `trap.c` 的 `//lab5 function1 YOUR CODE update exception_handler` 处；保留 `interrupt_handler()`、`trap_dispatch()`、`trap()` 原样。
- 九个 `sys_*` 与 `syscall()` 写在 `syscall.c` 的 `//lab5 function1 YOUR CODE` 处；`syscalls[]` 表保持原样。
- 因为 `syscalls[]` 表在文件顶部引用了这些函数，必须在表之前为九个 `sys_*` 增加 `static` 前置声明，或把定义移动到表之前；不能只把定义追加到文件末尾而不加声明，否则 C 编译器会报未声明标识符。
- 可以增加本文件内的 `static` 辅助函数/宏，但不得新增跨文件接口，不得修改 `proc.h`、`vmm.h`、`pmm.h`、`unistd.h` 的已有声明。
- 不得修改 `tools/test_lab5.c`、`tools/inject.py`、`tools/grade.sh`、`Makefile`、`CMakeLists.txt`。
- 不得修改 `kern/process/proc.c`、`kern/schedule/sched.c`、`kern/process/switch.S`、`kern/trap/trapentry.S`、`kern/mm/default_pmm.c`、`kern/mm/pmm.c`、`kern/mm/vmm.c`。
- 完成本模块后，`make` 必须能编译；`test_lab5_syscall()` 必须输出 `[Test Syscall] PASS`。完整 `make grade` 的 `[Test Process Create]`、`[Test Process Control]` 以及用户程序输出属于后续模块，本模块不负责让它们全部通过。

[SPECIFICATION]

## exception_handler

**Pre-Condition**：`tf` 指向有效的 trapframe；`tf->cause` 是异常原因；调用者可能是 `trap()`，也可能是测试代码直接调用；`current` 有效，且 `current->tf` 可能已指向 `tf`，也可能仍指向旧帧。

**Post-Condition**：若 `tf->cause == CAUSE_USER_ECALL`，则 `tf->epc` 增加 4，调用 `syscall()`，并把系统调用结果留在 `tf->gpr.a0` 中；其它异常保持原有 lab3 处理行为。

**Requirements**：

- 必须先判断 `CAUSE_USER_ECALL`，再进入原有的 `CAUSE_ILLEGAL_INSTRUCTION` / `CAUSE_BREAKPOINT` 分支；
- `CAUSE_USER_ECALL` 分支必须执行 `tf->epc += 4`，再调用 `syscall()`；顺序不能反，否则 `syscall()` 中若读取 `current->tf` 会得到未推进的 `epc`，但测试只断言最终 `epc`，仍应保持正确顺序；
- 调用 `syscall()` 前不要覆盖 `tf->gpr.a0` 中的系统调用号；`syscall()` 负责把它替换为返回值；
- 不需要在 `exception_handler()` 内直接调用 `do_*`，也不要在其中解析参数；
- 原有非法指令/断点分支保留：打印原因，并根据指令低两位是 2 字节还是 4 字节推进 `epc`；未知异常仍调用 `print_trapframe(tf)` 后返回；
- 不得把用户态 `ecall` 当成未知异常打印整张 trapframe；
- 不得修改 `tf->cause`、`tf->status` 或其它寄存器。

**Case 1（`cause == CAUSE_USER_ECALL`）**：`epc += 4`，调用 `syscall()`，返回。
**Case 2（非法指令/断点）**：沿用 lab3 行为。
**Case 3（其它异常）**：打印 trapframe，返回。

## syscall

**Pre-Condition**：`current != NULL`，`current->tf != NULL`；`current->tf->gpr.a0` 是系统调用号，`a1`–`a5` 是参数；可能由 `exception_handler()` 调用，也可能由测试直接调用。

**Post-Condition**：若系统调用号合法且表项非空，调用对应 `sys_*`，把返回值写入 `current->tf->gpr.a0`；否则把 `-E_INVAL` 写入 `current->tf->gpr.a0`。

**Requirements**：

- 使用 `struct trapframe *tf = current->tf;` 获取当前帧；不要使用 `exception_handler()` 的参数 `tf`（`syscall()` 没有参数，测试把当前帧挂在 `current->tf` 上）；
- 读取 `uint64_t num = tf->gpr.a0;`；
- 必须同时检查 `num >= NUM_SYSCALLS` 和 `syscalls[num] == NULL`；`SYS_clone` 等空洞项和下标 0 都应按非法系统调用处理；
- 参数按 `a1`、`a2`、`a3`、`a4`、`a5` 的顺序放入局部 `uint64_t args[5]`，不要把 `&tf->gpr.a1` 直接强转后越界读取；
- 返回值统一写入 `tf->gpr.a0`，包括负数错误码；写入前转换为 `uintptr_t` 或直接赋值；
- 非法系统调用打印一行明确信息（如 `unknown syscall %lu`）后返回，不得调用空函数指针，不得 `panic()`；
- 不在 `syscall()` 内直接实现各系统调用语义；只负责取号、取参、查表、调用、回写；
- 不修改 `tf` 的其它字段，不修改 `current`。

**Case 1（合法且表项非空）**：`tf->gpr.a0 = syscalls[num](args);`。
**Case 2（越界或空表项）**：`tf->gpr.a0 = -E_INVAL;`。

## sys_exit

**Pre-Condition**：`arg[0]` 是退出码；当前进程处于用户态或内核线程上下文。

**Post-Condition**：调用 `do_exit((int)arg[0])`，当前进程不再返回；若 `do_exit()` 因后续模块尚未实现而意外返回，返回 0 作为兜底。

**Requirements**：不得直接改 `current->state`；不得自行释放页表/内核栈；这些由 `do_exit()` 负责；不得调用 `schedule()`。

## sys_fork

**Pre-Condition**：当前进程有有效的 `current->tf`；`arg` 不使用。

**Post-Condition**：调用 `do_fork(0, 0, current->tf)`；父进程得到子进程 pid（正数），子进程从 `copy_thread()` 建立的 trapframe 返回 0。

**Requirements**：`clone_flags` 必须为 0（用户进程 fork 默认复制地址空间）；`stack` 必须为 0；第三个参数必须是 `current->tf`，不能是 `NULL` 或局部变量地址；直接把 `do_fork()` 的返回值作为本函数返回值。

## sys_wait

**Pre-Condition**：`arg[0]` 是等待的 pid（`-1` 表示任意子进程）；`arg[1]` 是用户态 `int *`，可能为 0。

**Post-Condition**：若 `arg[1] != 0` 且 `current->mm != NULL`，先校验该地址可写；校验失败返回 `-E_INVAL`；否则调用 `do_wait((int)arg[0], (int *)arg[1])` 并返回其结果。

**Requirements**：`user_mem_check(current->mm, arg[1], sizeof(int), true)` 的参数顺序和 `write=true` 不能错；`current->mm == NULL` 的内核线程不做用户指针校验；不得在本函数内实现子进程回收逻辑。

## sys_exec

**Pre-Condition**：`arg[0]` 是用户态程序名字符串；`arg[1]` 是名字长度；`arg[2]` 是用户态 ELF 二进制地址；`arg[3]` 是二进制长度。

**Post-Condition**：调用 `do_execve((const char *)arg[0], (size_t)arg[1], (unsigned char *)arg[2], (size_t)arg[3])`；成功时当前进程映像被替换、不返回；失败时返回错误码。

**Requirements**：`current->mm != NULL` 时，用 `user_mem_check()` 校验 `arg[0]` 的 `arg[1]` 字节可读、`arg[2]` 的 `arg[3]` 字节可读；任一失败返回 `-E_INVAL`；不得在本模块内解析 ELF 或复制二进制。

## sys_yield

**Pre-Condition**：无额外参数。

**Post-Condition**：调用 `do_yield()` 并返回其结果；该调用应让出 CPU，使 `current->need_resched` 被置位。

**Requirements**：不得直接调用 `schedule()`；不得修改 `current->state`。

## sys_kill

**Pre-Condition**：`arg[0]` 是目标 pid。

**Post-Condition**：调用 `do_kill((int)arg[0])` 并返回其结果；非法 pid 由 `do_kill()` 返回 `-E_INVAL` 或 `-E_BAD_PROC`。

**Requirements**：不得直接改目标进程状态；不得对 `current` 做特殊处理。

## sys_getpid

**Pre-Condition**：`current != NULL`。

**Post-Condition**：返回 `current->pid`，不修改任何状态。

**Requirements**：返回值类型为 `int`，通过 `syscall()` 写回 `a0`；不得返回 `initproc->pid` 或固定值。

## sys_putc

**Pre-Condition**：`arg[0]` 是要输出的字符。

**Post-Condition**：调用 `cputchar((int)arg[0])`，返回 0。

**Requirements**：只输出一个字符；不得调用 `cprintf()` 格式化输出；不得修改 trapframe。

## sys_pgdir

**Pre-Condition**：无额外参数。

**Post-Condition**：直接返回 0，不打印页目录、不修改页表。

**Requirements**：不要调用 `print_pgdir()`；当前工程只声明了该函数、没有内核定义，调用它会导致 `undefined reference to 'print_pgdir'`。本模块不实现页目录打印，也不调用 `print_trapframe()`；该函数只作为 `SYS_pgdir` 的占位入口，保证分发表完整、链接通过。若后续确实需要页表输出，应先由 lab2/调试模块提供 `print_pgdir()` 的定义，再单独补这个功能。

## 测试与边界

- `test_lab5_syscall()` 的第一次调用使用 `SYS_getpid`，必须返回 `current->pid`，且 `epc` 从 `0x1000` 变为 `0x1004`；
- 第二次调用使用系统调用号 0，必须返回 `-E_INVAL`，且不能触发空指针调用；
- 越界号（`>= NUM_SYSCALLS`）与空洞号（`SYS_clone` 等）都按 `-E_INVAL` 处理；
- `syscall()` 必须能在 `current->tf` 被测试代码替换后正常工作，不能缓存旧的 trapframe 指针；
- 所有 `sys_*` 的返回值都通过 `syscall()` 写入 `tf->gpr.a0`，不要在 `sys_*` 内直接改 `current->tf`；
- 本模块只负责系统调用入口与分发；`do_fork()` 的地址空间复制、`do_exit()` 的资源回收、`do_wait()` 的父子同步由后续模块完成，不能在本模块中重写。
