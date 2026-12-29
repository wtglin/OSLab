# 操作系统实验报告

## 实验基本信息

| 项目 | 内容 |
|------|------|
| **实验名称** | Lab 6：进程调度 |
| **小组成员** | 2413115-刘卓明、2411153-李江楠、2411248-沈东阳 |
| **完成日期** | 2026-12-28 |

### 小组分工

| 成员 | 负责的练习/模块 |
|------|----------------|
| 2411153-李江楠 | 功能模块一：调度器框架准备、代码更新与理解 |
| 2413115-刘卓明 | 功能模块二：Round Robin 调度算法，Challenge1 |
| 2411248-沈东阳 | 功能模块三：Stride Scheduling 调度算法 |

---

## 一、实验目的

1. 理解 ucore 如何通过进程状态、运行队列和调度类组织可运行进程，掌握从创建、唤醒、调度到上下文切换的完整过程。
2. 理解时钟中断如何驱动时间片消耗，区分进程主动让出 CPU、等待事件和时间片耗尽三种调度情形，掌握 `need_resched` 的设置和检查时机。
3. 在同一调度框架下实现 Round Robin（RR）与 Stride Scheduling，比较轮流分配时间片和按权重分配 CPU 时间的区别，分析队列结构与调度策略之间的关系。

---

## 二、实验环境

| 成员 | AI 编程工具 | 底层模型 | 备注 |
|------|------------|---------|------|
| 2413115-刘卓明 | codex VS Code 插件 | GPT-6 | 模块二，Challenge1 |
| 2411153-李江楠 | codex CLI | GPT-6 | 模块一 |
| 2411248-沈东阳 | Codex VS Code 插件 | DeepSeek-v4flash | 模块三 |

## 三、实验整体逻辑分析

### 3.1 本章节的逻辑主线

Lab 5 已经能创建用户进程，让父进程等待子进程退出，并在进程之间切换。假设父进程连续创建了五个都在计算的子进程，随后进入等待，内核接下来要解决两个问题。第一个问题是当前子进程可以连续执行多久，第二个问题是它交出 CPU 后，另外几个子进程中谁先运行。Lab 6 围绕这两个问题建立了统一的调度框架。

在 Lab 5 中，`schedule()` 从全局进程链表 `proc_list` 中寻找下一个处于 `PROC_RUNNABLE` 状态的进程。进程登记顺序直接影响调度顺序，睡眠和退出后尚未回收的进程也需要逐个跳过。Lab 6 保留这张表来管理进程的生命周期，另外用 `run_queue` 保存等待分配 CPU 的进程。进程被唤醒时加入运行队列，选中后离开队列，等到下次调度时再根据自身状态决定是否回队。

这样，一次调度就可以分成三个环节。时钟中断和进程状态变化决定**何时重新选择**，调度类根据自己的规则决定**下一次选谁**，`proc_run()` 和 `switch_to()` 负责**怎样切换执行现场**。同一套进程创建、等待、退出和中断返回代码可以同时支持 RR 和 Stride。

### 3.2 功能的逐步实现

1. **恢复前序实验的运行基础。** Lab 2 的内存管理为 PCB、内核栈和页表提供存储空间，Lab 3 的 Trap 入口负责保存和恢复现场，Lab 4 的进程创建和切换代码提供可调度的执行流，Lab 5 的系统调用和用户进程管理使用户程序能够执行 `fork`、`yield`、`wait` 和 `exit`。调度器依赖这些功能来创建进程、接收事件并执行选择结果。
2. **准备调度器所需的状态和时钟输入。** 在 `alloc_proc()` 中初始化每个进程的调度字段，在 `interrupt_handler()` 中把每个时钟节拍交给调度框架。前者保证进程第一次入队时节点有效，后者保证一个持续计算的进程也能耗尽时间片。
3. **让进程的状态变化与运行队列同步。** `sched_init()` 先选定调度类并初始化队列，`wakeup_proc()` 把新建或被唤醒的普通进程加入队列，`schedule()` 负责回队、选择、出队和必要的进程切换。只要这套顺序固定下来，调度算法就能专注于维护候选进程以及决定选择顺序。
4. **先实现 RR，再接入 Stride。** RR 按就绪顺序轮流分配时间片，便于检查入队、出队和时间片耗尽之间的关系。Stride 沿用同一组接口，把选择依据改为进程的累计调度值，使不同权重的进程获得不同的长期 CPU 份额。
5. **用同一用户程序比较调度策略。** `user/priority.c` 创建五个子进程，依次设置权重 1 至 5。每个子进程反复执行相同的计算，父进程通过 `waitpid()` 取得各子进程返回的计数，最后输出 `sched result`。观察时要区分被选中的次数、实际占用的 CPU 时间和完成的计算量。程序中的 `acc` 直接记录的是计算循环次数。

---

## 四、实验内容与实现

#### 功能模块一：调度器框架准备、代码更新与理解

**负责人：** 2411153-李江楠

#### 模块功能描述

**需要实现/修改的函数：**

```c
/* 任务一，kern/process/proc.c */
static struct proc_struct *alloc_proc(void);

/* 任务二，kern/trap/trap.c */
void interrupt_handler(struct trapframe *tf);
```

**功能说明：**

本模块负责把进程管理和时钟中断接入调度框架。两个编程任务分别处理一个进程第一次进入队列之前的状态，以及进程运行期间每次时钟中断带来的变化。任务三通过分析框架源码，说明调度请求最终怎样引起进程切换。下文的代码路径均以 `lab6_new_final/` 为根目录。

**任务一　更新进程控制块初始化**

`alloc_proc()` 负责分配一个新的进程控制块（PCB），并建立后续函数可以依赖的初始状态。我们保留了原来的分配、清零和基本字段初始化，在分配成功的分支中加入六个调度字段的初始化。

```c
static struct proc_struct *
alloc_proc(void)
{
    struct proc_struct *proc = kmalloc(sizeof(*proc));
    if (proc != NULL)
    {
        memset(proc, 0, sizeof(*proc));
        proc->state = PROC_UNINIT;
        proc->pid = -1;
        proc->pgdir = boot_pgdir_pa;
        proc->rq = NULL;
        list_init(&proc->run_link);
        proc->time_slice = 0;
        skew_heap_init(&proc->lab6_run_pool);
        proc->lab6_stride = 0;
        proc->lab6_priority = 1;
    }
    return proc;
}
```

| 字段 | 初始化方式 | 这样设置的原因 |
|------|------------|----------------|
| `rq` | `NULL` | 新进程还没有加入任何运行队列，入队函数可据此检查进程是否重复入队。 |
| `run_link` | `list_init(&proc->run_link)` | 使前驱、后继都指向节点自身，满足 RR 首次入队前的空链表检查。 |
| `time_slice` | `0` | 表示尚未分配时间片，首次入队时由当前调度类依据 `rq->max_time_slice` 赋值。 |
| `lab6_run_pool` | `skew_heap_init(&proc->lab6_run_pool)` | 将内嵌斜堆节点的父指针和左右子指针置空，避免把旧的连接带入新队列。 |
| `lab6_stride` | `0` | 新进程尚未被选中过，累计调度值从零开始。 |
| `lab6_priority` | `1` | 在用户尚未设置优先级时提供有效的默认权重，保证计算步长时分母非零。 |

这里有两个容易遗漏的细节。第一，`memset` 后 `run_link.next` 为 `NULL`，而 `libs/list.h` 中 `list_empty(list)` 判断的是 `list->next == list`。如果省略 `list_init()`，新进程第一次进入 `RR_enqueue()` 时就无法满足断言。第二，`lab6_set_priority()` 修改的是 `current`。创建子进程时调用它会改变父进程的权重，创建 idle 时 `current` 甚至可能为空，所以这里直接给新分配的 `proc` 赋值。

新 PCB 返回时仍处于 `PROC_UNINIT`。`do_fork()` 接下来分配内核栈、复制或共享地址空间、准备执行现场，然后分配 PID，通过 `hash_proc()` 和 `set_links()` 建立进程管理关系，最后调用 `wakeup_proc()`。如果在 `alloc_proc()` 中就把进程入队，调度器可能选到一个连内核栈都没有准备好的进程。若 `kmalloc()` 失败，函数直接返回 `NULL`，不会改变运行队列和进程计数。

**任务二　更新时钟中断处理**

在 RV64 上，`tf->cause` 的最高位用于标识中断。`trap_dispatch()` 已经区分了中断和异常，`interrupt_handler()` 再屏蔽最高位，识别具体的中断号。以下摘录保留了中断原因解析和 S 态时钟中断分支。

```c
const uintptr_t interrupt_bit = (uintptr_t)1 << 63;
uintptr_t cause = tf->cause & ~interrupt_bit;

if (cause == IRQ_S_TIMER)
{
    clock_set_next_event();
    ++ticks;
    if (current != NULL)
    {
        sched_class_proc_tick(current);
    }
    return;
}
```

`clock_set_next_event()` 读取当前计时器值，通过 `sbi_set_timer()` 设置下一次事件。`++ticks` 记录全局经过的节拍，供 `gettime_msec()` 等计时接口使用。两步都要放在 `current != NULL` 判断之前，否则没有当前进程时，下一次定时器事件也会被跳过。

| 中断到来时的情况 | 处理方式 | 后续行为 |
|------|------|------|
| 普通进程正在执行 | 调用 `sched_class_proc_tick(current)`，由当前调度类处理 `proc_tick` | 剩余时间片为正时减一，到零置 `need_resched = 1`。 |
| 当前为 `idleproc` | 同样传入统一接口，框架对 idle 单独置 `need_resched = 1` | 返回 `cpu_idle()` 后检查标志，有机会选中刚刚就绪的进程。 |
| `current == NULL` | 设置下一次时钟事件并累加 `ticks`，跳过节拍接口 | 避免解引用空指针，同时保持计时连续。 |
| 其他中断 | 保留原有的消息输出和未知中断诊断 | 不消耗进程的时间片，也不改变时钟计数。 |

Lab 5 的时钟分支每隔 `TICK_NUM`（100）个节拍直接设置一次 `need_resched`。Lab 6 的 `MAX_TIME_SLICE` 是 5，调度类需要收到每一个节拍。以一个刚拿到完整时间片、持续在用户态计算的进程为例，连续五次时钟中断使其剩余时间片依次变为 4、3、2、1、0。第五次中断设置调度请求，`trap()` 在准备返回用户态时检查该请求。即使最后仍选中原进程，这次请求也已经得到处理。

#### 最终提示词

以下是经过迭代优化后，最终成功实现该功能的提示词：

````markdown
# Lab 6 功能模块一　调度器框架准备

## 任务一　更新进程控制块初始化

[PROMPT]

**任务**　在 `lab6/lab6_new_final/kern/process/proc.c` 中更新 `alloc_proc()`，使每个新分配的进程控制块（PCB）在首次入队前具备 RR 和 Stride 调度所需的初始状态。

**操作要求**　必须直接修改项目中的实际文件。定位 `//lab6 function1-1 YOUR CODE update alloc_proc`，只在已有函数的分配成功分支中补充六个调度字段的初始化。保留前序实验的初始化、失败路径和函数签名。保留标记注释，提交时仅将本任务的 `YOUR CODE` 替换为本人学号，未提供学号时保留占位符。

**输出要求**　以工程源码和下述规格为准。完成修改后列出文件，简述六个字段的初值，以及为什么整块清零后仍需初始化链表节点。无需编译、运行或评分。

[RELY]

`kern/process/proc.h` 中 `struct proc_struct` 的相关成员如下。

```c
struct run_queue *rq;
list_entry_t run_link;
int time_slice;
skew_heap_entry_t lab6_run_pool;
uint32_t lab6_stride;
uint32_t lab6_priority;
```

- 现有 `alloc_proc()` 使用 `kmalloc(sizeof(*proc))` 分配 PCB。成功后先将整个对象清零，再设置 `state = PROC_UNINIT`、`pid = -1` 和 `pgdir = boot_pgdir_pa`。清零已使 `need_resched` 初始为 0。
- `libs/list.h` 的 `list_init(list_entry_t *elm)` 使节点自环。`libs/skew_heap.h` 的 `skew_heap_init(skew_heap_entry_t *a)` 将节点的父指针和左右子指针置空。PCB 内嵌的是斜堆节点，`struct run_queue` 中的同名字段才是堆根指针。
- `do_fork()` 在子进程准备完成后调用 `wakeup_proc()`。调度类在入队时为剩余时间片为 0 的进程分配时间片。同文件的 `lab6_set_priority()` 将输入的 0 归为 1，且只作用于 `current`。

[GUARANTEE]

仅更新以下已有接口，不新增辅助函数、全局变量或对外接口。

```c
static struct proc_struct *alloc_proc(void);
```

[SPECIFICATION]

### alloc_proc

**Pre-Condition**　内核堆可用，`boot_pgdir_pa` 已初始化。新分配的内存可能含有旧数据。创建 idle 进程时 `current` 可以为 `NULL`。

**Post-Condition**　成功时返回一个尚未登记、尚未入队的 PCB，原有字段保持前序实验约定的初值。失败时返回 `NULL`，全局进程和调度状态不变。

**Case 1　分配成功**　完成原有初始化后，新 PCB 满足下表中的全部条件。

