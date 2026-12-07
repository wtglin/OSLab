# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|---|---|
| **实验名称** | Lab 5：用户程序 |
| **小组成员** | 2413115-刘卓明、2411153-李江楠、2411248-沈东阳 |
| **报告整理日期** | 2026-12-05 |

### 小组分工

| 成员 | 实验任务 | 报告分工 |
|---|---|---|
| 2413115-刘卓明 | 分支任务：GDB 调试 | GDB 调试 |
| 2411153-李江楠 | 功能模块二：用户进程创建与初始化；功能模块三：进程地址空间复制；功能模块四：进程退出与父子进程管理 | 功能模块二、三、四 |
| 2411248-沈东阳 | 功能模块一：用户态系统调用；Challenge：COW | 功能模块一、Challenge |

---

## 一、实验目的

1. 了解第一个用户进程创建过程
2. 了解系统调用框架的实现机制
3. 了解ucore如何实现系统调用sys_fork/sys_exec/sys_exit/sys_wait来进行进程管理

## 二、实验环境

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|---|---|---|---|
| 2413115-刘卓明 | codex VS Code 插件 | GPT-6 | 公共部分/测试协助 |
| 2411153-李江楠 | codex CLI | GPT-6 | 模块二、三、四 |
| 2411248-沈东阳 | Codex VS Code 插件 | DeepSeek-v4flash | 模块一、COW Challenge |

## 三、实验整体逻辑分析

### 3.1 本章节的逻辑主线

Lab5 在 Lab4 的“内核线程可以运行”基础上，引入“用户进程”。Lab4 的线程始终在 S 态执行，Lab5 则要让一个受限制的 U 态程序运行起来，并且只能通过系统调用请求内核服务。因此本章的主线可以概括为：

> 先让内核创建“用户进程的壳”，再准备用户地址空间和第一份 Trap 帧，第一次 `sret` 进入 U 态；用户程序执行 `ecall` 后回到 S 态，由系统调用分发器完成服务；`fork/exec/wait/exit` 负责进程的复制、替换、等待和回收；COW 则把 `fork` 的“立即复制”优化为“写时复制”。

这条主线依赖前三个实验：

- Lab2 的物理页分配器和多级页表提供页表页、用户页和内核栈；
- Lab3 的 Trap 入口/恢复代码保存和恢复 Trap 帧，是 U/S 切换的硬件—软件边界；
- Lab4 的 `alloc_proc`、`do_fork`、`copy_thread`、`schedule`、`switch_to` 提供 PCB、内核栈和进程切换能力。

### 3.2 功能的逐步实现

1. **准备用户进程：** `init_main` 通过 `kernel_thread` 创建第一个用户进程的“内核执行流”；`user_main` 调用 `kernel_execve`，把链接进内核镜像的用户 ELF 交给 `do_execve`。
2. **建立用户地址空间：** `do_execve` 清理旧 mm，创建新 mm，解析 ELF 的 `PT_LOAD` 段，建立用户页表、复制段内容、设置用户栈，并把入口、`sstatus`、`sepc` 写入当前进程的 Trap 帧。
3. **第一次进入用户态：** 新进程第一次被调度时走 `forkret → forkrets → __trapret → sret`；`sstatus.SPP=0` 使 `sret` 返回 U 态，`sepc` 指向 ELF 入口。
4. **系统调用：** 用户库把系统调用号放入 `a0`、参数放入 `a1–a5`，执行 `ecall`；硬件把 `scause` 置为 `CAUSE_USER_ECALL`，跳到 `stvec`；`__alltraps` 保存 Trap 帧，`trap` 调用 `exception_handler`；后者把 `epc += 4` 并调用 `syscall`，由 `syscalls[]` 表分发，最后把返回值写回 `tf->gpr.a0`。
5. **进程管理：** `sys_fork` 调用 `do_fork`，复制 mm 和 Trap 帧；`sys_exec` 调用 `do_execve` 替换地址空间；`sys_wait` 调用 `do_wait` 等待子进程僵尸；`sys_exit` 调用 `do_exit` 释放资源并唤醒父进程。
6. **COW 优化：** `fork` 时父子共享物理页、双方 PTE 清 `W`、置 `COW`、引用计数加一；写者触发 store page fault，`do_pgfault` 复制新页并建立私有可写映射；最后一个持有者写时只需原地恢复 `W`。

## 四、实验内容与实现

### 4.1 功能模块一：用户态系统调用

**负责人**　2411248-沈东阳

#### 4.1.1 模块功能描述

本模块需要完成两个文件中的入口与分发：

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

用户程序执行 `ecall` 后，硬件把 `scause` 设置为 `CAUSE_USER_ECALL`，`sepc` 保存 `ecall` 的地址。内核需要：

- 在 `exception_handler` 中识别用户态 `ecall`；
- 把 `tf->epc` 加 4，避免 `sret` 重复执行同一条 `ecall`；
- 调用 `syscall`，由它从 `current->tf` 读取系统调用号和参数；
- 通过 `syscalls[]` 表分发到具体 `sys_*`；
- 把返回值写回 `tf->gpr.a0`，用户库从 `a0` 取返回值。

#### 4.1.2 第一次迭代：先打通入口和分发

第一版的目标是“先让 `[Test Syscall]` 跑通”，因此实现集中在最小闭环：

1. 在 `exception_handler` 的 `switch` 中增加 `CAUSE_USER_ECALL` 分支：

```c
case CAUSE_USER_ECALL:
    tf->epc += 4;
    syscall();
    return;
```

2. 在 `syscall.c` 中实现 `syscall`：

```c
void syscall(void)
{
    struct trapframe *tf = current->tf;
    uint64_t num = tf->gpr.a0;
    uint64_t args[5] = {
        tf->gpr.a1, tf->gpr.a2, tf->gpr.a3,
        tf->gpr.a4, tf->gpr.a5
    };

    if (num >= NUM_SYSCALLS || syscalls[num] == NULL) {
        tf->gpr.a0 = (uintptr_t)(-E_INVAL);
        return;
    }
    tf->gpr.a0 = (uintptr_t)syscalls[num](args);
}
```

3. 九个 `sys_*` 直接映射到 Lab4 已有接口：`do_exit`、`do_fork`、`do_wait`、`do_execve`、`do_yield`、`do_kill`，`sys_getpid` 返回 `current->pid`，`sys_putc` 调 `cputchar`。

第一版完成后，模块一的直接测试可以通过，但完整 `make` 在链接阶段失败：

```text
kern/syscall/syscall.c:117: undefined reference to `print_pgdir'
```

原因是第一版让 `sys_pgdir` 调用了 `print_pgdir`，而 `kern/mm/pmm.h` 只有声明，内核里没有对应定义；`user/libs/ulib.c` 中的同名函数是用户态实现，不能给内核链接。这个错误说明：**系统调用处理函数只能调用内核真实存在的接口，不能凭头文件声明就假定有实现。**

#### 4.1.3 第二次迭代：修链接错误并补边界检查

第二版做了四类修正：

1. **`sys_pgdir` 不再调用不存在的 `print_pgdir`。** 本模块不负责页表打印，直接返回 0：

```c
static int sys_pgdir(uint64_t arg[])
{
    return 0;
}
```

2. **非法系统调用号安全失败。** `syscalls[]` 使用指定下标初始化，`SYS_clone=5`、`SYS_sleep=11`、下标 0 等位置是空指针；`NUM_SYSCALLS` 由最大下标 `SYS_pgdir=31` 决定，不能假设它等于 9。因此必须同时检查 `num >= NUM_SYSCALLS` 和 `syscalls[num] == NULL`，返回 `-E_INVAL`，不能跳到空指针。

3. **用户指针先校验。** `sys_wait` 的 `code_store` 和 `sys_exec` 的 `name/binary` 都是用户空间指针，在 `current->mm != NULL` 时用 `user_mem_check` 校验可写/可读，失败返回 `-E_INVAL`。这一步把“用户传坏指针”变成可控错误，而不是内核缺页。

4. **`sys_fork` 传当前 Trap 帧。** 用户进程 fork 使用 `do_fork`，让子进程从与父进程相同的 `ecall` 返回点继续；`sys_exit` 调 `do_exit` 后保留一个 `return 0` 兜底，满足函数签名。

最终 `exception_handler` 的关键代码如下：

```c
void exception_handler(struct trapframe *tf)
{
    switch (tf->cause)
    {
    case CAUSE_USER_ECALL:
        tf->epc += 4;
        syscall();
        return;
    case CAUSE_ILLEGAL_INSTRUCTION:
        cprintf("Illegal instruction at %p\n", (void *)tf->epc);
        break;
    case CAUSE_BREAKPOINT:
        cprintf("Breakpoint at %p\n", (void *)tf->epc);
        break;
    default:
        print_trapframe(tf);
        return;
    }
    /* 非法指令/断点：按指令长度推进 epc */
}
```

`syscall` 的最终分发如下：

```c
void syscall(void)
{
    struct trapframe *tf = current->tf;
    uint64_t num = tf->gpr.a0;
    uint64_t args[5];

    args[0] = tf->gpr.a1;
    args[1] = tf->gpr.a2;
    args[2] = tf->gpr.a3;
    args[3] = tf->gpr.a4;
    args[4] = tf->gpr.a5;

    if (num >= NUM_SYSCALLS || syscalls[num] == NULL) {
        cprintf("unknown syscall %lu\n", (unsigned long)num);
        tf->gpr.a0 = (uintptr_t)(-E_INVAL);
        return;
    }

    tf->gpr.a0 = (uintptr_t)syscalls[num](args);
}
```

九个处理函数的映射关系如下：

| 系统调用 | 编号 | 处理函数 | 内核接口/行为 |
|---|---:|---|---|
| `SYS_exit` | 1 | `sys_exit` | `do_exit`，不返回 |
| `SYS_fork` | 2 | `sys_fork` | `do_fork` |
| `SYS_wait` | 3 | `sys_wait` | 校验 `code_store` 后 `do_wait` |
| `SYS_exec` | 4 | `sys_exec` | 校验 `name/binary` 后 `do_execve` |
| `SYS_yield` | 10 | `sys_yield` | `do_yield` |
| `SYS_kill` | 12 | `sys_kill` | `do_kill` |
| `SYS_getpid` | 18 | `sys_getpid` | 返回 `current->pid` |
| `SYS_putc` | 30 | `sys_putc` | `cputchar`，返回 0 |
| `SYS_pgdir` | 31 | `sys_pgdir` | 本模块返回 0，不打印页表 |

#### 4.1.4 最终提示词

以下为模块一经过两次迭代后的最终提示词：

````markdown
[PROMPT]

**任务**：在 `kern/trap/trap.c` 的 `//lab5 function1 YOUR CODE update exception_handler` 处扩展 `exception_handler()`，使用户态 `ecall` 能进入系统调用；在 `kern/syscall/syscall.c` 的 `//lab5 function1 YOUR CODE` 处实现 `syscall()` 以及 `sys_exit`、`sys_fork`、`sys_wait`、`sys_exec`、`sys_yield`、`sys_kill`、`sys_getpid`、`sys_putc`、`sys_pgdir` 九个处理函数。其中 `sys_pgdir()` 只返回 0，不调用 `print_pgdir()`。完成后，用户程序执行 `ecall` 时，内核应能从 `current->tf` 取出系统调用号和参数，调用对应处理函数，并把返回值写回 `tf->gpr.a0`。

