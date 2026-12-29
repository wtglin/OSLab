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
