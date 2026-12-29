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