**操作要求**：必须修改项目中的实际文件，而不是只展示代码。只允许修改 `kern/trap/trap.c` 和 `kern/syscall/syscall.c`；保留这两个文件中已有的 `print_trapframe()`、`print_regs()`、`trap_dispatch()`、`trap()`、`syscalls[]` 表和 `NUM_SYSCALLS`，不要删除或改写既有逻辑。不得修改 `kern/process/proc.c`、`kern/process/proc.h`、`kern/schedule/sched.c`、`kern/process/switch.S`、`kern/trap/trapentry.S`、`kern/mm/*`、`tools/*`、`Makefile`、`CMakeLists.txt`；不得实现 lab5 的进程创建、内存复制、`do_exit()`/`do_wait()` 等后续模块，只做本模块的系统调用入口与分发。保留 `//lab5 function1` 标记，并把标记中的 `YOUR CODE` 替换为学号 `2411248`。

**输出要求**：直接在指定文件写入完整实现，保证 `make` 能编译；模块一的自测应能输出 `[Test Syscall] PASS`。完整 `make grade` 还依赖模块二/三/四，不要因为完整评分尚未全绿而修改本模块之外的文件。使用下面 `[RELY]`、`[GUARANTEE]`、`[SPECIFICATION]` 中的信息，以工程真实代码为准；模块一完成后不得破坏已有的 lab2/lab3/lab4 基线。

[RELY]

**Trap 框架与 trapframe 布局**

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

**系统调用号与现有表**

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

**测试行为**

测试执行以下步骤：

1. 保存旧 `current->tf`，构造全零 `tf`；
2. 设置 `tf.cause = CAUSE_USER_ECALL`、`tf.epc = 0x1000`、`tf.gpr.a0 = SYS_getpid`，令 `current->tf = &tf`；
3. 调用 `exception_handler(&tf)`，断言 `tf.epc == 0x1004` 且 `(int)tf.gpr.a0 == current->pid`；
4. 再把 `tf.gpr.a0 = 0` 调用一次，断言返回值为 `-E_INVAL`；
5. 恢复 `current->tf`，打印 `[Test Syscall] PASS`。

因此：合法系统调用必须把结果写回 `tf->gpr.a0`；非法系统调用号必须返回 `-E_INVAL`，不能崩溃、不能打印后继续执行未定义函数指针。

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

**Case 1**：`epc += 4`，调用 `syscall()`，返回。
**Case 2**：沿用 lab3 行为。
**Case 3**：打印 trapframe，返回。

## syscall

**Pre-Condition**：`current != NULL`，`current->tf != NULL`；`current->tf->gpr.a0` 是系统调用号，`a1`–`a5` 是参数；可能由 `exception_handler()` 调用，也可能由测试直接调用。

**Post-Condition**：若系统调用号合法且表项非空，调用对应 `sys_*`，把返回值写入 `current->tf->gpr.a0`；否则把 `-E_INVAL` 写入 `current->tf->gpr.a0`。

**Requirements**：

- 使用 `struct trapframe *tf = current->tf;` 获取当前帧；不要使用 `exception_handler()` 的参数 `tf`；
- 读取 `uint64_t num = tf->gpr.a0;`；
- 必须同时检查 `num >= NUM_SYSCALLS` 和 `syscalls[num] == NULL`；`SYS_clone` 等空洞项和下标 0 都应按非法系统调用处理；
- 参数按 `a1`、`a2`、`a3`、`a4`、`a5` 的顺序放入局部 `uint64_t args[5]`，不要把 `&tf->gpr.a1` 直接强转后越界读取；
- 返回值统一写入 `tf->gpr.a0`，包括负数错误码；写入前转换为 `uintptr_t` 或直接赋值；
- 非法系统调用打印一行明确信息后返回，不得调用空函数指针，不得 `panic()`；
- 不在 `syscall()` 内直接实现各系统调用语义；只负责取号、取参、查表、调用、回写；
- 不修改 `tf` 的其它字段，不修改 `current`。

**Case 1**：`tf->gpr.a0 = syscalls[num](args);`。
**Case 2**：`tf->gpr.a0 = -E_INVAL;`。

## sys_exit

**Pre-Condition**：`arg[0]` 是退出码；当前进程处于用户态或内核线程上下文。

**Post-Condition**：调用 `do_exit((int)arg[0])`，当前进程不再返回；若 `do_exit()` 因后续模块尚未实现而意外返回，返回 0 作为兜底。

**Requirements**：不得直接改 `current->state`；不得自行释放页表/内核栈；这些由 `do_exit()` 负责；不得调用 `schedule()`。

## sys_fork

**Pre-Condition**：当前进程有有效的 `current->tf`；`arg` 不使用。

**Post-Condition**：调用 `do_fork(0, 0, current->tf)`；父进程得到子进程 pid，子进程从 `copy_thread()` 建立的 trapframe 返回 0。

**Requirements**：`clone_flags` 必须为 0；`stack` 必须为 0；第三个参数必须是 `current->tf`，不能是 `NULL` 或局部变量地址；直接把 `do_fork()` 的返回值作为本函数返回值。

## sys_wait

**Pre-Condition**：`arg[0]` 是等待的 pid；`arg[1]` 是用户态 `int *`，可能为 0。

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
- 越界号与空洞号都按 `-E_INVAL` 处理；
- `syscall()` 必须能在 `current->tf` 被测试代码替换后正常工作，不能缓存旧的 trapframe 指针；
- 所有 `sys_*` 的返回值都通过 `syscall()` 写入 `tf->gpr.a0`，不要在 `sys_*` 内直接改 `current->tf`；
- 本模块只负责系统调用入口与分发；`do_fork()` 的地址空间复制、`do_exit()` 的资源回收、`do_wait()` 的父子同步由后续模块完成，不能在本模块中重写。
````

#### 4.1.5 本模块的关键理解

- **`current->tf` 是唯一可信的 Trap 帧入口。** `trap` 在分发前把 `current->tf` 指向当前帧，分发后恢复旧值；`test_lab5_syscall` 又会直接构造帧并挂到 `current->tf`。因此 `syscall` 必须每次从 `current->tf` 取，不能缓存一个全局 `tf` 指针。
- **`a0` 一进一出。** 入口时 `a0` 是系统调用号，出口时 `a0` 是返回值；参数从 `a1` 开始，最多 5 个。用户库的 `syscall` 内联汇编正是按这个 ABI 放寄存器，内核不能改成别的寄存器。
- **`epc += 4` 是必须的。** `ecall` 是 4 字节指令；不推进 `epc`，`sret` 会回到同一条 `ecall`，用户程序会无限陷入系统调用。
- **表驱动分发的边界比“功能”更重要。** 空指针项、越界号、坏用户指针都必须返回 `-E_INVAL`；内核不能因为用户传了 0 号调用就跳到空指针。
- **模块一只做入口和分发。** `do_fork`、`do_execve`、`do_wait`、`do_exit` 的实现属于后续模块；本模块只调用它们，不重复实现，避免破坏其他组员的代码边界。

### 4.2 功能模块二：用户进程创建与初始化

**负责人：** 2411153-李江楠

#### 模块功能描述

**需要实现/修改的函数：**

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

**功能说明：**