| 字段 | 返回时的状态 |
| --- | --- |
| `rq` | 为 `NULL`，尚不属于任何运行队列。 |
| `run_link` | 用 `list_init` 初始化，`prev` 和 `next` 均指向该节点自身。 |
| `time_slice` | 为 0，等待首次入队时分配时间片。 |
| `lab6_run_pool` | 用 `skew_heap_init` 初始化，`parent`、`left`、`right` 均为 `NULL`。 |
| `lab6_stride` | 为 0，尚未累计调度步长。 |
| `lab6_priority` | 默认取 1，使尚未主动设置优先级的进程具有有效的非零权重。 |

**Case 2　分配失败**　沿用原返回路径，不解引用空指针，不初始化节点，不改变进程计数或队列。

**Requirements**　调度字段必须在整块清零之后、返回之前初始化。只操作新 PCB，不调用会修改 `current` 的优先级设置函数，不分配 PID、不唤醒进程、不执行入队或调度。不要改动 `proc_init()` 对 idle 的后续设置。

---

## 任务二　更新时钟中断处理

[PROMPT]

**任务**　在 `lab6/lab6_new_final/kern/trap/trap.c` 中更新 `interrupt_handler()` 的 `IRQ_S_TIMER` 分支，让每次 S 态时钟中断持续驱动计时，并在有当前进程时把本次节拍交给统一调度框架。

**操作要求**　必须直接修改项目中的实际文件。定位 `//lab6 function1-2 YOUR CODE update interrupt_handler`，只更新已有函数的这一个分支。保留中断原因解析、其他中断处理、异常处理和陷阱返回逻辑。保留标记注释，提交时仅将本任务的 `YOUR CODE` 替换为本人学号，未提供学号时保留占位符。

**输出要求**　以工程源码和下述规格为准。完成修改后列出文件，简述普通进程、idle 和无当前进程时各自的节拍处理，以及从设置 `need_resched` 到调用 `schedule()` 的时机。无需编译、运行或评分。

[RELY]

`libs/riscv.h`、`kern/driver/clock.h`、`kern/process/proc.h` 和 `kern/schedule/sched.h` 已提供下列定义和声明。

```c
#define IRQ_S_TIMER 5
extern volatile size_t ticks;
void clock_set_next_event(void);
extern struct proc_struct *idleproc, *initproc, *current;
void sched_class_proc_tick(struct proc_struct *proc);
```

- `trap_dispatch()` 已区分中断与异常。`interrupt_handler()` 从 `tf->cause` 中去掉中断标志位得到 `cause`，再识别 `IRQ_S_TIMER`。已有分支会设置下次事件并递增 `ticks`，旧逻辑每隔 `TICK_NUM`（100）个节拍直接设置一次 `need_resched`。
- `kern/schedule/sched.c` 中的 `sched_class_proc_tick()` 对普通进程调用当前调度类的 `proc_tick`，对 `idleproc` 直接设置 `need_resched`。该接口要求传入非空进程指针。
- 本文件的 `trap()` 在中断分派结束后恢复原来的 `current->tf`，若来自用户态，先处理退出请求，再检查 `need_resched` 并按需调用 `schedule()`。来自内核态的中断沿原路径返回。
- `print_ticks()` 在定义了 `DEBUG_GRADE` 时会触发 `panic`。旧实验的计数输出不能影响节拍传递或提前结束实验。

[GUARANTEE]

仅更新以下已有接口，不新增辅助函数、计数器或调度策略，不修改时钟驱动和调度器文件。

```c
void interrupt_handler(struct trapframe *tf);
```

[SPECIFICATION]

### interrupt_handler

**Pre-Condition**　`tf` 指向本次中断的有效保存现场。时钟中断到达时计时设施可用，`current` 可能为空。存在当前进程时，调度框架已初始化。

**Post-Condition**　每次 `IRQ_S_TIMER` 都先设置下一次时钟事件，再将全局 `ticks` 增加 1，两项操作各执行一次。随后根据 `current` 决定是否传递节拍，处理完毕后返回，不落入其他中断分支。

**Case 1　普通进程运行中**　`current != NULL` 且 `current != idleproc` 时，每个节拍均调用一次 `sched_class_proc_tick(current)`。由当前调度类消耗时间片，并在需要时设置 `need_resched`。即使计数未达到 100 的倍数，也必须传递本次节拍。

**Case 2　idle 运行中**　`current == idleproc` 且非空时，仍调用同一接口一次，由框架处理 idle 的重新调度请求。

**Case 3　尚无当前进程**　`current == NULL` 时仍完成时钟重设和计数。跳过节拍接口，不访问任何进程字段。

**Case 4　其他中断**　保留原有已知中断的消息输出和未知中断的诊断逻辑。不重设时钟、不递增 `ticks`、不向调度器传递节拍。

**Requirements**　复用已有的时钟重设与计数操作，移除旧的每 100 个节拍直接置位逻辑。时钟分支不得触发旧实验的停机或调试终止路径。不得直接改写时间片、`need_resched` 或 `tf->epc`，不得区分 RR 与 Stride 算法、操作运行队列或直接调用 `schedule()`。
````

#### 实现迭代过程

本模块的实现经历了 2 次迭代，过程如下：

---

##### 第一次迭代

**遇到的问题：**

- 补回前序实验的 `alloc_proc()` 后，原有初始化能满足 Lab 5 的进程管理要求，但整块清零无法建立 `run_link` 的自环，也无法提供非零的默认权重。
- 旧的时钟分支只在每 100 个节拍到来时设置一次调度请求。如果保留这个条件，调度类就收不到每次时钟中断，进程的 `time_slice` 也无法随着实际运行逐拍减少。

**问题解决策略：**

- 在任务一的 `[RELY]` 中补充 `list_init()` 和 `skew_heap_init()` 的实际语义，在 `[SPECIFICATION]` 中逐项列出六个字段的初值，明确新进程在返回时仍未入队。
- 在任务二的 `[SPECIFICATION]` 中把时钟重设和计数规定为每次必做的操作，只对调用 `sched_class_proc_tick()` 增加非空判断，删除旧的周期性置位和打印路径。这样也避免了 `DEBUG_GRADE` 下 `print_ticks()` 中的 `panic` 影响后续调度。

**最终结果：**

新进程在首次入队前具有确定的调度状态，普通进程和 idle 的时钟节拍都通过统一接口处理。两个函数保留了原有签名、分配失败路径以及其他中断的处理逻辑。

---

##### 第二次迭代

**遇到的问题：**

合并调度类实现时，我们检查了从 `wakeup_proc()` 到 `schedule()` 的调用关系。最初补回的 `schedule()` 仍沿用 Lab 5 的做法，从 `proc_list` 中查找下一个可运行进程。与此同时，Lab 6 的 `wakeup_proc()` 已经把进程加入运行队列。两条路径使用了不同的数据结构，可能出现某个进程已经开始运行，节点却仍留在就绪队列里的情况。这样还会绕过调度类的 `pick_next`，即使切换了调度类，选择顺序仍由旧代码决定。

**问题解决策略：**

把前序实验的适配和两个 Lab 6 指定函数的修改分开处理。适配 `kern/schedule/sched.c` 时明确规定，当前进程仍可运行才允许回队，下一进程一律由调度类选择，选中非空进程后必须将其出队。同步检查 `kern/process/proc.c` 中的 `cpu_idle()`，让它根据已有的 `need_resched` 请求调用 `schedule()`，避免在循环中反复主动置位。

**最终结果：**

创建、唤醒和重新调度都使用同一个运行队列。只有一个普通进程可运行时，允许它回队后再次被选中并出队，省去对自身的上下文切换。普通进程都在等待或已经退出时，框架选择 `idleproc`。

**关键改进点总结：**

1. 把“可运行”和“正在队列里等待”分开检查，分别依据 `state`、`current` 和 `rq` 判断。
2. 把“选择下一进程”和“从队列中移除它”写成两个独立步骤。只有 `proc_run()` 需要以 `next != current` 为前提。
3. 区分时钟中断的计时职责、调度类的时间片管理职责与 Trap 返回路径检查调度请求的职责。

---

### 练习：功能模块一任务三　理解调度器框架的实现

**负责人：** 2411153-李江楠

#### 1. 调度类结构体分析

`kern/schedule/sched.h` 中的 `struct sched_class` 包含一个名称字段 `name` 和五个函数指针。`name` 用于启动时输出当前调度类的名字，其余成员共同规定了框架可以向调度算法请求哪些操作。

| 函数指针 | 调用时机 | 接口职责 |
|------|------|------|
| `init(rq)` | `sched_init()` 选定调度类并设置最大时间片后 | 建立空运行队列，初始化该算法需要的容器和队列计数。 |
| `enqueue(rq, proc)` | 普通进程新建或被唤醒时，以及当前进程在调度时仍可运行时 | 把进程放入候选集合，维护时间片、所属队列和进程数。 |
| `dequeue(rq, proc)` | `schedule()` 得到非空的候选进程后 | 摘下对应节点，清除 `proc->rq` 并减少 `rq->proc_num`。 |
| `pick_next(rq)` | `schedule()` 完成当前进程的回队判断后 | 按当前策略选出下一进程，队列为空时返回 `NULL`。实际移除由 `dequeue` 完成。 |
| `proc_tick(rq, proc)` | 时钟中断到达，框架确认当前进程是普通进程后 | 消耗时间片，必要时设置 `need_resched`，把切换时机留给通用调度路径。 |

以 `sched_class->pick_next(rq)` 为例，`sched_class` 指向 `default_sched_class` 时会调用 `RR_pick_next`，指向 `stride_sched_class` 时会调用 `stride_pick_next`。调用者只需要处理返回的进程指针或 `NULL`。使用函数指针后，各个算法用相同签名提供一组操作，`wakeup_proc()`、`schedule()` 和时钟中断入口都可以保持原来的调用方式。若在这些位置分别判断算法类型，每增加一种策略都要同步修改多个调用点，很容易出现用一种算法入队、又用另一种算法选择的错误。

#### 2. 运行队列结构体分析

对照本组 `lab5_new_final/kern/schedule/sched.h` 与 Lab 6 的同名文件可以看到，Lab 5 没有独立定义 `struct run_queue`。原来的 `proc_list` 属于进程管理数据结构，Lab 6 在保留它的基础上增加了专门的运行队列。

| 比较项 | Lab 5 | Lab 6 |
|------|------|------|
| 调度时查找的对象 | 全局进程链表 `proc_list` | 当前调度类管理的 `struct run_queue` |
| 使用的进程节点 | `list_link` | RR 使用 `run_link`，Stride 使用 `lab6_run_pool` |
| 睡眠和僵尸进程 | 仍可能在全局链表中，选择时需要跳过 | 不进入就绪队列，保留原有进程管理关系 |
| 正在执行的普通进程 | 仍在全局进程链表中 | 从运行队列取出后执行，仍可运行时在下次调度中回队 |
| 选择依据 | 从当前位置向后扫描，寻找可运行进程 | 调度类按就绪顺序或累计调度值选择 |

Lab 6 的 `run_list` 是循环双向链表的表头，`lab6_run_pool` 是斜堆的根指针，`proc_num` 记录当前队列内等待调度的进程数，`max_time_slice` 规定最大时间片。这里要区分两个同名成员，`proc->lab6_run_pool` 是嵌在进程中的一个节点，`rq->lab6_run_pool` 则指向整个堆的根。

RR 需要频繁地在队尾插入并从队首取进程，双向链表可以在常数时间内完成这些操作。Stride 需要反复找出累计值最小的进程，斜堆将最小元素放在根部，取最小值只需访问堆根，插入和删除根的均摊时间复杂度为 `O(log n)`。若直接用无序链表，每次选最小值就要遍历所有候选进程。两种容器出现在同一结构中，允许不同调度类使用适合自己的组织方式。一个进程只需加入当前策略使用的容器。

#### 3. 调度器框架函数分析

**`sched_init()`**

Lab 5 的调度逻辑直接使用已建立的进程链表，没有独立的调度类初始化步骤。Lab 6 新增 `sched_init()`，负责初始化定时器链表、选择调度类、设置全局运行队列及最大时间片，再调用 `sched_class->init(rq)`。这使通用初始化代码只需准备公共状态，具体容器的初始化方式由调度类决定。

**`wakeup_proc()`**

Lab 5 将目标进程的状态改成 `PROC_RUNNABLE` 并清除 `wait_state`，后续遍历 `proc_list` 就能找到它。Lab 6 还需要把它交给调度类。函数先断言目标不是僵尸进程，在保存并关闭本地中断后检查原状态。只有从其他状态转为可运行且 `proc != current` 时才调用 `sched_class_enqueue(proc)`，包装函数还会过滤 `idleproc`。重复唤醒已经可运行的进程只会发出警告。这个函数不调用 `proc_run()`，所以进程被唤醒后还要等待下一次调度。

**`schedule()`**

Lab 6 用下面的调用顺序替换了 Lab 5 对全局进程链表的扫描。

```c
current->need_resched = 0;
if (current->state == PROC_RUNNABLE)
{
    sched_class_enqueue(current);
}

struct proc_struct *next = sched_class_pick_next();
if (next != NULL)
{
    sched_class_dequeue(next);
}
else
{
    next = idleproc;
}

next->runs++;
if (next != current)
{
    proc_run(next);
}
```

