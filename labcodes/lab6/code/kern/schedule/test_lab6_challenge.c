#include <assert.h>
#include <default_sched.h>
#include <proc.h>
#include <stdio.h>
#include <string.h>

enum scheduler_id { RR, STRIDE, FIFO, SJF, SCHEDULER_COUNT };

static const struct sched_class *const schedulers[SCHEDULER_COUNT] = {
    [RR] = &default_sched_class,
    [STRIDE] = &stride_sched_class,
    [FIFO] = &fifo_sched_class,
    [SJF] = &sjf_sched_class,
};

#define WORKLOAD_TASKS 3
#define WINDOW_TICKS 1200

struct workload_task {
    int arrival_tick;
    int burst_ticks;
    uint32_t estimated_ticks;
    uint32_t priority;
};

struct workload {
    const char *name;
    struct workload_task tasks[WORKLOAD_TASKS];
    int time_slice;
    int window_ticks;
};

struct task_result {
    int first_tick;
    int completion_tick;
    int cpu_ticks;
};

struct workload_result {
    struct task_result tasks[WORKLOAD_TASKS];
    char dispatch_order[WINDOW_TICKS + 1];
    int dispatch_count;
    int switches;
    int total_response;
    int total_wait;
    int total_turnaround;
};

static void init_test_queue(const struct sched_class *scheduler,
                            struct run_queue *rq, int time_slice)
{
    memset(rq, 0, sizeof(*rq));
    scheduler->init(rq);
    rq->max_time_slice = time_slice;
}

static void init_test_proc(struct proc_struct *proc, int pid)
{
    memset(proc, 0, sizeof(*proc));
    proc->pid = pid;
    proc->state = PROC_RUNNABLE;
    list_init(&proc->run_link);
    skew_heap_init(&proc->lab6_run_pool);
}

static void expect_dispatch(const struct sched_class *scheduler,
                            struct run_queue *rq, struct proc_struct *expected)
{
    unsigned int queued = rq->proc_num;
    struct proc_struct *next = scheduler->pick_next(rq);
    assert(next == expected && next->rq == rq && rq->proc_num == queued);
    scheduler->dequeue(rq, next);
    assert(next->rq == NULL && rq->proc_num == queued - 1);
}

static void test_scheduler_callbacks(void)
{
    struct run_queue rq;
    struct proc_struct procs[4];

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        const struct sched_class *scheduler = schedulers[i];
        init_test_queue(scheduler, &rq, MAX_TIME_SLICE);
        init_test_proc(&procs[0], 1);
        assert(rq.proc_num == 0 && scheduler->pick_next(&rq) == NULL);
        assert(rq.proc_num == 0);
        for (int dispatch = 0; dispatch < 2; dispatch++) {
            scheduler->enqueue(&rq, &procs[0]);
            assert(procs[0].rq == &rq && rq.proc_num == 1);
            expect_dispatch(scheduler, &rq, &procs[0]);
            assert(scheduler->pick_next(&rq) == NULL);
        }
        init_test_queue(scheduler, &rq, MAX_TIME_SLICE);
        init_test_proc(&procs[0], 1);
        procs[0].time_slice = 1;
        procs[0].need_resched = 0;
        scheduler->proc_tick(&rq, &procs[0]);
        bool preemptive = i == RR || i == STRIDE;
        assert(procs[0].time_slice == (preemptive ? 0 : 1));
        assert(procs[0].need_resched == preemptive);
    }

    const struct sched_class *const queue_schedulers[] = {schedulers[RR], schedulers[FIFO]};
    for (int i = 0; i < 2; i++) {
        const struct sched_class *scheduler = queue_schedulers[i];
        init_test_queue(scheduler, &rq, MAX_TIME_SLICE);
        for (int task = 0; task < 3; task++) {
            init_test_proc(&procs[task], task + 1);
        }
        procs[1].time_slice = 2;
        for (int task = 0; task < 3; task++) {
            scheduler->enqueue(&rq, &procs[task]);
        }
        expect_dispatch(scheduler, &rq, &procs[0]);
        procs[0].time_slice = 0;
        scheduler->enqueue(&rq, &procs[0]);
        if (scheduler == schedulers[RR]) {
            assert(procs[0].time_slice == MAX_TIME_SLICE);
            assert(procs[1].time_slice == 2);
        }
        expect_dispatch(scheduler, &rq, &procs[1]);
        expect_dispatch(scheduler, &rq, &procs[2]);
        expect_dispatch(scheduler, &rq, &procs[0]);
    }

    const struct sched_class *sjf = schedulers[SJF];
    const uint32_t estimates[] = {8, 3, 3, 0};
    init_test_queue(sjf, &rq, MAX_TIME_SLICE);
    for (int task = 0; task < 4; task++) {
        init_test_proc(&procs[task], task + 1);
        procs[task].sjf_burst_ticks = estimates[task];
        sjf->enqueue(&rq, &procs[task]);
    }
    expect_dispatch(sjf, &rq, &procs[1]);
    expect_dispatch(sjf, &rq, &procs[2]);
    expect_dispatch(sjf, &rq, &procs[3]);
    expect_dispatch(sjf, &rq, &procs[0]);

    const struct sched_class *stride = schedulers[STRIDE];
    init_test_queue(stride, &rq, MAX_TIME_SLICE);
    init_test_proc(&procs[0], 1);
    init_test_proc(&procs[1], 2);
    procs[0].lab6_priority = 2;
    procs[1].lab6_priority = 1;
    procs[1].lab6_stride = 100;
    stride->enqueue(&rq, &procs[0]);
    stride->enqueue(&rq, &procs[1]);
    struct proc_struct *next = stride->pick_next(&rq);
    assert(next == &procs[0] && next->rq == &rq && rq.proc_num == 2);
    assert(next->lab6_stride == 0x7fffffffU / 2);
    stride->dequeue(&rq, next);
    assert(next->rq == NULL && rq.proc_num == 1);
    expect_dispatch(stride, &rq, &procs[1]);
}