本模块的八个函数位于 `kern/process/proc.c`。`proc_init` 建立 idle（PID 0）和 init（PID 1）。`init_main` 再创建执行 `user_main` 的子线程。它第一次被调度时运行在 S 态，默认通过 `KERNEL_EXECVE(exit)` 取得内嵌用户 ELF 的首地址和大小。随后 exec 沿用这个线程的 PID 和 PCB，把它转换为第一个用户进程。

`do_execve` 在旧地址空间仍然可读时保存名称和必要的镜像副本，再交给 `load_icode` 校验 ELF、建立页表、装入可加载段。每一页先清零，再复制该页与文件数据相交的部分，因此跨页的段和 BSS 都能得到正确内容。用户栈登记 256 页，启动时只映射栈顶 4 页。最后将 ELF 入口写入 `tf->epc`、用户栈顶写入 `tf->gpr.sp`，清 SPP、置 SPIE。`kernel_execve` 调用 `forkrets(frame)`，经 `__trapret` 执行 `sret`，CPU 才开始在 U 态执行。

init 通过 `do_wait(0, NULL)` 等待并回收子进程。若指定的直接子进程仍在运行，父进程登记 `WT_CHILD` 后睡眠；找到僵尸时写出退出码、摘除索引并释放其内核栈和 PCB。这一步与模块四的退出和唤醒配合。

#### 最终提示词

以下是本模块使用的最终提示词：

````markdown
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
````

#### 实现迭代过程

---

##### 第一次迭代

**问题解决策略：** 把完成 ELF 装载和让 CPU 进入用户态分别写成可检查的后置条件。前者要求代码页、栈页和返回帧均已建立；后者要求 `kernel_execve` 成功后使用当前内核栈顶的帧执行异常返回。如果装载失败，则按实际取得的资源回收部分映射、根页表和 mm。针对用户栈只映射顶部几页的情况，最终实现的 `proc_buffer_access` 还逐页检查 PTE，再访问 exec 输入或 wait 的写回地址。

**最终结果：** 已有评分日志中，`hello` 的通过说明用户程序能从 ELF 入口运行并输出；`exit` 检查父进程取到子进程的退出码 `-0x10384`，并确认同一子进程不能再次回收；`badarg` 检查非法 PID 和不可写退出码地址。三项均显示 `check result: OK`。

**关键改进点总结（如有）：** 首次进入 U 态时，程序入口、用户栈和返回特权级必须对应同一份现场。普通 C 函数返回只能回到内核调用点，因而单靠 `load_icode` 返回 0 无法完成首次切态。

---

### 4.3 功能模块三：进程地址空间复制

**负责人：** 2411153-李江楠

#### 模块功能描述

**需要实现/修改的函数：**

```c
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
```

**功能说明：**

普通用户 fork 从 `sys_fork → do_fork` 进入。模块二提供子 PCB，`do_fork` 为它分配独立内核栈，再由 `copy_mm` 决定地址空间的归属。父线程没有用户 mm 时沿用内核页表；带 `CLONE_VM` 时共享 mm 并增加引用；普通用户 fork 则新建 mm 和根页表，在持有源 mm 锁时执行 `dup_mmap`。

`kern/mm/vmm.c` 的 `dup_mmap` 按源区间和权限建立独立 VMA。`kern/mm/pmm.c` 的 `copy_range` 跳过没有映射的虚拟页，对每个有效页分配新物理页，复制完整的 `PGSIZE` 字节，再按原用户权限映射到相同虚址。父子栈上的变量即使地址相同，也落在各自的物理页上。这里描述的是基础版立即复制路径。

回到 `kern/process/proc.c` 后，`copy_thread` 复制父 Trap 帧并把子帧 a0 置零。父进程取得的返回值则是新 PID。待现场完整后，内核在临界区内分配 PID、调用 `hash_proc` 和 `set_links` 登记索引及亲属关系，最后调用 `wakeup_proc`。

#### 最终提示词

以下是本模块使用的最终提示词：

````markdown
[PROMPT]

**任务**　在 `lab5/lab5_new_final` 实现「复制用户进程」。在 `kern/process/proc.c` 建立子进程及执行现场，在 `kern/mm/vmm.c` 复制虚拟内存区，在 `kern/mm/pmm.c` 将已映射的用户页复制到子页表。

**操作要求**　执行时直接修改上述三个实际文件，在各自的 `lab5 function3` 标记处补全接口。复用已有内核栈、复制现场和进程树操作。普通 fork 使用独立物理页，范围限于基础练习。保留注释，提交时将本模块的 `YOUR CODE` 换为本人学号。

**输出要求**　列出修改文件，说明父子返回值、共享及独立地址空间的所有权，并说明复制中途失败时由哪一层清理。无需编译、运行或评分。

[RELY]

- `alloc_proc` 由模块二提供。`setup_kstack/put_kstack` 管理独立内核栈；已有 `copy_thread` 将帧复制到子栈，设置子帧 `a0`、恢复用的栈指针和首次运行入口 `forkret`。
- `hash_proc` 登记 PID；`set_links` 已将子进程加入全局链表、接到父进程的子女链，并增加 `nr_process`。`wakeup_proc` 使进程就绪。
- `mm_create`、`setup_pgdir`、`mm_count_inc`、`lock_mm/unlock_mm` 支持复制与共享。`mm->pgdir` 为内核虚拟地址，`proc->pgdir` 为物理地址。`exit_mmap` 要求 mm 引用计数为零。
- `mmap_list` 按虚拟地址排序。`vma_create` 与 `insert_vma_struct` 管理区间和归属；`get_pte`、`pte2page`、`page2kva`、`page_insert` 提供页级操作。映射成功后由页表持有物理页引用。

[GUARANTEE]

```c
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
```

[SPECIFICATION]

## do_fork

**Pre-Condition**　当前进程有效且未在等待，`tf` 是可读的完整现场。`stack` 为传给子进程的栈指针，内核线程传零。

**Post-Condition**　达到 `MAX_PROCESS` 时返回 `-E_NO_FREE_PROC`。否则建立 PCB、父指针、独立内核栈，取得地址空间并复制现场。普通 fork 的子进程从父进程系统调用后的指令继续执行，保留用户栈指针，子帧 `a0 == 0`；内核线程零栈参数沿用 `copy_thread` 的首次运行约定。

**发布与失败**　在保存并恢复本地中断状态的临界区分配唯一 PID、登记哈希和亲属关系，各登记一次。现场完整后使子进程就绪，父进程得到子 PID。分配失败传回负错误码，按取得资源的逆序释放；失败的进程在全局索引、计数和调度器中不可见。

## copy_mm

**Pre-Condition**　子 PCB 处于未登记状态，其初始页表根指向内核页表。

**Post-Condition**

- 父进程无用户 mm 时，子进程继续使用内核页表，返回 0。
- 父进程有 mm 且设置 `CLONE_VM` 时，子进程引用同一个 mm 和页表根，引用计数增加一次。
- 普通 fork 创建独立 mm 和页表根，在保护源 mm 的条件下执行 `dup_mmap`。成功后建立引用，将 mm 及页表根物理地址写入子 PCB，返回 0。
- 失败时释放锁，回收已装入目标的页、页表、VMA 和 mm，保留父 mm 和引用计数。只在构造成功后发布子 mm，向上返回错误。

## dup_mmap

**Pre-Condition**　源 mm 在复制期间稳定，目标是具有独立页表根的新 mm，用户区为空。

**Post-Condition**　为每个源 VMA 创建独立描述符，保留半开区间和权限，挂入目标有序链表，正确更新 `vm_mm` 与 `map_count`。对该区间调用 `copy_range`，普通复制传 `share = 0`。空源直接成功。VMA 或页复制失败时传回错误，先前产生的映射须能随目标 mm 一次性回收；未挂接的描述符由本层负责。

## copy_range

**Pre-Condition**　源和目标页表有效且不同，目标区间尚无映射，`[start, end)` 是页对齐的用户区间。

**Post-Condition**　逐页查找源映射，跳过缺失的中间页表或无效叶项，保留空洞。普通复制为每个有效源页分配独立物理页，通过内核映射复制完整 `PGSIZE` 字节，在目标同一虚址建立具有相同用户访问权限的映射。源页内容、映射与引用计数保持原值，后续对子页的写入只影响子进程。空区间成功返回 0。

**资源约束**　`CLONE_VM` 已在上一层共享整个 mm；保留现有 `share` 形参，本练习调用链只要求普通页复制。物理页或页表分配失败时返回 `-E_NO_MEM`。刚分配但尚未映射的页由本层释放；成功插入的页由目标地址空间接管，交上层统一撤销。
````

#### 实现迭代过程

---

##### 第一次迭代

**问题解决策略：** 在提示词中分别规定子进程的用户栈和内核栈，以及各层的资源所有权。模块一的 `sys_fork` 实际传入零栈参数，最终实现在来源为 U 态时从父帧恢复用户 sp，子进程仍使用独立内核栈保存 Trap 帧。复制页时，尚未插入页表的新页由 `copy_range` 释放；已经映射的页由目标 mm 统一回收。为此先把 VMA 挂入目标 mm，再复制其中的页。

**最终结果：** 已有评分日志中，`exit` 和 `forktest` 均显示 `check result: OK`。前者执行 fork 后的两个分支，后者创建 32 个子进程并逐个 wait，随后再等一次应失败。两项分别覆盖父子返回值和批量创建后的回收计数。

