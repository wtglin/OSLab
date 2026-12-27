# Lab5 COW Challenge 设计与实现报告

## 1. 任务与结论

本 challenge 在 `lab5_new_cow` 中完成，原 `lab5_new_final` 未被修改。目标是把普通 `fork()` 的“立即复制全部用户页”改成写时复制（Copy-on-Write, COW）：

- 父子进程先共享同一物理页，PTE 只读并带 COW 标记；
- 任一进程第一次写该页时触发 store page fault；
- 缺页处理程序为写者分配新物理页、复制内容、建立可写私有映射；
- 只读页继续共享；只读映射的写仍然失败；
- 用户态和内核态（`copy_to_user`、`do_wait` 的 `memcpy`）的写路径都必须经过 COW 处理。

实现后 `user/cowtest.c` 的 7 组测试全部通过，输出 `COWTEST PASS`。

本报告同时给出 COW 状态机、引用计数/TLB 规则，以及 Dirty COW（CVE-2016-5195）与公开 PoC 的分析。需要强调：ucore 没有文件页缓存、`/proc/self/mem`、`ptrace`、`madvise` 等机制，**不能声称复现了真实 CVE**；这里做的是“同一类错误模型”的设计分析与故障注入方案。

## 2. 背景

### 2.1 普通 fork 的问题

`fork()` 需要让子进程看到与父进程相同的地址空间，但二者之后必须相互隔离。最直接的做法是 `copy_range()` 对每个可写页 `alloc_page()` + `memcpy()` + `page_insert()`。对于以 `fork()+exec()` 为主的程序，绝大多数页在 exec 后马上被丢弃，复制成本很高。

COW 的核心是延迟复制：

1. fork 时只复制页表，不复制物理页；
2. 父子 PTE 都指向同一物理页；
3. 把可写 PTE 改成只读，并设置软件 COW 位；
4. 写者触发 page fault 时再复制。

### 2.2 Dirty COW（CVE-2016-5195）

CVE-2016-5195 是 Linux 的 race condition，影响“私有、文件映射、可写”的页面。典型利用链是：

- 用 `mmap(MAP_PRIVATE)` 建立文件私有映射；
- 一个线程循环 `madvise(MADV_DONTNEED)`，让 PTE 被清掉但页缓存引用仍在；
- 另一个线程向 `/proc/self/mem`（或通过 `ptrace(PTRACE_POKEDATA)`）写同一虚拟地址；
- 内核的“COW 写”路径在重新建立映射时没有正确处理只读页缓存页，最终把数据写进了本应只读的页缓存页。

公开 PoC 中常见三类：

- `dirtyc0w.c`：`madvise` + `/proc/self/mem` 双线程；
- `pokemon.c`：`ptrace(PTRACE_POKEDATA)` + `madvise`；
- `c0w.c`：SUID root 场景下的变体。

它们的共同抽象不是“某个 syscall 有 bug”，而是：**存在一条绕过 PTE 写权限检查的内核写路径，而该路径没有重新执行 COW 决策**。只要共享物理页仍被另一条路径可写，隔离就被破坏。

### 2.3 ucore 中可复现的部分

ucore 没有上述 Linux 机制，因此不能直接复现 CVE。我们可以复现的是同一类设计错误：

- 只读共享页仍然可被某条内核路径写入；
- COW 缺页处理只检查用户态 fault，遗漏 supervisor store fault；
- 只写保护子进程 PTE，父进程仍可写共享页；
- 忘记 TLB flush，CPU 继续使用旧的 writable TLB 项；
- 忘记增加/减少页引用，导致提前 free 或泄漏。

这些都可以用确定性的故障注入测试覆盖，而不需要真的制造内核 race。

## 3. 设计

### 3.1 PTE 软件位

在 `kern/mm/mmu.h` 中增加：

```c
#define PTE_COW 0x100  // Copy-on-write software bit (RISC-V reserved bit 8)
```

RISC-V Sv39 PTE 的 bit 8 是 reserved for software，硬件不会解释它，正好可用于 OS 的 COW 标记。PTE 中仍然保留 `PTE_V/PTE_R/PTE_W/PTE_X/PTE_U` 等硬件位。

### 3.2 物理页引用模型

