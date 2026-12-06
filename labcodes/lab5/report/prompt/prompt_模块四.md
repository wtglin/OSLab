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