**关键改进点总结（如有）：** 获取源 mm 锁期间可能发生调度，所以在最终登记前再次检查进程上限。`set_links` 已维护全局链、兄弟链及 `nr_process`，由它统一登记可避免重复计数。

---

### 4.4 功能模块四：进程退出与父子进程管理

**负责人：** 2411153-李江楠

#### 模块功能描述

**需要实现/修改的函数：**

```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

**功能说明：**

三个系统调用的内核语义均位于 `kern/process/proc.c`。`do_exit` 保护 idle 和 init；普通用户进程退出时先切回内核页表、刷新 TLB，再减少旧 mm 的引用。最后一个使用者负责清理用户映射、页表根和 mm。退出者留下退出码并进入 `PROC_ZOMBIE`，唤醒正在等待子进程的父进程，把自己的子女交给 init，随后执行调度。其内核栈和 PCB 仍由父进程在模块二的 `do_wait` 中回收。

`do_yield` 只需置 `current->need_resched` 并返回 0，进程仍可运行。`do_kill` 根据 PID 找到目标，设置 `PF_EXITING`，目标若处于可中断等待就唤醒它。查无目标返回 `-E_INVAL`，重复请求返回 `-E_KILLED`。目标在返回用户态前或离开可中断等待时自行进入 `do_exit(-E_KILLED)`。

#### 最终提示词

以下是本模块使用的最终提示词：

````markdown
[PROMPT]

**任务**　在 `lab5/lab5_new_final/kern/process/proc.c` 实现「其余系统调用功能」。补全进程退出、主动让出 CPU、请求终止指定进程三个内核入口，使它们与模块二的等待回收及既有调度路径配合。

**操作要求**　执行时直接修改实际文件，在 `lab5 function4` 标记处添加以下三个定义。使用既有的系统调用入口、异常返回路径和调度接口。保留模块注释，提交时将本模块的 `YOUR CODE` 换为本人学号。

**输出要求**　列出修改文件，说明退出、唤醒与最终回收分别由谁执行，以及 yield 和 kill 各自在何时生效。无需编译、运行或评分。

[RELY]

- `proc_struct` 包含 `state`、`flags`、`exit_code`、`wait_state`、`need_resched` 和亲属指针。`cptr` 指向最年轻的子进程，`optr` 指向较年长的兄弟，`yptr` 指向较年轻的兄弟。
- `WT_CHILD` 含 `WT_INTERRUPTED` 位。`wakeup_proc` 把睡眠进程转为 `PROC_RUNNABLE` 并清零等待原因。`local_intr_save/local_intr_restore` 可保护进程状态和链表更新。
- `find_proc` 按 PID 查询。现有 `trap` 在返回用户态前检查 `PF_EXITING` 和 `need_resched`；可中断等待恢复后由模块二的 `do_wait` 检查退出标记。
- `lsatp` 接收页表根物理地址。`mm_count_dec` 返回剩余引用数；`exit_mmap`、`put_pgdir`、`mm_destroy` 分别清理用户映射、页表根和 mm。父进程在 `do_wait` 中摘除僵尸的索引并释放内核栈与 PCB。

[GUARANTEE]

```c
int do_exit(int error_code);
int do_yield(void);
int do_kill(int pid);
```

[SPECIFICATION]

## do_exit

**Pre-Condition**　`current` 是正在本 CPU 上执行的进程，调用时仍使用自己的内核栈。`error_code` 是应交给等待方的退出码。

**Post-Condition**　若调用者是 `idleproc` 或 `initproc`，按内核不变量报告致命错误。普通进程若有用户 mm，先切回 `boot_pgdir_pa` 并同步 TLB，解除 PCB 对旧 mm 的引用。只有引用降至零才销毁映射、页表根与 mm。内核线程可直接进入进程状态处理。

**亲属关系**　在中断保护下记录退出码并转为 `PROC_ZOMBIE`。父进程若处于 `WT_CHILD` 等待，唤醒它。把每个直接子进程转交给 init，更新父指针、两侧兄弟指针与新旧父进程的子链入口。如果被接管的子进程已经是僵尸且 init 正在等子进程，同时唤醒 init。收养过程保持全局进程链、PID 哈希和进程总数一致。

**资源与控制流**　保留当前 PCB、内核栈、PID 索引和与父进程的关系，供匹配的 wait 取得退出码并回收。完成状态变更后恢复中断状态并调度。僵尸不得继续执行；若调度意外返回到此处，报告内核错误。

## do_yield

**Pre-Condition**　`current` 有效，可继续参与调度。

**Post-Condition**　将 `current->need_resched` 置位并返回 0，保持进程可运行。现有异常返回路径在安全时点调用 `schedule`；多次 yield 保持同一调度请求有效。

## do_kill

**Pre-Condition**　调用者提供目标 PID。查找结果可能为空；目标也可能正在运行、就绪或睡眠。

**Post-Condition**

- 查无目标时返回 `-E_INVAL`，例如 `do_kill(-1)`。目标已带有 `PF_EXITING` 时返回 `-E_KILLED`。
- 首次接受终止请求时，保留其他标志位并置 `PF_EXITING`。若目标在可中断等待中，调用 `wakeup_proc` 让它有机会处理退出请求；其余情况下维持原调度状态。返回 0。
- 协调查找、置位与必要的唤醒。目标自身在返回用户态或离开可中断等待时进入 `do_exit(-E_KILLED)`，随后由其父进程等待回收。
````

#### 实现迭代过程

---

##### 第一次迭代

**遇到的问题：** 首次提供的标准评分日志为 **123/130**。`yield`、`exit` 已通过，唯有 `spin` 未通过。子进程已打印 `I am the child. spinning ...`，父进程却连调用 kill **之前**的 `I am the parent.  Killing the child...` 都没有打印。这个输出边界把排查范围缩小到父进程重新取得 CPU 的过程。

**问题解决策略：** 对照用户程序和时钟中断分支。子进程进入忙等后不会主动 yield，父进程必须依靠时钟抢占才能恢复。当时的模块一版 `trap.c` 在每百次 tick 只打印计数，且评分模式下的打印函数会触发旧实验的 panic。两处都影响父进程再次运行，因而需要在集成时修正时钟返回路径。

---

##### 第二次迭代

**问题解决策略：** 在最终版时钟分支中继续预约下一次中断，每满 `TICK_NUM` 次且 `current` 有效时设置 `need_resched`，并移除打印函数里的评分终止逻辑。返回 U 态前由 `trap` 调用调度器。父进程再次运行后可以发出 kill 请求，子进程观察退出标志后结束，父进程再通过 wait 回收它。

**最终结果：** 报告第 5.4 节记录的标准用例集最终得分为 **130/130**。`spin` 同时覆盖忙等抢占、终止请求和等待回收；直接测试 `test_lab5_process_control` 还检查 yield 是否置位，以及无效 PID 的返回值。

**关键改进点总结（如有）：** `kill` 返回 0 表示请求已被接受，`wait` 返回 0 才表示父进程完成回收。定位故障时应沿这两个操作之前的输出顺序检查，先确认调用者有机会获得 CPU。

---

### 4.5 扩展练习 Challenge：COW 与 Dirty COW 分析

**负责人**　2411248-沈东阳

#### 4.5.1 任务与结论

Challenge 在 `lab5_new_cow` 中完成，原 `lab5_new_final` 未被修改。目标是把普通 `fork` 的“立即复制全部用户页”改成写时复制：

- 父子进程先共享同一物理页，PTE 只读并带 COW 标记；
- 任一进程第一次写该页时触发 store page fault；
- 缺页处理程序为写者分配新物理页、复制内容、建立可写私有映射；
- 只读页继续共享，只读映射的写仍然失败；
- 用户态指令写和内核态代表用户写都要经过 COW 处理。

实现后，`user/cowtest.c` 的 7 组用户态测试全部通过，内核级 `cow_kernel_selftest` 也通过，输出 `COWTEST PASS`、`check_cow succeeded!` 和 `init check memory pass.`。

同时需要明确：ucore 没有文件页缓存、`/proc/self/mem`、`ptrace`、`madvise` 等机制，**不能声称复现了真实 CVE-2016-5195**；这里做的是“同一类错误模型”的设计分析与故障注入方案。

#### 4.5.2 第一次迭代：先实现普通匿名页 COW

第一版的目标是“fork 不复制，写时才复制”，修改如下：

| 文件 | 修改 |
|---|---|
| `kern/mm/mmu.h` | 新增 `#define PTE_COW 0x100` |
| `kern/mm/pmm.c` | `copy_range` 增加 `share` 分支：共享页、清 `W`、置 `COW`、引用加一 |
| `kern/mm/vmm.c` | `dup_mmap` 传 `share=1`；新增 `do_pgfault` |
| `kern/mm/vmm.h` | 声明 `do_pgfault` |
| `kern/trap/trap.c` | 增加 `CAUSE_STORE_PAGE_FAULT` 分支 |
| `kern/process/proc.c` | `proc_buffer_access` 允许 `PTE_COW` 通过写预检查 |
| `user/cowtest.c` | 新增 T1–T7 用户态测试 |

第一版 `copy_range` 的核心逻辑是：