- 每个物理页有一个 `page_ref`；
- 每个有效 PTE 映射持有 1 个引用；
- `page_insert()` 增加新页引用、减少旧页引用，旧页引用归零时 `free_page()`；
- `page_remove()` 清 PTE 并减少引用；
- COW fork 时子 PTE 不是通过 `page_insert()` 建立，而是直接写入 PTE 后 `page_ref_inc()` 一次，因为页已经存在，不能重复分配/清零。

核心不变量：

1. `page_ref(page) == 该物理页当前有效 PTE 映射数`；
2. `PTE_COW` 蕴含 `PTE_W == 0`，且对应 VMA 带 `VM_WRITE`；
3. 任何 `PTE_W == 1` 的映射，其物理页引用数必须为 1；
4. 只读映射可以引用数大于 1，但任何写都必须失败或先复制；
5. 只有 `copy_range()` 的 COW 子 PTE 建立和 `page_insert()` 可以改变“PTE→page”的绑定。

### 3.3 fork 的 COW 算法

`dup_mmap()` 调用 `copy_range(..., share = 1)`。对 VMA 内每个有效 PTE：

1. 先为子进程调用 `get_pte(to, start, 1)`，确保子页表项存在；
2. 取父页 `struct Page *page`；
3. 取可继承权限 `flags = *pte & (PTE_USER | PTE_COW)`；
4. 如果父 PTE 可写：
   - 父 PTE 清 `PTE_W`、置 `PTE_COW`；
   - 子 PTE 权限同样清 `PTE_W`、置 `PTE_COW`；
   - 对父进程执行 `tlb_invalidate(from, start)`；
5. 如果父 PTE 本来就只读：子 PTE 直接继承只读权限，不设置 COW；
6. 直接把子 PTE 设为 `page2ppn(page)`，然后 `page_ref_inc(page)`。

关键点：

- **必须同时写保护父和子**。只清子 PTE 的话，父进程仍然可以写共享页，子进程会看到本不该看到的变化。
- **先分配子 PTE 再改父 PTE**。如果子页表分配失败，当前页的父映射还没有被破坏；已经处理过的页仍然处于合法 COW 状态，不会出现“父 PTE 已只读但没有子映射”的悬空状态。
- 不能对共享页调用 `page_insert()`：它会清零新页、增加引用并可能释放旧页，语义不对。

### 3.4 缺页处理

`do_pgfault(mm, cause, addr)` 只处理 `CAUSE_STORE_PAGE_FAULT`：

1. `mm != NULL` 且 `user_mem_check(mm, addr, 1, 1)` 通过；
2. `get_pte(mm->pgdir, addr, 0)` 得到 PTE；
3. 要求 `PTE_V` 且 `PTE_COW`，否则返回 `-E_FAULT`；
4. 若 `page_ref(old_page) == 1`：这是最后一个映射，直接把 PTE 改成可写、清 COW，`tlb_invalidate`，返回；
5. 否则 `alloc_page()` 新页，`memcpy` 整页；
6. `page_insert(mm->pgdir, new_page, addr, (*pte & PTE_USER) | PTE_W)`：
   - 新页引用 +1；
   - 旧页引用 -1，必要时释放；
   - 新 PTE 不带 COW，带 W；
   - 内部执行 TLB flush；
7. 成功返回 0，`exception_handler` 直接返回，**不修改 `tf->epc`**，让 faulting store 指令重新执行；
8. 失败：用户态 `do_exit(-E_FAULT)`，内核态 panic（内核 COW 失败意味着内核自身状态异常）。

### 3.5 用户态和内核态两条写路径

COW 页可能被两种 store 访问：

- 用户指令直接写：`trapentry.S` 保存 trapframe，`exception_handler` 收到 `CAUSE_STORE_PAGE_FAULT`；
- 内核代表用户写：`copy_to_user()`、`do_wait()` 里的 `memcpy(code_store, ...)`，以及 `proc_buffer_access()` 检查后的写。

因此不能只在“用户态 fault”分支里处理 COW。实现中：

- `exception_handler` 对 `CAUSE_STORE_PAGE_FAULT` 统一调用 `do_pgfault`；
- `do_pgfault` 通过 `user_mem_check` 确认地址属于当前 `mm` 的合法 VMA；
- `proc_buffer_access()` 的写检查从“必须有 `PTE_W`”改为“有 `PTE_W` 或 `PTE_COW`”，否则 `waitpid(pid, &status)` 写 COW 栈页会在进入缺页处理前就被拒绝；
- `trap_in_kernel(tf)` 只用于决定失败后的处理方式，不用于决定是否做 COW。