函数在进入上述代码前用 `local_intr_save()` 保存并关闭本地中断，在执行到函数末尾时用 `local_intr_restore()` 恢复原状态，避免单核上更新队列的过程被本地中断打断。当前进程如果因等待子进程而睡眠，或者已经成为僵尸，就不能重新入队。若没有普通进程可以运行，直接选择 idle，因而不能对 idle 执行出队操作。

一个容易检验这段代码的例子是系统只有普通进程 A 在运行。A 时间片用完后仍为 `PROC_RUNNABLE`，调度器先把 A 放回空队列，随后又选中 A，并把 A 从队列取出。此时 `A->runs` 增加一次，但 `next == current`，无需执行 `proc_run()`。如果把 `dequeue` 放进 `next != current` 分支，A 就会留在队列中，下一次回队可能触发重复入队断言。这个例子也说明 `runs` 记录获选次数，不能直接当作上下文切换次数。

#### 4. 调度类初始化流程

从进入内核到第一次选择普通进程，相关代码依次经过 `kern/init/entry.S`、`kern/init/init.c`、`kern/schedule/sched.c` 和 `kern/process/proc.c`。

1. **进入内核。** `kern_entry` 保存启动参数，设置 Sv39 启动页表，刷新 TLB 并准备启动栈，随后跳转到 `kern_init()`。
2. **初始化基础设施。** `kern_init()` 清空 BSS，初始化控制台和设备树，依次调用 `pmm_init()`、`pic_init()`、`idt_init()` 和 `vmm_init()`，准备物理内存、中断处理入口和虚拟内存管理。
3. **选择调度类。** `sched_init()` 首先执行 `list_init(&timer_list)`。本组当前版本定义了 `LAB6_USE_RR`，因此将 `sched_class` 指向 `default_sched_class`。该对象在 `default_sched.c` 中定义，在 `default_sched.h` 中通过 `extern` 声明，五个函数指针已经分别指向 RR 的对应实现。
4. **初始化运行队列。** `rq = &__rq` 让全局指针指向静态运行队列，`rq->max_time_slice = MAX_TIME_SLICE` 将最大时间片设为 5 个节拍。随后调用 `sched_class->init(rq)`，当前配置下实际执行 `RR_init(rq)`。初始化结束后，内核通过 `sched_class->name` 输出选用的调度类名称。
5. **创建首批进程。** `proc_init()` 建立进程链表和 PID 哈希表，创建 PID 为 0 的 `idleproc`，将其设为 `current` 并置 `need_resched = 1`。随后通过 `kernel_thread() → do_fork() → wakeup_proc()` 创建并唤醒 PID 为 1 的 `initproc`。此时就已经需要使用 `enqueue`，因此 `sched_init()` 必须在 `proc_init()` 之前完成。
6. **开始调度。** `clock_init()` 设置首次时钟事件，`intr_enable()` 开中断，内核进入 `cpu_idle()`。由于 idle 的初始调度请求已经置位，第一次循环就可以调用 `schedule()` 并选择 init，无需等待 idle 用完一个普通时间片。

`default_sched_class` 能与框架建立关联，关键在于两次赋值。定义调度类对象时，将具体函数地址填入结构体。内核启动时，再让全局指针 `sched_class` 指向这个对象。此后所有包装函数都通过同一个对象调用策略接口。

#### 5. 进程调度流程与 `need_resched` 的作用

下面以一次 S 态时钟中断为起点，画出从节拍处理到选择下一进程的过程。图中的 `enqueue`、`pick_next`、`dequeue` 和 `proc_tick` 都通过调度框架调用当前调度类。`init` 在启动阶段执行一次。

```mermaid
flowchart TD
    A["S 态时钟中断 IRQ_S_TIMER"] --> B["__alltraps 保存现场，进入 trap"]
    B --> C["trap_dispatch 调用 interrupt_handler"]
    C --> D["clock_set_next_event，ticks 加一"]
    D --> E{"current 是否为空？"}
    E -->|是| F["结束分派，恢复中断现场"]
    E -->|否| G["sched_class_proc_tick(current)"]
    G --> H{"当前是否为 idle？"}
    H -->|是| I["置 need_resched 为 1"]
    H -->|否| J["调用调度类的 proc_tick，消耗时间片"]
    J --> K{"时间片是否为零？"}
    K -->|是| I
    K -->|否| L["保留已有调度标志"]
    L --> M["trap 恢复原来的 current->tf"]
    I --> M
    M --> N{"中断前是否在用户态？"}
    N -->|否| O["返回被中断的内核代码"]
    O -->|idle 在循环中检查到调度请求| S
    N -->|是| P{"有 PF_EXITING 标志？"}
    P -->|是| Q["do_exit 处理退出并置为僵尸"]
    Q --> S
    P -->|否| R{"need_resched 是否置位？"}
    R -->|否| T["__trapret 恢复现场，sret 返回用户态"]
    R -->|是| S["schedule 保存并关闭本地中断，清除调度请求"]
    U["do_wait 需要等待，置为睡眠"] --> S
    S --> V{"当前进程可运行且非 idle？"}
    V -->|是| W["enqueue 将当前进程放回队列"]
    V -->|否| X["pick_next 选择下一进程"]
    W --> X
    X --> Y{"返回的 next 是否为空？"}
    Y -->|是| Z["next 取 idleproc"]
    Y -->|否| AA["dequeue 将 next 从队列移除"]
    Z --> AB["next 的 runs 加一"]
    AA --> AB
    AB --> AC{"next 与 current 相同？"}
    AC -->|是| AD["恢复本地中断状态，继续当前执行流"]
    AC -->|否| AE["proc_run 更新 current、页表并刷新 TLB"]
    AE --> AF["switch_to 保存原进程上下文，恢复目标上下文"]
    AF --> AG["目标进程从上次暂停处继续，或首次经 forkret 启动"]
```

**调度请求何时产生。** `need_resched` 是进程控制块中的重新调度请求标志。普通进程的时间片耗尽时由 `proc_tick` 设置，idle 收到时钟节拍时由框架设置。用户进程也能通过 `yield()` 主动请求调度，内核中的 `do_yield()` 只置位并返回。`do_wait()` 在确实需要等待子进程时将当前进程设为 `PROC_SLEEPING`，`do_exit()` 将当前进程设为 `PROC_ZOMBIE`，这两条路径会直接调用 `schedule()`。

**调度请求何时处理。** `trap()` 在分派前保存旧的 `current->tf`，通过保存的 `sstatus.SPP` 判断陷入前的特权级。分派结束后先恢复旧的 `current->tf`。若将要返回用户态，则先检查 `PF_EXITING`，再检查 `need_resched`。若中断打断的是内核代码，当前实现会继续原先的内核执行流，普通内核代码不会在这里被强行切走。idle 则会在自己的循环中检查调度请求。`schedule()` 入口清除已经受理的请求，避免同一个标志反复触发调度。

**选中进程后怎样恢复运行。** 若 A 切到 B，`proc_run(B)` 先更新 `current`，用 `lsatp(B->pgdir)` 切换页表并刷新 TLB。`switch_to` 保存 A 的 `ra`、`sp` 和 `s0` 至 `s11`，再恢复 B 的对应寄存器。此时 CPU 使用 B 的内核栈继续执行。A 将来再次被选中时，才会从自己的 `switch_to` 返回，继续完成中断状态恢复等操作。若 A 原本从用户态陷入，最终还要由 `__trapret` 恢复 Trap 帧，执行 `sret` 回到用户态。

**用户进程结束后怎样回到 idle。** 子进程退出时可能先唤醒等待它的父进程，调度器仍然会优先选择队列中的普通进程。等 `init_main()` 完成子进程回收和资源检查后，它把自己设为 `PROC_SLEEPING` 并调用 `schedule()`。如果此时运行队列为空，`pick_next` 返回 `NULL`，框架才选择 idle。由此可见，是否回到 idle 取决于当时还有没有就绪进程。

#### 6. 调度算法切换机制

**在已有的 RR 和 Stride 之间切换。** 本组在 `kern/schedule/sched.c` 中使用以下条件编译逻辑选择调度类。

```c
#ifdef LAB6_USE_RR
    sched_class = &default_sched_class;
#else
    sched_class = &stride_sched_class;
#endif
```

文件开头保留 `#define LAB6_USE_RR` 时，重新编译后使用 RR。注释掉这行定义并重新编译后使用 Stride。由于 `#ifdef` 检查宏是否存在，把值写成 `0` 仍会选择 RR。启动时可根据 `sched class:` 后的名称 `RR_scheduler` 或 `stride_scheduler` 判断实际使用的策略。这个选择发生在编译和启动阶段，当前实现没有在进程运行中迁移队列的逻辑。

**增加一种新的调度算法。**

1. 在 `kern/schedule/` 下提供新的策略实现，按 `sched.h` 中的函数签名实现 `init`、`enqueue`、`dequeue`、`pick_next` 和 `proc_tick`，并把函数地址填入一个新的 `struct sched_class` 对象。
2. 在 `default_sched.h` 或对应的策略头文件中用 `extern` 声明该对象，保证实现文件参与内核构建。若算法确实需要额外状态，再扩充 `struct proc_struct` 或 `struct run_queue`，分别在 `alloc_proc()` 或策略的 `init` 中初始化。
3. 在 `sched_init()` 中选择新对象，继续使用统一的 `sched_class->init(rq)` 初始化队列。约定空队列返回 `NULL`，`pick_next` 与 `dequeue` 分离，入队和出队同步维护 `proc->rq` 与 `rq->proc_num`。
4. 检查空队列、唯一进程再次获选、进程睡眠后被唤醒和时间片耗尽等情形。只要这些接口约定保持一致，计时、唤醒、选择之后的进程切换和 Trap 返回代码就可以继续复用。

---

### 功能模块二：Round Robin 调度算法

**负责人：** 2413115-刘卓明

#### 模块功能描述

**需要实现/修改的函数：**

```c
static void RR_init(struct run_queue *rq);
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *RR_pick_next(struct run_queue *rq);
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

**功能说明：**

本模块在 `kern/schedule/default_sched.c` 中实现时间片轮转调度。可运行进程按入队顺序获得 CPU，当前进程用完时间片后，若仍处于可运行状态，则在重新调度时回到队尾，等待下一轮执行。

- `RR_init()` 初始化运行队列的链表头 `run_list`，将队列进程数 `proc_num` 置为 `0`，并将最大时间片设为 `MAX_TIME_SLICE`。
- `RR_enqueue()` 将进程的 `run_link` 插入队尾，设置进程所属队列 `proc->rq`，并将 `proc_num` 加一。剩余时间片大于 `0` 且未超过上限时保留原值，其余情况按 `max_time_slice` 重新分配。
- `RR_dequeue()` 从运行队列中摘除指定进程，并将 `run_link` 恢复为可再次入队的状态。随后清空 `proc->rq`，将 `proc_num` 减一。
- `RR_pick_next()` 在队列非空时通过队首节点取得并返回对应的进程控制块，由调度框架随后将该进程出队。队列为空时返回 `NULL`。
- `RR_proc_tick()` 在每次时钟节拍到来时消耗当前进程的剩余时间片。时间片耗尽时，将 `need_resched` 置为 `1`，由调度框架在调度点重新选取进程。

这五项操作通过 `default_sched_class` 接入统一调度框架。`sched_init()` 选择 RR 后，进程唤醒、调度和时钟节拍处理都可以通过对应的回调执行。

#### 最终提示词

本模块采用的最终版提示词如下。

````markdown
[PROMPT]

**任务**  
在 `kern/schedule/default_sched.c` 的 `//lab6 function2 YOUR CODE` 标记下实现时间片轮转调度模块，通过 `default_sched_class` 接入现有调度框架。可运行进程按入队顺序获得时间片，用完时间片后仍可运行的进程在重新调度时回到队尾。

- `RR_init` 负责建立空运行队列，并将队列进程数初始化为零。
- `RR_enqueue` 负责将可运行进程加入队尾，维护进程的队列归属和队列进程数。剩余时间片无效时，按队列的最大时间片重新分配。
- `RR_dequeue` 负责从运行队列移除指定进程，并同步更新进程的队列归属和队列进程数。
- `RR_pick_next` 负责返回返回下一个可运行进程。运行队列为空时返回 `NULL`。
- `RR_proc_tick` 负责消耗当前进程的剩余时间片，并在时间片耗尽时设置重新调度标记。

**操作要求**  
必须在项目中修改实际文件，而不是仅展示代码。仅在 `//lab6 function2 YOUR CODE` 标记下补全。保留已有函数和测试代码。

**输出要求**  
直接在标记位置写入完整实现，保留文件中现有代码与测试函数。使用下列 [RELY]、[GUARANTEE] 和 [SPECIFICATION] 中的信息，以工程真实代码为准。实现应能通过 `tools/test_lab6.c` 中的 `test_lab6_rr_scheduler()` 检查。

[RELY]

**时间片上限、调度类与运行队列**（`kern/schedule/sched.h`）

```c
#define MAX_TIME_SLICE 5
struct sched_class
{
    const char *name;
    void (*init)(struct run_queue *rq);
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
};
struct run_queue
{
    list_entry_t run_list;  // 链表头指针
    unsigned int proc_num;  // 当前运行队列中的线程数
    int max_time_slice;     // 最大的时间片大小
    ...
};
```