static void run_scheduler_workload(const struct sched_class *scheduler,
                                   const struct workload *workload,
                                   struct workload_result *result)
{
    struct run_queue rq;
    struct proc_struct procs[WORKLOAD_TASKS];
    int last_arrival = 0;
    int total_burst = 0;

    init_test_queue(scheduler, &rq, workload->time_slice);
    memset(result, 0, sizeof(*result));
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
        const struct workload_task *task = &workload->tasks[i];
        init_test_proc(&procs[i], i + 1);
        procs[i].sjf_burst_ticks = task->estimated_ticks;
        procs[i].lab6_priority = task->priority;
        result->tasks[i].first_tick = -1;
        result->tasks[i].completion_tick = -1;
        if (task->arrival_tick > last_arrival) {
            last_arrival = task->arrival_tick;
        }
        total_burst += task->burst_ticks;
    }

    // Even if the CPU idles before an arrival, all work fits by this bound.
    int end_tick = workload->window_ticks > 0 ? workload->window_ticks : last_arrival + total_burst;
    int completed = 0;
    struct proc_struct *running = NULL;
    struct proc_struct *previous = NULL;

    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
        for (int i = 0; i < WORKLOAD_TASKS; i++) {
            if (workload->tasks[i].arrival_tick == tick) {
                scheduler->enqueue(&rq, &procs[i]);
            }
        }
        if (running != NULL && running->need_resched) {
            // Arrivals on this tick are already queued ahead of the expired task.
            running->need_resched = 0;
            scheduler->enqueue(&rq, running);
            running = NULL;
        }
        if (running == NULL) {
            running = scheduler->pick_next(&rq);
            if (running != NULL) {
                scheduler->dequeue(&rq, running);
                int task = running - procs;
                assert(result->dispatch_count < WINDOW_TICKS);
                result->dispatch_order[result->dispatch_count++] = 'A' + task;
                if (result->tasks[task].first_tick < 0) {
                    result->tasks[task].first_tick = tick;
                }
                if (previous != NULL && previous != running) {
                    result->switches++;
                }
            }
        }
        previous = running;
        if (running == NULL) {
            continue;
        }

        int task = running - procs;
        struct task_result *stats = &result->tasks[task];
        stats->cpu_ticks++;
        scheduler->proc_tick(&rq, running);
        if (stats->cpu_ticks == workload->tasks[task].burst_ticks) {
            stats->completion_tick = tick + 1;
            completed++;
            running = NULL;
        }
    }

    if (workload->window_ticks == 0) {
        assert(completed == WORKLOAD_TASKS && rq.proc_num == 0);
    }
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
        const struct task_result *stats = &result->tasks[i];
        if (stats->completion_tick >= 0) {
            int turnaround = stats->completion_tick - workload->tasks[i].arrival_tick;
            result->total_response += stats->first_tick - workload->tasks[i].arrival_tick;
            result->total_wait += turnaround - stats->cpu_ticks;
            result->total_turnaround += turnaround;
        }
    }
}

static void print_ratio(int numerator, int denominator)
{
    int hundredths = (100 * numerator + denominator / 2) / denominator;
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
}

static void print_average_result(const struct sched_class *scheduler,
                                 const struct workload *workload,
                                 const struct workload_result *result)
{
    cprintf("[%s] %s avg_response=", workload->name, scheduler->name);
    print_ratio(result->total_response, WORKLOAD_TASKS);
    cprintf(" avg_wait=");
    print_ratio(result->total_wait, WORKLOAD_TASKS);
    cprintf(" avg_turnaround=");
    print_ratio(result->total_turnaround, WORKLOAD_TASKS);
    cprintf(" switches=%d\n", result->switches);
}

