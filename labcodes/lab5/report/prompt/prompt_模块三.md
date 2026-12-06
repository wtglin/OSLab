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