**进程控制块**（`kern/process/proc.h`）

```c
#define PROC_NAME_LEN 15

struct proc_struct
{
    enum proc_state state;                  // Process state
    int pid;                                // Process ID
    int runs;                               // the running times of Proces
    uintptr_t kstack;                       // Process kernel stack
    volatile bool need_resched;             // bool value: need to be rescheduled to release CPU?
    struct proc_struct *parent;             // the parent process
    struct mm_struct *mm;                   // Process's memory management field
    struct context context;                 // Switch here to run process
    struct trapframe *tf;                   // Trap frame for current interrupt
    uintptr_t pgdir;                        // the base addr of Page Directroy Table(PDT)
    uint32_t flags;                         // Process flag
    char name[PROC_NAME_LEN + 1];           // Process name
    list_entry_t list_link;                 // Process link list
    list_entry_t hash_link;                 // Process hash list
    int exit_code;                          // exit code (be sent to parent proc)
    uint32_t wait_state;                    // waiting state
    struct proc_struct *cptr, *yptr, *optr; // relations between processes
    struct run_queue *rq;                   // running queue contains Process
    list_entry_t run_link;                  // the entry linked in run queue
    int time_slice;                         // time slice for occupying the CPU
};
```

**链表与进程转换接口**（`libs/list.h`、`kern/process/proc.h`）

```c
static inline void list_init(list_entry_t *elm) __attribute__((always_inline));
static inline void list_add_before(list_entry_t *listelm, list_entry_t *elm) __attribute__((always_inline));
static inline void list_del_init(list_entry_t *listelm) __attribute__((always_inline));
static inline bool list_empty(list_entry_t *list) __attribute__((always_inline));
static inline list_entry_t *list_next(list_entry_t *listelm) __attribute__((always_inline));

#define le2proc(le, member) \
    to_struct((le), struct proc_struct, member)
```

[GUARANTEE]

必须实现的接口与 `kern/schedule/sched.h` 一致。

```c
static void RR_init(struct run_queue *rq);
static void RR_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void RR_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *RR_pick_next(struct run_queue *rq);
static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc);

struct sched_class default_sched_class;
```

[SPECIFICATION]

## `RR_init`

**Pre-Condition**  
`rq` 指向待初始化的运行队列。

**Post-Condition**  
运行队列为空，`proc_num` 为零。最大的时间片大小设为 `MAX_TIME_SLICE`。

## `RR_enqueue`

**Pre-Condition**  
`rq` 已初始化。`proc` 由框架交给 RR 入队，`run_link` 处于未挂接状态，`proc->rq` 为空。

**Post-Condition**  
`proc` 的 `run_link` 位于队尾，`proc->rq` 指向 `rq`，`proc_num` 加一。原有进程的顺序保持不变。

- **Case 1（剩余时间片有效）** 剩余时间片大于零且未超过队列上限时，保留原值。
- **Case 2（剩余时间片无效）** 剩余时间片小于等于零或超过队列上限时，设为队列的最大时间片。

**Requirements**  
进程的节点已挂接或仍有队列归属时，在更新队列前触发断言。

## `RR_dequeue`

**Pre-Condition**  
`proc` 的节点位于 `rq` 的链表中，`proc->rq` 指向 `rq`，`proc_num` 大于零。

**Post-Condition**  
`proc` 离开运行队列，`run_link` 恢复为可再次入队的状态，`proc->rq` 置空，`proc_num` 减一。其余进程保持原有顺序。

## `RR_pick_next`

**Pre-Condition**  
运行队列已初始化。

**Post-Condition**  
链表顺序、进程归属和队列计数保持原样。

- **Case 1（队列为空）** 返回 `NULL`。
- **Case 2（队列非空）** 返回队首进程，随后出队。

## `RR_proc_tick`

**Pre-Condition**  
`proc` 指向有效的进程控制块，剩余时间片为非负值。正常调度路径传入当前运行的非空闲进程。

**Post-Condition**  
剩余时间片最多减一，且保持非负。处理后时间片为零时，将 `need_resched` 设为 `1`，由框架处理后续调度。队列顺序、成员关系和进程数保持原样。

- **Case 1（剩余时间片为正）** 递减一次。递减后仍为正时，保留原有调度标记。
- **Case 2（剩余时间片为零）** 时间片保持为零，设置重新调度标记。
````

#### 实现迭代过程

两轮都按 `[PROMPT]`、`[RELY]`、`[GUARANTEE]` 和 `[SPECIFICATION]` 编写了完整提示词。第二轮根据首版的测试复现结果修订入队约束。

##### 第一次迭代

**遇到的问题：**

首版提示词列出了五个回调、相关结构体和各接口的行为，其中将 `RR_enqueue()` 的参数 `proc` 描述为「可运行进程」。上下文遗漏了评分用例直接调用 `enqueue()` 的情形。如果将这句描述实现为对 `PROC_RUNNABLE` 的断言，评分用例传入的模拟进程就无法入队。

**问题解决策略：**

对照 `wakeup_proc()` 和 `test_lab6_rr_scheduler()` 核对入队参数。正常唤醒时，框架先将进程设为 `PROC_RUNNABLE` 再调用入队接口。评分用例清零模拟 PCB 并初始化 `run_link` 后直接入队，`state` 此时仍为 `PROC_UNINIT`。为验证这一差异，在独立构建副本的 `RR_enqueue()` 中加入 `assert(proc->state == PROC_RUNNABLE)`，再启动带评分用例的内核。

**最终结果：**

QEMU 执行 RR 入队测试时输出 `assertion failed: proc->state == PROC_RUNNABLE`。复现结果表明，首版需要明确区分框架管理的进程状态和 RR 回调使用的队列成员条件。

##### 第二次迭代

**遇到的问题：**

首版的入队前置条件容易让实现额外检查进程状态。正常唤醒和评分用例应共用同一个入队回调，提示词需要写清两者共同满足的队列条件。

**问题解决策略：**

在 `[SPECIFICATION]` 中把 `RR_enqueue()` 的前置条件改为「`proc` 由框架交给 RR 入队」，并明确检查 `run_link` 处于未挂接状态、`proc->rq` 为空。结合出队规格，核对入队时更新队列归属和人数，出队时通过 `list_del_init()` 恢复节点的初始状态，供进程再次入队。

**最终结果：**

最终实现使用 `assert(list_empty(&proc->run_link) && proc->rq == NULL)` 检查入队条件，两种调用路径都能使用该回调。`make grade` 的 RR 检查通过，实验总分为 `60/60`。

**关键改进点总结：**

1. 核对正常唤醒与评分用例的调用方式，从两者的共同条件确定入队接口的前置条件。
2. 明确框架负责进程状态，RR 入队接口负责队列成员检查。
3. 用 `run_link`、`rq` 和 `proc_num` 的具体变化描述入队与出队，便于对照源码逐项核对。

##### 本模块练习问题

**Lab 5 和 Lab 6 的 `schedule()` 有什么区别**

Lab 5 从当前进程在 `proc_list` 中的位置向后扫描，按进程状态选取下一进程。Lab 6 先把仍可运行的当前进程重新入队，再经调度类的 `pick_next()` 和 `dequeue()` 选取并移出下一进程。这样，RR 可以按队首顺序轮转，Stride 也能按累计值选取。如果保留 Lab 6 的唤醒入队逻辑却沿用 Lab 5 的扫描，选中的进程会绕过出队操作，随后重新入队时可能因 `run_link` 仍挂在队列上而触发断言。

**RR 的优缺点和时间片大小的影响**

RR 按队列顺序给可运行进程分配时间片。持续就绪的进程都有机会运行，且循环链表的队尾插入和队首选取开销较低。进程数增加时，一轮等待时间也会增长。时间片过长时，队尾进程等待更久，交互响应变慢。时间片过短时，进程轮转更快，上下文切换和缓存、TLB 相关开销也会增加。本实验的最大时间片是 `5` 个 tick。

**如何扩展为支持优先级或多核的 RR**

支持优先级时，可在提示词中增加每个优先级独立的 FIFO 队列。调度时从最高的非空优先级队列取队首，同优先级进程用完时间片后回到本级队尾。若要限制低优先级进程的等待时间，还可以规定等待过久时提升其优先级。

当前实现使用一个全局运行队列和 `current`，本地关中断只保护当前 CPU。扩展到多核时，提示词应明确每核的 `current` 和 `idleproc`，规定共享队列的锁保护范围，使选取和出队成为一次受保护的操作。采用每核运行队列时，还需规定进程迁移、跨核唤醒和负载均衡方式。

---

### 4.3 功能模块三：Stride 调度

**负责人：** 2411248-沈东阳

#### 模块功能描述

**需要实现/修改的函数：**

```c
#define BIG_STRIDE 0x7fffffff

static int proc_stride_comp_f(void *a, void *b);

static void stride_init(struct run_queue *rq);

static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc);

static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc);

static struct proc_struct *stride_pick_next(struct run_queue *rq);

static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc);

extern struct sched_class stride_sched_class;
```

**功能说明：**

Stride 调度器的实现位于 `kern/schedule/default_sched_stride.c`。`proc_stride_comp_f` 是斜堆使用的比较器，它接收的参数是 `lab6_run_pool` 节点的地址，不能直接当作 `proc_struct *` 使用，而是要通过 `le2proc(node, lab6_run_pool)` 还原出所属进程。比较器根据 `lab6_stride` 的大小决定堆顶顺序；为了处理 `uint32_t` 回绕，它把两个虚拟时间相减，并把差值按 `int32_t` 解释，再返回 `-1`、`0` 或 `1`。

`stride_init` 初始化运行队列中的 `run_list`，把斜堆根 `lab6_run_pool` 置空并清零 `proc_num`。`stride_enqueue` 检查进程没有重复入队，必要时把优先级 0 规范为 1，把 `time_slice` 重置为 `rq->max_time_slice`，调用 `skew_heap_insert` 插入节点，再设置 `proc->rq = rq` 并增加 `proc_num`。`stride_dequeue` 断言进程确实属于该队列，调用 `skew_heap_remove` 删除节点，清空 `proc->rq` 并减少 `proc_num`。入队时不会清零 `lab6_stride`，这样进程保留之前累计的虚拟时间，长期公平性不会被一次入队破坏。

`stride_pick_next` 检查斜堆是否为空；为空时返回 `NULL`，由公共调度框架切换到 `idleproc`。非空时取出堆顶节点，通过 `le2proc` 得到进程指针，处理优先级 0 的保护后执行 `p->lab6_stride += BIG_STRIDE / p->lab6_priority`，然后返回该进程。这里有一个关键约定：`pick_next` 只选择并更新虚拟时间，不从堆中删除节点；真正删除由 `schedule()` 在得到返回值后调用 `stride_dequeue(next)` 完成。这样可以避免重复删除，也让 `schedule()` 对所有调度类共用同一套主流程。

`stride_proc_tick` 只在每个 tick 递减 `time_slice`；减到 0 时设置 `need_resched = 1`，不直接调用 `schedule()`。最后，`stride_sched_class` 把 `name`、`init`、`enqueue`、`dequeue`、`pick_next` 和 `proc_tick` 注册为 `"stride_scheduler"`，使公共调度框架可以通过函数指针调用 Stride 策略。

#### 最终提示词

本模块使用的最终提示词如下：

````markdown
[PROMPT]

**任务**：在 `lab6_new_final/kern/schedule/default_sched_stride.c` 中实现 Lab6 功能模块三——Stride 调度器。补全 `proc_stride_comp_f`、`stride_init`、`stride_enqueue`、`stride_dequeue`、`stride_pick_next`、`stride_proc_tick`，并正确注册 `stride_sched_class`。保留 `//lab6 function3 2411248` 标记，直接写入可编译的实际代码，不要只给伪代码。

**操作要求**：只允许修改 `kern/schedule/default_sched_stride.c`。不要修改 `kern/schedule/sched.c`、`default_sched.c`、进程管理、中断处理、系统调用、测试文件或 `Makefile`，也不要实现 RR 或其他模块。保留文件原有注释、函数名和接口。当前 `sched.c` 中 `//#define LAB6_USE_RR` 处于注释状态，即选择 Stride 调度器；不要替用户切换该开关，RR 测试由框架原有开关完成。不要在本模块中调用 `schedule()`，不要重复删除堆中节点，也不要修改公共调度流程。

**输出要求**：修改后的文件应能通过编译；说明各函数的职责、`le2proc` 的堆节点指针转换、空队列、`priority == 0`、32 位虚拟时间回绕和入队/出队不变式。Stride 模式下运行 `make grade` 应出现 `[Test Stride Scheduler] PASS` 和 `Total Score: 60/60`，`priority` 演示应输出 `init check memory pass.`；不要为了通过测试修改测试文件或放宽断言。

[RELY]

