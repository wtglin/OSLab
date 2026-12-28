#include <unistd.h>
#include <proc.h>
#include <syscall.h>
#include <trap.h>
#include <stdio.h>
#include <pmm.h>
#include <assert.h>
#include <clock.h>
#include <error.h>
#include <vmm.h>

//lab5 请补充你在lab5中的代码

static int sys_exit(uint64_t arg[]);
static int sys_fork(uint64_t arg[]);
static int sys_wait(uint64_t arg[]);
static int sys_exec(uint64_t arg[]);
static int sys_yield(uint64_t arg[]);
static int sys_kill(uint64_t arg[]);
static int sys_getpid(uint64_t arg[]);
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);


static int sys_gettime(uint64_t arg[]){
    return (int)ticks*10;
}
static int sys_lab6_set_priority(uint64_t arg[]){
    uint64_t priority = (uint64_t)arg[0];
    lab6_set_priority(priority);
    return 0;
}
static int (*syscalls[])(uint64_t arg[]) = {
    [SYS_exit]              sys_exit,
    [SYS_fork]              sys_fork,
    [SYS_wait]              sys_wait,
    [SYS_exec]              sys_exec,
    [SYS_yield]             sys_yield,
    [SYS_kill]              sys_kill,
    [SYS_getpid]            sys_getpid,
    [SYS_putc]              sys_putc,
    [SYS_pgdir]             sys_pgdir,
    [SYS_gettime]           sys_gettime,
    [SYS_lab6_set_priority]  sys_lab6_set_priority,
};

#define NUM_SYSCALLS        ((sizeof(syscalls)) / (sizeof(syscalls[0])))

void syscall(void)
{
    struct trapframe *tf = current->tf;
    uint64_t num = tf->gpr.a0;
    uint64_t args[5];

    args[0] = tf->gpr.a1;
    args[1] = tf->gpr.a2;
    args[2] = tf->gpr.a3;
    args[3] = tf->gpr.a4;
    args[4] = tf->gpr.a5;

    if (num >= NUM_SYSCALLS || syscalls[num] == NULL)
    {
        cprintf("unknown syscall %lu\n", (unsigned long)num);
        tf->gpr.a0 = (uintptr_t)(-E_INVAL);
        return;
    }

    tf->gpr.a0 = (uintptr_t)syscalls[num](args);
}

static int sys_exit(uint64_t arg[])
{
    do_exit((int)arg[0]);
    /* do_exit() should not return; keep a fallback so the signature holds. */
    return 0;
}

static int sys_fork(uint64_t arg[])
{
    return do_fork(0, 0, current->tf);
}

static int sys_wait(uint64_t arg[])
{
    if (arg[1] != 0 && current->mm != NULL &&
        !user_mem_check(current->mm, arg[1], sizeof(int), 1))
    {
        return -E_INVAL;
    }
    return do_wait((int)arg[0], (int *)arg[1]);
}

static int sys_exec(uint64_t arg[])
{
    if (current->mm != NULL &&
        (!user_mem_check(current->mm, arg[0], (size_t)arg[1], 0) ||
         !user_mem_check(current->mm, arg[2], (size_t)arg[3], 0)))
    {
        return -E_INVAL;
    }
    return do_execve((const char *)arg[0], (size_t)arg[1],
                     (unsigned char *)arg[2], (size_t)arg[3]);
}

static int sys_yield(uint64_t arg[])
{
    return do_yield();
}

static int sys_kill(uint64_t arg[])
{
    return do_kill((int)arg[0]);
}

static int sys_getpid(uint64_t arg[])
{
    return current->pid;
}

static int sys_putc(uint64_t arg[])
{
    cputchar((int)arg[0]);
    return 0;
}

static int sys_pgdir(uint64_t arg[])
{
    /* This module does not perform a page-table dump; just report success. */
    return 0;
}