```c
pte_t *child_pte = get_pte(to, start, 1);
if (child_pte == NULL) {
    return -E_NO_MEM;
}
struct Page *page = pte2page(*pte);
uint32_t flags = *pte & (PTE_USER | PTE_COW);

if (flags & PTE_W) {
    flags = (flags & ~PTE_W) | PTE_COW;
    *pte = (*pte & ~PTE_W) | PTE_COW;
    tlb_invalidate(from, start);
}
*child_pte = pte_create(page2ppn(page), flags);
page_ref_inc(page);
```

第一版可以运行，T1–T7 输出 `COWTEST PASS`，但它存在“测试证明力不足”的问题：

- 只证明了“写后值隔离”，没有直接证明 fork 后父子 PTE 指向同一物理页；
- T1/T4 原来在 fork 前已经写过 `status`，`waitpid` 的写不一定触发 supervisor COW；
- T2/T3 没有约束父子执行顺序，可能靠“子进程先读到旧值”蒙混通过；
- T5 只检查部分字节，T6 的只读断言可能被编译器常量折叠；
- T7 只能暴露明显泄漏，不能证明所有页引用都回到基线；
- 报告状态机缺少“COW 但 ref==1”的状态，Dirty COW 的注入推演与 `do_pgfault` 的 `!PTE_V` 检查矛盾。

#### 4.5.3 第二次迭代：补内核级证明并修正报告

第二版针对上述问题做了三类补强。

**增加内核级 COW 自检。** 在 `kern/process/proc.c:713` 增加 `cow_kernel_selftest`，只在 `COW_KERNEL_TEST` 下编译，`init_main` 开头调用。它直接操作 mm 和 PTE：

1. 建立 `parent`/`child` 两个 mm，把同一物理页映射到 `va=0x10000000`；
2. `dup_mmap` 后，父子 PTE 的 `pte2page` 必须相等，两端都 `W=0/COW=1`，`page_ref==2`；
3. 对 `parent` 的 `va` 执行 `do_pgfault` 后，父 PTE 必须指向不同物理页，新页 `W=1`、`ref=1`，旧页 `ref` 降为 1，内容一致；
4. `page_remove` 后，`child` 成为最后一个持有者，`page_ref==1`；
5. 对 `child` 的 `va` 执行 `do_pgfault` 后，PTE 仍指向原物理页，只清 COW/置 W，不发生复制；
6. 清理 mm，确认引用计数回到基线。

这段自检能直接区分“真 COW”与“每次 fork 立即复制”，是用户态 T1–T7 的必要补充。

**加强用户态测试。** `user/cowtest.c` 的第二版：

- 新增 4 KiB 页对齐的独立 `wait_status[1024]`，fork 前清零，fork 后到 `waitpid` 前不再触碰；这样 `waitpid` 写它时是该页 fork 后的第一次写，必然走 supervisor COW；
- T2 子进程循环 `yield` 10000 次，给父进程先写的机会，避免“子进程先读旧值”假通过；
- T3 子进程 1 再 fork 子进程 2，并先 `waitpid` 子进程 2，保证三方引用确实同时存在；
- T5 子进程写 3 页 BSS，但每页保留最后一个字节不写，父进程检查末字节，证明复制后未写字节也保留；
- T6 用 `volatile const char *` 写只读字符串，防止编译器把断言折叠成常量；
- T7 做 64 次 fork/exit，并检查 `init check memory pass.`。

**修正报告。** 状态机增加 `S5 COW_LAST`，补上 `S2 → S5`、`S5 → S1`、`S4 → S3` 等实际可达转移；Dirty COW 一节改为“可行性与边界”，明确当前代码遇到无效 PTE 会返回 `-E_FAULT`，不会“从旧 PTE 找到 COW 并复制”；补充用户 ELF 如何链接进内核镜像、启动时如何进入内存、exec 时如何建立用户映射。

#### 4.5.4 Challenge 设计提示词

````markdown
[PROMPT]

**任务**：在 `lab5_new_cow` 中为 `fork()` 实现匿名页的写时复制。父进程与子进程在 fork 后共享同一物理页，双方 PTE 清 `PTE_W`、置 `PTE_COW`、引用计数加一；任一进程第一次写共享页时触发 store page fault，缺页处理程序为写者分配新物理页、复制 4 KiB 内容、建立可写私有映射；只读页继续共享，只读映射的写仍失败。增加用户态测试、内核级物理页自检，并在 `COW_DESIGN.md` 中说明状态机、引用计数/TLB 规则、Dirty COW 分析与限制。

**操作要求**：只修改 `lab5_new_cow`，不修改 `lab5_new_final`。允许修改 `kern/mm/mmu.h`、`kern/mm/pmm.c`、`kern/mm/vmm.c`、`kern/mm/vmm.h`、`kern/trap/trap.c`、`kern/process/proc.c`、`user/cowtest.c`、`Makefile`；不要改 `kern/process/switch.S`、`kern/trap/trapentry.S`、`kern/schedule/sched.c` 和评分工具。保留既有 lab2/3/4 代码与 lab5 其他模块。

**输出要求**：代码可 `make build-cowtest`；用户态输出 `COWTEST PASS`，内核自检输出 `check_cow() succeeded!`；标准 `make grade` 的 lab5 用例集不因 COW 扩展而回归；报告明确区分“已实现并测试的有效 PTE COW”和“仅设计、未实现的 Dirty COW 注入”。

[RELY]

- `kern/mm/mmu.h`：`PTE_V/PTE_R/PTE_W/PTE_U`；RISC-V Sv39 的 bit 8 为软件保留位，可定义 `PTE_COW 0x100`。
- `kern/mm/pmm.c`：`copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share)`；`page_insert()`、`page_remove()`、`tlb_invalidate()`、`page_ref_inc/dec`、`alloc_page/free_page`。
- `kern/mm/vmm.c`：`dup_mmap(to, from)` 遍历 VMA 并调用 `copy_range`；`user_mem_check(mm, addr, len, write)` 校验用户 VMA。
- `kern/trap/trap.c`：`CAUSE_STORE_PAGE_FAULT`；`trap_in_kernel(tf)`；用户态失败 `do_exit(-E_FAULT)`，内核态失败 panic。
- `kern/process/proc.c`：`proc_buffer_access()` 的写检查必须允许 `PTE_W|PTE_COW`，否则 `waitpid` 写 COW 栈页会在缺页前被拒绝。
- 引用模型：每个有效 PTE 持有 1 个引用；`page_insert` 加新页引用、减旧页引用；COW 子 PTE 直接写入并 `page_ref_inc`，不能调用 `page_insert`。

[GUARANTEE]

```c
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);
int dup_mmap(struct mm_struct *to, struct mm_struct *from);
int do_pgfault(struct mm_struct *mm, uint32_t cause, uintptr_t addr);
void exception_handler(struct trapframe *tf);
```

[SPECIFICATION]

1. **fork 共享**：`dup_mmap` 传 `share=1`；对每个有效 PTE，先 `get_pte(to,start,1)`；父 PTE 可写时父子都清 `W`、置 `COW`，父 TLB flush；只读页直接共享；子 PTE 写入 `page2ppn(page)` 后 `page_ref_inc(page)`。
2. **写缺页**：只处理 `CAUSE_STORE_PAGE_FAULT`；要求 `mm != NULL`、`user_mem_check(mm,addr,1,1)`、PTE 有效且带 `COW`；`ref==1` 时原地清 COW、置 W、flush TLB；`ref>1` 时分配新页、复制、`page_insert` 为 `PTE_USER|PTE_W`，旧页引用减一；失败回滚并返回 `-E_NO_MEM`。
3. **不推进 epc**：缺页处理成功后 `exception_handler` 直接返回，让 faulting store 重新执行。
4. **只读页**：没有 `COW` 的只读 PTE 写缺页返回 `-E_FAULT`，不得升级为可写。
5. **测试**：用户态 T1–T7 覆盖双向隔离、三方共享、栈页/`waitpid`、多页、只读、64 轮 fork/exit；内核自检覆盖“同页—分离—最后持有者原地提升”；标准 grade 不启用 `COW_KERNEL_TEST`。
````

#### 4.5.5 COW 核心实现

** PTE 软件位。** `kern/mm/mmu.h:82`：

```c
#define PTE_COW 0x100  // RISC-V software-reserved bit 8
```

硬件不解释 bit 8，OS 用它标记“共享、写保护、待复制”。

** fork 时共享。** `kern/mm/pmm.c:381` 的 `copy_range` 在 `share` 分支中：

- 先为子进程 `get_pte`，分配失败直接返回，父映射不变；
- 取父页 `struct Page *page = pte2page`；
- 若父 PTE 可写，父子都清 `PTE_W`、置 `PTE_COW`，并 `tlb_invalidate`；
- 子 PTE 直接写 `pte_create`，然后 `page_ref_inc`；
- 只读页不置 COW，直接共享；
- 不允许对共享页调用 `page_insert`，否则会清零新页并破坏引用语义。

** 写缺页。** `kern/mm/vmm.c:389` 的 `do_pgfault`：

```c
if (cause != CAUSE_STORE_PAGE_FAULT) return -E_FAULT;
if (mm == NULL || !user_mem_check(mm, addr, 1, 1)) return -E_FAULT;

pte_t *ptep = get_pte(mm->pgdir, addr, 0);
if (ptep == NULL || !(*ptep & PTE_V) || !(*ptep & PTE_COW))
    return -E_FAULT;

struct Page *old_page = pte2page(*ptep);
if (page_ref(old_page) == 1) {
    *ptep = (*ptep & ~PTE_COW) | PTE_W;
    tlb_invalidate(mm->pgdir, addr);
    pgfault_num++;
    return 0;
}

struct Page *new_page = alloc_page();
if (new_page == NULL) return -E_NO_MEM;
memcpy(page2kva(new_page), page2kva(old_page), PGSIZE);
if (page_insert(mm->pgdir, new_page, addr,
                (*ptep & PTE_USER) | PTE_W) != 0) {
    free_page(new_page);
    return -E_NO_MEM;
}
pgfault_num++;
return 0;
```