- 相关类型与字段：`struct proc_struct` 中的 `lab6_run_pool` 是内嵌的斜堆节点，`lab6_stride` 是 `uint32_t` 虚拟时间 pass，`lab6_priority` 是 `uint32_t` 权重；还有 `time_slice`、`need_resched` 和 `rq`。`struct run_queue` 包含 `run_list`、`proc_num`、`max_time_slice` 和斜堆根 `lab6_run_pool`。
- 斜堆接口：`skew_heap_init` 初始化节点；`skew_heap_insert(rq->lab6_run_pool, &proc->lab6_run_pool, proc_stride_comp_f)` 插入节点并返回新堆顶；`skew_heap_remove(rq->lab6_run_pool, &proc->lab6_run_pool, proc_stride_comp_f)` 删除节点并返回新堆顶。比较函数的参数是节点的地址，不是 `proc_struct` 的地址，必须用 `le2proc(node, lab6_run_pool)` 还原进程指针。
- 公共调度框架：`sched_init()` 设置 `rq->max_time_slice = MAX_TIME_SLICE` 后调用当前调度类的 `init`；`schedule()` 在关中断下会先把仍可运行的当前进程入队，再调用 `pick_next`，随后对选中的进程调用 `dequeue`，队列为空时改选 `idleproc`。因此 `pick_next` 只选择和更新 pass，不能从堆中删除；`dequeue` 才负责删除。
- 时钟中断路径：每个 tick 调用 `sched_class_proc_tick(current)`；框架对 `idleproc` 特殊处理，只有普通进程才进入 `stride_proc_tick`。`proc_tick` 只递减 `time_slice` 并在减到 0 时设置 `need_resched`，实际的 `schedule()` 在安全点执行。
- 进程入队/唤醒路径：`wakeup_proc` 将非运行态进程设为 `PROC_RUNNABLE`，对非当前进程调用 `sched_class_enqueue`；`proc->rq` 和 `proc_num` 用来维护“进程是否在队列中”以及队列大小。`idleproc` 不进入调度类的就绪队列。
- Stride 语义：基准值 `BIG_STRIDE` 为 `0x7fffffff`；被选中时执行 `p->lab6_stride += BIG_STRIDE / p->lab6_priority`。优先级越大，步长越小，虚拟时间增长越慢，长期获得的 CPU 时间比例越接近其优先级比例。初始 pass 为 0 时比较结果为相等，短期可能受堆合并顺序影响；这属于允许的初始平局。
- 单核约束：当前只有一个全局 `rq`，模块不自行开关中断，依赖公共调度路径的中断保护；不要假设有锁或多核并发保护。

[GUARANTEE]

```c
#define BIG_STRIDE 0x7fffffff

static int proc_stride_comp_f(void *a, void *b);

static void stride_init(struct run_queue *rq);

static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc);

static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc);

static struct proc_struct *stride_pick_next(struct run_queue *rq);

static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc);

extern struct sched_class stride_sched_class;
```

[SPECIFICATION]

## proc_stride_comp_f

**Pre-Condition**　`a`、`b` 分别指向两个有效的 `lab6_run_pool` 斜堆节点，能够通过 `le2proc` 还原出各自的 `proc_struct`。

**Post-Condition**　不修改进程或节点状态。按虚拟时间比较两个进程：`p->lab6_stride` 更小时返回 `-1`，相等返回 `0`，更大返回 `1`。为了在 `uint32_t` 回绕时比较相对顺序，先把两者相减并按 `int32_t` 解释差值；只有差值不超过约半个 32 位范围时才能可靠判断。不得直接用无符号数大小比较。

## stride_init

**Pre-Condition**　`rq` 是有效的运行队列，`max_time_slice` 已由 `sched_init` 设置。

**Post-Condition**　初始化 `rq->run_list`，令 `rq->lab6_run_pool = NULL`，令 `rq->proc_num = 0`。不修改任何进程的 `lab6_stride` 或优先级。

## stride_enqueue

**Pre-Condition**　`proc` 处于可运行状态，且当前不在任何运行队列中；此时 `proc->rq == NULL`，`rq` 有效。

**Post-Condition**　断言 `proc` 未重复入队；若 `lab6_priority == 0`，在本函数中按 `1` 处理，避免后续除零。将 `proc->time_slice` 重置为 `rq->max_time_slice`，通过 `skew_heap_insert` 把嵌入式节点插入斜堆；设置 `proc->rq = rq` 并增加 `rq->proc_num`。不直接修改 `lab6_stride`，入队失败前不改变其他进程状态。

## stride_dequeue

**Pre-Condition**　`rq` 有效，`proc->rq == rq`，且 `rq->proc_num > 0`。

**Post-Condition**　断言进程确实属于该队列；通过 `skew_heap_remove` 删除对应节点，重新得到堆顶；把 `proc->rq` 置为 `NULL`，并将 `rq->proc_num` 减一。不修改 `lab6_stride`，不产生悬空节点或重复删除。

## stride_pick_next

**Pre-Condition**　`rq` 有效，斜堆中每个节点都对应一个已在队列中的进程。

**Post-Condition**　斜堆为空时返回 `NULL`；否则取堆顶节点并用 `le2proc` 还原进程指针。若选中的进程 `lab6_priority == 0`，按 `1` 处理，然后执行 `p->lab6_stride += BIG_STRIDE / p->lab6_priority`。返回选中的进程指针，但不从堆中删除它，也不修改 `proc->rq` 或 `proc_num`；删除交由公共 `schedule()` 随后调用 `stride_dequeue` 完成。空队列返回 `NULL` 时由公共框架切换到 `idleproc`。

## stride_proc_tick

**Pre-Condition**　`rq` 有效，`proc` 是当前正在运行且需要计时的普通进程；`idleproc` 由框架排除。

**Post-Condition**　若 `proc->time_slice > 0` 则递减一；若递减后为 0，则设置 `proc->need_resched = 1`。本函数不直接调用 `schedule()`，不切换进程，也不改变 `lab6_stride`、`proc->rq` 或 `proc_num`。真正的调度在随后安全调度点发生。

## stride_sched_class

**Pre-Condition**　所有上述函数已经实现，接口签名与 `struct sched_class` 一致。

**Post-Condition**　注册 `stride_sched_class`，其中 `name` 为 `"stride_scheduler"`，`init`、`enqueue`、`dequeue`、`pick_next`、`proc_tick` 分别指向对应函数。不得改变公共框架选择调度类的逻辑；Stride 模式下该对象由 `sched_init()` 选择。

## 测试与验证约束

- `make grade` 应覆盖 `[Test RR Scheduler] PASS`、`[Test Stride Scheduler] PASS`、`priority` 用户程序及启动内存检查；当前 Stride 配置要求 `[Test Stride Scheduler] PASS` 且 `Total Score: 60/60`。
- `priority` 程序创建优先级为 1 到 5 的五个子进程并统计运行量；Stride 的长期 CPU 时间比例应近似 1:2:3:4:5，短期结果允许因初始平局、整数除法和调度抖动而波动。测试结束应出现 `all user-mode processes have quit.` 与 `init check memory pass.`。
- 不得通过修改测试、放宽断言、跳过 `dequeue` 或停止时钟中断等办法规避边界问题；完成后只提交 `default_sched_stride.c` 的真实实现。
````

#### 实现迭代过程

##### 第一次迭代

**问题解决策略：** 本次模块一次完成 Stride 调度器的实现。在独立的 Stride 调度类文件中补齐核心数据结构操作：比较器通过 `le2proc` 取得 `proc_struct`，再用 `int32_t` 的有符号差值比较 `lab6_stride`，以处理 32 位虚拟时间的回绕；初始化函数只清空斜堆和计数；入队和出队分别用 `skew_heap_insert`、`skew_heap_remove` 维护堆顶，并同步 `proc->rq` 与 `rq->proc_num`。选择函数从堆顶取虚拟时间最小的进程，按 `BIG_STRIDE / priority` 增加它的虚拟时间，但不删除堆节点；时间片 tick 函数只负责递减时间片并设置 `need_resched`。最后把六个函数登记到 `stride_sched_class`。实现时同时处理了空队列、优先级 0、重复入队和重复出队等边界情况。

本次实现的核心代码体现为：

```c
static int
proc_stride_comp_f(void *a, void *b)
{
    struct proc_struct *p = le2proc(a, lab6_run_pool);
    struct proc_struct *q = le2proc(b, lab6_run_pool);
    int32_t c = p->lab6_stride - q->lab6_stride;
    if (c > 0)
        return 1;
    else if (c == 0)
        return 0;
    else
        return -1;
}

static struct proc_struct *
stride_pick_next(struct run_queue *rq)
{
    if (rq->lab6_run_pool == NULL)
        return NULL;
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
    if (p->lab6_priority == 0)
        p->lab6_priority = 1;
    p->lab6_stride += BIG_STRIDE / p->lab6_priority;
    return p;
}
```

**最终结果：** Stride 模式编译后，单元测试输出 `[Test Stride Scheduler] PASS`；调度类名称为 `stride_scheduler`，空队列、入队、选择、tick 和出队断言均通过。完整评分中 `Total Score: 60/60`，其中 RR 与 Stride 两项单元测试、`priority` 测试和启动输出检查均通过；`priority` 程序可以完成五个不同优先级子进程的创建、运行和等待，最后输出 `all user-mode processes have quit.` 和 `init check memory pass.`。

**关键改进点总结：** `pick_next` 只更新被选中进程的虚拟时间，不调用 `skew_heap_remove`；公共 `schedule()` 会紧接着调用 `dequeue(next)`，这样既避免重复删除，也保持“选择”和“出队”职责分离。Stride 保证的是长期按优先级比例分配 CPU，而不是每个短时间窗口严格固定比例；初始虚拟时间相同、整数除法和时钟片粒度都会带来短期抖动。`proc->rq` 和 `proc_num` 的一致性，是避免重复出队和堆结构错误的关键。

---

### Challenge 1：实现其他基本调度算法

**负责人：** 2413115-刘卓明

**模块一　先来先服务调度模块（FIFO）**

#### 模块功能描述

**需要实现/修改的函数：**

```c
static void FIFO_init(struct run_queue *rq);
static void FIFO_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void FIFO_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *FIFO_pick_next(struct run_queue *rq);
static void FIFO_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

**功能说明：**

本模块在 `kern/schedule/default_sched_fifo.c` 中实现先来先服务调度。可运行进程按进入就绪队列的顺序获得 CPU。当前进程退出、阻塞或主动让出 CPU 后，框架从队首选择下一进程。

- `FIFO_init()` 初始化循环链表，将队列进程数置为 `0`，并设置 `max_time_slice`。
- `FIFO_enqueue()` 将进程的 `run_link` 挂到队尾，设置 `proc->rq`，再将 `proc_num` 加一。
- `FIFO_dequeue()` 摘下并重新初始化 `run_link`，清空队列归属，再将 `proc_num` 减一。
- `FIFO_pick_next()` 通过队首节点取得对应的 PCB。队列为空时返回 `NULL`，选中进程时由框架随后出队。
- `FIFO_proc_tick()` 接收时钟节拍，进程的 `time_slice` 和 `need_resched` 保持原值，使 FIFO 在当前进程让出 CPU 后再进行选择。

五个回调通过 `fifo_sched_class` 接入调度框架。启用 `LAB6_SCHED_FIFO` 时，`sched_init()` 选择 FIFO 调度类。

#### 最终提示词

````markdown
[PROMPT]

**任务**  
创建`kern/schedule/default_sched_fifo.c`文件实现先来先服务（FIFO / FCFS）调度模块。可运行进程按进入就绪队列的顺序获得 CPU。当前进程退出、阻塞或主动让出 CPU 后，框架再选择队首进程运行。

- `FIFO_init` 负责建立空运行队列，并将队列进程数初始化为零。
- `FIFO_enqueue` 负责将可运行进程加入队尾，同步维护进程的队列归属和队列进程数。
- `FIFO_dequeue` 负责从运行队列移除指定进程，恢复进程节点的初始状态，并更新队列归属和队列进程数。
- `FIFO_pick_next` 负责返回队首进程，交由框架出队。运行队列为空时返回 `NULL`。
- `FIFO_proc_tick` 负责接入时钟节拍回调。普通运行进程在节拍到来时保留原有时间片和调度标记。

**操作要求**  
必须在项目中修改实际文件，而不是仅展示代码。新增 `kern/schedule/default_sched_fifo.c`，在 `kern/schedule/default_sched.h` 中声明 FIFO 调度类。`kern/schedule/sched.c` 的改动限于 `sched_init()` 的调度类选择，定义 `LAB6_SCHED_FIFO` 时选择 FIFO，否则沿用原有选择。保留现有 RR、Stride 和通用调度流程。

**输出要求**  
使用下列 [RELY]、[GUARANTEE] 和 [SPECIFICATION] 中的信息，以工程真实代码为准。写入完整的 FIFO 调度类实现，说明修改位置及通过 `DEFS=-DLAB6_SCHED_FIFO` 启用 FIFO 的方式。每次进程入队或出队后，`run_link`、`rq` 和 `proc_num` 的状态应保持一致。

[RELY]

**调度类与运行队列**（`kern/schedule/sched.h`）

```c
#define MAX_TIME_SLICE 5

struct proc_struct;
struct run_queue;

struct sched_class
{
    // the name of sched_class(调度类的名字)
    const char *name;
    // Init the run queue(初始化run queue)
    void (*init)(struct run_queue *rq);
    // put the proc into runqueue, and this function must be called with rq_lock(把进程放进run queue, 这个函数必须在持有rq_lock的情况下调用)
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    // get the proc out runqueue, and this function must be called with rq_lock(把进程从run queue中取出，这个函数必须在持有rq_lock的情况下调用)
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    // choose the next runnable task(选择下一个执行的进程)
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    // dealer of the time-tick(时间片的处理函数)
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
};

