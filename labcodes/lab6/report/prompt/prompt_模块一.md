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