** 两条写路径。** COW 页可能由用户指令写，也可能由内核代表用户写：

- 用户指令写：`trapentry.S` 保存 Trap 帧，`exception_handler` 收到 `CAUSE_STORE_PAGE_FAULT`；
- 内核写：`copy_to_user`、`do_wait` 的 `memcpy`、`proc_buffer_access` 预检查后的写。

因此 `exception_handler` 对 store fault 统一调用 `do_pgfault`；`proc_buffer_access` 的写检查从“必须有 `PTE_W`”改为“有 `PTE_W` 或 `PTE_COW`”。否则 `waitpid` 写 COW 栈页时，会在进入缺页处理前就被判定为“不可写”。

** 状态机。** 单个物理页在某个地址空间中的映射状态：

| 状态 | 含义 | PTE | 引用数 |
|---|---|---|---|
| `S0 FREE` | 未分配 | 无 | 0 |
| `S1 PRIVATE_W` | 私有可写 | V,R,W,U | 1 |
| `S2 COW` | 多映射共享、写保护 | V,R,U,COW | >1 |
| `S3 RO_SHARED` | 只读共享 | V,R,U | >1 |
| `S4 RO_PRIVATE` | 只读私有 | V,R,U | 1 |
| `S5 COW_LAST` | 只剩一个映射的 COW 页 | V,R,U,COW | 1 |

关键转移：

```text
S0 --alloc/load--> S1
S1 --fork(writable)--> S2             (ref++, 父子都 W=0/COW=1)
S2 --fork--> S2                       (ref++, 子继承 COW)
S4 --fork(read-only)--> S3            (只读私有页 fork 后成为共享只读)
S2 --write fault, ref>1--> S1(写者) + S2 或 S5(旧页 ref--)
S2 --one holder exit/unmap, ref 2->1--> S5
S5 --write fault--> S1                (最后一个映射，原地提升)
S3 --write fault--> E_FAULT           (只读页不允许写)
S3 --one holder exit/unmap, ref 2->1--> S4
S1/S2/S3/S4/S5 --exit/unmap, ref-- --> S0 (ref==0 时 free)
```

不变式：

- `S2`：`PTE_W==0`、`PTE_COW==1`、`ref>1`；
- `S5`：`PTE_W==0`、`PTE_COW==1`、`ref==1`；
- `S1`/`S4`：`PTE_W==1` 时 `ref==1`；`S4` 只读，不能写；
- `S3`：`ref>1`、`PTE_W==0`、`PTE_COW==0`，任何写都必须 `E_FAULT`；
- 所有转移必须同步更新 PTE、引用计数、TLB 三者。

#### 4.5.6 COW 测试与结果

| 编号 | 场景 | 预期/结果 |
|---|---|---|
| T1 | 子进程写全局数据页，父进程用独立页对齐 `wait_status` 等待 | 父值仍为 `0x1111`；`waitpid` 对 `wait_status` 的写是 fork 后第一次写，走 supervisor COW |
| T2 | 子进程循环 `yield` 等父进程先写 | 子仍看到 `0x6666`，父为 `0x7777`；避免“子先读旧值”假通过 |
| T3 | 子进程 1 再 fork 子进程 2，先 wait 子进程 2，再由子进程 1 写 | 三方 PTE 曾同时指向同一页，最终父仍为 `0x3333` |
| T4 | 子进程写自己的栈页 | 父栈值不变；`wait_status` 仍是首次写 |
| T5 | 子进程写 3 页 BSS，但每页保留最后一个字节不写 | 父进程 3 页末字节仍是原值，证明复制后未写字节也保留 |
| T6 | 子进程通过 `volatile const char *` 写只读字符串 | 子进程以 `-E_FAULT` 退出，只读内容不变 |
| T7 | 64 次 fork/exit | 全部 wait 成功，无泄漏/OOM/panic；随后 `init check memory pass.` |

内核自检输出与用户态输出：

```text
check_cow: fork shares one page, both PTEs are COW, ref=2.
check_cow: first write gets a private physical page.
check_cow: last holder keeps its physical page (no copy).
check_cow() succeeded!
COWTEST T1 data isolation OK (parent=1111)
COWTEST T2 parent-write isolation OK
COWTEST T3 three-way isolation OK
COWTEST T4 stack isolation OK
COWTEST T5 multi-page isolation OK
COWTEST T6 read-only protection OK (status=-6)
COWTEST T7 fork/exit cycles OK
COWTEST PASS
all user-mode processes have quit.
init check memory pass.
```

构建与运行：

```bash
cd /home/ayueyue/oslab/lab5_new_cow
export PATH="$HOME/oslab/riscv/bin:$PATH"
make build-cowtest
qemu-system-riscv64 -machine virt -nographic -bios default \
  -device loader,file=bin/ucore.img,addr=0x80200000
```

`make build-cowtest` 定义 `TEST=cowtest` 和 `COW_KERNEL_TEST`，把 `user/cowtest.c` 链接进内核镜像并在 `init_main` 开头执行内核自检；标准 `make grade` 不定义该宏，因此不改变原评分路径。标准 lab5 用例集在提交记录中为 **130/130**。

#### 4.5.7 Dirty COW 与公开 PoC 分析

** 真实漏洞。** CVE-2016-5195 影响“私有、文件映射、可写”的页：

1. `mmap` 建立文件私有映射，PTE 初始只读；
2. 写入触发 COW，内核准备私有副本；
3. `madvise` 清掉 PTE，但页缓存页的引用仍在；
4. 另一条写路径写同一地址；
5. 内核重新建立映射时把可写私有副本和只读页缓存页混淆，最终写穿到页缓存。

公开 PoC 三类：

| PoC | 写路径 | 清 PTE 的方式 |
|---|---|---|
| `dirtyc0w.c` | `/proc/self/mem` | 双线程 `madvise` + write |
| `pokemon.c` | `ptrace` | `madvise` 循环 |
| `c0w.c` | `ptrace` | SUID root 场景变体 |

共同抽象不是“某个 syscall 有 bug”，而是：**存在一条绕过用户 PTE 写权限检查的内核写路径，且该路径没有重新执行 COW 决策。**

** ucore 为什么不能直接复现。** ucore 没有文件页缓存，没有 `mmap` 文件映射，没有 `/proc/self/mem`、`ptrace`、`madvise`，单核且无抢占，无法制造真实双线程竞态。因此本 challenge 只借用公开 PoC 的“错误模型”，不把测试称为 CVE 复现。

** 抽象映射。**

| Linux/CVE 元素 | ucore COW challenge 中的对应物 |
|---|---|
| 文件私有映射 | 匿名可写 VMA 的 COW 页 |
| 页缓存额外引用 | 共享物理页的 `page_ref > 1` |
| `madvise` | 设计中的测试钩子 `cow_sim_zap_pte`：清 PTE、保留 page ref、flush TLB |
| `/proc/self/mem` / `ptrace` | 设计中的测试钩子 `cow_sim_kernel_write`：用 `copy_to_user` 从内核写用户地址 |
| 双线程竞态 | 测试中固定“先 zap，再内核写”的顺序 |
| 仅用户态 fault 被处理 | 只处理用户态 store fault，遗漏 supervisor store fault |

注意：`cow_sim_*` 只是分析用的设计，不在代码里，也没有对应的已实现测试；不能把它们当作本提交的功能或证据。

** 可行性推演与边界。** 原报告曾设想：`cow_sim_zap_pte` 清掉 PTE 后，`do_pgfault` 仍能从旧 PTE 找到 COW 标记并复制。这个推演与代码矛盾。`do_pgfault` 在取 PTE 后先检查：

```c
if (!(*pte & PTE_V))
    return -E_FAULT;
```

如果 PTE 真被清掉，处理程序看到的是“页不存在”，不会“从旧 PTE 找到 COW”；用户态进程会以 `-E_FAULT` 退出，内核态写则 panic。也就是说，当前实现遇到这种注入是安全失败，而不是把共享页写穿。

要模拟“PTE 消失但页缓存引用仍在”，需要额外的测试专用 shadow 结构，让 `do_pgfault` 在 `!PTE_V` 时查 shadow 表重建 PTE；本提交没有实现，因此明确区分：

- 已实现并测试：有效 PTE 上的 COW；
- 仅设计、未实现：`cow_sim_zap_pte`/`cow_sim_kernel_write` 以及 Dirty COW 注入序列；
- 不能声称：复现了 CVE-2016-5195，或“PTE 清掉后仍能 COW 复制”。

** 防御点。** 所有有效 store 统一进入 `do_pgfault`；`do_pgfault` 重新从页表取 PTE，不信任旧“可写”假设；`user_mem_check` 确认地址属于当前 mm 的 VMA；`page_insert` 统一维护引用和 TLB；`copy_range` 同时写保护父子 PTE；`proc_buffer_access` 允许 COW 页通过预检查，但不把“预检查通过”当成“已经可写”；失败路径回滚新页。