struct run_queue
{
    list_entry_t run_list;  // 链表头指针
    unsigned int proc_num;  // 当前运行队列中的线程数
    int max_time_slice;     // 最大的时间片大小
    // For lab6 only
    skew_heap_entry_t *lab6_run_pool;   // Stride调度算法中的优先队列
};
```

**进程控制块**（`kern/process/proc.h`）

```c
#define PROC_NAME_LEN 15

struct proc_struct
{
    enum proc_state state;                  // Process state
    int pid;                                // Process ID
    int runs;                               // the running times of Proces
    uintptr_t kstack;                       // Process kernel stack
    volatile bool need_resched;             // bool value: need to be rescheduled to release CPU?(表示这个进程是否需要调度)
    struct proc_struct *parent;             // the parent process
    struct mm_struct *mm;                   // Process's memory management field
    struct context context;                 // Switch here to run process
    struct trapframe *tf;                   // Trap frame for current interrupt
    uintptr_t pgdir;                        // the base addr of Page Directroy Table(PDT)
    uint32_t flags;                         // Process flag
    char name[PROC_NAME_LEN + 1];           // Process name
    list_entry_t list_link;                 // Process link list
    list_entry_t hash_link;                 // Process hash list
    int exit_code;                          // exit code (be sent to parent proc)
    uint32_t wait_state;                    // waiting state
    struct proc_struct *cptr, *yptr, *optr; // relations between processes
    struct run_queue *rq;                   // running queue contains Process(运行队列指针)
    list_entry_t run_link;                  // the entry linked in run queue(与这个进程相关的run queue表项)
    int time_slice;                         // time slice for occupying the CPU(这个进程剩下的时间片)
    skew_heap_entry_t lab6_run_pool;        // For lab6 only: the entry in the run pool(Stride调度算法中的优先队列项)
    uint32_t lab6_stride;                   // For lab6 only: the current stride of the process(Stride调度算法中的stride值)
    uint32_t lab6_priority;                 // For lab6 only: the priority of process, set by lab6_set_priority(uint32_t)(Stride调度算法中的优先级)
};
```

**链表与进程转换接口**（`libs/list.h`、`kern/process/proc.h`）

```c
static inline void list_init(list_entry_t *elm) __attribute__((always_inline));
static inline void list_add_before(list_entry_t *listelm, list_entry_t *elm) __attribute__((always_inline));
static inline void list_del_init(list_entry_t *listelm) __attribute__((always_inline));
static inline bool list_empty(list_entry_t *list) __attribute__((always_inline));
static inline list_entry_t *list_next(list_entry_t *listelm) __attribute__((always_inline));

#define le2proc(le, member) \
    to_struct((le), struct proc_struct, member)
```

[GUARANTEE]

必须实现的 FIFO 接口与 `struct sched_class` 一致。

```c
static void FIFO_init(struct run_queue *rq);
static void FIFO_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void FIFO_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *FIFO_pick_next(struct run_queue *rq);
static void FIFO_proc_tick(struct run_queue *rq, struct proc_struct *proc);

struct sched_class fifo_sched_class;
```

[SPECIFICATION]

## `FIFO_init`

**Pre-Condition**  
`rq` 指向待初始化的运行队列。

**Post-Condition**  
运行链表为空，`proc_num` 为零，最大的时间片大小设为 `MAX_TIME_SLICE`。

## `FIFO_enqueue`

**Pre-Condition**  
`rq` 已初始化。`proc` 的 `run_link` 已初始化且未挂接，`proc->rq` 为空。

**Post-Condition**  
`proc` 位于队尾，`proc->rq` 指向 `rq`，`proc_num` 加一。原有进程的顺序和各进程的剩余时间片保持原样。首次就绪、唤醒及主动让出 CPU 后重新就绪的进程均从队尾进入。

## `FIFO_dequeue`

**Pre-Condition**  
`proc` 的节点位于 `rq` 的链表中，`proc->rq` 指向 `rq`，`proc_num` 大于零。

**Post-Condition**  
`proc` 离开队列，`run_link` 恢复为可再次入队的状态，`proc->rq` 置空，`proc_num` 减一。其余进程的顺序保持原样。

## `FIFO_pick_next`

**Pre-Condition**  
`rq` 已初始化。

**Post-Condition**  
链表顺序、队列归属和队列进程数保持原样。

- **Case 1（运行队列为空）** 返回 `NULL`。
- **Case 2（运行队列非空）** 返回队首进程，由框架随后调用 `dequeue`。

## `FIFO_proc_tick`

**Pre-Condition**  
`proc` 指向有效的进程控制块。调度路径传入当前运行的非空闲进程。

**Post-Condition**  
每次节拍到来后，`time_slice`、`need_resched` 和运行队列均保持原样。退出、阻塞和主动让出 CPU 仍由原有框架触发调度。
````

#### 实现迭代过程

**最终结果：**

本模块一次完成。实现中用 `list_add_before()` 在头哨兵前插入节点，形成队尾入队，并用 `list_del_init()` 恢复出队节点的初始状态。测试按 A、B、C 入队，取出 A 后让 A 重新入队，后续顺序为 B、C、A。空队列、队列计数和时钟节拍的断言均通过。

---

**模块二　最短作业优先调度模块（SJF）**

#### 模块功能描述

**需要实现/修改的函数：**

```c
static void SJF_init(struct run_queue *rq);
static void SJF_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void SJF_dequeue(struct run_queue *rq, struct proc_struct *proc);
static uint32_t sjf_estimated_ticks(const struct proc_struct *proc);
static struct proc_struct *SJF_pick_next(struct run_queue *rq);
static void SJF_proc_tick(struct run_queue *rq, struct proc_struct *proc);
```

**功能说明：**

本模块在 `kern/schedule/default_sched_sjf.c` 中实现非抢占式最短作业优先调度。每次调度选择预计 CPU 执行时间最短的就绪进程，预计时间相同时按入队先后选取。

- `SJF_init()` 初始化运行队列，将队列进程数置为 `0`。
- `SJF_enqueue()` 将进程加入队尾，同步更新进程的队列归属和队列进程数。
- `SJF_dequeue()` 摘下指定进程的节点并重新初始化节点，清空队列归属、减少队列进程数。
- `sjf_estimated_ticks()` 读取 PCB 的 `sjf_burst_ticks`。`alloc_proc()` 将该字段初始设为 `0`，表示采用默认估计 `5` tick。
- `SJF_pick_next()` 从队首向后遍历就绪队列，保留预计执行时间最短的进程。只有遇到更小的估计值才更新候选，所以同值时选中较早入队的进程。队列为空时返回 `NULL`。
- `SJF_proc_tick()` 保持运行进程的时间片和调度标记，新到达的短作业在下一次调度时参与比较。

五个调度回调通过 `sjf_sched_class` 接入框架。定义 `LAB6_SCHED_SJF` 后，`sched_init()` 选择 SJF 调度类。

#### 最终提示词

````markdown
[PROMPT]

**任务**  
创建 `kern/schedule/default_sched_sjf.c`文件，实现最短作业优先（SJF）调度模块。每次调度从可运行进程中选择预计 CPU 执行时间最短的进程，预计时间相同时按入队顺序选择。当前进程退出、阻塞或主动让出 CPU 时，框架再选择下一个进程。

- `SJF_init` 负责建立空运行队列，并将队列进程数初始化为零。
- `SJF_enqueue` 负责将可运行进程加入队尾，同步维护进程的队列归属和队列进程数。
- `SJF_dequeue` 负责移除指定进程，恢复进程节点的初始状态，并更新队列归属和队列进程数。
- `SJF_pick_next` 负责返回预计 CPU 执行时间最短的就绪进程，交由框架出队。运行队列为空时返回 `NULL`。
- `SJF_proc_tick` 负责接入时钟节拍回调。普通运行进程收到时钟节拍时，剩余时间片和重新调度标记保持原值。

**操作要求**  
直接修改项目中的实际文件。新增 `kern/schedule/default_sched_sjf.c`，在 `kern/schedule/default_sched.h` 中声明 `sjf_sched_class`。在 `kern/schedule/sched.c` 中只修改 `sched_init()` 的调度类选择，定义 `LAB6_SCHED_SJF` 时启用 SJF，否则沿用原有选择。

在 `kern/process/proc.h` 的进程控制块中增加预计执行时间字段，并在 `kern/process/proc.c` 的 `alloc_proc()` 中初始化该字段。若 `alloc_proc()` 仍是实验占位，在交付说明中写明所需的初始化，待模块一实现时接入。

**输出要求**  
使用下列 [RELY]、[GUARANTEE] 和 [SPECIFICATION] 中的信息，以工程真实代码为准。写入完整的 SJF 调度类实现，并说明修改位置、预计执行时间的取值规则，以及通过 `DEFS=-DLAB6_SCHED_SJF` 启用 SJF 的方式。

[RELY]

**调度类与运行队列**（`kern/schedule/sched.h`）

```c
struct proc_struct;
struct run_queue;

struct sched_class
{
    // the name of sched_class(调度类的名字)
    const char *name;
    // Init the run queue(初始化run queue)
    void (*init)(struct run_queue *rq);
    // put the proc into runqueue, and this function must be called with rq_lock(把进程放进run queue, 这个函数必须在持有rq_lock的情况下调用)
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    // get the proc out runqueue, and this function must be called with rq_lock(把进程从run queue中取出，这个函数必须在持有rq_lock的情况下调用)
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    // choose the next runnable task(选择下一个执行的进程)
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    // dealer of the time-tick(时间片的处理函数)
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
    /* for SMP support in the future
     *  load_balance
     *     void (*load_balance)(struct rq* rq);
     *  get some proc from this rq, used in load_balance,
     *  return value is the num of gotten proc
     *  int (*get_proc)(struct rq* rq, struct proc* procs_moved[]);
     */
};

struct run_queue
{
    list_entry_t run_list;  // 链表头指针
    unsigned int proc_num;  // 当前运行队列中的线程数
    int max_time_slice;     // 最大的时间片大小
    // For lab6 only
    skew_heap_entry_t *lab6_run_pool;   // Stride调度算法中的优先队列
};
```

**进程控制块**（`kern/process/proc.h`，修改前的完整定义）

```c
#define PROC_NAME_LEN 15

struct proc_struct
{
    enum proc_state state;                  // Process state
    int pid;                                // Process ID
    int runs;                               // the running times of Proces
    uintptr_t kstack;                       // Process kernel stack
    volatile bool need_resched;             // bool value: need to be rescheduled to release CPU?(表示这个进程是否需要调度)
    struct proc_struct *parent;             // the parent process
    struct mm_struct *mm;                   // Process's memory management field
    struct context context;                 // Switch here to run process
    struct trapframe *tf;                   // Trap frame for current interrupt
    uintptr_t pgdir;                        // the base addr of Page Directroy Table(PDT)
    uint32_t flags;                         // Process flag
    char name[PROC_NAME_LEN + 1];           // Process name
    list_entry_t list_link;                 // Process link list
    list_entry_t hash_link;                 // Process hash list
    int exit_code;                          // exit code (be sent to parent proc)
    uint32_t wait_state;                    // waiting state
    struct proc_struct *cptr, *yptr, *optr; // relations between processes
    struct run_queue *rq;                   // running queue contains Process(运行队列指针)
    list_entry_t run_link;                  // the entry linked in run queue(与这个进程相关的run queue表项)
    int time_slice;                         // time slice for occupying the CPU(这个进程剩下的时间片)
    skew_heap_entry_t lab6_run_pool;        // For lab6 only: the entry in the run pool(Stride调度算法中的优先队列项)
    uint32_t lab6_stride;                   // For lab6 only: the current stride of the process(Stride调度算法中的stride值)
    uint32_t lab6_priority;                 // For lab6 only: the priority of process, set by lab6_set_priority(uint32_t)(Stride调度算法中的优先级)
};
```

**链表与进程转换接口**（`libs/list.h`、`kern/process/proc.h`）

```c
static inline void list_init(list_entry_t *elm) __attribute__((always_inline));
static inline void list_add_before(list_entry_t *listelm, list_entry_t *elm) __attribute__((always_inline));
static inline void list_del_init(list_entry_t *listelm) __attribute__((always_inline));
static inline bool list_empty(list_entry_t *list) __attribute__((always_inline));
static inline list_entry_t *list_next(list_entry_t *listelm) __attribute__((always_inline));

#define le2proc(le, member) \
    to_struct((le), struct proc_struct, member)
```

[GUARANTEE]

必须实现的 SJF 接口与 `struct sched_class` 的回调签名一致。

```c
static void SJF_init(struct run_queue *rq);
static void SJF_enqueue(struct run_queue *rq, struct proc_struct *proc);
static void SJF_dequeue(struct run_queue *rq, struct proc_struct *proc);
static struct proc_struct *SJF_pick_next(struct run_queue *rq);
static void SJF_proc_tick(struct run_queue *rq, struct proc_struct *proc);

