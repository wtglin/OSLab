# 先来先服务（FCFS）调度模块
[PROMPT]

**任务**  
创建`kern/schedule/default_sched_fifo.c`文件实现先来先服务（FCFS）调度模块。可运行进程按进入就绪队列的顺序获得 CPU。当前进程退出、阻塞或主动让出 CPU 后，框架再选择队首进程运行。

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


# 最短作业优先（SJF）调度模块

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


# 测试用例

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
