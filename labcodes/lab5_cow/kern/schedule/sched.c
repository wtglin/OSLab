#include <list.h>
#include <sync.h>
#include <proc.h>
#include <sched.h>
#include <assert.h>

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
        {
            proc->state = PROC_RUNNABLE;
            proc->wait_state = 0;
        }
        else
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}

//lab4 请补充你在lab4中的代码

void
schedule(void) {
    bool intr_flag;
    local_intr_save(intr_flag);

    current->need_resched = 0;

    struct proc_struct *next = NULL;
    list_entry_t *start = current == idleproc ? &proc_list : &current->list_link;
    list_entry_t *le = start;

    do {
        le = list_next(le);
        if (le == &proc_list) {
            continue;
        }
        struct proc_struct *proc = le2proc(le, list_link);
        if (proc != current && proc->state == PROC_RUNNABLE) {
            next = proc;
            break;
        }
    } while (le != start);

    if (next == NULL) {
        if (current->state == PROC_RUNNABLE) {
            next = current;
        } else {
            next = idleproc;
        }
    }

    next->runs++;
    if (next != current) {
        proc_run(next);
    }

    local_intr_restore(intr_flag);
}

