[PROMPT]

**任务**：在 `lab5_cow` 中为 `fork()` 实现匿名页的写时复制。父进程与子进程在 fork 后共享同一物理页，双方 PTE 清 `PTE_W`、置 `PTE_COW`、引用计数加一；任一进程第一次写共享页时触发 store page fault，缺页处理程序为写者分配新物理页、复制 4 KiB 内容、建立可写私有映射；只读页继续共享，只读映射的写仍失败。增加用户态测试、内核级物理页自检，并在 `COW_DESIGN.md` 中说明状态机、引用计数/TLB 规则、Dirty COW 分析与限制。

**操作要求**：只修改 `lab5_cow`，不修改 `lab5_new_final`。允许修改 `kern/mm/mmu.h`、`kern/mm/pmm.c`、`kern/mm/vmm.c`、`kern/mm/vmm.h`、`kern/trap/trap.c`、`kern/process/proc.c`、`user/cowtest.c`、`Makefile`；不要改 `kern/process/switch.S`、`kern/trap/trapentry.S`、`kern/schedule/sched.c` 和评分工具。保留既有 lab2/3/4 代码与 lab5 其他模块。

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