void test_lab6_challenge_schedulers(void)
{
    static const struct workload simultaneous = {
        .name = "simultaneous arrivals",
        .tasks = {{0, 8, 8, 1}, {0, 1, 1, 1}, {0, 4, 4, 1}},
        .time_slice = MAX_TIME_SLICE,
    };
    static const struct workload delayed = {
        .name = "delayed short tasks",
        .tasks = {{0, 12, 12, 1}, {2, 1, 1, 1}, {3, 2, 2, 1}},
        .time_slice = MAX_TIME_SLICE,
    };
    static const struct workload weighted = {
        .name = "weighted long tasks",
        .tasks = {{0, 1500, 1500, 1}, {0, 1500, 1500, 2}, {0, 1500, 1500, 3}},
        .time_slice = MAX_TIME_SLICE,
        .window_ticks = WINDOW_TICKS,
    };
    static const struct {
        const char *order;
        int response, wait, turnaround, switches;
    } expected_simultaneous[SCHEDULER_COUNT] = {
        [RR] = {"ABCA", 11, 16, 29, 3},
        [STRIDE] = {"CBAA", 9, 9, 22, 2},
        [FIFO] = {"ABC", 17, 17, 30, 2},
        [SJF] = {"BCA", 6, 6, 19, 2},
    };
    static const int expected_short_response[SCHEDULER_COUNT][2] = {
        [RR] = {3, 3}, [STRIDE] = {5, 2}, [FIFO] = {10, 10}, [SJF] = {10, 10},
    };
    static const int expected_cpu_ticks[SCHEDULER_COUNT][WORKLOAD_TASKS] = {
        [RR] = {400, 400, 400}, [STRIDE] = {200, 400, 600},
        [FIFO] = {WINDOW_TICKS, 0, 0}, [SJF] = {WINDOW_TICKS, 0, 0},
    };
    struct workload_result result;

    test_scheduler_callbacks();

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        run_scheduler_workload(schedulers[i], &simultaneous, &result);
        assert(strcmp(result.dispatch_order, expected_simultaneous[i].order) == 0);
        assert(result.total_response == expected_simultaneous[i].response);
        assert(result.total_wait == expected_simultaneous[i].wait);
        assert(result.total_turnaround == expected_simultaneous[i].turnaround);
        assert(result.switches == expected_simultaneous[i].switches);
        print_average_result(schedulers[i], &simultaneous, &result);
    }

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        run_scheduler_workload(schedulers[i], &delayed, &result);
        int response_b = result.tasks[1].first_tick - delayed.tasks[1].arrival_tick;
        int response_c = result.tasks[2].first_tick - delayed.tasks[2].arrival_tick;
        assert(response_b == expected_short_response[i][0]);
        assert(response_c == expected_short_response[i][1]);
        cprintf("[%s] %s response_B=%d response_C=%d\n",
                delayed.name, schedulers[i]->name, response_b, response_c);
    }

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        run_scheduler_workload(schedulers[i], &weighted, &result);
        int total_ticks = 0;
        int tolerance = i == STRIDE ? 15 : 0;
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
            int ticks = result.tasks[task].cpu_ticks;
            int error = ticks - expected_cpu_ticks[i][task];
            assert(error >= -tolerance && error <= tolerance);
            assert(result.tasks[task].completion_tick == -1);
            total_ticks += ticks;
        }
        assert(total_ticks == weighted.window_ticks);
        cprintf("[%s] %s", weighted.name, schedulers[i]->name);
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
            cprintf(" cpu_share_%c=", 'A' + task);
            print_ratio(100 * result.tasks[task].cpu_ticks, weighted.window_ticks);
            cprintf("%%");
        }
        cprintf("\n");
    }

    struct workload estimate_error = simultaneous;
    estimate_error.name = "SJF estimate error";
    estimate_error.tasks[0].estimated_ticks = 1;
    estimate_error.tasks[1].estimated_ticks = 4;
    estimate_error.tasks[2].estimated_ticks = 8;
    run_scheduler_workload(schedulers[SJF], &estimate_error, &result);
    assert(strcmp(result.dispatch_order, "ABC") == 0);
    assert(result.total_wait == 17);
    cprintf("[%s] %s avg_wait=", estimate_error.name, schedulers[SJF]->name);
    print_ratio(result.total_wait, WORKLOAD_TASKS);
    cprintf("\n");

    static const struct {
        int slice, response, switches;
    } expected_rr_slices[] = {{1, 3, 9}, {5, 11, 3}, {10, 17, 2}};
    struct workload rr_slice = simultaneous;
    rr_slice.name = "RR time slice";
    for (int i = 0; i < sizeof(expected_rr_slices) / sizeof(expected_rr_slices[0]); i++) {
        rr_slice.time_slice = expected_rr_slices[i].slice;
        run_scheduler_workload(schedulers[RR], &rr_slice, &result);
        assert(result.total_response == expected_rr_slices[i].response);
        assert(result.switches == expected_rr_slices[i].switches);
        cprintf("[%s=%d] %s avg_response=", rr_slice.name, rr_slice.time_slice,
                schedulers[RR]->name);
        print_ratio(result.total_response, WORKLOAD_TASKS);
        cprintf(" switches=%d\n", result.switches);
    }

    cprintf("[Test Lab6 Challenge Schedulers] PASS\n");
}