#### 4.5.8 用户程序如何预加载

ucore 没有文件系统，用户程序不是运行时从磁盘 `open` 读取，而是在构建时嵌入内核镜像：

1. `user/*.c` 由 `user.ld` 链接成 ELF；
2. `objcopy -O binary` 转成扁平二进制；
3. `ld -b binary`/链接脚本把二进制作为数据段嵌入内核镜像，生成 `_binary_obj___user_*_out_start` 和 `_size` 符号；
4. 启动时 bootloader 把整个内核镜像加载到 `0x80200000`，用户程序字节就在内核的只读数据段里；
5. 内核执行 `kernel_execve`，`do_execve` 解析 ELF 的 `PT_LOAD` 段，在新的 mm 中建立用户映射、复制段内容并设置入口；此时才建立用户页表。

与常见系统对比：Linux 的 ELF 在文件系统上，`execve` 通过 VFS 打开文件、读 ELF 头、按需缺页装入；ucore 把用户 ELF 直接编进内核镜像，省去文件系统和按需装入，因此 `KERNEL_EXECVE` 的 `binary` 指针直接指向镜像内的只读数据。COW 只发生在 `fork` 复制已有用户页时，与“程序如何进入内存”是两条独立路径。

## 五、测试与验证

### 5.1 make qemu 和 make grade

`make qemu` 用于观察正常启动和用户程序运行；`make grade` 将模块一至模块四的测试用例放在同一轮评分中执行。

**make qemu。** 正常启动后，init 创建 PID 2 的 `exit` 用户进程，关键输出：

```text
kernel_execve: pid = 2, name = "exit".
I am the parent. Forking the child...
I am parent, fork a child pid 3
I am the parent, waiting now..
I am the child.
waitpid 3 ok.
exit pass.
all user-mode processes have quit.
init check memory pass.
```

![普通 make qemu 运行结果](./images/make_qemu.png)

**make grade。** 模块一至模块四的用例如下：

| 模块 | 用例 | 覆盖点 | 结果 |
|---|---|---|---|
| 模块一 | `test_lab5_syscall` | `ecall` 入口、`epc += 4`、`getpid` 返回值、非法系统调用号 | `[Test Syscall] PASS` |
| 模块二 | `hello`、`exit`、`badarg` | ELF 装载、首次进入用户态、`fork/wait/exit`、非法 PID 与只读退出码地址 | `check result: OK`、`check output: OK` |
| 模块三 | `exit`、`forktest` | 地址空间复制、32 次 fork/wait、重复 wait 失败 | `check result: OK` |
| 模块四 | `spin` | 时钟抢占、`kill`、退出与回收 | `check result: OK` |

`make grade` 最终输出：

```text
Total Score: 130/130
```

![make grade 评分结果](./images/make_grade.png)

模块一的直接测试会构造全零 Trap 帧，设置 `cause=CAUSE_USER_ECALL`、`epc=0x1000`、`a0=SYS_getpid`，调用 `exception_handler` 后断言 `epc==0x1004` 且 `a0==current->pid`；再令 `a0=0`，断言返回 `-E_INVAL`。

### 5.2 COW 测试

```bash
make build-cowtest
qemu-system-riscv64 -machine virt -nographic -bios default \
  -device loader,file=bin/ucore.img,addr=0x80200000
```

关键输出：

```text
check_cow() succeeded!
COWTEST T1 data isolation OK
COWTEST T2 parent-write isolation OK
COWTEST T3 three-way isolation OK
COWTEST T4 stack isolation OK
COWTEST T5 multi-page isolation OK
COWTEST T6 read-only protection OK
COWTEST T7 fork/exit cycles OK
COWTEST PASS
init check memory pass.
```

![COW 测试结果](./images/check_cow.png)

### 5.3 GDB 调试系统调用以及返回

**负责人：** 2413115-刘卓明

与lab2相同，本次使用双重gdb方案
- GDB会话1：使用普通的gdb命令，附加到QEMU进程本身，用于调试QEMU的源码
- GDB会话2：使用riscv64-unknown-elf-gdb，通过QEMU提供的调试接口连接，用于调试运行在模拟器中的ucore内核

**调试步骤**：
1. **终端1：启动QEMU模拟器**
```sh
make debug
```

2. **终端2：附加调试QEMU进程**

找到QEMU进程的PID，然后启动GDB并附加到这个进程，先不打断点，继续执行qemu进程

```sh
pgrep -f qemu-system-riscv64
sudo gdb
(gdb) attach <刚才查到的PID>
(gdb) handle SIGPIPE nostop noprint #遇到 SIGPIPE 仍按正常程序方式传递信号
(gdb) c
```

3. **终端3：调试ucore内核**

在终端3执行 `make gdb`，用 `set remotetimeout unlimited` 避免远程等待超时。

```sh
make gdb
set remotetimeout unlimited
```

此时 GDB 只加载了内核的调试信息。用户程序 `exit` 的 ELF 虽然作为二进制数据嵌入了内核镜像，但调试用户程序时还需要加载用户程序符号表。用户程序按 `user.ld` 指定的虚拟地址链接并装入，因此这里直接给文件名即可。

加载符号后，在 `user/libs/syscall.c:18` 打断点并继续运行。停下后用 `x/8i $pc` 查看后续指令，再用 `si` 逐条执行，直到当前指令是 `ecall`。

```sh
(gdb)add-symbol-file obj/__user_exit.out
(gdb) break user/libs/syscall.c:18 
(gdb) c
(gdb) x/8i $pc        
=> 0x8000f8 <syscall+32>:       ld      a0,8(sp)
   0x8000fa <syscall+34>:       ld      a1,40(sp)
   0x8000fc <syscall+36>:       ld      a2,48(sp)
   0x8000fe <syscall+38>:       ld      a3,56(sp)
   0x800100 <syscall+40>:       ld      a4,64(sp)
   0x800102 <syscall+42>:       ld      a5,72(sp)
   0x800104 <syscall+44>:       ecall
   0x800108 <syscall+48>:       sd      a0,28(sp)
(gdb) si
0x00000000008000fa      19          asm volatile (
(gdb) si
0x00000000008000fc      19          asm volatile (
(gdb) si
0x00000000008000fe      19          asm volatile (
(gdb) si
0x0000000000800100      19          asm volatile (
(gdb) si
0x0000000000800102      19          asm volatile (
(gdb) si
0x0000000000800104      19          asm volatile (   
```

![gdb调试1](./images/gdb调试1.png)


4. **终端2：观察qemu处理ecall的过程**

此时切到终端2，按 `Ctrl+C` 暂停 QEMU，在 `riscv_cpu_do_interrupt()` 设置条件断点。`cs->exception_index == 8` 用来筛选本次要观察的 `ecall` 路径。设置好后用 `c` 恢复 QEMU，准备让 ucore 执行这条指令。

```
(gdb) break riscv_cpu_do_interrupt if cs->exception_index == 8
Breakpoint 1 at 0x6454c2287402: file /mnt/d/WSL/OS/RISCV/qemu-4.1.1/target/riscv/cpu_helper.c, line 507.
(gdb) c
```

回到终端3执行一次 `si`。这条 `ecall` 触发异常，QEMU 进入异常处理函数。转回终端2，先在 `target/riscv/cpu_helper.c:555` 查看ecall处理写入前的值，再用 `advance cpu_helper.c:590` 跑完 S 态异常处理分支，查看同一组寄存器。

![gdb调试2](./images/gdb调试2.png)

```
(gdb)advance cpu_helper.c:555
riscv_cpu_do_interrupt (cs=0x61f13e3280e0)
    at /mnt/d/WSL/OS/RISCV/qemu-4.1.1/target/riscv/cpu_helper.c:555
555             target_ulong s = env->mstatus;
(gdb) p/x env->pc
$1 = 0x800104
(gdb) p/x env->sepc
$2 = 0x800020
(gdb) p/x env->scause
$3 = 0x8000000000000005
(gdb) p/x env->stvec
$4 = 0xffffffffc0200d70
(gdb) p/x env->priv
$5 = 0x0
(gdb) p/x ((env->mstatus >> 8) & 1) #SPP
$6 = 0x0
(gdb) p/x ((env->mstatus >> 1) & 1) #SIE
$7 = 0x1
(gdb) p/x ((env->mstatus >> 5) & 1) #SPIE
$8 = 0x0

(gdb) advance cpu_helper.c:590
(gdb)  p/x env->pc
$9 = 0xffffffffc0200d70
(gdb) p/x env->sepc
$10 = 0x800104
(gdb) p/x env->scause
$11 = 0x8
(gdb) p/x env->stvec
$12 = 0xffffffffc0200d70
(gdb) p/x env->priv
$13 = 0x1
(gdb)  p/x ((env->mstatus >> 8) & 1) #SPP
$14 = 0x0
(gdb) p/x ((env->mstatus >> 1) & 1) #SIE
$15 = 0x0
(gdb) p/x ((env->mstatus >> 5) & 1) #SPIE
$16 = 0x1
(gdb) c
```

从调试结果可以看出，QEMU 把原来的 `SIE = 1` 保存到 `SPIE`，用 `SPP = 0` 记住陷入前处于 U 态，再将 `SIE` 清零。接着，将 `scause` 写成 `0x8`，记录异常原因，并把 `ecall` 的 pc 地址 `0x800104` 保存到 `sepc`。`pc` 变为 `stvec` 指向的 `0xffffffffc0200d70`，`priv` 从 `0` 变为 `1`，ucore 接下来从 S 态异常入口执行。