`do_wait()` 的 `code_store` 是父进程栈上的局部变量。fork 后父栈页是 COW 页；`waitpid` 写状态时会触发 supervisor store fault，正好覆盖这条路径。

### 3.6 状态机

把单个物理页（在某个进程地址空间中的映射）抽象为以下状态。这里“引用数”指当前有效 PTE 映射数；`S2` 与 `S5` 的区别正是引用数。

| 状态 | 含义 | PTE | 引用数 |
|---|---|---|---|
| `S0 FREE` | 未分配 | 无 | 0 |
| `S1 PRIVATE_W` | 私有可写 | V,R,W,U | 1 |
| `S2 COW` | 多映射共享、写保护 | V,R,U,COW（W=0） | >1 |
| `S3 RO_SHARED` | 只读共享 | V,R,U（W=0, COW=0） | >1 |
| `S4 RO_PRIVATE` | 只读私有 | V,R,U | 1 |
| `S5 COW_LAST` | 只剩一个映射的 COW 页 | V,R,U,COW（W=0） | 1 |

`S5` 是实际可达状态：两个进程共享 COW 页时，其中一个退出，或其中一个先写并复制走，另一个就只剩 `ref==1` 但 PTE 仍是 COW。代码的 `do_pgfault` 对 `ref==1` 做原地提升，正是处理这个状态；状态图不能把它漏掉。

转移：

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

- `S2`：`PTE_W == 0`、`PTE_COW == 1`、`ref > 1`；
- `S5`：`PTE_W == 0`、`PTE_COW == 1`、`ref == 1`；
- `S1`/`S4`：`PTE_W == 1` 时 `ref == 1`；`S4` 是只读，不能写；
- `S3`：`ref > 1`、`PTE_W == 0`、`PTE_COW == 0`，任何写都必须 `E_FAULT`；
- 所有状态转移都必须同步更新 PTE、引用计数、TLB 三者，缺一不可。

### 3.7 错误、回滚与并发

- `copy_range` 分配子 PTE 失败：返回 `-E_NO_MEM`；父进程当前页未被改坏，已处理页仍是合法 COW 页；
- `do_pgfault` 分配新页失败：返回 `-E_NO_MEM`，旧 PTE 仍是 COW；用户进程被终止；
- `page_insert` 失败：`free_page(new_page)` 回滚新页；
- TLB：父 PTE 从 W 改只读、以及 `do_pgfault` 替换 PTE 后都必须 `tlb_invalidate`/`sfence.vma`；
- 本实验是单核 ucore，未实现多核 shootdown；报告在“限制”中说明。

## 4. 实现位置

| 文件 | 修改 |
|---|---|
| `kern/mm/mmu.h` | 新增 `PTE_COW 0x100` |
| `kern/mm/pmm.c` | `copy_range()` 支持 COW 共享；保留 eager-copy 分支 |
| `kern/mm/vmm.c` | `dup_mmap()` 传 `share=1`；新增 `do_pgfault()` 和 `pgfault_num` 定义 |
| `kern/mm/vmm.h` | 声明 `do_pgfault()` |
| `kern/trap/trap.c` | `CAUSE_STORE_PAGE_FAULT` 统一进入 `do_pgfault()`；失败时用户退出/内核 panic |
| `kern/process/proc.c` | `proc_buffer_access()` 允许 `PTE_COW` 写缓冲；`cow_kernel_selftest()` 内核自检 |
| `user/cowtest.c` | 7 组用户态 COW 测试，含首次写 `wait_status`、调度约束、三方共享和末字节检查 |
| `Makefile` | 新增 `build-cowtest`，定义 `TEST=cowtest` 和 `COW_KERNEL_TEST` |

关键代码位置（实现后行号）：

- `kern/mm/mmu.h:82`：`PTE_COW`
- `kern/mm/pmm.c:381-444`：`copy_range()`
- `kern/mm/vmm.c:221`：`dup_mmap()` 传 `1`
- `kern/mm/vmm.c:389-435`：`do_pgfault()`
- `kern/trap/trap.c:148-159`：store fault 分发
- `kern/process/proc.c:316-333`：`proc_buffer_access()`
- `kern/process/proc.c:710-790`：`cow_kernel_selftest()` 及 `init_main` 调用
- `user/cowtest.c`：用户态测试

## 5. 测试

### 5.1 构建与运行

在 WSL 中：

