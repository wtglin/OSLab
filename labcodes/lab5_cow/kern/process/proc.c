#include <proc.h>
#include <kmalloc.h>
#include <string.h>
#include <sync.h>
#include <pmm.h>
#include <error.h>
#include <sched.h>
#include <elf.h>
#include <vmm.h>
#include <trap.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <unistd.h>
/* ------------- process/thread mechanism design&implementation -------------
(an simplified Linux process/thread mechanism )
introduction:
  ucore implements a simple process/thread mechanism. process contains the independent memory sapce, at least one threads
for execution, the kernel data(for management), processor state (for context switch), files(in lab6), etc. ucore needs to
manage all these details efficiently. In ucore, a thread is just a special kind of process(share process's memory).
------------------------------
process state       :     meaning               -- reason
    PROC_UNINIT     :   uninitialized           -- alloc_proc
    PROC_SLEEPING   :   sleeping                -- try_free_pages, do_wait, do_sleep
    PROC_RUNNABLE   :   runnable(maybe running) -- proc_init, wakeup_proc,
    PROC_ZOMBIE     :   almost dead             -- do_exit
-----------------------------
process state changing:
  alloc_proc                                 RUNNING
      +                                   +--<----<--+
      +                                   + proc_run +
      V                                   +-->---->--+
PROC_UNINIT -- proc_init/wakeup_proc --> PROC_RUNNABLE -- try_free_pages/do_wait/do_sleep --> PROC_SLEEPING --
                                           A      +                                                           +
                                           |      +--- do_exit --> PROC_ZOMBIE                                +
                                           +                                                                  +
                                           -----------------------wakeup_proc----------------------------------
-----------------------------
process relations
parent:           proc->parent  (proc is children)
children:         proc->cptr    (proc is parent)
older sibling:    proc->optr    (proc is younger sibling)
younger sibling:  proc->yptr    (proc is older sibling)
-----------------------------
related syscall for process:
SYS_exit        : process exit,                           -->do_exit
SYS_fork        : create child process, dup mm            -->do_fork-->wakeup_proc
SYS_wait        : wait process                            -->do_wait
SYS_exec        : after fork, process execute a program   -->load a program and refresh the mm
SYS_clone       : create child thread                     -->do_fork-->wakeup_proc
SYS_yield       : process flag itself need resecheduling, -- proc->need_sched=1, then scheduler will rescheule this process
SYS_sleep       : process sleep                           -->do_sleep
SYS_kill        : kill process                            -->do_kill-->proc->flags |= PF_EXITING
                                                                 -->wakeup_proc-->do_wait-->do_exit
SYS_getpid      : get the process's pid
*/
// the process set's list
list_entry_t proc_list;
#define HASH_SHIFT 10
#define HASH_LIST_SIZE (1 << HASH_SHIFT)
#define pid_hashfn(x) (hash32(x, HASH_SHIFT))
// has list for process set based on pid
static list_entry_t hash_list[HASH_LIST_SIZE];
// idle proc
struct proc_struct *idleproc = NULL;
// init proc
struct proc_struct *initproc = NULL;
// current proc
struct proc_struct *current = NULL;
static int nr_process = 0;
void kernel_thread_entry(void);
void forkrets(struct trapframe *tf);
void switch_to(struct context *from, struct context *to);
//lab4 请补充你在lab4中的代码
static int init_main(void *arg);
//lab5 function2 2411153 update alloc_proc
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
    }
    return proc;
}
// set_proc_name - set the name of proc
char *
set_proc_name(struct proc_struct *proc, const char *name)
{
    memset(proc->name, 0, sizeof(proc->name));
    return memcpy(proc->name, name, PROC_NAME_LEN);
}
// get_proc_name - get the name of proc
char *
get_proc_name(struct proc_struct *proc)
{
    static char name[PROC_NAME_LEN + 1];
    memset(name, 0, sizeof(name));
    return memcpy(name, proc->name, PROC_NAME_LEN);
}
// set_links - set the relation links of process
static void
set_links(struct proc_struct *proc)
{
    list_add(&proc_list, &(proc->list_link));
    proc->yptr = NULL;
    if ((proc->optr = proc->parent->cptr) != NULL)
    {
        proc->optr->yptr = proc;
    }
    proc->parent->cptr = proc;
    nr_process++;
}
// remove_links - clean the relation links of process
static void
remove_links(struct proc_struct *proc)
{
    list_del(&(proc->list_link));
    if (proc->optr != NULL)
    {
        proc->optr->yptr = proc->yptr;
    }
    if (proc->yptr != NULL)
    {
        proc->yptr->optr = proc->optr;
    }
    else
    {
        proc->parent->cptr = proc->optr;
    }
    nr_process--;
}
// get_pid - alloc a unique pid for process
static int
get_pid(void)
{
    static_assert(MAX_PID > MAX_PROCESS);
    struct proc_struct *proc;
    list_entry_t *list = &proc_list, *le;
    static int next_safe = MAX_PID, last_pid = MAX_PID;
    if (++last_pid >= MAX_PID)
    {
        last_pid = 1;
        goto inside;
    }
    if (last_pid >= next_safe)
    {
    inside:
        next_safe = MAX_PID;
    repeat:
        le = list;
        while ((le = list_next(le)) != list)
        {
            proc = le2proc(le, list_link);
            if (proc->pid == last_pid)
            {
                if (++last_pid >= next_safe)
                {
                    if (last_pid >= MAX_PID)
                    {
                        last_pid = 1;
                    }
                    next_safe = MAX_PID;
                    goto repeat;
                }
            }
            else if (proc->pid > last_pid && next_safe > proc->pid)
            {
                next_safe = proc->pid;
            }
        }
    }
    return last_pid;
}
// forkret -- the first kernel entry point of a new thread/process
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
}
// hash_proc - add proc into proc hash_list
static void
hash_proc(struct proc_struct *proc)
{
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
}
// unhash_proc - delete proc from proc hash_list
static void
unhash_proc(struct proc_struct *proc)
{
    list_del(&(proc->hash_link));
}
// find_proc - find proc frome proc hash_list according to pid
struct proc_struct *
find_proc(int pid)
{
    if (0 < pid && pid < MAX_PID)
    {
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
        while ((le = list_next(le)) != list)
        {
            struct proc_struct *proc = le2proc(le, hash_link);
            if (proc->pid == pid)
            {
                return proc;
            }
        }
    }
    return NULL;
}
//lab5 function2 2411153 update kernel_thread
int
kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags)
{
    struct trapframe tf = {0};
    tf.gpr.s0 = (uintptr_t)fn;
    tf.gpr.s1 = (uintptr_t)arg;
    tf.epc = (uintptr_t)kernel_thread_entry;
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
}
// setup_kstack - alloc pages with size KSTACKPAGE as process kernel stack
static int
setup_kstack(struct proc_struct *proc)
{
    struct Page *page = alloc_pages(KSTACKPAGE);
    if (page != NULL)
    {
        proc->kstack = (uintptr_t)page2kva(page);
        return 0;
    }
    return -E_NO_MEM;
}
// put_kstack - free the memory space of process kernel stack
static void
put_kstack(struct proc_struct *proc)
{
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
}
// setup_pgdir - alloc one page as PDT
static int
setup_pgdir(struct mm_struct *mm)
{
    struct Page *page;
    if ((page = alloc_page()) == NULL)
    {
        return -E_NO_MEM;
    }
    pde_t *pgdir = page2kva(page);
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
    mm->pgdir = pgdir;
    return 0;
}
// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
    free_page(kva2page(mm->pgdir));
}
static void
copy_thread(struct proc_struct *proc, uintptr_t stack, struct trapframe *tf)
{
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
    *proc->tf = *tf;
    proc->tf->gpr.a0 = 0;
    proc->tf->gpr.sp = stack == 0 ? (uintptr_t)proc->tf : stack;
    proc->context.sp = (uintptr_t)proc->tf;
    proc->context.ra = (uintptr_t)forkret;
}
//lab5 function3 2411153 update copy_mm
static int
copy_mm(uint32_t clone_flags, struct proc_struct *proc)
{
    struct mm_struct *from = current->mm;
    if (from == NULL)
        return 0;
    struct mm_struct *mm = from;
    if (!(clone_flags & CLONE_VM))
    {
        mm = mm_create();
        if (mm == NULL)
            return -E_NO_MEM;
        int ret = setup_pgdir(mm);
        if (ret != 0)
        {
            mm_destroy(mm);
            return ret;
        }
        lock_mm(from);
        ret = dup_mmap(mm, from);
        unlock_mm(from);
        if (ret != 0)
        {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
            return ret;
        }
        asm volatile ("fence.i" ::: "memory");
    }
    mm_count_inc(mm);
    proc->mm = mm;
    proc->pgdir = PADDR(mm->pgdir);
    return 0;
}
//lab5 function2 2411153
// user_mem_check checks VMA permissions. Only the top of the stack VMA
// is backed by pages, so check the actual mappings before touching a buffer.
static bool
proc_buffer_access(struct mm_struct *mm, const void *buf, size_t size, bool write)
{
    uintptr_t addr = (uintptr_t)buf;
    if (!user_mem_check(mm, addr, size, write))
        return 0;
    if (mm != NULL)
    {
        uintptr_t mask = PTE_V | PTE_U;
        for (uintptr_t va = ROUNDDOWN(addr, PGSIZE); va < addr + size; va += PGSIZE)
        {
            pte_t *pte = get_pte(mm->pgdir, va, 0);
            if (pte == NULL || (*pte & mask) != mask)
                return 0;
            // A write may go through a writable PTE or a COW PTE; the COW
            // case is completed by do_pgfault in supervisor mode.
            if (write) {
                if (!(*pte & (PTE_W | PTE_COW)))
                    return 0;
            } else if (!(*pte & PTE_R)) {
                return 0;
            }
        }
    }
    return 1;
}
static int
load_icode(unsigned char *binary, size_t size)
{
    struct elfhdr elf;
    if (size < sizeof(elf))
        return -E_INVAL_ELF;
    memcpy(&elf, binary, sizeof(elf));
    if (elf.e_magic != ELF_MAGIC || elf.e_phentsize != sizeof(struct proghdr) ||
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / elf.e_phentsize)
        return -E_INVAL_ELF;
    struct mm_struct *mm = mm_create();
    if (mm == NULL)
        return -E_NO_MEM;
    int ret = setup_pgdir(mm);
    if (ret != 0)
        goto destroy_mm;
    const uintptr_t stack_base = USTACKTOP - USTACKSIZE;
    // ELF loadable segments are ordered by virtual address.
    uintptr_t next_page = USERBASE;
    bool entry_in_text = 0;
    for (unsigned int i = 0; i < elf.e_phnum; ++i)
    {
        struct proghdr ph;
        memcpy(&ph, binary + elf.e_phoff + i * sizeof(ph), sizeof(ph));
        if (ph.p_type != ELF_PT_LOAD)
            continue;
        ret = -E_INVAL_ELF;
        if (ph.p_filesz > ph.p_memsz)
            goto unmap;
        if (ph.p_memsz == 0)
            continue;
        if (ph.p_offset > size || ph.p_filesz > size - ph.p_offset ||
            ph.p_va < next_page || ph.p_va >= stack_base ||
            ph.p_memsz > stack_base - ph.p_va)
            goto unmap;
        uintptr_t end = ph.p_va + ph.p_memsz;
        uintptr_t file_end = ph.p_va + ph.p_filesz;
        next_page = ROUNDUP(end, PGSIZE);
        uint32_t flags = 0, perm = PTE_U;
        if (ph.p_flags & ELF_PF_R)
        {
            flags |= VM_READ;
            perm |= PTE_R;
        }
        if (ph.p_flags & ELF_PF_W)
        {
            flags |= VM_WRITE;
            perm |= PTE_R | PTE_W;
        }
        if (ph.p_flags & ELF_PF_X)
        {
            flags |= VM_EXEC;
            perm |= PTE_X;
            if (ph.p_va <= elf.e_entry && elf.e_entry < end)
                entry_in_text = 1;
        }
        if (flags == 0)
            goto unmap;
        ret = mm_map(mm, ph.p_va, ph.p_memsz, flags, NULL);
        if (ret != 0)
            goto unmap;
        for (uintptr_t va = ROUNDDOWN(ph.p_va, PGSIZE); va < end; va += PGSIZE)
        {
            struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
            if (page == NULL)
                goto no_mem;
            unsigned char *dst = page2kva(page);
            memset(dst, 0, PGSIZE);
            uintptr_t lo = va < ph.p_va ? ph.p_va : va;
            uintptr_t hi = va + PGSIZE < file_end ? va + PGSIZE : file_end;
            if (lo < hi)
                memcpy(dst + (lo - va), binary + ph.p_offset + (lo - ph.p_va), hi - lo);
        }
    }
    if (!entry_in_text)
    {
        ret = -E_INVAL_ELF;
        goto unmap;
    }
    ret = mm_map(mm, stack_base, USTACKSIZE, VM_STACK | VM_READ | VM_WRITE, NULL);
    if (ret != 0)
        goto unmap;
    for (uintptr_t va = USTACKTOP - 4 * PGSIZE; va < USTACKTOP; va += PGSIZE)
    {
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, PTE_U | PTE_R | PTE_W);
        if (page == NULL)
            goto no_mem;
        memset(page2kva(page), 0, PGSIZE);
    }
    bool intr_flag;
    local_intr_save(intr_flag);
    mm_count_inc(mm);
    current->mm = mm;
    current->pgdir = PADDR(mm->pgdir);
    lsatp(current->pgdir);
    flush_tlb();
    asm volatile ("fence.i" ::: "memory");
    struct trapframe *tf = current->tf;
    memset(tf, 0, sizeof(*tf));
    tf->epc = elf.e_entry;
    tf->gpr.sp = USTACKTOP;
    tf->status = (read_csr(sstatus) | SSTATUS_SUM | SSTATUS_SPIE) &
                 ~(SSTATUS_SPP | SSTATUS_SIE);
    local_intr_restore(intr_flag);
    return 0;
