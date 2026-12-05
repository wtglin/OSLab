#ifndef __KERN_PROCESS_PROC_H__
#define __KERN_PROCESS_PROC_H__

#include <defs.h>
#include <list.h>
#include <trap.h>
#include <memlayout.h>

// process's state in his life cycle
enum proc_state
{
    PROC_UNINIT = 0, // uninitialized
    PROC_SLEEPING,   // sleeping
    PROC_RUNNABLE,   // runnable(maybe running)
    PROC_ZOMBIE,     // almost dead, and wait parent proc to reclaim his resource
};

struct context
{
    uintptr_t ra;
    uintptr_t sp;
    uintptr_t s0;
    uintptr_t s1;
    uintptr_t s2;
    uintptr_t s3;
    uintptr_t s4;
    uintptr_t s5;
    uintptr_t s6;
    uintptr_t s7;
    uintptr_t s8;
    uintptr_t s9;
    uintptr_t s10;
    uintptr_t s11;
};

#define PROC_NAME_LEN 15
#define MAX_PROCESS 4096
#define MAX_PID (MAX_PROCESS * 2)

extern list_entry_t proc_list;

// 进程控制块（PCB）
struct proc_struct
{
    enum proc_state state;                  // Process state 进程状态
    int pid;                                // Process ID 进程 ID
    int runs;                               // the running times of Proces 该进程被运行的次数
    uintptr_t kstack;                       // Process kernel stack 进程内核栈
    volatile bool need_resched;             // bool value: need to be rescheduled to release CPU? 是否需要重新调度以释放 CPU
    struct proc_struct *parent;             // the parent process 父进程
    struct mm_struct *mm;                   // Process's memory management field 进程的内存管理字段：记录页表、虚拟内存区域等信息
    struct context context;                 // Switch here to run process 进程切换时需要恢复的 CPU 寄存器现场，调度器切换进程时用
    struct trapframe *tf;                   // Trap frame for current interrupt 中断帧
    uintptr_t pgdir;                        // the base addr of Page Directroy Table(PDT) 页目录表基地址
    uint32_t flags;                         // Process flag 
    char name[PROC_NAME_LEN + 1];           // Process name
    list_entry_t list_link;                 // Process link list
    list_entry_t hash_link;                 // Process hash list
    int exit_code;                          // exit code (be sent to parent proc) 退出码，供父进程读取
    uint32_t wait_state;                    // waiting state 等待状态，如等待子进程退出
    struct proc_struct *cptr, *yptr, *optr; // relations between processes 进程之间的关系：cptr 指向子进程，yptr/optr 指向年轻/年长兄弟进程
}; 

#define PF_EXITING 0x00000001 // getting shutdown

#define WT_CHILD (0x00000001 | WT_INTERRUPTED)
#define WT_INTERRUPTED 0x80000000 // the wait state could be interrupted

#define le2proc(le, member) \
    to_struct((le), struct proc_struct, member)

extern struct proc_struct *idleproc, *initproc, *current;

void proc_init(void);
void proc_run(struct proc_struct *proc);
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags);

char *set_proc_name(struct proc_struct *proc, const char *name);
char *get_proc_name(struct proc_struct *proc);
void cpu_idle(void) __attribute__((noreturn));

struct proc_struct *find_proc(int pid);
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf);
int do_exit(int error_code);
int do_yield(void);
int do_execve(const char *name, size_t len, unsigned char *binary, size_t size);
int do_wait(int pid, int *code_store);
int do_kill(int pid);
#endif /* !__KERN_PROCESS_PROC_H__ */