```bash
cd /home/ayueyue/oslab/lab5_new_cow
export PATH="$HOME/oslab/riscv/bin:$PATH"
make build-cowtest
qemu-system-riscv64 -machine virt -nographic -bios default \
  -device loader,file=bin/ucore.img,addr=0x80200000
```

`make build-cowtest` 会把 `user/cowtest.c` 链接进内核镜像，并让 `user_main` 以 `KERNEL_EXECVE2(cowtest, ...)` 启动它；同时定义 `COW_KERNEL_TEST`，在 `init_main` 开头执行内核级 COW 自检。标准 `make grade` 不定义该宏，不运行内核自检。

### 5.2 测试用例

| 编号 | 场景 | 预期 |
|---|---|---|
| T1 | 子进程写全局数据页，父进程用独立页对齐 `wait_status` 等待 | 父进程仍为 `0x1111`；`waitpid` 对 `wait_status` 的写是 fork 后该页第一次写，必走 supervisor COW |
| T2 | 子进程循环 `yield()` 等待父进程先写 | 子进程仍看到 fork 时的 `0x6666`，父进程为 `0x7777`；调度约束避免“子进程先读旧值”蒙混过关 |
| T3 | 子进程 1 再 fork 子进程 2，先 `waitpid` 子进程 2，再由子进程 1 写 | 三个进程的 PTE 曾同时指向同一页（ref=3）；两个子进程分别退出，父进程仍为 `0x3333` |
| T4 | 子进程写自己的栈页 | 父进程栈值不变；`wait_status` 仍是首次写 |
| T5 | 子进程写 3 页 BSS，但每页保留最后一个字节不写 | 父进程 3 页的末字节仍是原值，证明复制后未写字节也保留 |
| T6 | 子进程通过 `volatile const char *` 写只读字符串 | 子进程以 `-E_FAULT` 退出，只读内容不变；volatile 防止编译器把断言折叠为常量 |
| T7 | 64 次 fork/exit | 全部 wait 成功，无泄漏/OOM/panic；内核随后打印 `init check memory pass.` |

T1/T4 的 `wait_status` 是 4 KiB 页对齐的独立缓冲区，并且在 fork 前清零；`waitpid` 写它时是该页 fork 后的第一次写，不能再用“栈上 `status` 已经可写”解释。T2 的循环次数有上限，失败时不会永久挂起；T3 通过嵌套 fork + wait 保证三方引用确实同时存在，而不是第一个子进程已退出后的“伪三方”。

### 5.3 实际输出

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

`make grade` 的标准 lab5 用例集在提交记录中为 **130/130**；本次新增的内核自检只在 `COW_KERNEL_TEST` 下编译，标准 grade 不启用它，因此不改变原有评分路径。

### 5.4 结果解释

- T1/T2 覆盖“子写父页”和“父写共享页”两个方向；
- T3 覆盖引用数 > 2 的多子进程情况；
- T4 覆盖栈页以及 `waitpid` 的 supervisor COW；
- T5 覆盖跨页共享，并用“保留末字节”排除整页覆盖造成的假通过；
- T6 证明 COW 处理没有把“只读页”误升级为可写；
- T7 覆盖 fork/exit 的引用计数回收，至少能在 64 轮内暴露明显泄漏。

### 5.5 内核级 COW 自检

用户态测试只能观察“写后值是否隔离”，不能直接证明 fork 后父子 PTE 指向同一物理页。`cow_kernel_selftest()` 在内核里检查物理页号和引用计数：

1. 建立 `parent`/`child` 两个 mm，把同一物理页映射到 `va=0x10000000`；
2. `dup_mmap(child, parent)` 后，父子 PTE 的 `pte2page()` 必须相等，两端都 `W=0/COW=1`，`page_ref(page)==2`；
3. 对 `parent` 的 `va` 执行 `do_pgfault` 后，父 PTE 必须指向不同物理页，新页 `W=1`、`ref=1`，旧页 `ref` 降为 1，内容一致；
4. `page_remove(parent->pgdir, va)` 后，`child` 成为最后一个持有者，`page_ref(page)==1`；
5. 对 `child` 的 `va` 执行 `do_pgfault` 后，PTE 仍指向原物理页，只清 COW/置 W，不发生复制；
6. 清理 mm，确认引用计数回到基线。

这段自检只在 `-DCOW_KERNEL_TEST` 下编译和运行；它能直接区分“真 COW”与“每次 fork 立即复制”，是用户态 T1–T7 的必要补充。

## 6. Dirty COW 与公开 PoC 分析