![gdb调试3](./images/gdb调试3.png)

5. **终端3：打断点sret**

回到终端3，在 `kern/trap/trapentry.S:145` 打断点，再用 `c` 让 ucore 处理完系统调用。停下后用 `x/i $pc` 确认当前指令是 `sret`。此时 `RESTORE_ALL` 已经恢复现场，接下来可以观察 QEMU 怎样返回用户态。

```
(gdb) break kern/trap/trapentry.S:145
Breakpoint 2 at 0xffffffffc0200e36: file kern/trap/trapentry.S, line 145.
(gdb) c
(gdb) x/i $pc
=> 0xffffffffc0200e36 <__trapret+86>:   sret
```

6. **终端2：观察qemu处理sret的过程**

在终端2按 `Ctrl+C`，给 `target/riscv/op_helper.c` 中的 `helper_sret()` 打断点。这个函数负责处理sret。

```
(gdb) break helper_sret
Breakpoint 2 at 0x61f12c5e499d: file /mnt/d/WSL/OS/RISCV/qemu-4.1.1/target/riscv/op_helper.c, line 76.
(gdb) c
```

回到终端3执行一次 `si`，让 ucore 执行 `sret`。终端2命中断点后，先查看 `sepc`、当前特权级和三个状态位，再执行 `advance op_helper.c:101`。这条命令停在 `return retpc` 之前，此时特权级和状态位已更新，查看执行前后的区别。

```
(gdb) p/x env->sepc
$17 = 0x800108
(gdb) p/x env->priv
$18 = 0x1
(gdb) p/x ((env->mstatus >> 8) & 1) #SPP
$19 = 0x0
(gdb) p/x ((env->mstatus >> 1) & 1) #SIE
$20 = 0x0
(gdb) p/x ((env->mstatus >> 5) & 1) #SPIE
$21 = 0x1

advance op_helper.c:101
(gdb) p/x env->sepc
$22 = 0x800108
(gdb) p/x env->priv
$23 = 0x0
(gdb) p/x ((env->mstatus >> 8) & 1) #SPP
$24 = 0x0
(gdb) p/x ((env->mstatus >> 1) & 1) #SIE
$25 = 0x1
(gdb) p/x ((env->mstatus >> 5) & 1) #SPIE
$26 = 0x0
(gdb) c
```

`helper_sret()` 先从 `sepc` 取出返回地址 `0x800108`即之前 ecall 下一指令的pc地址，根据原来的 `SPP = 0` 确定要返回 U 态。接着，它用原来的 `SPIE = 1` 恢复 `SIE`，并将 `SPP` 设为 `0`。切换特权级并写回状态后，可看到 `priv` 由 `1` 变为 `0`，`SIE` 由 `0` 变为 `1`。

![gdb调试4](./images/gdb调试4.png)

切回终端3，用 `p/x $pc` 查看当前 PC 是否等于刚才读到的 `sepc`。

```
(gdb) p/x $pc
$1 = 0x800108
```

终端3的结果是 `0x800108`，正是 `ecall` 下一条指令的 pc 地址。

![gdb调试5](./images/gdb调试5.png)

下面是结合 QEMU 源码得到的关键执行流

```
ecall
    ↓ TCG 翻译
trans_ecall() → generate_exception()
    ↓ 调用由宏生成的函数
gen_helper_raise_exception() → tcg_gen_callN()
    ↓ 生成的代码运行时
helper_raise_exception() → riscv_raise_exception()
    ↓ 记录待处理异常，通过 cpu_loop_exit_restore() 退出当前翻译块
cpu_handle_exception()
    ↓ 通过 CPUClass 的 do_interrupt 回调
riscv_cpu_do_interrupt()
    ↓ 写入 sepc、scause、stval 和 sstatus 的相关位
    ↓ 把 PC 改到 stvec 的基地址，并切换到 S 态
ucore 从 __alltraps 开始执行
```

```
sret
  ↓ TCG 翻译
trans_sret() → gen_helper_sret()，生成对 helper_sret() 的调用
  ↓ 生成的代码开始执行
helper_sret()
  ↓ 从 sepc 取返回地址，从 SPP 取目标特权级
  ↓ 用 SPIE 恢复 SIE，切换回 U 态
生成的代码将 helper_sret() 返回的地址写入 PC
  ↓
用户程序从 ecall 的下一条指令继续
```

---

### 5.4 测试结论

- 模块一：系统调用入口、参数传递、分发、返回值、非法号处理均通过直接测试；
- COW：用户态双向隔离、三方共享、栈页、多页、只读保护、64 轮 fork/exit 全部通过；
- 内核自检：fork 后同页、写后分离、最后持有者原地提升，均通过；
- 标准 lab5 用例集在提交记录中为 **130/130**；COW 自检只在 `COW_KERNEL_TEST` 下运行，不影响标准评分路径。

---

## 六、实验总结与收获

### 对操作系统的理解

#### 6.1 实验知识点与操作系统原理的联系

| 本实验知识点 | OS 原理中的对应概念 | 含义、关系与差异 |
|---|---|---|
| Trap 帧保存/恢复 | 中断/异常上下文 | 硬件只保存最小状态，OS 用 Trap 帧保存通用寄存器；ucore 的 `__alltraps`/`RESTORE_ALL` 是具体实现 |
| `ecall`/`sret` | 特权级切换、系统调用入口 | `ecall` 从 U 陷入 S，`sret` 从 S 返回 U；二者由硬件和 QEMU 模拟，OS 只填 Trap 帧和 CSR |
| `syscalls[]` 表 | 系统调用分发 | Linux 用 syscall table + 编号；ucore 用函数指针数组，原理相同，规模小 |
| `do_fork`/`copy_mm` | 进程创建、地址空间复制 | Linux 用 COW + VMA/页表复制；ucore 先 eager copy，challenge 再改 COW |
| `do_execve`/`load_icode` | `execve`、ELF 装载 | Linux 从文件系统读 ELF、按需缺页；ucore 把 ELF 链接进内核镜像，`load_icode` 主动建映射 |
| `do_wait`/`do_exit` | 进程同步、僵尸回收 | 父进程等待子进程退出，子进程变僵尸；ucore 用 `WT_CHILD` 睡眠/唤醒，Linux 用 wait queue |
| COW | 写时复制、缺页异常 | fork 共享只读页，写缺页复制；Linux 还有文件页缓存、反向映射、swap，ucore 只做匿名页 |
| 引用计数/TLB | 物理页生命周期、地址转换缓存 | PTE 持有页引用；改 PTE 后必须 flush TLB；ucore 单核，无 shootdown |

#### 6.2 OS 原理中重要但本实验主体未完整覆盖的知识点

1. **文件系统与文件页缓存：** ucore 的用户程序链接进内核镜像，没有 VFS、inode、dentry、page cache；真实 `execve` 要从文件系统读 ELF，`mmap` 要建立文件映射。
2. **按需分页与 swap：** 本实验用户页在 `load_icode` 时建立，COW 只处理匿名页；没有 page fault 的按需装入、页面置换、swap in/out。
3. **多核与 TLB shootdown：** ucore 单核，COW 只需本地 `sfence.vma`；多核需要 IPI 使其他核的 TLB 失效。
4. **信号与进程间通信：** 没有 `signal`、`pipe`、共享内存、`fork` 后的文件描述符继承。
5. **调度算法：** Lab5 只依赖 Lab4 的轮转/简单调度；没有优先级、CFS、实时调度。
6. **Dirty COW 的真实竞态：** 本实验只做抽象错误模型，没有文件页缓存、`/proc/self/mem`、`ptrace`、`madvise` 和 SMP 竞态窗口。
7. **用户态内存保护完整语义：** 本实验只覆盖 COW 相关的 store fault；没有完整的缺页类型、访问标志、栈自动增长、`mmap/munmap` 权限管理。

### AI 协作开发的经验

1. **先把接口约定写清楚：** 在系统调用练习中，我们把调用号和参数所在的寄存器、返回值写回的位置，以及 `epc` 前移的要求写进提示词。检查 AI 给出的方案时，可以把用户库和内核分发代码放在一起看，逐项核对一次调用的输入和结果。
2. **沿调用链检查第一个用户进程的启动：** 我们先请 AI 梳理 `kernel_execve()`、`do_execve()` 和 `load_icode()` 的分工，再对照源码检查 ELF 入口和用户栈是否写入 `trapframe`，以及执行流最后怎样走到 `sret`。这样能把程序装载和进入用户态分别落实到对应的代码。
3. **把进程复制的两种情况写进提示词：** 分析 `fork()` 时，我们结合 `copy_mm()` 区分复制用户地址空间和设置 `CLONE_VM` 后共享地址空间两种情况，再检查 `copy_thread()` 怎样为子进程准备执行现场。父进程得到子 PID、子进程得到 `0`，也可以通过两份异常帧中的返回值来核对。
4. **用测试程序核对进程状态的变化：** 我们结合 `exit.c` 中的 `yield()`、`exit()` 和 `waitpid()`，检查 AI 给出的流程能否对应到让出 CPU、父进程等待、子进程退出和父进程回收。程序对退出码和再次等待结果的检查，也让回收是否完成有了具体的验证依据。