no_mem:
    ret = -E_NO_MEM;
unmap:
    exit_mmap(mm);
    put_pgdir(mm);
destroy_mm:
    mm_destroy(mm);
    return ret;
}
int
do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    struct mm_struct *old = current->mm;
    char saved_name[PROC_NAME_LEN + 1] = {0};
    if (len > PROC_NAME_LEN)
        len = PROC_NAME_LEN;
    if (!proc_buffer_access(old, name, len, 0) ||
        !proc_buffer_access(old, binary, size, 0))
        return -E_INVAL;
    memcpy(saved_name, name, len);
    struct Page *image = NULL;
    size_t image_pages = 0;
    if (old != NULL)
    {
        image_pages = ROUNDUP(size, PGSIZE) / PGSIZE;
        image = alloc_pages(image_pages);
        if (image == NULL)
            return -E_NO_MEM;
        memcpy(page2kva(image), binary, size);
        binary = page2kva(image);
        bool intr_flag;
        local_intr_save(intr_flag);
        current->pgdir = boot_pgdir_pa;
        lsatp(current->pgdir);
        flush_tlb();
        current->mm = NULL;
        int remaining = mm_count_dec(old);
        local_intr_restore(intr_flag);
        if (remaining == 0)
        {
            exit_mmap(old);
            put_pgdir(old);
            mm_destroy(old);
        }
    }
    int ret = load_icode(binary, size);
    if (image != NULL)
        free_pages(image, image_pages);
    if (ret == 0)
        set_proc_name(current, saved_name);
    else if (image_pages != 0)
        return do_exit(ret);
    return ret;
}
static int
kernel_execve(const char *name, unsigned char *binary, size_t size)
{
    // copy_thread starts the supervisor thread with sp below this frame.
    struct trapframe *frame = (struct trapframe *)(current->kstack + KSTACKSIZE) - 1;
    struct trapframe *previous = current->tf;
    bool intr_flag;
    local_intr_save(intr_flag);
    current->tf = frame;
    int ret = do_execve(name, strlen(name), binary, size);
    if (ret == 0)
        forkrets(frame);
    current->tf = previous;
    local_intr_restore(intr_flag);
    return ret;
}
int
do_wait(int pid, int *code_store)
{
    if (code_store != NULL &&
        !proc_buffer_access(current->mm, code_store, sizeof(*code_store), 1))
        return -E_INVAL;
    for (;;)
    {
        bool intr_flag, has_child = 0;
        local_intr_save(intr_flag);
        if (current->flags & PF_EXITING)
        {
            local_intr_restore(intr_flag);
            return do_exit(-E_KILLED);
        }
        for (struct proc_struct *child = current->cptr; child != NULL; child = child->optr)
        {
            if (pid != 0 && pid != child->pid)
                continue;
            has_child = 1;
            if (child->state == PROC_ZOMBIE)
            {
                if (code_store != NULL)
                    memcpy(code_store, &child->exit_code, sizeof(*code_store));
                unhash_proc(child);
                remove_links(child);
                local_intr_restore(intr_flag);
                put_kstack(child);
                kfree(child);
                return 0;
            }
        }
        if (!has_child)
        {
            local_intr_restore(intr_flag);
            return -E_BAD_PROC;
        }
        current->state = PROC_SLEEPING;
        current->wait_state = WT_CHILD;
        schedule();
        local_intr_restore(intr_flag);
    }
}
//lab5 function3 2411153
int
do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
    if (nr_process >= MAX_PROCESS)
        return -E_NO_FREE_PROC;
    struct proc_struct *proc = alloc_proc();
    if (proc == NULL)
        return -E_NO_MEM;
    proc->parent = current;
    int ret = setup_kstack(proc);
    if (ret != 0)
        goto free_proc;
    ret = copy_mm(clone_flags, proc);
    if (ret != 0)
        goto free_stack;
    if (stack == 0 && !(tf->status & SSTATUS_SPP))
        stack = tf->gpr.sp;
    copy_thread(proc, stack, tf);
    bool intr_flag;
    local_intr_save(intr_flag);
    // Acquiring the source mm lock can schedule another fork.
    if (nr_process >= MAX_PROCESS)
    {
        struct mm_struct *mm = proc->mm;
        if (mm != NULL && mm_count_dec(mm) == 0)
        {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }
        local_intr_restore(intr_flag);
        ret = -E_NO_FREE_PROC;
        goto free_stack;
    }
    int pid = proc->pid = get_pid();
    hash_proc(proc);
    set_links(proc);
    wakeup_proc(proc);
    local_intr_restore(intr_flag);
    return pid;