### 6.1 真实漏洞的机制

CVE-2016-5195 的关键是“私有文件映射的 COW 页”和“页缓存”之间的引用关系：

1. `mmap(MAP_PRIVATE)` 建立文件私有映射，PTE 初始只读；
2. 写入触发 COW，内核准备私有副本；
3. `madvise(MADV_DONTNEED)` 清掉 PTE，但页缓存页的引用仍在；
4. 另一条写路径（`/proc/self/mem` 或 `ptrace`）写入同一地址；
5. 内核重新建立映射时把可写的私有副本和只读的页缓存页混淆，最终写穿到页缓存。

这不是“某个 PTE 位忘了清”那么简单，而是“COW 决策与另一条写路径的竞态”。

### 6.2 公开 PoC 的分类

| PoC | 写路径 | 触发/清 PTE 的方式 | 备注 |
|---|---|---|---|
| `dirtyc0w.c` | `/proc/self/mem` | 双线程：`madvise(MADV_DONTNEED)` + write | 最经典的 PoC |
| `pokemon.c` | `ptrace(PTRACE_POKEDATA)` | `madvise` 循环 | 不依赖 `/proc/self/mem` |
| `c0w.c` | `ptrace` | SUID root 场景 | 变体 |

它们的共同点：**存在一条不经过用户 PTE 写权限检查的内核写路径**。这正是本 challenge 在 ucore 中要建模的“错误类”。

### 6.3 为什么 ucore 不能直接复现

- 没有文件页缓存，也没有 `mmap(MAP_PRIVATE)` 的文件映射；
- 没有 `/proc/self/mem`；
- 没有 `ptrace`；
- 没有 `madvise(MADV_DONTNEED)`；
- 单核、无抢占，无法制造真实双线程竞态。

因此报告只把公开 PoC 当作“错误模型来源”，不把 ucore 测试称为 CVE 复现。

### 6.4 ucore 中的抽象映射

| Linux/CVE 元素 | ucore COW challenge 中的对应物 |
|---|---|
| 文件私有映射 | 匿名可写 VMA 的 COW 页 |
| 页缓存额外引用 | 共享物理页的 `page_ref > 1` |
| `madvise(DONTNEED)` | 设计中的测试钩子 `cow_sim_zap_pte()`：清 PTE、保留 page ref、flush TLB |
| `/proc/self/mem` / `ptrace` | 设计中的测试钩子 `cow_sim_kernel_write()`：用 `copy_to_user()` 从内核写用户地址 |
| 双线程竞态 | 测试中固定“先 zap，再内核写”的顺序 |
| 仅用户态 fault 被处理 | 只处理用户态 store fault，遗漏 supervisor store fault |

上表中的 `cow_sim_*` 目前只是分析用的设计，不在代码里，也没有对应的已实现测试；不能把它们当作本提交的功能或证据。

### 6.5 可行性推演与当前实现的边界

原报告曾设想：`cow_sim_zap_pte` 清掉 PTE 后，`do_pgfault` 仍能从旧 PTE 找到 COW 标记并完成复制。这个推演与本实现矛盾。`do_pgfault` 在取 PTE 后先检查：

```c
if (!(*pte & PTE_V))
    return -E_FAULT;
```

如果 PTE 真被清掉，处理程序看到的是“页不存在”，不会“从旧 PTE 找到 COW”；用户态进程会以 `-E_FAULT` 退出，内核态写则会 panic。也就是说，当前实现遇到这种注入是安全失败，而不是把共享页写穿。

要模拟“PTE 消失但页缓存引用仍在”，需要额外的测试专用 shadow 结构，例如 `addr -> {page, ref, COW}`，让 `do_pgfault` 在 `!PTE_V` 时查 shadow 表重建 PTE；或者不真正清 PTE、只清 W（但这不忠实于原场景）。本提交没有实现 shadow 表，因此明确区分：

- 已实现并测试：有效 PTE 上的 COW（T1–T7 + `check_cow` 内核自检）；
- 仅设计、未实现：`cow_sim_zap_pte`/`cow_sim_kernel_write` 以及 Dirty COW 注入序列；
- 不能声称：复现了 CVE-2016-5195，或“PTE 清掉后仍能 COW 复制”。

真实 CVE 的抽象错误仍是“另一条写路径绕过 COW 决策”。本实现用 `proc_buffer_access()` 允许 COW 页通过写预检查，并让用户/内核 store fault 统一进入 `do_pgfault`，缩小了这个错误面；但 ucore 没有文件页缓存、`/proc/self/mem`、`ptrace` 和 `madvise`，无法复现真实竞态窗口。