struct sched_class sjf_sched_class;
```

`sjf_sched_class.name` 设为 `"sjf_scheduler"`，五个回调分别绑定到对应的 SJF 函数。模块内部辅助函数可按需定义为 `static`。

在 `struct proc_struct` 中添加 `uint32_t sjf_burst_ticks`，记录进程下一段 CPU 执行时间的估计值，单位为时钟节拍。进程创建时由 `alloc_proc()` 将其初始化为 `0`。内核调用方可在进程入队之前写入正数作为估计值。`0` 表示尚未提供估计值，此时按模块内默认值 `SJF_DEFAULT_BURST_TICKS`（`5` tick）参与比较。SJF 的排序依据为该估计值和入队顺序。

[SPECIFICATION]

## `SJF_init`

**Pre-Condition**  
`rq` 指向待初始化的运行队列。

**Post-Condition**  
运行链表为空，`proc_num` 为零，框架设置的 `max_time_slice` 保持原值。

## `SJF_enqueue`

**Pre-Condition**  
`rq` 已初始化。`proc` 的 `run_link` 已初始化且未挂接，`proc->rq` 为空。

**Post-Condition**  
`proc` 加入队尾，`proc->rq` 指向 `rq`，`proc_num` 加一。原有进程的顺序和各进程的预计执行时间保持原样。

**Requirements**  
入队前断言进程节点处于未挂接状态且当前没有队列归属。首次就绪、唤醒及主动让出 CPU 后重新就绪均按本次入队顺序参加选择。

## `SJF_dequeue`

**Pre-Condition**  
`proc` 的节点位于 `rq` 的链表中，`proc->rq` 指向 `rq`，`proc_num` 大于零。

**Post-Condition**  
`proc` 离开运行队列，`run_link` 恢复为可再次入队的状态，`proc->rq` 置空，`proc_num` 减一。其余进程保持原有顺序。

## `SJF_pick_next`

**Pre-Condition**  
`rq` 已初始化。队列中的每个进程已初始化 `sjf_burst_ticks`。

**Post-Condition**  
队列非空时返回选中的进程，由框架随后执行出队。比较时，字段为 `0` 的进程按默认预计时间计算。队列顺序、进程归属、队列进程数和预计执行时间保持原样。

- **Case 1（运行队列为空）** 返回 `NULL`。
- **Case 2（最短预计时间唯一）** 返回预计执行时间最短的进程。
- **Case 3（最短预计时间相同）** 返回这些进程中最早入队的一个。

## `SJF_proc_tick`

**Pre-Condition**  
`proc` 指向当前运行的非空闲进程。

**Post-Condition**  
时钟节拍到来后，`time_slice`、`need_resched`、`sjf_burst_ticks` 和运行队列均保持原样。更短的进程进入队列后，在下一次由退出、阻塞或主动让出 CPU 触发的调度中参加选择。
````

#### 实现迭代过程

**最终结果：**

本模块一次完成。测试将 A、B、C、D 的预计时间分别设为 `8、3、3、0` tick，实际派发顺序为 `B → C → D → A`。B、C 的预计时间相同，先入队的 B 先被选中。D 使用 `5` tick 的默认估计，因此排在 B、C 之后、A 之前。

---

**模块三　测试用例**

#### 模块功能描述

**需要实现/修改的函数：**

```c
static void test_scheduler_callbacks(void);
static void run_scheduler_workload(const struct sched_class *scheduler,
                                   const struct workload *workload,
                                   struct workload_result *result);
void test_lab6_challenge_schedulers(void);
```

**功能说明：**

本模块在 `kern/schedule/test_lab6_challenge.c` 中实现四种调度策略的回调测试和负载对照。测试使用局部运行队列和模拟 PCB，调用内核中已有的 RR、Stride、FIFO 和 SJF 调度类。

- `test_scheduler_callbacks()` 检查空队列、入队和出队、选取顺序及时间片耗尽后的标记。
- `run_scheduler_workload()` 按给定到达时刻接纳任务，按模拟节拍调用调度回调，记录首次运行、完成时刻、运行 tick 和任务间切换次数。
- `test_lab6_challenge_schedulers()` 运行三组基础用例，并对第一组调整 SJF 估计值和 RR 时间片。每组用例按算法输出比较指标，所有断言通过后统一打印通过标记。

普通内核启动时，`kern_init()` 在 `sched_init()` 返回后运行测试。进入 `code/` 后执行 `make qemu` 即可查看结果。

#### 最终提示词

````markdown
[PROMPT]

**任务**  
创建`kern/schedule/test_lab6_challenge.c`文件实现 RR、Stride、FIFO 和 SJF 的测试。用局部运行队列检查调度接口，再用相同的任务到达时刻和实际执行时长比较各策略的运行结果。

- `test_scheduler_callbacks()` 负责用模拟 PCB 检查空队列返回值、进程入队和出队后的队列状态、各算法的选取顺序，以及时间片耗尽后的调度标记。
- `run_scheduler_workload()` 负责按负载中的到达时间和执行时长调用调度回调，记录各任务首次运行的时刻、完成时刻和获得的 CPU tick，并统计任务间切换次数。
- `test_lab6_challenge_schedulers()` 负责执行三组负载并校验结果。长短任务同时就绪时比较等待时间，短任务延后到达时比较首次响应时间，长任务权重不同时比较 CPU 份额。

**操作要求**  
新增 `kern/schedule/test_lab6_challenge.c`，参照 `tools/test_lab6.c` 调用现有调度类的回调，用 `assert()` 核对结果。用固定数组保存任务输入，四种算法共用同一个模拟函数。在 `kern/init/init.c` 中声明测试入口，并在 `sched_init()` 返回后调用。调用放在 `#ifndef DEBUG_GRADE` 条件内，评分构建沿用现有测试入口。

**输出要求**  
使用下列 [RELY]、[GUARANTEE] 和 [SPECIFICATION] 中的信息，以工程实际代码为准。每组用例对每种算法只输出一行，包含用例名、算法名和该用例的比较指标。派发顺序和回调状态用于断言。全部通过后统一输出一次通过标记。

[RELY]

**运行队列和调度类**（`kern/schedule/sched.h`）

```c
#define MAX_TIME_SLICE 5

struct proc_struct;
struct run_queue;

struct sched_class
{
    // the name of sched_class
    const char *name;
    // Init the run queue(初始化运行队列)
    void (*init)(struct run_queue *rq);
    // put the proc into runqueue, and this function must be called with rq_lock(将进程放入运行队列，并且该函数必须在持有 rq_lock 的情况下调用)
    void (*enqueue)(struct run_queue *rq, struct proc_struct *proc);
    // get the proc out runqueue, and this function must be called with rq_lock(将进程从运行队列中取出，并且该函数必须在持有 rq_lock 的情况下调用)
    void (*dequeue)(struct run_queue *rq, struct proc_struct *proc);
    // choose the next runnable task(选择下一个可运行的进程)
    struct proc_struct *(*pick_next)(struct run_queue *rq);
    // dealer of the time-tick(时间片处理函数)每次时钟中断调用
    void (*proc_tick)(struct run_queue *rq, struct proc_struct *proc);
};

struct run_queue
{
    list_entry_t run_list;  // 保存着链表头指针
    unsigned int proc_num;  // 运行队列中的线程数
    int max_time_slice;     // 最大时间片大小
    // For lab6 only
    skew_heap_entry_t *lab6_run_pool;   // Stride调度算法中的优先队列
};
```

**进程控制块**（`kern/process/proc.h`）

```c
#define PROC_NAME_LEN 15

struct proc_struct
{
    enum proc_state state;                  // Process state
    int pid;                                // Process ID
    int runs;                               // the running times of Proces(运行次数)
    uintptr_t kstack;                       // Process kernel stack
    volatile bool need_resched;             // bool value: need to be rescheduled to release CPU?(是否需要被调度)
    struct proc_struct *parent;             // the parent process
    struct mm_struct *mm;                   // Process's memory management field
    struct context context;                 // Switch here to run process
    struct trapframe *tf;                   // Trap frame for current interrupt
    uintptr_t pgdir;                        // the base addr of Page Directroy Table(PDT)
    uint32_t flags;                         // Process flag
    char name[PROC_NAME_LEN + 1];           // Process name
    list_entry_t list_link;                 // Process link list
    list_entry_t hash_link;                 // Process hash list
    int exit_code;                          // exit code (be sent to parent proc)
    uint32_t wait_state;                    // waiting state
    struct proc_struct *cptr, *yptr, *optr; // relations between processes
    struct run_queue *rq;                   // running queue contains Process(run queue的指针)
    list_entry_t run_link;                  // the entry linked in run queue(在运行队列中的链表项)
    int time_slice;                         // time slice for occupying the CPU(这个进程剩下的时间片)
    skew_heap_entry_t lab6_run_pool;        // For lab6 only: the entry in the run pool(Stride调度算法中的优先队列)
    uint32_t lab6_stride;                   // For lab6 only: the current stride of the process(Stride调度算法中的步长)
    uint32_t lab6_priority;                 // For lab6 only: the priority of process, set by lab6_set_priority(uint32_t)(Stride调度算法中的优先级)
    uint32_t sjf_burst_ticks;                // Estimated next CPU burst in ticks (0 uses the default)
};
```

**调度类对象**（`kern/schedule/default_sched.h`）

```c
extern struct sched_class default_sched_class;
extern struct sched_class stride_sched_class;
extern struct sched_class fifo_sched_class;
extern struct sched_class sjf_sched_class;
```

**测试初始化和输出接口**（`libs/string.h`、`libs/list.h`、`libs/skew_heap.h`、`libs/stdio.h`）

```c
void *memset(void *s, char c, size_t n);
static inline void list_init(list_entry_t *elm) __attribute__((always_inline));
static inline void skew_heap_init(skew_heap_entry_t *a) __attribute__((always_inline));
int cprintf(const char *fmt, ...);
```

[GUARANTEE]

在 `kern/schedule/test_lab6_challenge.c` 中实现以下函数。`struct workload` 保存任务输入和运行参数，`struct workload_result` 保存统计结果。两个结构体都在测试文件内定义。

```c
struct workload;
struct workload_result;

static void test_scheduler_callbacks(void);
static void run_scheduler_workload(const struct sched_class *scheduler,
                                   const struct workload *workload,
                                   struct workload_result *result);
void test_lab6_challenge_schedulers(void);
```

[SPECIFICATION]

## `test_scheduler_callbacks`

**Pre-Condition**  
每个用例使用独立的运行队列和模拟 PCB。首次入队前，运行队列、`run_link` 和斜堆节点均已初始化。

**Post-Condition**  
每项检查均能通过断言核对回调的返回值和状态变化。

- **Case 1（队列状态）** 在空队列上调用 `pick_next()`，四种算法均返回 `NULL`。进程入队后 `rq` 指向该队列，`proc_num` 加一。选中进程时人数保持原值，出队后人数减一、`rq` 置空，进程可以再次入队。
- **Case 2（FIFO 与 RR 的入队顺序）** 依次加入 A、B、C。选中 A 并出队后将 A 再次入队，后续按 B、C、A 的顺序选取。检查 RR 将耗尽的时间片补满，并保留有效的剩余时间片。
- **Case 3（SJF 的预计时间）** A、B、C、D 的估计值分别为 `8、3、3、0`，选取顺序应为 B、C、D、A。B、C 同值时按入队顺序选择，D 按默认估计 `5` 参与比较。
- **Case 4（Stride 的累计值）** A、B 的初始累计值分别为 `0` 和 `100`，A 的权重为 `2`。第一次应选中 A，A 的累计值增加 `0x7fffffff / 2`。调用方随后将 A 出队。
- **Case 5（时钟节拍）** 将 `time_slice` 置为 `1`，`need_resched` 置为 `0`。调用一次 `proc_tick()` 后，RR 与 Stride 的时间片为 `0`、调度标记为 `1`。FIFO 与 SJF 保留两个字段的原值。

## `run_scheduler_workload`

**Pre-Condition**  
负载包含任务到达时刻、实际执行 tick、预计执行 tick 和优先级。每次运行使用一个调度类，并重新初始化队列、PCB 和统计结果。时间片采用 `MAX_TIME_SLICE`，对照用例在队列初始化后设置给定的局部时间片。

**Post-Condition**  
任务全部完成或观测窗口结束后，记录派发顺序、切换次数，以及每个任务的首次运行时刻、完成时刻和实际运行 tick。运行至结束的任务用来计算平均响应时间、平均等待时间和平均周转时间。固定窗口用例统计各任务的 CPU 份额。

**Requirements**  

- 在当前任务完成、发出 `need_resched` 请求或 CPU 空闲时选择下一任务。因时间片耗尽而重新排队的任务先清除调度标记。若同一 tick 有新任务到达，先按输入顺序将新任务入队，再让原任务回队。
- 选中任务后调用出队接口。任务每执行一个模拟 tick，调用一次 `proc_tick()`。任务在使用完最后一个 tick 时记为完成，即使时间片也在同一时刻用完。
- 首次响应时间为 `首次运行时刻 - 到达时刻`，周转时间为 `完成时刻 - 到达时刻`。本实验的负载只有 CPU 执行和就绪等待，因此等待时间为 `周转时间 - 实际执行 tick`。
- CPU 直接交给另一个任务时，切换次数加一。再次选中同一任务时仅增加派发次数。固定窗口的 CPU 份额为 `任务实际运行 tick / 窗口长度`。

## `test_lab6_challenge_schedulers`

