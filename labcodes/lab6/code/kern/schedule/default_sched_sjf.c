#include <list.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

#define SJF_DEFAULT_BURST_TICKS 5U

static void SJF_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
}

static void SJF_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(list_empty(&proc->run_link) && proc->rq == NULL);

    list_add_before(&rq->run_list, &proc->run_link);
    proc->rq = rq;
    rq->proc_num++;
}

static void SJF_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);

    list_del_init(&proc->run_link);
    proc->rq = NULL;
    rq->proc_num--;
}

static uint32_t sjf_estimated_ticks(const struct proc_struct *proc)
{
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
}

static struct proc_struct *SJF_pick_next(struct run_queue *rq)
{
    list_entry_t *head = &rq->run_list;
    if (list_empty(head))
    {
        return NULL;
    }

    list_entry_t *entry = list_next(head);
    struct proc_struct *best = le2proc(entry, run_link);
    uint32_t best_ticks = sjf_estimated_ticks(best);

    for (entry = list_next(entry); entry != head; entry = list_next(entry))
    {
        struct proc_struct *proc = le2proc(entry, run_link);
        uint32_t ticks = sjf_estimated_ticks(proc);
        if (ticks < best_ticks)
        {
            best = proc;
            best_ticks = ticks;
        }
    }
    return best;
}

static void SJF_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    // A shorter ready job takes effect at the next scheduling point.
    (void)rq;
    (void)proc;
}

struct sched_class sjf_sched_class = {
    .name = "sjf_scheduler",
    .init = SJF_init,
    .enqueue = SJF_enqueue,
    .dequeue = SJF_dequeue,
    .pick_next = SJF_pick_next,
    .proc_tick = SJF_proc_tick,
};