### 6.6 本实现对应的防御点

- 所有 store（用户/内核）统一进入 `do_pgfault`，不假设“只有用户态会触发 COW”；
- `do_pgfault` 重新从页表取 PTE，不信任旧的“可写”假设；
- `user_mem_check` 确认地址属于当前 `mm` 的 VMA，避免内核写任意地址；
- `page_insert` 统一维护引用和 TLB；
- `copy_range` 同时写保护父/子 PTE，避免“只保护一边”的经典错误；
- `proc_buffer_access` 允许 COW 页通过预检查，但不把“预检查通过”当成“已经可写”；
- 失败路径回滚新页，避免泄漏。

这些防御针对的是“有效 COW PTE”路径；6.5 的注入场景没有实现，不能把上述规则外推为“已经防住 Dirty COW”。

### 6.7 用户程序如何预加载

ucore 没有文件系统，用户程序不是运行时从磁盘 `open()` 读取的，而是在构建时嵌入内核镜像：

1. `user/*.c` 由 `user.ld` 链接成 ELF（如 `obj/user/cowtest.out`）；
2. `objcopy -O binary` 转成扁平二进制；
3. 链接脚本/`ld -b binary` 把二进制作为一段数据嵌入内核镜像，生成 `_binary_obj___user_*_out_start` 和 `_size` 符号；
4. 启动时 bootloader 把整个内核镜像加载到 `0x80200000`，用户程序字节就在内核的只读数据段里；
5. 内核执行 `kernel_execve(name, binary, size)`，`do_execve()` 解析 ELF 的 `PT_LOAD` 段，在新的 mm 中建立用户映射、复制段内容并设置入口；此时才建立用户页表。

与常见系统对比：Linux 的 ELF 在文件系统上，`execve` 通过 VFS 打开文件、读 ELF 头、按需缺页装入；ucore 把用户 ELF 直接编进内核镜像，省去文件系统和按需装入，因此 `KERNEL_EXECVE` 的 `binary` 指针直接指向镜像内的只读数据。COW 只发生在 `fork` 复制已有用户页时，与“程序如何进入内存”是两条独立的路径。

## 7. 限制

1. 只实现了匿名页 COW；没有文件映射、swap、页缓存。
2. 单核实现，没有多核 TLB shootdown；真实多核需要 IPI 或其他同步。
3. `do_pgfault` 只接受 store fault；load fault 直接按错误处理，符合本 challenge 的“COW 只由写触发”假设。
4. 没有实现 `madvise`、`/proc/self/mem`、`ptrace`，因此没有真实 CVE 的竞态窗口。
5. 用户态 COW 失败统一 `do_exit(-E_FAULT)`，没有细分 `E_NO_MEM`。
6. 没有实现“COW 页的 swap out/in”；如果以后加入 swap，需要额外处理“COW+swap”状态。
7. 已增加 `cow_kernel_selftest()`，覆盖单页、单子进程、`ref=2`/`ref=1`、复制/不复制等关键断言；但它仍是定向自检，不是形式化证明。T7 只能暴露明显泄漏，不能替代对所有页的全局引用扫描。
8. Dirty COW 的 shadow-PTE 注入没有实现；6.5 已明确哪些是已测试行为、哪些只是设计分析。

## 8. 结论

本实现把 `fork` 的 eager copy 改成“共享 + 写保护 + 缺页复制”，并用统一的 supervisor/user store fault 路径覆盖用户指令、`copy_to_user` 和 `do_wait` 三条写路径。T1–T7 覆盖双向隔离、多子进程、多页、只读保护和引用回收；`cow_kernel_selftest()` 进一步直接验证“fork 后同一物理页、写后分离、最后一个持有者原地提升”。

Dirty COW 分析说明：真实 CVE 依赖文件页缓存和内核替代写路径，ucore 不能直接复现；其抽象错误——**某条写路径绕过 COW 决策**——可以用 shadow 引用建模，但本提交没有实现该注入，只把它作为可行性分析，并明确当前遇到无效 PTE 会返回 `-E_FAULT`，不会假装已经复现 CVE。本实现通过“所有有效 store 都进入 `do_pgfault`、重新验证 PTE、复制后再 `page_insert`”来防御有效 COW 页上的绕过错误。