**Pre-Condition**  
普通 QEMU 启动路径已经完成 `sched_init()`，并在初始化真实进程和时钟前调用 `test_lab6_challenge_schedulers()`。

**Post-Condition**  
四种调度类均通过接口断言。每组负载按下面的期望值核对。控制台按用例输出对应指标，全部通过后统一输出 `[Test Lab6 Challenge Schedulers] PASS`。

| 用例 | 控制台指标 |
| --- | --- |
| 长短任务同时就绪 | 平均首次响应时间、平均等待时间、平均周转时间、任务间切换次数 |
| 短任务延后到达 | B、C 的首次响应时间 |
| 不同权重的长任务 | A、B、C 的 CPU 份额 |
| SJF 估计误差 | 平均等待时间 |
| RR 时间片大小 | 平均首次响应时间、任务间切换次数。时间片大小记在用例名中 |

### 用例一　不同长度的任务同时就绪

A、B、C 在 tick `0` 依次入队，实际执行时间分别为 `8、1、4` tick。SJF 的估计值取实际执行时间，Stride 权重均为 `1`。用表中的总值做断言，计算平均值时除以任务数 `3`。

| 算法 | 派发顺序 | 总响应时间 | 总等待时间 | 总周转时间 | 切换次数 |
| --- | --- | ---: | ---: | ---: | ---: |
| FIFO | A → B → C | 17 | 17 | 30 | 2 |
| SJF | B → C → A | 6 | 6 | 19 | 2 |
| RR | A → B → C → A | 11 | 16 | 29 | 3 |
| Stride | C → B → A → A | 9 | 9 | 22 | 2 |

Stride 的派发顺序由当前斜堆在累计值相等时的选择规则决定。以总等待时间和总周转时间为依据比较四种算法。

### 用例二　短任务在长任务运行后到达

A 在 tick `0` 到达，需要 `12` tick。B 在 tick `2` 到达，需要 `1` tick。C 在 tick `3` 到达，需要 `2` tick。SJF 使用实际执行时间作为估计，Stride 权重均为 `1`，时间片为 `5` tick。B、C 的首次响应时间在 FIFO 和 SJF 下均为 `10、10`，在 RR 下为 `3、3`，在 Stride 下为 `5、2`。

### 用例三　不同权重的长任务

A、B、C 同时就绪，权重分别为 `1、2、3`。每个任务的实际执行时间均超过 `1200` tick。记录前 `1200` tick 内各任务的运行量。RR 应分配 `400、400、400` tick。Stride 以 `200、400、600` tick 为目标，每项允许偏差 `15` tick。

### 用例一的单变量对照

- **SJF 估计误差。** 实际执行时间仍为 `8、1、4` tick，估计值改为 `1、4、8`。派发顺序应变为 A → B → C，总等待时间由 `6` 增至 `17` tick。
- **RR 时间片。** 将时间片分别设为 `1、5、10` tick。总首次响应时间应为 `3、11、17` tick，切换次数应为 `9、3、2`。
````

#### 实现迭代过程

**最终结果：**

测试模块一次完成。运行 `make qemu` 后，控制台输出 16 行对照指标和 `[Test Lab6 Challenge Schedulers] PASS`。以下数据来自同一组模拟负载，时间统一使用模拟 tick，切换次数统计 CPU 在两个不同任务之间的交接。

![Challenge 1 四种调度算法的 QEMU 测试结果](./images/challenge1.png)

**长短任务同时就绪**

A、B、C 同时到达，按此顺序进入队列，实际执行时间分别为 `8、1、4` tick。SJF 使用准确的执行时间估计，Stride 权重相同。

| 调度算法 | 平均首次响应时间（tick） | 平均等待时间（tick） | 平均周转时间（tick） | 任务间切换次数 |
| --- | ---: | ---: | ---: | ---: |
| FIFO | 5.67 | 5.67 | 10.00 | 2 |
| SJF | 2.00 | 2.00 | 6.33 | 2 |
| RR | 3.67 | 5.33 | 9.67 | 3 |
| Stride | 3.00 | 3.00 | 7.33 | 2 |

FIFO 先运行长任务 A，短任务 B 必须等 A 执行完。SJF 先运行 B 和 C，将平均等待时间从 `5.67` 降至 `2.00` tick。RR 在 A 的时间片耗尽后先运行 B 和 C，平均首次响应时间降至 `3.67` tick，任务间切换从 `2` 次增至 `3` 次。

**短任务延后到达**

A 在 tick `0` 到达，需要 `12` tick。B、C 分别在 tick `2`、`3` 到达，需要 `1`、`2` tick。四种算法的短任务首次响应时间如下。

| 调度算法 | B 的首次响应时间（tick） | C 的首次响应时间（tick） |
| --- | ---: | ---: |
| FIFO | 10 | 10 |
| SJF | 10 | 10 |
| RR | 3 | 3 |
| Stride | 5 | 2 |

FIFO 和 SJF 等 A 结束后再选下一进程，两个短任务的首次响应时间均为 `10` tick。RR 与 Stride 在 A 用完首个时间片后就能重新选择。RR 按入队顺序先运行 B，Stride 在该用例中先从累计值相同的短任务中选出 C。

**不同权重下的 CPU 份额**

三个长任务同时就绪，CPU 工作量均为 `1500` tick，权重分别为 `1、2、3`。统计前 `1200` tick 的运行份额。

| 调度算法 | A（权重 1） | B（权重 2） | C（权重 3） |
| --- | ---: | ---: | ---: |
| FIFO | 100.00% | 0.00% | 0.00% |
| SJF | 100.00% | 0.00% | 0.00% |
| RR | 33.33% | 33.33% | 33.33% |
| Stride | 16.67% | 33.33% | 50.00% |

FIFO 先运行 A。SJF 在估计值相等时也先运行 A，两个策略都让 A 连续运行，B、C 在该观测窗口内仍处于等待状态。RR 为每个任务分配 `400` tick。Stride 分配 `200、400、600` tick，符合 `1 : 2 : 3` 的权重比例。

**SJF 估计误差与 RR 时间片对照**

沿用第一组负载，将 SJF 估计值由准确的 `8、1、4` 改为 `1、4、8`。派发顺序由 `B → C → A` 变为 `A → B → C`，平均等待时间从 `2.00` 增至 `5.67` tick。估计值将长任务 A 排到最前时，SJF 在这个用例中的等待时间与 FIFO 相同。

| RR 时间片（tick） | 平均首次响应时间（tick） | 任务间切换次数 |
| ---: | ---: | ---: |
| 1 | 1.00 | 9 |
| 5 | 3.67 | 3 |
| 10 | 5.67 | 2 |

时间片从 `10` 缩短到 `1` tick，平均首次响应改善 `4.67` tick，切换次数由 `2` 增至 `9`。这组数据表明，更快的首次响应需要更频繁的进程切换。

**各算法的适用范围**

- **FIFO** 适合任务长度接近、强调先到先服务的批处理负载。前面出现长任务时，短任务的等待和周转时间会增加。
- **SJF** 适合 CPU 执行时间能够估计的批处理负载。准确估计能降低平均等待时间，估计顺序出错时这一优势会减弱。
- **RR** 适合重视首次响应的交互式负载。时间片大小可以根据响应时间和切换次数的要求调整。
- **Stride** 适合需要按照权重分配 CPU 的场景。持续就绪的任务在较长窗口内获得与权重相近的 CPU 份额。

---

## 五、测试与验证

**测试截图：**

**RR 调度器运行结果**

`make qemu` 在 RR 调度器下运行 `priority` 时，五个子进程的运行计数接近，输出 `sched result: 1 1 1 1 1`。

![RR 调度器 make qemu 运行结果](./images/RR_make_qemu.png)

**Stride 调度器运行结果**

`make qemu` 在 Stride 调度器下运行 `priority` 的结果如下，不同优先级子进程的 `acc` 值随优先级变化，`sched result: 1 1 2 2 3`。

![Stride 调度器 make qemu 运行结果](./images/stride_make_qemu.png)

**`make grade` 评分结果**

`make grade` 检查 RR 与 Stride 调度器并通过测试，最终得分为 `60/60`。

![make grade 评分结果](./images/make_grade.png)

---

## 六、实验总结与收获

### 对操作系统的理解

#### 6.1 实验知识点与操作系统原理的联系

| 本实验知识点 | OS 原理中的对应概念 | 含义、关系与差异 |
|---|---|---|
| `PROC_RUNNABLE`、`current` 与 `rq` | 进程的就绪态与运行态 | 原理中通常将就绪和运行画成两个状态。ucore 用同一个 `PROC_RUNNABLE` 表示两者，再用 `current` 和队列归属区分正在运行的进程与等待 CPU 的进程。 |
| `proc_list` 与 `run_queue` | 进程管理和就绪队列 | 进程仍然存在并不意味着它可以运行。等待子进程的父进程仍有 PCB 和亲属关系，但在被唤醒前不应参与就绪进程的选择。 |
| `struct sched_class` | 调度机制与调度策略分离 | 框架规定何时入队、选取和切换，策略决定队列如何组织、哪个进程先运行。通过统一接口可以替换算法，本实验一次只启用一个调度类。 |
| `IRQ_S_TIMER`、`proc_tick` 和 `need_resched` | 时钟驱动的抢占式调度 | 定时器周期性地把控制权交给内核，时间片耗尽时产生调度请求。实验将用户进程的抢占安排在返回用户态之前，内核态中断返回时不会无条件切换。 |
| `do_yield()`、`do_wait()` 和 `wakeup_proc()` | 主动让出、阻塞和唤醒 | 让出 CPU 的进程仍可参与下一次选择。等待事件的进程只有在条件满足、被唤醒后才重新获得候选资格。是否立即运行还取决于调度结果。 |
| RR 与最大时间片 | 分时系统的响应时间与切换开销 | 较短的时间片使其他就绪进程更快得到运行机会，也会增加调度和切换开销。时间片过长时，排在后面的进程可能等待更久。本实验最大时间片为 5 个节拍。 |
| Stride 的权重与累计值 | 比例份额调度 | 持续就绪且用满等长时间片时，权重大的进程每次获选后累计值增长较慢，长期获得更多运行机会。提前阻塞、启动先后和有限的观察时间都会影响实际计算量的比例。 |
| `trapframe`、`context` 与 `switch_to` | 中断现场和进程上下文 | Trap 帧用于恢复被中断的执行现场，`context` 用于恢复内核执行流。一次时钟中断可以直接返回原进程，一次调度也可能再次选中原进程。 |
| `local_intr_save()` 与 `local_intr_restore()` | 临界区保护 | 在单核环境中，保存并关闭本地中断可避免本核中断打断队列更新。其他 CPU 不受本地关中断影响，因此多核共享队列还需要额外同步。 |

#### 6.2 OS 原理中重要但本实验主体未完整覆盖的知识点

1. **多核调度与负载均衡。** 本实验只有一个全局 `current` 和一个运行队列。多核系统还需要维护每个 CPU 的当前进程，处理跨核唤醒、队列并发访问、进程迁移和 CPU 亲和性，防止两个核同时选中同一进程。
2. **内核抢占与抢占控制。** 当前时钟中断打断内核代码时，返回路径不会直接发起抢占。可抢占内核还需要记录哪些临界区禁止抢占，并在离开临界区后检查是否存在尚未处理的调度请求。
3. **实时调度与截止时间。** RR 关注轮流获得执行机会，Stride 关注长期 CPU 份额。实时任务还要求在截止时间前完成，需要结合周期、执行时间上界和截止时间分析系统能否满足这些约束。
4. **优先级反转与优先级继承。** 如果高优先级进程等待低优先级进程持有的锁，提高等待者的 CPU 权重也不能直接让持锁者更快释放资源。优先级继承需要把锁的等待关系和调度决策联系起来。
5. **按实际运行时间计费的公平调度。** 本实验的 Stride 在选中进程时记入一次步长。进程若很快阻塞，它实际使用的时间可能远小于完整时间片。按实际执行时间更新虚拟运行时间，可以更细致地反映这种差别。

### AI 协作开发的经验

1. **先把接口约定写清楚。** 我们在提示词中列出 `proc_struct` 的实际字段和已有初始化函数，再逐项写出分配成功与失败时的要求。核对结果时，特别检查了指针为空和链表节点自环的区别。仅写“把调度字段清零”会遗漏首次入队需要满足的条件。
2. **沿调用链检查一次时钟中断。** 我们将 `interrupt_handler()`、`sched_class_proc_tick()`、调度类的 `proc_tick` 和 `trap()` 放在一起阅读，分别核对谁维护全局时钟、谁扣减时间片、谁发出调度请求、谁检查请求。这样可以发现重复计时或在中断分支中直接切换进程的问题。
3. **把特殊情况写进规格。** 对同一次时钟中断分别考虑普通进程、idle 和 `current == NULL`。三种情况下都要继续计时，但只有存在当前进程时才能向调度器传递节拍。把这些差异列成独立条件后，检查生成代码时就有了明确依据。
4. **合并代码后重新检查进程状态的变化。** 单独阅读入队函数时，很难发现前序实验的 `schedule()` 还在扫描全局链表。我们从一个进程被唤醒开始，跟踪它入队、被选中、出队和重新入队的过程，再用只有一个普通进程的情形检查边界，才把各文件之间的约定核对完整。

---