free_stack:
    put_kstack(proc);
free_proc:
    kfree(proc);
    return ret;
}
//lab5 function4 2411153
int
do_exit(int error_code)
{
    if (current == idleproc || current == initproc)
        panic("do_exit: system process %d attempted to exit.\n", current->pid);
    bool intr_flag;
    struct mm_struct *mm = current->mm;
    if (mm != NULL)
    {
        local_intr_save(intr_flag);
        current->pgdir = boot_pgdir_pa;
        lsatp(current->pgdir);
        flush_tlb();
        current->mm = NULL;
        int remaining = mm_count_dec(mm);
        local_intr_restore(intr_flag);
        if (remaining == 0)
        {
            exit_mmap(mm);
            put_pgdir(mm);
            mm_destroy(mm);
        }
    }
    local_intr_save(intr_flag);
    current->exit_code = error_code;
    current->state = PROC_ZOMBIE;
    if (current->parent->wait_state == WT_CHILD)
        wakeup_proc(current->parent);
    while (current->cptr != NULL)
    {
        struct proc_struct *child = current->cptr;
        current->cptr = child->optr;
        if (current->cptr != NULL)
            current->cptr->yptr = NULL;
        child->parent = initproc;
        child->yptr = NULL;
        child->optr = initproc->cptr;
        if (child->optr != NULL)
            child->optr->yptr = child;
        initproc->cptr = child;
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
            wakeup_proc(initproc);
    }
    local_intr_restore(intr_flag);
    schedule();
    panic("do_exit: zombie process %d resumed.\n", current->pid);
}
int
do_yield(void)
{
    current->need_resched = 1;
    return 0;
}
int
do_kill(int pid)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    struct proc_struct *proc = find_proc(pid);
    int ret;
    if (proc == NULL)
        ret = -E_INVAL;
    else if (proc->flags & PF_EXITING)
        ret = -E_KILLED;
    else
    {
        proc->flags |= PF_EXITING;
        if (proc->state == PROC_SLEEPING && (proc->wait_state & WT_INTERRUPTED))
            wakeup_proc(proc);
        ret = 0;
    }
    local_intr_restore(intr_flag);
    return ret;
}
#define __KERNEL_EXECVE(name, binary, size) ({           \
    cprintf("kernel_execve: pid = %d, name = \"%s\".\n", \
            current->pid, name);                         \
    kernel_execve(name, binary, (size_t)(size));         \
})
#define KERNEL_EXECVE(x) ({                                    \
    extern unsigned char _binary_obj___user_##x##_out_start[], \
        _binary_obj___user_##x##_out_size[];                   \
    __KERNEL_EXECVE(#x, _binary_obj___user_##x##_out_start,    \
                    _binary_obj___user_##x##_out_size);        \
})
#define __KERNEL_EXECVE2(x, xstart, xsize) ({   \
    extern unsigned char xstart[], xsize[];     \
    __KERNEL_EXECVE(#x, xstart, (size_t)xsize); \
})
#define KERNEL_EXECVE2(x, xstart, xsize) __KERNEL_EXECVE2(x, xstart, xsize)
//lab5 function2 2411153
static int
user_main(void *arg)
{
#ifdef TEST
    int ret = KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    int ret = KERNEL_EXECVE(exit);
#endif
    panic("user_main: kernel_execve returned %d.\n", ret);
}
#ifdef COW_KERNEL_TEST
// Kernel-level COW checks: inspect the actual PTE/page identity around
// dup_mmap() and a simulated write fault.  This is the check that a pure
// user-space test cannot make.
static int
cow_kernel_selftest(void)
{
    const uintptr_t va = 0x10000000;
    struct mm_struct *parent = mm_create();
    struct mm_struct *child = mm_create();
    if (parent == NULL || child == NULL)
        panic("check_cow: mm_create failed");
    if (setup_pgdir(parent) != 0 || setup_pgdir(child) != 0)
        panic("check_cow: setup_pgdir failed");
    if (mm_map(parent, va, PGSIZE, VM_READ | VM_WRITE, NULL) != 0)
        panic("check_cow: mm_map failed");
    struct Page *page = alloc_page();
    if (page == NULL)
        panic("check_cow: alloc_page failed");
    memset(page2kva(page), 0x5A, PGSIZE);
    if (page_insert(parent->pgdir, page, va,
                    PTE_U | PTE_R | PTE_W | PTE_V) != 0)
        panic("check_cow: page_insert failed");
    assert(page_ref(page) == 1);
    // This is exactly the copy path used by fork().
    if (dup_mmap(child, parent) != 0)
        panic("check_cow: dup_mmap failed");
    pte_t *ppte = get_pte(parent->pgdir, va, 0);
    pte_t *cpte = get_pte(child->pgdir, va, 0);
    assert(ppte != NULL && cpte != NULL);
    assert((*ppte & PTE_V) && (*cpte & PTE_V));
    assert(pte2page(*ppte) == page && pte2page(*cpte) == page);
    assert((*ppte & PTE_W) == 0 && (*ppte & PTE_COW));
    assert((*cpte & PTE_W) == 0 && (*cpte & PTE_COW));
    assert(page_ref(page) == 2);
    cprintf("check_cow: fork shares one page, both PTEs are COW, ref=2.\n");
    // Parent is the first writer: it must get a different physical page.
    assert(do_pgfault(parent, CAUSE_STORE_PAGE_FAULT, va) == 0);
    ppte = get_pte(parent->pgdir, va, 0);
    assert(ppte != NULL && (*ppte & PTE_V));
    assert((*ppte & PTE_W) && ((*ppte & PTE_COW) == 0));
    struct Page *parent_page = pte2page(*ppte);
    assert(parent_page != page);
    assert(page_ref(parent_page) == 1);
    assert(page_ref(page) == 1);
    assert(memcmp(page2kva(parent_page), page2kva(page), PGSIZE) == 0);
    cprintf("check_cow: first write gets a private physical page.\n");
    // Drop the parent's mapping.  The child is now the last holder of page;
    // its write must flip the PTE in place, without allocating a new page.
    page_remove(parent->pgdir, va);
    assert(page_ref(page) == 1);
    assert(do_pgfault(child, CAUSE_STORE_PAGE_FAULT, va) == 0);
    cpte = get_pte(child->pgdir, va, 0);
    assert(cpte != NULL && (*cpte & PTE_V));
    assert((*cpte & PTE_W) && ((*cpte & PTE_COW) == 0));
    assert(pte2page(*cpte) == page);
    assert(page_ref(page) == 1);
    cprintf("check_cow: last holder keeps its physical page (no copy).\n");
    exit_mmap(child);
    put_pgdir(child);
    mm_destroy(child);
    exit_mmap(parent);
    put_pgdir(parent);
    mm_destroy(parent);
    cprintf("check_cow() succeeded!\n");
    return 0;
}
#endif
// SLOB retains freed heap pages. Page references track live mappings and
// page tables without counting that allocator cache as a process resource.
static size_t
managed_page_refs(void)
{
    size_t refs = 0;
    for (size_t i = 0; i < npage - nbase; ++i)
        refs += page_ref(&pages[i]);
    return refs;
}
static int
init_main(void *arg)
{
#ifdef COW_KERNEL_TEST
    cow_kernel_selftest();
#endif
    size_t initial_refs = managed_page_refs();
    int pid = kernel_thread(user_main, NULL, 0);
    if (pid < 0)
        panic("init_main: failed to create user thread (%d).\n", pid);
    int ret;
    while ((ret = do_wait(0, NULL)) == 0)
        continue;
    assert(ret == -E_BAD_PROC && current == initproc && initproc->cptr == NULL);
    assert(idleproc->cptr == initproc && initproc->parent == idleproc);
    assert(initproc->optr == NULL && initproc->yptr == NULL && nr_process == 2);
    assert(list_next(&proc_list) == &initproc->list_link &&
           list_next(&initproc->list_link) == &proc_list);
    cprintf("all user-mode processes have quit.\n");
    assert(managed_page_refs() == initial_refs);
    cprintf("init check memory pass.\n");
    for (;;)
    {
        current->state = PROC_SLEEPING;
        schedule();
    }
}
void
proc_init(void)
{
    static const char idle_name[PROC_NAME_LEN + 1] = "idle";
    static const char init_name[PROC_NAME_LEN + 1] = "init";
    list_init(&proc_list);
    for (int i = 0; i < HASH_LIST_SIZE; i++)
    {
        list_init(&hash_list[i]);
    }
    idleproc = alloc_proc();
    if (idleproc == NULL)
    {
        panic("proc_init: failed to allocate idle PCB.\n");
    }
    idleproc->pid = 0;
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->state = PROC_RUNNABLE;
    idleproc->need_resched = 1;
    set_proc_name(idleproc, idle_name);
    current = idleproc;
    nr_process++;
    int pid = kernel_thread(init_main, "Hello world!!", 0);
    if (pid < 0)
    {
        panic("proc_init: failed to create init thread (%d).\n", pid);
    }
    initproc = find_proc(pid);
    if (initproc == NULL)
    {
        panic("proc_init: failed to find init thread (pid %d).\n", pid);
    }
    set_proc_name(initproc, init_name);
}
void
proc_run(struct proc_struct *proc) {
    if (proc == current) {
        return;
    }
    struct proc_struct *prev = current;
    struct proc_struct *next = proc;
    bool intr_flag;
    local_intr_save(intr_flag);
    current = next;
    lsatp(next->pgdir);
    flush_tlb();
    switch_to(&prev->context, &next->context);
    local_intr_restore(intr_flag);
}
void
cpu_idle(void) {
    while (1) {
        current->need_resched = 1;
        schedule();
    }
}
