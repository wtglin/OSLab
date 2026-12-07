#include <stdio.h>
#include <ulib.h>

#define PGSIZE 4096
#define E_FAULT 6

static volatile int cow_data;
static volatile char cow_pages[3 * PGSIZE];
static const char cow_ro[] = "readonly";

// A dedicated page-aligned status buffer.  Initialize it BEFORE fork and do
// not touch it between fork and waitpid(), so waitpid() is the first writer
// and has to take the supervisor-side COW fault.
static volatile int wait_status[1024] __attribute__((aligned(PGSIZE)));

static void
fail(const char *msg) {
    cprintf("COWTEST FAIL: %s\n", msg);
    exit(1);
}

static void
check(int cond, const char *msg) {
    if (!cond) {
        fail(msg);
    }
}

int
main(void) {
    int pid, pid2, status, ret, i;

    // T1: child writes a private data page; the parent must keep its value.
    cow_data = 0x1111;
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T1");
    }
    if (pid == 0) {
        cow_data = 0x2222;
        exit(0x22);
    }
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == 0x22, "wait T1");
    check(cow_data == 0x1111, "child modified parent data");
    cprintf("COWTEST T1 data isolation OK (parent=%x)\n", cow_data);

    // T2: parent writes after fork; the child must still see the old value.
    // The child yields in a bounded loop so it cannot finish before the parent
    // has actually performed the write.
    cow_data = 0x6666;
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T2");
    }
    if (pid == 0) {
        for (i = 0; i < 10000; i++) {
            if (cow_data != 0x6666) {
                exit(0x67);
            }
            yield();
        }
        exit(0x66);
    }
    cow_data = 0x7777;
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == 0x66, "child observed parent write");
    check(cow_data == 0x7777, "parent write failed");
    cprintf("COWTEST T2 parent-write isolation OK\n");

    // T3: parent and two live children must share the page at ref=3.  Child 1
    // forks child 2 and waits for it, so child 2 cannot exit before the
    // three-way sharing has existed.
    cow_data = 0x3333;
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T3a");
    }
    if (pid == 0) {
        pid2 = fork();
        if (pid2 < 0) {
            exit(0xB0);
        }
        if (pid2 == 0) {
            cow_data = 0xBBBB;
            exit(0xB2);
        }
        status = 0;
        ret = waitpid(pid2, &status);
        if (ret != 0 || status != 0xB2) {
            exit(0xB3);
        }
        cow_data = 0xAAAA;
        exit(0xA1);
    }
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == 0xA1, "wait T3");
    check(cow_data == 0x3333, "three-way COW isolation");
    cprintf("COWTEST T3 three-way isolation OK\n");

    // T4: a child writes its copy of a stack page; the parent stack is intact.
    volatile int stack_value = 0x4444;
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T4");
    }
    if (pid == 0) {
        stack_value = 0x5555;
        exit(0x44);
    }
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == 0x44, "wait T4");
    check(stack_value == 0x4444, "child modified parent stack");
    cprintf("COWTEST T4 stack isolation OK\n");

    // T5: every page of a multi-page BSS mapping is independent.  The last
    // byte is deliberately not written by the child, so a copy that loses
    // unwritten bytes is visible to the parent.
    for (i = 0; i < 3 * PGSIZE; i++) {
        cow_pages[i] = (char)i;
    }
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T5");
    }
    if (pid == 0) {
        for (i = 0; i < 3 * PGSIZE - 1; i++) {
            cow_pages[i] = (char)(i + 1);
        }
        exit(0x55);
    }
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == 0x55, "wait T5");
    for (i = 0; i < 3 * PGSIZE - 1; i++) {
        if (cow_pages[i] != (char)i) {
            fail("multi-page COW isolation");
        }
    }
    check(cow_pages[3 * PGSIZE - 1] == (char)(3 * PGSIZE - 1),
          "copy lost an unwritten byte");
    cprintf("COWTEST T5 multi-page isolation OK\n");

    // T6: a write to a read-only mapping must still fault, not become writable
    // merely because the fault handler exists.  Use a volatile load for the
    // parent-side check so the compiler cannot fold it to a constant.
    wait_status[0] = 0;
    pid = fork();
    if (pid < 0) {
        fail("fork T6");
    }
    if (pid == 0) {
        volatile char *p = (volatile char *)cow_ro;
        *p = 'X';
        exit(0);
    }
    ret = waitpid(pid, (int *)wait_status);
    check(ret == 0 && wait_status[0] == -E_FAULT,
          "read-only write did not fault");
    volatile const char *ro = cow_ro;
    check(ro[0] == 'r', "read-only page was modified");
    cprintf("COWTEST T6 read-only protection OK (status=%d)\n",
            wait_status[0]);

    // T7: fork/exit cycles must not leak COW references or pages.  The kernel
    // prints "init check memory pass." after this process exits if the global
    // page-refcount baseline is restored.
    for (i = 0; i < 64; i++) {
        wait_status[0] = 0;
        pid = fork();
        if (pid < 0) {
            fail("fork T7");
        }
        if (pid == 0) {
            exit(0);
        }
        ret = waitpid(pid, (int *)wait_status);
        check(ret == 0 && wait_status[0] == 0, "wait T7");
    }
    cprintf("COWTEST T7 fork/exit cycles OK\n");

    cprintf("COWTEST PASS\n");
    return 0;
}
