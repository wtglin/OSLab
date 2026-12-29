
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	0000e297          	auipc	t0,0xe
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc020e000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	0000e297          	auipc	t0,0xe
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc020e008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)

    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c020d2b7          	lui	t0,0xc020d
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c020d137          	lui	sp,0xc020d

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	04a28293          	addi	t0,t0,74 # ffffffffc020004a <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <kern_init>:
#endif

int kern_init(void)
{
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc020004a:	000c5517          	auipc	a0,0xc5
ffffffffc020004e:	8ae50513          	addi	a0,a0,-1874 # ffffffffc02c48f8 <buf>
ffffffffc0200052:	000c9617          	auipc	a2,0xc9
ffffffffc0200056:	d8660613          	addi	a2,a2,-634 # ffffffffc02c8dd8 <end>
{
ffffffffc020005a:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc020005c:	8e09                	sub	a2,a2,a0
ffffffffc020005e:	4581                	li	a1,0
{
ffffffffc0200060:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc0200062:	03c070ef          	jal	ra,ffffffffc020709e <memset>
    cons_init(); // init the console
ffffffffc0200066:	4e4000ef          	jal	ra,ffffffffc020054a <cons_init>

    const char *message = "(THU.CST) os is loading ...";
    cprintf("%s\n\n", message);
ffffffffc020006a:	00007597          	auipc	a1,0x7
ffffffffc020006e:	05e58593          	addi	a1,a1,94 # ffffffffc02070c8 <etext>
ffffffffc0200072:	00007517          	auipc	a0,0x7
ffffffffc0200076:	07650513          	addi	a0,a0,118 # ffffffffc02070e8 <etext+0x20>
ffffffffc020007a:	122000ef          	jal	ra,ffffffffc020019c <cprintf>

    print_kerninfo();
ffffffffc020007e:	166000ef          	jal	ra,ffffffffc02001e4 <print_kerninfo>

    // grade_backtrace();

    dtb_init(); // init dtb
ffffffffc0200082:	53a000ef          	jal	ra,ffffffffc02005bc <dtb_init>

    pmm_init(); // init physical memory management
ffffffffc0200086:	4fe020ef          	jal	ra,ffffffffc0202584 <pmm_init>

    pic_init(); // init interrupt controller
ffffffffc020008a:	0ef000ef          	jal	ra,ffffffffc0200978 <pic_init>
    idt_init(); // init interrupt descriptor table
ffffffffc020008e:	0ed000ef          	jal	ra,ffffffffc020097a <idt_init>

    vmm_init(); // init virtual memory management
ffffffffc0200092:	7ca030ef          	jal	ra,ffffffffc020385c <vmm_init>
    sched_init();
ffffffffc0200096:	0f9050ef          	jal	ra,ffffffffc020598e <sched_init>
#ifndef DEBUG_GRADE
    test_lab6_challenge_schedulers();
ffffffffc020009a:	673050ef          	jal	ra,ffffffffc0205f0c <test_lab6_challenge_schedulers>
#endif
    proc_init(); // init process table
ffffffffc020009e:	63f040ef          	jal	ra,ffffffffc0204edc <proc_init>

    clock_init();  // init clock interrupt
ffffffffc02000a2:	460000ef          	jal	ra,ffffffffc0200502 <clock_init>
    intr_enable(); // enable irq interrupt
ffffffffc02000a6:	0c7000ef          	jal	ra,ffffffffc020096c <intr_enable>

    cpu_idle(); // run idle process
ffffffffc02000aa:	002050ef          	jal	ra,ffffffffc02050ac <cpu_idle>

ffffffffc02000ae <readline>:
 * The readline() function returns the text of the line read. If some errors
 * are happened, NULL is returned. The return value is a global variable,
 * thus it should be copied before it is used.
 * */
char *
readline(const char *prompt) {
ffffffffc02000ae:	715d                	addi	sp,sp,-80
ffffffffc02000b0:	e486                	sd	ra,72(sp)
ffffffffc02000b2:	e0a6                	sd	s1,64(sp)
ffffffffc02000b4:	fc4a                	sd	s2,56(sp)
ffffffffc02000b6:	f84e                	sd	s3,48(sp)
ffffffffc02000b8:	f452                	sd	s4,40(sp)
ffffffffc02000ba:	f056                	sd	s5,32(sp)
ffffffffc02000bc:	ec5a                	sd	s6,24(sp)
ffffffffc02000be:	e85e                	sd	s7,16(sp)
    if (prompt != NULL) {
ffffffffc02000c0:	c901                	beqz	a0,ffffffffc02000d0 <readline+0x22>
ffffffffc02000c2:	85aa                	mv	a1,a0
        cprintf("%s", prompt);
ffffffffc02000c4:	00007517          	auipc	a0,0x7
ffffffffc02000c8:	02c50513          	addi	a0,a0,44 # ffffffffc02070f0 <etext+0x28>
ffffffffc02000cc:	0d0000ef          	jal	ra,ffffffffc020019c <cprintf>
readline(const char *prompt) {
ffffffffc02000d0:	4481                	li	s1,0
    while (1) {
        c = getchar();
        if (c < 0) {
            return NULL;
        }
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000d2:	497d                	li	s2,31
            cputchar(c);
            buf[i ++] = c;
        }
        else if (c == '\b' && i > 0) {
ffffffffc02000d4:	49a1                	li	s3,8
            cputchar(c);
            i --;
        }
        else if (c == '\n' || c == '\r') {
ffffffffc02000d6:	4aa9                	li	s5,10
ffffffffc02000d8:	4b35                	li	s6,13
            buf[i ++] = c;
ffffffffc02000da:	000c5b97          	auipc	s7,0xc5
ffffffffc02000de:	81eb8b93          	addi	s7,s7,-2018 # ffffffffc02c48f8 <buf>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000e2:	3fe00a13          	li	s4,1022
        c = getchar();
ffffffffc02000e6:	0ee000ef          	jal	ra,ffffffffc02001d4 <getchar>
        if (c < 0) {
ffffffffc02000ea:	00054a63          	bltz	a0,ffffffffc02000fe <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc02000ee:	00a95a63          	bge	s2,a0,ffffffffc0200102 <readline+0x54>
ffffffffc02000f2:	029a5263          	bge	s4,s1,ffffffffc0200116 <readline+0x68>
        c = getchar();
ffffffffc02000f6:	0de000ef          	jal	ra,ffffffffc02001d4 <getchar>
        if (c < 0) {
ffffffffc02000fa:	fe055ae3          	bgez	a0,ffffffffc02000ee <readline+0x40>
            return NULL;
ffffffffc02000fe:	4501                	li	a0,0
ffffffffc0200100:	a091                	j	ffffffffc0200144 <readline+0x96>
        else if (c == '\b' && i > 0) {
ffffffffc0200102:	03351463          	bne	a0,s3,ffffffffc020012a <readline+0x7c>
ffffffffc0200106:	e8a9                	bnez	s1,ffffffffc0200158 <readline+0xaa>
        c = getchar();
ffffffffc0200108:	0cc000ef          	jal	ra,ffffffffc02001d4 <getchar>
        if (c < 0) {
ffffffffc020010c:	fe0549e3          	bltz	a0,ffffffffc02000fe <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc0200110:	fea959e3          	bge	s2,a0,ffffffffc0200102 <readline+0x54>
ffffffffc0200114:	4481                	li	s1,0
            cputchar(c);
ffffffffc0200116:	e42a                	sd	a0,8(sp)
ffffffffc0200118:	0ba000ef          	jal	ra,ffffffffc02001d2 <cputchar>
            buf[i ++] = c;
ffffffffc020011c:	6522                	ld	a0,8(sp)
ffffffffc020011e:	009b87b3          	add	a5,s7,s1
ffffffffc0200122:	2485                	addiw	s1,s1,1
ffffffffc0200124:	00a78023          	sb	a0,0(a5)
ffffffffc0200128:	bf7d                	j	ffffffffc02000e6 <readline+0x38>
        else if (c == '\n' || c == '\r') {
ffffffffc020012a:	01550463          	beq	a0,s5,ffffffffc0200132 <readline+0x84>
ffffffffc020012e:	fb651ce3          	bne	a0,s6,ffffffffc02000e6 <readline+0x38>
            cputchar(c);
ffffffffc0200132:	0a0000ef          	jal	ra,ffffffffc02001d2 <cputchar>
            buf[i] = '\0';
ffffffffc0200136:	000c4517          	auipc	a0,0xc4
ffffffffc020013a:	7c250513          	addi	a0,a0,1986 # ffffffffc02c48f8 <buf>
ffffffffc020013e:	94aa                	add	s1,s1,a0
ffffffffc0200140:	00048023          	sb	zero,0(s1)
            return buf;
        }
    }
}
ffffffffc0200144:	60a6                	ld	ra,72(sp)
ffffffffc0200146:	6486                	ld	s1,64(sp)
ffffffffc0200148:	7962                	ld	s2,56(sp)
ffffffffc020014a:	79c2                	ld	s3,48(sp)
ffffffffc020014c:	7a22                	ld	s4,40(sp)
ffffffffc020014e:	7a82                	ld	s5,32(sp)
ffffffffc0200150:	6b62                	ld	s6,24(sp)
ffffffffc0200152:	6bc2                	ld	s7,16(sp)
ffffffffc0200154:	6161                	addi	sp,sp,80
ffffffffc0200156:	8082                	ret
            cputchar(c);
ffffffffc0200158:	4521                	li	a0,8
ffffffffc020015a:	078000ef          	jal	ra,ffffffffc02001d2 <cputchar>
            i --;
ffffffffc020015e:	34fd                	addiw	s1,s1,-1
ffffffffc0200160:	b759                	j	ffffffffc02000e6 <readline+0x38>

ffffffffc0200162 <cputch>:
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt)
{
ffffffffc0200162:	1141                	addi	sp,sp,-16
ffffffffc0200164:	e022                	sd	s0,0(sp)
ffffffffc0200166:	e406                	sd	ra,8(sp)
ffffffffc0200168:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc020016a:	3e2000ef          	jal	ra,ffffffffc020054c <cons_putc>
    (*cnt)++;
ffffffffc020016e:	401c                	lw	a5,0(s0)
}
ffffffffc0200170:	60a2                	ld	ra,8(sp)
    (*cnt)++;
ffffffffc0200172:	2785                	addiw	a5,a5,1
ffffffffc0200174:	c01c                	sw	a5,0(s0)
}
ffffffffc0200176:	6402                	ld	s0,0(sp)
ffffffffc0200178:	0141                	addi	sp,sp,16
ffffffffc020017a:	8082                	ret

ffffffffc020017c <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int vcprintf(const char *fmt, va_list ap)
{
ffffffffc020017c:	1101                	addi	sp,sp,-32
ffffffffc020017e:	862a                	mv	a2,a0
ffffffffc0200180:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc0200182:	00000517          	auipc	a0,0x0
ffffffffc0200186:	fe050513          	addi	a0,a0,-32 # ffffffffc0200162 <cputch>
ffffffffc020018a:	006c                	addi	a1,sp,12
{
ffffffffc020018c:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc020018e:	c602                	sw	zero,12(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc0200190:	2eb060ef          	jal	ra,ffffffffc0206c7a <vprintfmt>
    return cnt;
}
ffffffffc0200194:	60e2                	ld	ra,24(sp)
ffffffffc0200196:	4532                	lw	a0,12(sp)
ffffffffc0200198:	6105                	addi	sp,sp,32
ffffffffc020019a:	8082                	ret

ffffffffc020019c <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int cprintf(const char *fmt, ...)
{
ffffffffc020019c:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc020019e:	02810313          	addi	t1,sp,40 # ffffffffc020d028 <boot_page_table_sv39+0x28>
{
ffffffffc02001a2:	8e2a                	mv	t3,a0
ffffffffc02001a4:	f42e                	sd	a1,40(sp)
ffffffffc02001a6:	f832                	sd	a2,48(sp)
ffffffffc02001a8:	fc36                	sd	a3,56(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001aa:	00000517          	auipc	a0,0x0
ffffffffc02001ae:	fb850513          	addi	a0,a0,-72 # ffffffffc0200162 <cputch>
ffffffffc02001b2:	004c                	addi	a1,sp,4
ffffffffc02001b4:	869a                	mv	a3,t1
ffffffffc02001b6:	8672                	mv	a2,t3
{
ffffffffc02001b8:	ec06                	sd	ra,24(sp)
ffffffffc02001ba:	e0ba                	sd	a4,64(sp)
ffffffffc02001bc:	e4be                	sd	a5,72(sp)
ffffffffc02001be:	e8c2                	sd	a6,80(sp)
ffffffffc02001c0:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc02001c2:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc02001c4:	c202                	sw	zero,4(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02001c6:	2b5060ef          	jal	ra,ffffffffc0206c7a <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc02001ca:	60e2                	ld	ra,24(sp)
ffffffffc02001cc:	4512                	lw	a0,4(sp)
ffffffffc02001ce:	6125                	addi	sp,sp,96
ffffffffc02001d0:	8082                	ret

ffffffffc02001d2 <cputchar>:

/* cputchar - writes a single character to stdout */
void cputchar(int c)
{
    cons_putc(c);
ffffffffc02001d2:	aead                	j	ffffffffc020054c <cons_putc>

ffffffffc02001d4 <getchar>:
    return cnt;
}

/* getchar - reads a single non-zero character from stdin */
int getchar(void)
{
ffffffffc02001d4:	1141                	addi	sp,sp,-16
ffffffffc02001d6:	e406                	sd	ra,8(sp)
    int c;
    while ((c = cons_getc()) == 0)
ffffffffc02001d8:	3a8000ef          	jal	ra,ffffffffc0200580 <cons_getc>
ffffffffc02001dc:	dd75                	beqz	a0,ffffffffc02001d8 <getchar+0x4>
        /* do nothing */;
    return c;
}
ffffffffc02001de:	60a2                	ld	ra,8(sp)
ffffffffc02001e0:	0141                	addi	sp,sp,16
ffffffffc02001e2:	8082                	ret

ffffffffc02001e4 <print_kerninfo>:
/* *
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void) {
ffffffffc02001e4:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[], kern_init[];
    cprintf("Special kernel symbols:\n");
ffffffffc02001e6:	00007517          	auipc	a0,0x7
ffffffffc02001ea:	f1250513          	addi	a0,a0,-238 # ffffffffc02070f8 <etext+0x30>
void print_kerninfo(void) {
ffffffffc02001ee:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc02001f0:	fadff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  entry  0x%08x (virtual)\n", kern_init);
ffffffffc02001f4:	00000597          	auipc	a1,0x0
ffffffffc02001f8:	e5658593          	addi	a1,a1,-426 # ffffffffc020004a <kern_init>
ffffffffc02001fc:	00007517          	auipc	a0,0x7
ffffffffc0200200:	f1c50513          	addi	a0,a0,-228 # ffffffffc0207118 <etext+0x50>
ffffffffc0200204:	f99ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  etext  0x%08x (virtual)\n", etext);
ffffffffc0200208:	00007597          	auipc	a1,0x7
ffffffffc020020c:	ec058593          	addi	a1,a1,-320 # ffffffffc02070c8 <etext>
ffffffffc0200210:	00007517          	auipc	a0,0x7
ffffffffc0200214:	f2850513          	addi	a0,a0,-216 # ffffffffc0207138 <etext+0x70>
ffffffffc0200218:	f85ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  edata  0x%08x (virtual)\n", edata);
ffffffffc020021c:	000c4597          	auipc	a1,0xc4
ffffffffc0200220:	6dc58593          	addi	a1,a1,1756 # ffffffffc02c48f8 <buf>
ffffffffc0200224:	00007517          	auipc	a0,0x7
ffffffffc0200228:	f3450513          	addi	a0,a0,-204 # ffffffffc0207158 <etext+0x90>
ffffffffc020022c:	f71ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  end    0x%08x (virtual)\n", end);
ffffffffc0200230:	000c9597          	auipc	a1,0xc9
ffffffffc0200234:	ba858593          	addi	a1,a1,-1112 # ffffffffc02c8dd8 <end>
ffffffffc0200238:	00007517          	auipc	a0,0x7
ffffffffc020023c:	f4050513          	addi	a0,a0,-192 # ffffffffc0207178 <etext+0xb0>
ffffffffc0200240:	f5dff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - kern_init + 1023) / 1024);
ffffffffc0200244:	000c9597          	auipc	a1,0xc9
ffffffffc0200248:	f9358593          	addi	a1,a1,-109 # ffffffffc02c91d7 <end+0x3ff>
ffffffffc020024c:	00000797          	auipc	a5,0x0
ffffffffc0200250:	dfe78793          	addi	a5,a5,-514 # ffffffffc020004a <kern_init>
ffffffffc0200254:	40f587b3          	sub	a5,a1,a5
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200258:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc020025c:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc020025e:	3ff5f593          	andi	a1,a1,1023
ffffffffc0200262:	95be                	add	a1,a1,a5
ffffffffc0200264:	85a9                	srai	a1,a1,0xa
ffffffffc0200266:	00007517          	auipc	a0,0x7
ffffffffc020026a:	f3250513          	addi	a0,a0,-206 # ffffffffc0207198 <etext+0xd0>
}
ffffffffc020026e:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200270:	b735                	j	ffffffffc020019c <cprintf>

ffffffffc0200272 <print_stackframe>:
 * Note that, the length of ebp-chain is limited. In boot/bootasm.S, before
 * jumping
 * to the kernel entry, the value of ebp has been set to zero, that's the
 * boundary.
 * */
void print_stackframe(void) {
ffffffffc0200272:	1141                	addi	sp,sp,-16
    panic("Not Implemented!");
ffffffffc0200274:	00007617          	auipc	a2,0x7
ffffffffc0200278:	f5460613          	addi	a2,a2,-172 # ffffffffc02071c8 <etext+0x100>
ffffffffc020027c:	04d00593          	li	a1,77
ffffffffc0200280:	00007517          	auipc	a0,0x7
ffffffffc0200284:	f6050513          	addi	a0,a0,-160 # ffffffffc02071e0 <etext+0x118>
void print_stackframe(void) {
ffffffffc0200288:	e406                	sd	ra,8(sp)
    panic("Not Implemented!");
ffffffffc020028a:	1cc000ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc020028e <mon_help>:
    }
}

/* mon_help - print the information about mon_* functions */
int
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc020028e:	1141                	addi	sp,sp,-16
    int i;
    for (i = 0; i < NCOMMANDS; i ++) {
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc0200290:	00007617          	auipc	a2,0x7
ffffffffc0200294:	f6860613          	addi	a2,a2,-152 # ffffffffc02071f8 <etext+0x130>
ffffffffc0200298:	00007597          	auipc	a1,0x7
ffffffffc020029c:	f8058593          	addi	a1,a1,-128 # ffffffffc0207218 <etext+0x150>
ffffffffc02002a0:	00007517          	auipc	a0,0x7
ffffffffc02002a4:	f8050513          	addi	a0,a0,-128 # ffffffffc0207220 <etext+0x158>
mon_help(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002a8:	e406                	sd	ra,8(sp)
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc02002aa:	ef3ff0ef          	jal	ra,ffffffffc020019c <cprintf>
ffffffffc02002ae:	00007617          	auipc	a2,0x7
ffffffffc02002b2:	f8260613          	addi	a2,a2,-126 # ffffffffc0207230 <etext+0x168>
ffffffffc02002b6:	00007597          	auipc	a1,0x7
ffffffffc02002ba:	fa258593          	addi	a1,a1,-94 # ffffffffc0207258 <etext+0x190>
ffffffffc02002be:	00007517          	auipc	a0,0x7
ffffffffc02002c2:	f6250513          	addi	a0,a0,-158 # ffffffffc0207220 <etext+0x158>
ffffffffc02002c6:	ed7ff0ef          	jal	ra,ffffffffc020019c <cprintf>
ffffffffc02002ca:	00007617          	auipc	a2,0x7
ffffffffc02002ce:	f9e60613          	addi	a2,a2,-98 # ffffffffc0207268 <etext+0x1a0>
ffffffffc02002d2:	00007597          	auipc	a1,0x7
ffffffffc02002d6:	fb658593          	addi	a1,a1,-74 # ffffffffc0207288 <etext+0x1c0>
ffffffffc02002da:	00007517          	auipc	a0,0x7
ffffffffc02002de:	f4650513          	addi	a0,a0,-186 # ffffffffc0207220 <etext+0x158>
ffffffffc02002e2:	ebbff0ef          	jal	ra,ffffffffc020019c <cprintf>
    }
    return 0;
}
ffffffffc02002e6:	60a2                	ld	ra,8(sp)
ffffffffc02002e8:	4501                	li	a0,0
ffffffffc02002ea:	0141                	addi	sp,sp,16
ffffffffc02002ec:	8082                	ret

ffffffffc02002ee <mon_kerninfo>:
/* *
 * mon_kerninfo - call print_kerninfo in kern/debug/kdebug.c to
 * print the memory occupancy in kernel.
 * */
int
mon_kerninfo(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002ee:	1141                	addi	sp,sp,-16
ffffffffc02002f0:	e406                	sd	ra,8(sp)
    print_kerninfo();
ffffffffc02002f2:	ef3ff0ef          	jal	ra,ffffffffc02001e4 <print_kerninfo>
    return 0;
}
ffffffffc02002f6:	60a2                	ld	ra,8(sp)
ffffffffc02002f8:	4501                	li	a0,0
ffffffffc02002fa:	0141                	addi	sp,sp,16
ffffffffc02002fc:	8082                	ret

ffffffffc02002fe <mon_backtrace>:
/* *
 * mon_backtrace - call print_stackframe in kern/debug/kdebug.c to
 * print a backtrace of the stack.
 * */
int
mon_backtrace(int argc, char **argv, struct trapframe *tf) {
ffffffffc02002fe:	1141                	addi	sp,sp,-16
ffffffffc0200300:	e406                	sd	ra,8(sp)
    print_stackframe();
ffffffffc0200302:	f71ff0ef          	jal	ra,ffffffffc0200272 <print_stackframe>
    return 0;
}
ffffffffc0200306:	60a2                	ld	ra,8(sp)
ffffffffc0200308:	4501                	li	a0,0
ffffffffc020030a:	0141                	addi	sp,sp,16
ffffffffc020030c:	8082                	ret

ffffffffc020030e <kmonitor>:
kmonitor(struct trapframe *tf) {
ffffffffc020030e:	7115                	addi	sp,sp,-224
ffffffffc0200310:	ed5e                	sd	s7,152(sp)
ffffffffc0200312:	8baa                	mv	s7,a0
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc0200314:	00007517          	auipc	a0,0x7
ffffffffc0200318:	f8450513          	addi	a0,a0,-124 # ffffffffc0207298 <etext+0x1d0>
kmonitor(struct trapframe *tf) {
ffffffffc020031c:	ed86                	sd	ra,216(sp)
ffffffffc020031e:	e9a2                	sd	s0,208(sp)
ffffffffc0200320:	e5a6                	sd	s1,200(sp)
ffffffffc0200322:	e1ca                	sd	s2,192(sp)
ffffffffc0200324:	fd4e                	sd	s3,184(sp)
ffffffffc0200326:	f952                	sd	s4,176(sp)
ffffffffc0200328:	f556                	sd	s5,168(sp)
ffffffffc020032a:	f15a                	sd	s6,160(sp)
ffffffffc020032c:	e962                	sd	s8,144(sp)
ffffffffc020032e:	e566                	sd	s9,136(sp)
ffffffffc0200330:	e16a                	sd	s10,128(sp)
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc0200332:	e6bff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("Type 'help' for a list of commands.\n");
ffffffffc0200336:	00007517          	auipc	a0,0x7
ffffffffc020033a:	f8a50513          	addi	a0,a0,-118 # ffffffffc02072c0 <etext+0x1f8>
ffffffffc020033e:	e5fff0ef          	jal	ra,ffffffffc020019c <cprintf>
    if (tf != NULL) {
ffffffffc0200342:	000b8563          	beqz	s7,ffffffffc020034c <kmonitor+0x3e>
        print_trapframe(tf);
ffffffffc0200346:	855e                	mv	a0,s7
ffffffffc0200348:	01b000ef          	jal	ra,ffffffffc0200b62 <print_trapframe>
ffffffffc020034c:	00007c17          	auipc	s8,0x7
ffffffffc0200350:	fe4c0c13          	addi	s8,s8,-28 # ffffffffc0207330 <commands>
        if ((buf = readline("K> ")) != NULL) {
ffffffffc0200354:	00007917          	auipc	s2,0x7
ffffffffc0200358:	f9490913          	addi	s2,s2,-108 # ffffffffc02072e8 <etext+0x220>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc020035c:	00007497          	auipc	s1,0x7
ffffffffc0200360:	f9448493          	addi	s1,s1,-108 # ffffffffc02072f0 <etext+0x228>
        if (argc == MAXARGS - 1) {
ffffffffc0200364:	49bd                	li	s3,15
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc0200366:	00007b17          	auipc	s6,0x7
ffffffffc020036a:	f92b0b13          	addi	s6,s6,-110 # ffffffffc02072f8 <etext+0x230>
        argv[argc ++] = buf;
ffffffffc020036e:	00007a17          	auipc	s4,0x7
ffffffffc0200372:	eaaa0a13          	addi	s4,s4,-342 # ffffffffc0207218 <etext+0x150>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc0200376:	4a8d                	li	s5,3
        if ((buf = readline("K> ")) != NULL) {
ffffffffc0200378:	854a                	mv	a0,s2
ffffffffc020037a:	d35ff0ef          	jal	ra,ffffffffc02000ae <readline>
ffffffffc020037e:	842a                	mv	s0,a0
ffffffffc0200380:	dd65                	beqz	a0,ffffffffc0200378 <kmonitor+0x6a>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200382:	00054583          	lbu	a1,0(a0)
    int argc = 0;
ffffffffc0200386:	4c81                	li	s9,0
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200388:	e1bd                	bnez	a1,ffffffffc02003ee <kmonitor+0xe0>
    if (argc == 0) {
ffffffffc020038a:	fe0c87e3          	beqz	s9,ffffffffc0200378 <kmonitor+0x6a>
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc020038e:	6582                	ld	a1,0(sp)
ffffffffc0200390:	00007d17          	auipc	s10,0x7
ffffffffc0200394:	fa0d0d13          	addi	s10,s10,-96 # ffffffffc0207330 <commands>
        argv[argc ++] = buf;
ffffffffc0200398:	8552                	mv	a0,s4
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc020039a:	4401                	li	s0,0
ffffffffc020039c:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc020039e:	4a7060ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc02003a2:	c919                	beqz	a0,ffffffffc02003b8 <kmonitor+0xaa>
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc02003a4:	2405                	addiw	s0,s0,1
ffffffffc02003a6:	0b540063          	beq	s0,s5,ffffffffc0200446 <kmonitor+0x138>
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc02003aa:	000d3503          	ld	a0,0(s10)
ffffffffc02003ae:	6582                	ld	a1,0(sp)
    for (i = 0; i < NCOMMANDS; i ++) {
ffffffffc02003b0:	0d61                	addi	s10,s10,24
        if (strcmp(commands[i].name, argv[0]) == 0) {
ffffffffc02003b2:	493060ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc02003b6:	f57d                	bnez	a0,ffffffffc02003a4 <kmonitor+0x96>
            return commands[i].func(argc - 1, argv + 1, tf);
ffffffffc02003b8:	00141793          	slli	a5,s0,0x1
ffffffffc02003bc:	97a2                	add	a5,a5,s0
ffffffffc02003be:	078e                	slli	a5,a5,0x3
ffffffffc02003c0:	97e2                	add	a5,a5,s8
ffffffffc02003c2:	6b9c                	ld	a5,16(a5)
ffffffffc02003c4:	865e                	mv	a2,s7
ffffffffc02003c6:	002c                	addi	a1,sp,8
ffffffffc02003c8:	fffc851b          	addiw	a0,s9,-1
ffffffffc02003cc:	9782                	jalr	a5
            if (runcmd(buf, tf) < 0) {
ffffffffc02003ce:	fa0555e3          	bgez	a0,ffffffffc0200378 <kmonitor+0x6a>
}
ffffffffc02003d2:	60ee                	ld	ra,216(sp)
ffffffffc02003d4:	644e                	ld	s0,208(sp)
ffffffffc02003d6:	64ae                	ld	s1,200(sp)
ffffffffc02003d8:	690e                	ld	s2,192(sp)
ffffffffc02003da:	79ea                	ld	s3,184(sp)
ffffffffc02003dc:	7a4a                	ld	s4,176(sp)
ffffffffc02003de:	7aaa                	ld	s5,168(sp)
ffffffffc02003e0:	7b0a                	ld	s6,160(sp)
ffffffffc02003e2:	6bea                	ld	s7,152(sp)
ffffffffc02003e4:	6c4a                	ld	s8,144(sp)
ffffffffc02003e6:	6caa                	ld	s9,136(sp)
ffffffffc02003e8:	6d0a                	ld	s10,128(sp)
ffffffffc02003ea:	612d                	addi	sp,sp,224
ffffffffc02003ec:	8082                	ret
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc02003ee:	8526                	mv	a0,s1
ffffffffc02003f0:	499060ef          	jal	ra,ffffffffc0207088 <strchr>
ffffffffc02003f4:	c901                	beqz	a0,ffffffffc0200404 <kmonitor+0xf6>
ffffffffc02003f6:	00144583          	lbu	a1,1(s0)
            *buf ++ = '\0';
ffffffffc02003fa:	00040023          	sb	zero,0(s0)
ffffffffc02003fe:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200400:	d5c9                	beqz	a1,ffffffffc020038a <kmonitor+0x7c>
ffffffffc0200402:	b7f5                	j	ffffffffc02003ee <kmonitor+0xe0>
        if (*buf == '\0') {
ffffffffc0200404:	00044783          	lbu	a5,0(s0)
ffffffffc0200408:	d3c9                	beqz	a5,ffffffffc020038a <kmonitor+0x7c>
        if (argc == MAXARGS - 1) {
ffffffffc020040a:	033c8963          	beq	s9,s3,ffffffffc020043c <kmonitor+0x12e>
        argv[argc ++] = buf;
ffffffffc020040e:	003c9793          	slli	a5,s9,0x3
ffffffffc0200412:	0118                	addi	a4,sp,128
ffffffffc0200414:	97ba                	add	a5,a5,a4
ffffffffc0200416:	f887b023          	sd	s0,-128(a5)
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc020041a:	00044583          	lbu	a1,0(s0)
        argv[argc ++] = buf;
ffffffffc020041e:	2c85                	addiw	s9,s9,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc0200420:	e591                	bnez	a1,ffffffffc020042c <kmonitor+0x11e>
ffffffffc0200422:	b7b5                	j	ffffffffc020038e <kmonitor+0x80>
ffffffffc0200424:	00144583          	lbu	a1,1(s0)
            buf ++;
ffffffffc0200428:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL) {
ffffffffc020042a:	d1a5                	beqz	a1,ffffffffc020038a <kmonitor+0x7c>
ffffffffc020042c:	8526                	mv	a0,s1
ffffffffc020042e:	45b060ef          	jal	ra,ffffffffc0207088 <strchr>
ffffffffc0200432:	d96d                	beqz	a0,ffffffffc0200424 <kmonitor+0x116>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL) {
ffffffffc0200434:	00044583          	lbu	a1,0(s0)
ffffffffc0200438:	d9a9                	beqz	a1,ffffffffc020038a <kmonitor+0x7c>
ffffffffc020043a:	bf55                	j	ffffffffc02003ee <kmonitor+0xe0>
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc020043c:	45c1                	li	a1,16
ffffffffc020043e:	855a                	mv	a0,s6
ffffffffc0200440:	d5dff0ef          	jal	ra,ffffffffc020019c <cprintf>
ffffffffc0200444:	b7e9                	j	ffffffffc020040e <kmonitor+0x100>
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc0200446:	6582                	ld	a1,0(sp)
ffffffffc0200448:	00007517          	auipc	a0,0x7
ffffffffc020044c:	ed050513          	addi	a0,a0,-304 # ffffffffc0207318 <etext+0x250>
ffffffffc0200450:	d4dff0ef          	jal	ra,ffffffffc020019c <cprintf>
    return 0;
ffffffffc0200454:	b715                	j	ffffffffc0200378 <kmonitor+0x6a>

ffffffffc0200456 <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void
__panic(const char *file, int line, const char *fmt, ...) {
    if (is_panic) {
ffffffffc0200456:	000c9317          	auipc	t1,0xc9
ffffffffc020045a:	8fa30313          	addi	t1,t1,-1798 # ffffffffc02c8d50 <is_panic>
ffffffffc020045e:	00033e03          	ld	t3,0(t1)
__panic(const char *file, int line, const char *fmt, ...) {
ffffffffc0200462:	715d                	addi	sp,sp,-80
ffffffffc0200464:	ec06                	sd	ra,24(sp)
ffffffffc0200466:	e822                	sd	s0,16(sp)
ffffffffc0200468:	f436                	sd	a3,40(sp)
ffffffffc020046a:	f83a                	sd	a4,48(sp)
ffffffffc020046c:	fc3e                	sd	a5,56(sp)
ffffffffc020046e:	e0c2                	sd	a6,64(sp)
ffffffffc0200470:	e4c6                	sd	a7,72(sp)
    if (is_panic) {
ffffffffc0200472:	020e1a63          	bnez	t3,ffffffffc02004a6 <__panic+0x50>
        goto panic_dead;
    }
    is_panic = 1;
ffffffffc0200476:	4785                	li	a5,1
ffffffffc0200478:	00f33023          	sd	a5,0(t1)

    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
ffffffffc020047c:	8432                	mv	s0,a2
ffffffffc020047e:	103c                	addi	a5,sp,40
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200480:	862e                	mv	a2,a1
ffffffffc0200482:	85aa                	mv	a1,a0
ffffffffc0200484:	00007517          	auipc	a0,0x7
ffffffffc0200488:	ef450513          	addi	a0,a0,-268 # ffffffffc0207378 <commands+0x48>
    va_start(ap, fmt);
ffffffffc020048c:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc020048e:	d0fff0ef          	jal	ra,ffffffffc020019c <cprintf>
    vcprintf(fmt, ap);
ffffffffc0200492:	65a2                	ld	a1,8(sp)
ffffffffc0200494:	8522                	mv	a0,s0
ffffffffc0200496:	ce7ff0ef          	jal	ra,ffffffffc020017c <vcprintf>
    cprintf("\n");
ffffffffc020049a:	00008517          	auipc	a0,0x8
ffffffffc020049e:	fc650513          	addi	a0,a0,-58 # ffffffffc0208460 <default_pmm_manager+0x5d0>
ffffffffc02004a2:	cfbff0ef          	jal	ra,ffffffffc020019c <cprintf>
#endif
}

static inline void sbi_shutdown(void)
{
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc02004a6:	4501                	li	a0,0
ffffffffc02004a8:	4581                	li	a1,0
ffffffffc02004aa:	4601                	li	a2,0
ffffffffc02004ac:	48a1                	li	a7,8
ffffffffc02004ae:	00000073          	ecall
    va_end(ap);

panic_dead:
    // No debug monitor here
    sbi_shutdown();
    intr_disable();
ffffffffc02004b2:	4c0000ef          	jal	ra,ffffffffc0200972 <intr_disable>
    while (1) {
        kmonitor(NULL);
ffffffffc02004b6:	4501                	li	a0,0
ffffffffc02004b8:	e57ff0ef          	jal	ra,ffffffffc020030e <kmonitor>
    while (1) {
ffffffffc02004bc:	bfed                	j	ffffffffc02004b6 <__panic+0x60>

ffffffffc02004be <__warn>:
    }
}

/* __warn - like panic, but don't */
void
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004be:	715d                	addi	sp,sp,-80
ffffffffc02004c0:	832e                	mv	t1,a1
ffffffffc02004c2:	e822                	sd	s0,16(sp)
    va_list ap;
    va_start(ap, fmt);
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004c4:	85aa                	mv	a1,a0
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004c6:	8432                	mv	s0,a2
ffffffffc02004c8:	fc3e                	sd	a5,56(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004ca:	861a                	mv	a2,t1
    va_start(ap, fmt);
ffffffffc02004cc:	103c                	addi	a5,sp,40
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004ce:	00007517          	auipc	a0,0x7
ffffffffc02004d2:	eca50513          	addi	a0,a0,-310 # ffffffffc0207398 <commands+0x68>
__warn(const char *file, int line, const char *fmt, ...) {
ffffffffc02004d6:	ec06                	sd	ra,24(sp)
ffffffffc02004d8:	f436                	sd	a3,40(sp)
ffffffffc02004da:	f83a                	sd	a4,48(sp)
ffffffffc02004dc:	e0c2                	sd	a6,64(sp)
ffffffffc02004de:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02004e0:	e43e                	sd	a5,8(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc02004e2:	cbbff0ef          	jal	ra,ffffffffc020019c <cprintf>
    vcprintf(fmt, ap);
ffffffffc02004e6:	65a2                	ld	a1,8(sp)
ffffffffc02004e8:	8522                	mv	a0,s0
ffffffffc02004ea:	c93ff0ef          	jal	ra,ffffffffc020017c <vcprintf>
    cprintf("\n");
ffffffffc02004ee:	00008517          	auipc	a0,0x8
ffffffffc02004f2:	f7250513          	addi	a0,a0,-142 # ffffffffc0208460 <default_pmm_manager+0x5d0>
ffffffffc02004f6:	ca7ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    va_end(ap);
}
ffffffffc02004fa:	60e2                	ld	ra,24(sp)
ffffffffc02004fc:	6442                	ld	s0,16(sp)
ffffffffc02004fe:	6161                	addi	sp,sp,80
ffffffffc0200500:	8082                	ret

ffffffffc0200502 <clock_init>:
 * clock_init - initialize 8253 clock to interrupt 100 times per second,
 * and then enable IRQ_TIMER.
 * */
void clock_init(void)
{
    set_csr(sie, MIP_STIP);
ffffffffc0200502:	02000793          	li	a5,32
ffffffffc0200506:	1047a7f3          	csrrs	a5,sie,a5
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc020050a:	c0102573          	rdtime	a0
    ticks = 0;

    cprintf("++ setup timer interrupts\n");
}

void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc020050e:	67e1                	lui	a5,0x18
ffffffffc0200510:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xbf80>
ffffffffc0200514:	953e                	add	a0,a0,a5
	SBI_CALL_1(SBI_SET_TIMER, stime_value);
ffffffffc0200516:	4581                	li	a1,0
ffffffffc0200518:	4601                	li	a2,0
ffffffffc020051a:	4881                	li	a7,0
ffffffffc020051c:	00000073          	ecall
    cprintf("++ setup timer interrupts\n");
ffffffffc0200520:	00007517          	auipc	a0,0x7
ffffffffc0200524:	e9850513          	addi	a0,a0,-360 # ffffffffc02073b8 <commands+0x88>
    ticks = 0;
ffffffffc0200528:	000c9797          	auipc	a5,0xc9
ffffffffc020052c:	8207b823          	sd	zero,-2000(a5) # ffffffffc02c8d58 <ticks>
    cprintf("++ setup timer interrupts\n");
ffffffffc0200530:	b1b5                	j	ffffffffc020019c <cprintf>

ffffffffc0200532 <clock_set_next_event>:
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200532:	c0102573          	rdtime	a0
void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc0200536:	67e1                	lui	a5,0x18
ffffffffc0200538:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_matrix_out_size+0xbf80>
ffffffffc020053c:	953e                	add	a0,a0,a5
ffffffffc020053e:	4581                	li	a1,0
ffffffffc0200540:	4601                	li	a2,0
ffffffffc0200542:	4881                	li	a7,0
ffffffffc0200544:	00000073          	ecall
ffffffffc0200548:	8082                	ret

ffffffffc020054a <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc020054a:	8082                	ret

ffffffffc020054c <cons_putc>:
#include <assert.h>
#include <atomic.h>

static inline bool __intr_save(void)
{
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020054c:	100027f3          	csrr	a5,sstatus
ffffffffc0200550:	8b89                	andi	a5,a5,2
	SBI_CALL_1(SBI_CONSOLE_PUTCHAR, ch);
ffffffffc0200552:	0ff57513          	zext.b	a0,a0
ffffffffc0200556:	e799                	bnez	a5,ffffffffc0200564 <cons_putc+0x18>
ffffffffc0200558:	4581                	li	a1,0
ffffffffc020055a:	4601                	li	a2,0
ffffffffc020055c:	4885                	li	a7,1
ffffffffc020055e:	00000073          	ecall
    return 0;
}

static inline void __intr_restore(bool flag)
{
    if (flag)
ffffffffc0200562:	8082                	ret

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) {
ffffffffc0200564:	1101                	addi	sp,sp,-32
ffffffffc0200566:	ec06                	sd	ra,24(sp)
ffffffffc0200568:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc020056a:	408000ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc020056e:	6522                	ld	a0,8(sp)
ffffffffc0200570:	4581                	li	a1,0
ffffffffc0200572:	4601                	li	a2,0
ffffffffc0200574:	4885                	li	a7,1
ffffffffc0200576:	00000073          	ecall
    local_intr_save(intr_flag);
    {
        sbi_console_putchar((unsigned char)c);
    }
    local_intr_restore(intr_flag);
}
ffffffffc020057a:	60e2                	ld	ra,24(sp)
ffffffffc020057c:	6105                	addi	sp,sp,32
    {
        intr_enable();
ffffffffc020057e:	a6fd                	j	ffffffffc020096c <intr_enable>

ffffffffc0200580 <cons_getc>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200580:	100027f3          	csrr	a5,sstatus
ffffffffc0200584:	8b89                	andi	a5,a5,2
ffffffffc0200586:	eb89                	bnez	a5,ffffffffc0200598 <cons_getc+0x18>
	return SBI_CALL_0(SBI_CONSOLE_GETCHAR);
ffffffffc0200588:	4501                	li	a0,0
ffffffffc020058a:	4581                	li	a1,0
ffffffffc020058c:	4601                	li	a2,0
ffffffffc020058e:	4889                	li	a7,2
ffffffffc0200590:	00000073          	ecall
ffffffffc0200594:	2501                	sext.w	a0,a0
    {
        c = sbi_console_getchar();
    }
    local_intr_restore(intr_flag);
    return c;
}
ffffffffc0200596:	8082                	ret
int cons_getc(void) {
ffffffffc0200598:	1101                	addi	sp,sp,-32
ffffffffc020059a:	ec06                	sd	ra,24(sp)
        intr_disable();
ffffffffc020059c:	3d6000ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc02005a0:	4501                	li	a0,0
ffffffffc02005a2:	4581                	li	a1,0
ffffffffc02005a4:	4601                	li	a2,0
ffffffffc02005a6:	4889                	li	a7,2
ffffffffc02005a8:	00000073          	ecall
ffffffffc02005ac:	2501                	sext.w	a0,a0
ffffffffc02005ae:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc02005b0:	3bc000ef          	jal	ra,ffffffffc020096c <intr_enable>
}
ffffffffc02005b4:	60e2                	ld	ra,24(sp)
ffffffffc02005b6:	6522                	ld	a0,8(sp)
ffffffffc02005b8:	6105                	addi	sp,sp,32
ffffffffc02005ba:	8082                	ret

ffffffffc02005bc <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc02005bc:	7119                	addi	sp,sp,-128
    cprintf("DTB Init\n");
ffffffffc02005be:	00007517          	auipc	a0,0x7
ffffffffc02005c2:	e1a50513          	addi	a0,a0,-486 # ffffffffc02073d8 <commands+0xa8>
void dtb_init(void) {
ffffffffc02005c6:	fc86                	sd	ra,120(sp)
ffffffffc02005c8:	f8a2                	sd	s0,112(sp)
ffffffffc02005ca:	e8d2                	sd	s4,80(sp)
ffffffffc02005cc:	f4a6                	sd	s1,104(sp)
ffffffffc02005ce:	f0ca                	sd	s2,96(sp)
ffffffffc02005d0:	ecce                	sd	s3,88(sp)
ffffffffc02005d2:	e4d6                	sd	s5,72(sp)
ffffffffc02005d4:	e0da                	sd	s6,64(sp)
ffffffffc02005d6:	fc5e                	sd	s7,56(sp)
ffffffffc02005d8:	f862                	sd	s8,48(sp)
ffffffffc02005da:	f466                	sd	s9,40(sp)
ffffffffc02005dc:	f06a                	sd	s10,32(sp)
ffffffffc02005de:	ec6e                	sd	s11,24(sp)
    cprintf("DTB Init\n");
ffffffffc02005e0:	bbdff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc02005e4:	0000e597          	auipc	a1,0xe
ffffffffc02005e8:	a1c5b583          	ld	a1,-1508(a1) # ffffffffc020e000 <boot_hartid>
ffffffffc02005ec:	00007517          	auipc	a0,0x7
ffffffffc02005f0:	dfc50513          	addi	a0,a0,-516 # ffffffffc02073e8 <commands+0xb8>
ffffffffc02005f4:	ba9ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc02005f8:	0000e417          	auipc	s0,0xe
ffffffffc02005fc:	a1040413          	addi	s0,s0,-1520 # ffffffffc020e008 <boot_dtb>
ffffffffc0200600:	600c                	ld	a1,0(s0)
ffffffffc0200602:	00007517          	auipc	a0,0x7
ffffffffc0200606:	df650513          	addi	a0,a0,-522 # ffffffffc02073f8 <commands+0xc8>
ffffffffc020060a:	b93ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc020060e:	00043a03          	ld	s4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc0200612:	00007517          	auipc	a0,0x7
ffffffffc0200616:	dfe50513          	addi	a0,a0,-514 # ffffffffc0207410 <commands+0xe0>
    if (boot_dtb == 0) {
ffffffffc020061a:	120a0463          	beqz	s4,ffffffffc0200742 <dtb_init+0x186>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc020061e:	57f5                	li	a5,-3
ffffffffc0200620:	07fa                	slli	a5,a5,0x1e
ffffffffc0200622:	00fa0733          	add	a4,s4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc0200626:	431c                	lw	a5,0(a4)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200628:	00ff0637          	lui	a2,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020062c:	6b41                	lui	s6,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020062e:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200632:	0187969b          	slliw	a3,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200636:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020063a:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020063e:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200642:	8df1                	and	a1,a1,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200644:	8ec9                	or	a3,a3,a0
ffffffffc0200646:	0087979b          	slliw	a5,a5,0x8
ffffffffc020064a:	1b7d                	addi	s6,s6,-1
ffffffffc020064c:	0167f7b3          	and	a5,a5,s6
ffffffffc0200650:	8dd5                	or	a1,a1,a3
ffffffffc0200652:	8ddd                	or	a1,a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc0200654:	d00e07b7          	lui	a5,0xd00e0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200658:	2581                	sext.w	a1,a1
    if (magic != 0xd00dfeed) {
ffffffffc020065a:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfe17115>
ffffffffc020065e:	10f59163          	bne	a1,a5,ffffffffc0200760 <dtb_init+0x1a4>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc0200662:	471c                	lw	a5,8(a4)
ffffffffc0200664:	4754                	lw	a3,12(a4)
    int in_memory_node = 0;
ffffffffc0200666:	4c81                	li	s9,0
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200668:	0087d59b          	srliw	a1,a5,0x8
ffffffffc020066c:	0086d51b          	srliw	a0,a3,0x8
ffffffffc0200670:	0186941b          	slliw	s0,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200674:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200678:	01879a1b          	slliw	s4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020067c:	0187d81b          	srliw	a6,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200680:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200684:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200688:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020068c:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200690:	8d71                	and	a0,a0,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200692:	01146433          	or	s0,s0,a7
ffffffffc0200696:	0086969b          	slliw	a3,a3,0x8
ffffffffc020069a:	010a6a33          	or	s4,s4,a6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020069e:	8e6d                	and	a2,a2,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006a0:	0087979b          	slliw	a5,a5,0x8
ffffffffc02006a4:	8c49                	or	s0,s0,a0
ffffffffc02006a6:	0166f6b3          	and	a3,a3,s6
ffffffffc02006aa:	00ca6a33          	or	s4,s4,a2
ffffffffc02006ae:	0167f7b3          	and	a5,a5,s6
ffffffffc02006b2:	8c55                	or	s0,s0,a3
ffffffffc02006b4:	00fa6a33          	or	s4,s4,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006b8:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006ba:	1a02                	slli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006bc:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006be:	020a5a13          	srli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02006c2:	943a                	add	s0,s0,a4
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02006c4:	9a3a                	add	s4,s4,a4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006c6:	00ff0c37          	lui	s8,0xff0
        switch (token) {
ffffffffc02006ca:	4b8d                	li	s7,3
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02006cc:	00007917          	auipc	s2,0x7
ffffffffc02006d0:	d9490913          	addi	s2,s2,-620 # ffffffffc0207460 <commands+0x130>
ffffffffc02006d4:	49bd                	li	s3,15
        switch (token) {
ffffffffc02006d6:	4d91                	li	s11,4
ffffffffc02006d8:	4d05                	li	s10,1
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02006da:	00007497          	auipc	s1,0x7
ffffffffc02006de:	d7e48493          	addi	s1,s1,-642 # ffffffffc0207458 <commands+0x128>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc02006e2:	000a2703          	lw	a4,0(s4)
ffffffffc02006e6:	004a0a93          	addi	s5,s4,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006ea:	0087569b          	srliw	a3,a4,0x8
ffffffffc02006ee:	0187179b          	slliw	a5,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006f2:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02006f6:	0106969b          	slliw	a3,a3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02006fa:	0107571b          	srliw	a4,a4,0x10
ffffffffc02006fe:	8fd1                	or	a5,a5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200700:	0186f6b3          	and	a3,a3,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200704:	0087171b          	slliw	a4,a4,0x8
ffffffffc0200708:	8fd5                	or	a5,a5,a3
ffffffffc020070a:	00eb7733          	and	a4,s6,a4
ffffffffc020070e:	8fd9                	or	a5,a5,a4
ffffffffc0200710:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc0200712:	09778c63          	beq	a5,s7,ffffffffc02007aa <dtb_init+0x1ee>
ffffffffc0200716:	00fbea63          	bltu	s7,a5,ffffffffc020072a <dtb_init+0x16e>
ffffffffc020071a:	07a78663          	beq	a5,s10,ffffffffc0200786 <dtb_init+0x1ca>
ffffffffc020071e:	4709                	li	a4,2
ffffffffc0200720:	00e79763          	bne	a5,a4,ffffffffc020072e <dtb_init+0x172>
ffffffffc0200724:	4c81                	li	s9,0
ffffffffc0200726:	8a56                	mv	s4,s5
ffffffffc0200728:	bf6d                	j	ffffffffc02006e2 <dtb_init+0x126>
ffffffffc020072a:	ffb78ee3          	beq	a5,s11,ffffffffc0200726 <dtb_init+0x16a>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc020072e:	00007517          	auipc	a0,0x7
ffffffffc0200732:	daa50513          	addi	a0,a0,-598 # ffffffffc02074d8 <commands+0x1a8>
ffffffffc0200736:	a67ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc020073a:	00007517          	auipc	a0,0x7
ffffffffc020073e:	dd650513          	addi	a0,a0,-554 # ffffffffc0207510 <commands+0x1e0>
}
ffffffffc0200742:	7446                	ld	s0,112(sp)
ffffffffc0200744:	70e6                	ld	ra,120(sp)
ffffffffc0200746:	74a6                	ld	s1,104(sp)
ffffffffc0200748:	7906                	ld	s2,96(sp)
ffffffffc020074a:	69e6                	ld	s3,88(sp)
ffffffffc020074c:	6a46                	ld	s4,80(sp)
ffffffffc020074e:	6aa6                	ld	s5,72(sp)
ffffffffc0200750:	6b06                	ld	s6,64(sp)
ffffffffc0200752:	7be2                	ld	s7,56(sp)
ffffffffc0200754:	7c42                	ld	s8,48(sp)
ffffffffc0200756:	7ca2                	ld	s9,40(sp)
ffffffffc0200758:	7d02                	ld	s10,32(sp)
ffffffffc020075a:	6de2                	ld	s11,24(sp)
ffffffffc020075c:	6109                	addi	sp,sp,128
    cprintf("DTB init completed\n");
ffffffffc020075e:	bc3d                	j	ffffffffc020019c <cprintf>
}
ffffffffc0200760:	7446                	ld	s0,112(sp)
ffffffffc0200762:	70e6                	ld	ra,120(sp)
ffffffffc0200764:	74a6                	ld	s1,104(sp)
ffffffffc0200766:	7906                	ld	s2,96(sp)
ffffffffc0200768:	69e6                	ld	s3,88(sp)
ffffffffc020076a:	6a46                	ld	s4,80(sp)
ffffffffc020076c:	6aa6                	ld	s5,72(sp)
ffffffffc020076e:	6b06                	ld	s6,64(sp)
ffffffffc0200770:	7be2                	ld	s7,56(sp)
ffffffffc0200772:	7c42                	ld	s8,48(sp)
ffffffffc0200774:	7ca2                	ld	s9,40(sp)
ffffffffc0200776:	7d02                	ld	s10,32(sp)
ffffffffc0200778:	6de2                	ld	s11,24(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020077a:	00007517          	auipc	a0,0x7
ffffffffc020077e:	cb650513          	addi	a0,a0,-842 # ffffffffc0207430 <commands+0x100>
}
ffffffffc0200782:	6109                	addi	sp,sp,128
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200784:	bc21                	j	ffffffffc020019c <cprintf>
                int name_len = strlen(name);
ffffffffc0200786:	8556                	mv	a0,s5
ffffffffc0200788:	075060ef          	jal	ra,ffffffffc0206ffc <strlen>
ffffffffc020078c:	8a2a                	mv	s4,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc020078e:	4619                	li	a2,6
ffffffffc0200790:	85a6                	mv	a1,s1
ffffffffc0200792:	8556                	mv	a0,s5
                int name_len = strlen(name);
ffffffffc0200794:	2a01                	sext.w	s4,s4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200796:	0cd060ef          	jal	ra,ffffffffc0207062 <strncmp>
ffffffffc020079a:	e111                	bnez	a0,ffffffffc020079e <dtb_init+0x1e2>
                    in_memory_node = 1;
ffffffffc020079c:	4c85                	li	s9,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc020079e:	0a91                	addi	s5,s5,4
ffffffffc02007a0:	9ad2                	add	s5,s5,s4
ffffffffc02007a2:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007a6:	8a56                	mv	s4,s5
ffffffffc02007a8:	bf2d                	j	ffffffffc02006e2 <dtb_init+0x126>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007aa:	004a2783          	lw	a5,4(s4)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007ae:	00ca0693          	addi	a3,s4,12
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007b2:	0087d71b          	srliw	a4,a5,0x8
ffffffffc02007b6:	01879a9b          	slliw	s5,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007ba:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007be:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007c2:	0107d79b          	srliw	a5,a5,0x10
ffffffffc02007c6:	00caeab3          	or	s5,s5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007ca:	01877733          	and	a4,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007ce:	0087979b          	slliw	a5,a5,0x8
ffffffffc02007d2:	00eaeab3          	or	s5,s5,a4
ffffffffc02007d6:	00fb77b3          	and	a5,s6,a5
ffffffffc02007da:	00faeab3          	or	s5,s5,a5
ffffffffc02007de:	2a81                	sext.w	s5,s5
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007e0:	000c9c63          	bnez	s9,ffffffffc02007f8 <dtb_init+0x23c>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc02007e4:	1a82                	slli	s5,s5,0x20
ffffffffc02007e6:	00368793          	addi	a5,a3,3
ffffffffc02007ea:	020ada93          	srli	s5,s5,0x20
ffffffffc02007ee:	9abe                	add	s5,s5,a5
ffffffffc02007f0:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc02007f4:	8a56                	mv	s4,s5
ffffffffc02007f6:	b5f5                	j	ffffffffc02006e2 <dtb_init+0x126>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02007f8:	008a2783          	lw	a5,8(s4)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007fc:	85ca                	mv	a1,s2
ffffffffc02007fe:	e436                	sd	a3,8(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200800:	0087d51b          	srliw	a0,a5,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200804:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200808:	0187971b          	slliw	a4,a5,0x18
ffffffffc020080c:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200810:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200814:	8f51                	or	a4,a4,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200816:	01857533          	and	a0,a0,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020081a:	0087979b          	slliw	a5,a5,0x8
ffffffffc020081e:	8d59                	or	a0,a0,a4
ffffffffc0200820:	00fb77b3          	and	a5,s6,a5
ffffffffc0200824:	8d5d                	or	a0,a0,a5
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc0200826:	1502                	slli	a0,a0,0x20
ffffffffc0200828:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc020082a:	9522                	add	a0,a0,s0
ffffffffc020082c:	019060ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc0200830:	66a2                	ld	a3,8(sp)
ffffffffc0200832:	f94d                	bnez	a0,ffffffffc02007e4 <dtb_init+0x228>
ffffffffc0200834:	fb59f8e3          	bgeu	s3,s5,ffffffffc02007e4 <dtb_init+0x228>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc0200838:	00ca3783          	ld	a5,12(s4)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc020083c:	014a3703          	ld	a4,20(s4)
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200840:	00007517          	auipc	a0,0x7
ffffffffc0200844:	c2850513          	addi	a0,a0,-984 # ffffffffc0207468 <commands+0x138>
           fdt32_to_cpu(x >> 32);
ffffffffc0200848:	4207d613          	srai	a2,a5,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020084c:	0087d31b          	srliw	t1,a5,0x8
           fdt32_to_cpu(x >> 32);
ffffffffc0200850:	42075593          	srai	a1,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200854:	0187de1b          	srliw	t3,a5,0x18
ffffffffc0200858:	0186581b          	srliw	a6,a2,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020085c:	0187941b          	slliw	s0,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200860:	0107d89b          	srliw	a7,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200864:	0187d693          	srli	a3,a5,0x18
ffffffffc0200868:	01861f1b          	slliw	t5,a2,0x18
ffffffffc020086c:	0087579b          	srliw	a5,a4,0x8
ffffffffc0200870:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200874:	0106561b          	srliw	a2,a2,0x10
ffffffffc0200878:	010f6f33          	or	t5,t5,a6
ffffffffc020087c:	0187529b          	srliw	t0,a4,0x18
ffffffffc0200880:	0185df9b          	srliw	t6,a1,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200884:	01837333          	and	t1,t1,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200888:	01c46433          	or	s0,s0,t3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020088c:	0186f6b3          	and	a3,a3,s8
ffffffffc0200890:	01859e1b          	slliw	t3,a1,0x18
ffffffffc0200894:	01871e9b          	slliw	t4,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200898:	0107581b          	srliw	a6,a4,0x10
ffffffffc020089c:	0086161b          	slliw	a2,a2,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008a0:	8361                	srli	a4,a4,0x18
ffffffffc02008a2:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008a6:	0105d59b          	srliw	a1,a1,0x10
ffffffffc02008aa:	01e6e6b3          	or	a3,a3,t5
ffffffffc02008ae:	00cb7633          	and	a2,s6,a2
ffffffffc02008b2:	0088181b          	slliw	a6,a6,0x8
ffffffffc02008b6:	0085959b          	slliw	a1,a1,0x8
ffffffffc02008ba:	00646433          	or	s0,s0,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008be:	0187f7b3          	and	a5,a5,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008c2:	01fe6333          	or	t1,t3,t6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02008c6:	01877c33          	and	s8,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02008ca:	0088989b          	slliw	a7,a7,0x8
ffffffffc02008ce:	011b78b3          	and	a7,s6,a7
ffffffffc02008d2:	005eeeb3          	or	t4,t4,t0
ffffffffc02008d6:	00c6e733          	or	a4,a3,a2
ffffffffc02008da:	006c6c33          	or	s8,s8,t1
ffffffffc02008de:	010b76b3          	and	a3,s6,a6
ffffffffc02008e2:	00bb7b33          	and	s6,s6,a1
ffffffffc02008e6:	01d7e7b3          	or	a5,a5,t4
ffffffffc02008ea:	016c6b33          	or	s6,s8,s6
ffffffffc02008ee:	01146433          	or	s0,s0,a7
ffffffffc02008f2:	8fd5                	or	a5,a5,a3
           fdt32_to_cpu(x >> 32);
ffffffffc02008f4:	1702                	slli	a4,a4,0x20
ffffffffc02008f6:	1b02                	slli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008f8:	1782                	slli	a5,a5,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc02008fa:	9301                	srli	a4,a4,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc02008fc:	1402                	slli	s0,s0,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc02008fe:	020b5b13          	srli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc0200902:	0167eb33          	or	s6,a5,s6
ffffffffc0200906:	8c59                	or	s0,s0,a4
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200908:	895ff0ef          	jal	ra,ffffffffc020019c <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc020090c:	85a2                	mv	a1,s0
ffffffffc020090e:	00007517          	auipc	a0,0x7
ffffffffc0200912:	b7a50513          	addi	a0,a0,-1158 # ffffffffc0207488 <commands+0x158>
ffffffffc0200916:	887ff0ef          	jal	ra,ffffffffc020019c <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc020091a:	014b5613          	srli	a2,s6,0x14
ffffffffc020091e:	85da                	mv	a1,s6
ffffffffc0200920:	00007517          	auipc	a0,0x7
ffffffffc0200924:	b8050513          	addi	a0,a0,-1152 # ffffffffc02074a0 <commands+0x170>
ffffffffc0200928:	875ff0ef          	jal	ra,ffffffffc020019c <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc020092c:	008b05b3          	add	a1,s6,s0
ffffffffc0200930:	15fd                	addi	a1,a1,-1
ffffffffc0200932:	00007517          	auipc	a0,0x7
ffffffffc0200936:	b8e50513          	addi	a0,a0,-1138 # ffffffffc02074c0 <commands+0x190>
ffffffffc020093a:	863ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("DTB init completed\n");
ffffffffc020093e:	00007517          	auipc	a0,0x7
ffffffffc0200942:	bd250513          	addi	a0,a0,-1070 # ffffffffc0207510 <commands+0x1e0>
        memory_base = mem_base;
ffffffffc0200946:	000c8797          	auipc	a5,0xc8
ffffffffc020094a:	4087bd23          	sd	s0,1050(a5) # ffffffffc02c8d60 <memory_base>
        memory_size = mem_size;
ffffffffc020094e:	000c8797          	auipc	a5,0xc8
ffffffffc0200952:	4167bd23          	sd	s6,1050(a5) # ffffffffc02c8d68 <memory_size>
    cprintf("DTB init completed\n");
ffffffffc0200956:	b3f5                	j	ffffffffc0200742 <dtb_init+0x186>

ffffffffc0200958 <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc0200958:	000c8517          	auipc	a0,0xc8
ffffffffc020095c:	40853503          	ld	a0,1032(a0) # ffffffffc02c8d60 <memory_base>
ffffffffc0200960:	8082                	ret

ffffffffc0200962 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
}
ffffffffc0200962:	000c8517          	auipc	a0,0xc8
ffffffffc0200966:	40653503          	ld	a0,1030(a0) # ffffffffc02c8d68 <memory_size>
ffffffffc020096a:	8082                	ret

ffffffffc020096c <intr_enable>:
#include <intr.h>
#include <riscv.h>

/* intr_enable - enable irq interrupt */
void intr_enable(void) { set_csr(sstatus, SSTATUS_SIE); }
ffffffffc020096c:	100167f3          	csrrsi	a5,sstatus,2
ffffffffc0200970:	8082                	ret

ffffffffc0200972 <intr_disable>:

/* intr_disable - disable irq interrupt */
void intr_disable(void) { clear_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200972:	100177f3          	csrrci	a5,sstatus,2
ffffffffc0200976:	8082                	ret

ffffffffc0200978 <pic_init>:
#include <picirq.h>

void pic_enable(unsigned int irq) {}

/* pic_init - initialize the 8259A interrupt controllers */
void pic_init(void) {}
ffffffffc0200978:	8082                	ret

ffffffffc020097a <idt_init>:
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);
ffffffffc020097a:	14005073          	csrwi	sscratch,0
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);
ffffffffc020097e:	00000797          	auipc	a5,0x0
ffffffffc0200982:	3d678793          	addi	a5,a5,982 # ffffffffc0200d54 <__alltraps>
ffffffffc0200986:	10579073          	csrw	stvec,a5
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);
ffffffffc020098a:	000407b7          	lui	a5,0x40
ffffffffc020098e:	1007a7f3          	csrrs	a5,sstatus,a5
}
ffffffffc0200992:	8082                	ret

ffffffffc0200994 <print_regs>:
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200994:	610c                	ld	a1,0(a0)
{
ffffffffc0200996:	1141                	addi	sp,sp,-16
ffffffffc0200998:	e022                	sd	s0,0(sp)
ffffffffc020099a:	842a                	mv	s0,a0
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc020099c:	00007517          	auipc	a0,0x7
ffffffffc02009a0:	b8c50513          	addi	a0,a0,-1140 # ffffffffc0207528 <commands+0x1f8>
{
ffffffffc02009a4:	e406                	sd	ra,8(sp)
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc02009a6:	ff6ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  ra       0x%08x\n", gpr->ra);
ffffffffc02009aa:	640c                	ld	a1,8(s0)
ffffffffc02009ac:	00007517          	auipc	a0,0x7
ffffffffc02009b0:	b9450513          	addi	a0,a0,-1132 # ffffffffc0207540 <commands+0x210>
ffffffffc02009b4:	fe8ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  sp       0x%08x\n", gpr->sp);
ffffffffc02009b8:	680c                	ld	a1,16(s0)
ffffffffc02009ba:	00007517          	auipc	a0,0x7
ffffffffc02009be:	b9e50513          	addi	a0,a0,-1122 # ffffffffc0207558 <commands+0x228>
ffffffffc02009c2:	fdaff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  gp       0x%08x\n", gpr->gp);
ffffffffc02009c6:	6c0c                	ld	a1,24(s0)
ffffffffc02009c8:	00007517          	auipc	a0,0x7
ffffffffc02009cc:	ba850513          	addi	a0,a0,-1112 # ffffffffc0207570 <commands+0x240>
ffffffffc02009d0:	fccff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  tp       0x%08x\n", gpr->tp);
ffffffffc02009d4:	700c                	ld	a1,32(s0)
ffffffffc02009d6:	00007517          	auipc	a0,0x7
ffffffffc02009da:	bb250513          	addi	a0,a0,-1102 # ffffffffc0207588 <commands+0x258>
ffffffffc02009de:	fbeff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t0       0x%08x\n", gpr->t0);
ffffffffc02009e2:	740c                	ld	a1,40(s0)
ffffffffc02009e4:	00007517          	auipc	a0,0x7
ffffffffc02009e8:	bbc50513          	addi	a0,a0,-1092 # ffffffffc02075a0 <commands+0x270>
ffffffffc02009ec:	fb0ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t1       0x%08x\n", gpr->t1);
ffffffffc02009f0:	780c                	ld	a1,48(s0)
ffffffffc02009f2:	00007517          	auipc	a0,0x7
ffffffffc02009f6:	bc650513          	addi	a0,a0,-1082 # ffffffffc02075b8 <commands+0x288>
ffffffffc02009fa:	fa2ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t2       0x%08x\n", gpr->t2);
ffffffffc02009fe:	7c0c                	ld	a1,56(s0)
ffffffffc0200a00:	00007517          	auipc	a0,0x7
ffffffffc0200a04:	bd050513          	addi	a0,a0,-1072 # ffffffffc02075d0 <commands+0x2a0>
ffffffffc0200a08:	f94ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s0       0x%08x\n", gpr->s0);
ffffffffc0200a0c:	602c                	ld	a1,64(s0)
ffffffffc0200a0e:	00007517          	auipc	a0,0x7
ffffffffc0200a12:	bda50513          	addi	a0,a0,-1062 # ffffffffc02075e8 <commands+0x2b8>
ffffffffc0200a16:	f86ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s1       0x%08x\n", gpr->s1);
ffffffffc0200a1a:	642c                	ld	a1,72(s0)
ffffffffc0200a1c:	00007517          	auipc	a0,0x7
ffffffffc0200a20:	be450513          	addi	a0,a0,-1052 # ffffffffc0207600 <commands+0x2d0>
ffffffffc0200a24:	f78ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a0       0x%08x\n", gpr->a0);
ffffffffc0200a28:	682c                	ld	a1,80(s0)
ffffffffc0200a2a:	00007517          	auipc	a0,0x7
ffffffffc0200a2e:	bee50513          	addi	a0,a0,-1042 # ffffffffc0207618 <commands+0x2e8>
ffffffffc0200a32:	f6aff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a1       0x%08x\n", gpr->a1);
ffffffffc0200a36:	6c2c                	ld	a1,88(s0)
ffffffffc0200a38:	00007517          	auipc	a0,0x7
ffffffffc0200a3c:	bf850513          	addi	a0,a0,-1032 # ffffffffc0207630 <commands+0x300>
ffffffffc0200a40:	f5cff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a2       0x%08x\n", gpr->a2);
ffffffffc0200a44:	702c                	ld	a1,96(s0)
ffffffffc0200a46:	00007517          	auipc	a0,0x7
ffffffffc0200a4a:	c0250513          	addi	a0,a0,-1022 # ffffffffc0207648 <commands+0x318>
ffffffffc0200a4e:	f4eff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a3       0x%08x\n", gpr->a3);
ffffffffc0200a52:	742c                	ld	a1,104(s0)
ffffffffc0200a54:	00007517          	auipc	a0,0x7
ffffffffc0200a58:	c0c50513          	addi	a0,a0,-1012 # ffffffffc0207660 <commands+0x330>
ffffffffc0200a5c:	f40ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a4       0x%08x\n", gpr->a4);
ffffffffc0200a60:	782c                	ld	a1,112(s0)
ffffffffc0200a62:	00007517          	auipc	a0,0x7
ffffffffc0200a66:	c1650513          	addi	a0,a0,-1002 # ffffffffc0207678 <commands+0x348>
ffffffffc0200a6a:	f32ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a5       0x%08x\n", gpr->a5);
ffffffffc0200a6e:	7c2c                	ld	a1,120(s0)
ffffffffc0200a70:	00007517          	auipc	a0,0x7
ffffffffc0200a74:	c2050513          	addi	a0,a0,-992 # ffffffffc0207690 <commands+0x360>
ffffffffc0200a78:	f24ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a6       0x%08x\n", gpr->a6);
ffffffffc0200a7c:	604c                	ld	a1,128(s0)
ffffffffc0200a7e:	00007517          	auipc	a0,0x7
ffffffffc0200a82:	c2a50513          	addi	a0,a0,-982 # ffffffffc02076a8 <commands+0x378>
ffffffffc0200a86:	f16ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  a7       0x%08x\n", gpr->a7);
ffffffffc0200a8a:	644c                	ld	a1,136(s0)
ffffffffc0200a8c:	00007517          	auipc	a0,0x7
ffffffffc0200a90:	c3450513          	addi	a0,a0,-972 # ffffffffc02076c0 <commands+0x390>
ffffffffc0200a94:	f08ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s2       0x%08x\n", gpr->s2);
ffffffffc0200a98:	684c                	ld	a1,144(s0)
ffffffffc0200a9a:	00007517          	auipc	a0,0x7
ffffffffc0200a9e:	c3e50513          	addi	a0,a0,-962 # ffffffffc02076d8 <commands+0x3a8>
ffffffffc0200aa2:	efaff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s3       0x%08x\n", gpr->s3);
ffffffffc0200aa6:	6c4c                	ld	a1,152(s0)
ffffffffc0200aa8:	00007517          	auipc	a0,0x7
ffffffffc0200aac:	c4850513          	addi	a0,a0,-952 # ffffffffc02076f0 <commands+0x3c0>
ffffffffc0200ab0:	eecff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s4       0x%08x\n", gpr->s4);
ffffffffc0200ab4:	704c                	ld	a1,160(s0)
ffffffffc0200ab6:	00007517          	auipc	a0,0x7
ffffffffc0200aba:	c5250513          	addi	a0,a0,-942 # ffffffffc0207708 <commands+0x3d8>
ffffffffc0200abe:	edeff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s5       0x%08x\n", gpr->s5);
ffffffffc0200ac2:	744c                	ld	a1,168(s0)
ffffffffc0200ac4:	00007517          	auipc	a0,0x7
ffffffffc0200ac8:	c5c50513          	addi	a0,a0,-932 # ffffffffc0207720 <commands+0x3f0>
ffffffffc0200acc:	ed0ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s6       0x%08x\n", gpr->s6);
ffffffffc0200ad0:	784c                	ld	a1,176(s0)
ffffffffc0200ad2:	00007517          	auipc	a0,0x7
ffffffffc0200ad6:	c6650513          	addi	a0,a0,-922 # ffffffffc0207738 <commands+0x408>
ffffffffc0200ada:	ec2ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s7       0x%08x\n", gpr->s7);
ffffffffc0200ade:	7c4c                	ld	a1,184(s0)
ffffffffc0200ae0:	00007517          	auipc	a0,0x7
ffffffffc0200ae4:	c7050513          	addi	a0,a0,-912 # ffffffffc0207750 <commands+0x420>
ffffffffc0200ae8:	eb4ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s8       0x%08x\n", gpr->s8);
ffffffffc0200aec:	606c                	ld	a1,192(s0)
ffffffffc0200aee:	00007517          	auipc	a0,0x7
ffffffffc0200af2:	c7a50513          	addi	a0,a0,-902 # ffffffffc0207768 <commands+0x438>
ffffffffc0200af6:	ea6ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s9       0x%08x\n", gpr->s9);
ffffffffc0200afa:	646c                	ld	a1,200(s0)
ffffffffc0200afc:	00007517          	auipc	a0,0x7
ffffffffc0200b00:	c8450513          	addi	a0,a0,-892 # ffffffffc0207780 <commands+0x450>
ffffffffc0200b04:	e98ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s10      0x%08x\n", gpr->s10);
ffffffffc0200b08:	686c                	ld	a1,208(s0)
ffffffffc0200b0a:	00007517          	auipc	a0,0x7
ffffffffc0200b0e:	c8e50513          	addi	a0,a0,-882 # ffffffffc0207798 <commands+0x468>
ffffffffc0200b12:	e8aff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  s11      0x%08x\n", gpr->s11);
ffffffffc0200b16:	6c6c                	ld	a1,216(s0)
ffffffffc0200b18:	00007517          	auipc	a0,0x7
ffffffffc0200b1c:	c9850513          	addi	a0,a0,-872 # ffffffffc02077b0 <commands+0x480>
ffffffffc0200b20:	e7cff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t3       0x%08x\n", gpr->t3);
ffffffffc0200b24:	706c                	ld	a1,224(s0)
ffffffffc0200b26:	00007517          	auipc	a0,0x7
ffffffffc0200b2a:	ca250513          	addi	a0,a0,-862 # ffffffffc02077c8 <commands+0x498>
ffffffffc0200b2e:	e6eff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t4       0x%08x\n", gpr->t4);
ffffffffc0200b32:	746c                	ld	a1,232(s0)
ffffffffc0200b34:	00007517          	auipc	a0,0x7
ffffffffc0200b38:	cac50513          	addi	a0,a0,-852 # ffffffffc02077e0 <commands+0x4b0>
ffffffffc0200b3c:	e60ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t5       0x%08x\n", gpr->t5);
ffffffffc0200b40:	786c                	ld	a1,240(s0)
ffffffffc0200b42:	00007517          	auipc	a0,0x7
ffffffffc0200b46:	cb650513          	addi	a0,a0,-842 # ffffffffc02077f8 <commands+0x4c8>
ffffffffc0200b4a:	e52ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b4e:	7c6c                	ld	a1,248(s0)
}
ffffffffc0200b50:	6402                	ld	s0,0(sp)
ffffffffc0200b52:	60a2                	ld	ra,8(sp)
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b54:	00007517          	auipc	a0,0x7
ffffffffc0200b58:	cbc50513          	addi	a0,a0,-836 # ffffffffc0207810 <commands+0x4e0>
}
ffffffffc0200b5c:	0141                	addi	sp,sp,16
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b5e:	e3eff06f          	j	ffffffffc020019c <cprintf>

ffffffffc0200b62 <print_trapframe>:
{
ffffffffc0200b62:	1141                	addi	sp,sp,-16
ffffffffc0200b64:	e022                	sd	s0,0(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b66:	85aa                	mv	a1,a0
{
ffffffffc0200b68:	842a                	mv	s0,a0
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b6a:	00007517          	auipc	a0,0x7
ffffffffc0200b6e:	cbe50513          	addi	a0,a0,-834 # ffffffffc0207828 <commands+0x4f8>
{
ffffffffc0200b72:	e406                	sd	ra,8(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b74:	e28ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    print_regs(&tf->gpr);
ffffffffc0200b78:	8522                	mv	a0,s0
ffffffffc0200b7a:	e1bff0ef          	jal	ra,ffffffffc0200994 <print_regs>
    cprintf("  status   0x%08x\n", tf->status);
ffffffffc0200b7e:	10043583          	ld	a1,256(s0)
ffffffffc0200b82:	00007517          	auipc	a0,0x7
ffffffffc0200b86:	cbe50513          	addi	a0,a0,-834 # ffffffffc0207840 <commands+0x510>
ffffffffc0200b8a:	e12ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  epc      0x%08x\n", tf->epc);
ffffffffc0200b8e:	10843583          	ld	a1,264(s0)
ffffffffc0200b92:	00007517          	auipc	a0,0x7
ffffffffc0200b96:	cc650513          	addi	a0,a0,-826 # ffffffffc0207858 <commands+0x528>
ffffffffc0200b9a:	e02ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  tval 0x%08x\n", tf->tval);
ffffffffc0200b9e:	11043583          	ld	a1,272(s0)
ffffffffc0200ba2:	00007517          	auipc	a0,0x7
ffffffffc0200ba6:	cce50513          	addi	a0,a0,-818 # ffffffffc0207870 <commands+0x540>
ffffffffc0200baa:	df2ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bae:	11843583          	ld	a1,280(s0)
}
ffffffffc0200bb2:	6402                	ld	s0,0(sp)
ffffffffc0200bb4:	60a2                	ld	ra,8(sp)
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bb6:	00007517          	auipc	a0,0x7
ffffffffc0200bba:	cca50513          	addi	a0,a0,-822 # ffffffffc0207880 <commands+0x550>
}
ffffffffc0200bbe:	0141                	addi	sp,sp,16
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200bc0:	ddcff06f          	j	ffffffffc020019c <cprintf>

ffffffffc0200bc4 <interrupt_handler>:
//lab6 function1-2 2411153 update interrupt_handler

void interrupt_handler(struct trapframe *tf)
{
    const uintptr_t interrupt_bit = (uintptr_t)1 << 63;
    uintptr_t cause = tf->cause & ~interrupt_bit;
ffffffffc0200bc4:	11853583          	ld	a1,280(a0)
{
ffffffffc0200bc8:	1141                	addi	sp,sp,-16
ffffffffc0200bca:	e406                	sd	ra,8(sp)
    uintptr_t cause = tf->cause & ~interrupt_bit;
ffffffffc0200bcc:	0586                	slli	a1,a1,0x1
{
ffffffffc0200bce:	e022                	sd	s0,0(sp)

    if (cause == IRQ_S_TIMER)
ffffffffc0200bd0:	4795                	li	a5,5
    uintptr_t cause = tf->cause & ~interrupt_bit;
ffffffffc0200bd2:	8185                	srli	a1,a1,0x1
    if (cause == IRQ_S_TIMER)
ffffffffc0200bd4:	04f58463          	beq	a1,a5,ffffffffc0200c1c <interrupt_handler+0x58>
        [IRQ_H_EXT] = "Hypervisor external interrupt",
        [IRQ_M_EXT] = "Machine external interrupt",
        [IRQ_COP] = "Coprocessor interrupt",
        [IRQ_HOST] = "Host interrupt",
    };
    if (cause < sizeof(messages) / sizeof(messages[0]) && messages[cause])
ffffffffc0200bd8:	47b5                	li	a5,13
ffffffffc0200bda:	842a                	mv	s0,a0
ffffffffc0200bdc:	00b7eb63          	bltu	a5,a1,ffffffffc0200bf2 <interrupt_handler+0x2e>
ffffffffc0200be0:	00359713          	slli	a4,a1,0x3
ffffffffc0200be4:	00007797          	auipc	a5,0x7
ffffffffc0200be8:	e7c78793          	addi	a5,a5,-388 # ffffffffc0207a60 <messages.0>
ffffffffc0200bec:	97ba                	add	a5,a5,a4
ffffffffc0200bee:	639c                	ld	a5,0(a5)
ffffffffc0200bf0:	ef81                	bnez	a5,ffffffffc0200c08 <interrupt_handler+0x44>
    {
        cprintf("%s\n", messages[cause]);
        return;
    }
    cprintf("Unknown interrupt: cause %lu\n", (unsigned long)cause);
ffffffffc0200bf2:	00007517          	auipc	a0,0x7
ffffffffc0200bf6:	cae50513          	addi	a0,a0,-850 # ffffffffc02078a0 <commands+0x570>
ffffffffc0200bfa:	da2ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    print_trapframe(tf);
ffffffffc0200bfe:	8522                	mv	a0,s0
}
ffffffffc0200c00:	6402                	ld	s0,0(sp)
ffffffffc0200c02:	60a2                	ld	ra,8(sp)
ffffffffc0200c04:	0141                	addi	sp,sp,16
    print_trapframe(tf);
ffffffffc0200c06:	bfb1                	j	ffffffffc0200b62 <print_trapframe>
}
ffffffffc0200c08:	6402                	ld	s0,0(sp)
ffffffffc0200c0a:	60a2                	ld	ra,8(sp)
        cprintf("%s\n", messages[cause]);
ffffffffc0200c0c:	85be                	mv	a1,a5
ffffffffc0200c0e:	00007517          	auipc	a0,0x7
ffffffffc0200c12:	c8a50513          	addi	a0,a0,-886 # ffffffffc0207898 <commands+0x568>
}
ffffffffc0200c16:	0141                	addi	sp,sp,16
        cprintf("%s\n", messages[cause]);
ffffffffc0200c18:	d84ff06f          	j	ffffffffc020019c <cprintf>
        clock_set_next_event();
ffffffffc0200c1c:	917ff0ef          	jal	ra,ffffffffc0200532 <clock_set_next_event>
        ++ticks;
ffffffffc0200c20:	000c8717          	auipc	a4,0xc8
ffffffffc0200c24:	13870713          	addi	a4,a4,312 # ffffffffc02c8d58 <ticks>
ffffffffc0200c28:	631c                	ld	a5,0(a4)
        if (current != NULL)
ffffffffc0200c2a:	000c8517          	auipc	a0,0xc8
ffffffffc0200c2e:	17e53503          	ld	a0,382(a0) # ffffffffc02c8da8 <current>
        ++ticks;
ffffffffc0200c32:	0785                	addi	a5,a5,1
ffffffffc0200c34:	e31c                	sd	a5,0(a4)
        if (current != NULL)
ffffffffc0200c36:	c511                	beqz	a0,ffffffffc0200c42 <interrupt_handler+0x7e>
}
ffffffffc0200c38:	6402                	ld	s0,0(sp)
ffffffffc0200c3a:	60a2                	ld	ra,8(sp)
ffffffffc0200c3c:	0141                	addi	sp,sp,16
            sched_class_proc_tick(current);
ffffffffc0200c3e:	5290406f          	j	ffffffffc0205966 <sched_class_proc_tick>
}
ffffffffc0200c42:	60a2                	ld	ra,8(sp)
ffffffffc0200c44:	6402                	ld	s0,0(sp)
ffffffffc0200c46:	0141                	addi	sp,sp,16
ffffffffc0200c48:	8082                	ret

ffffffffc0200c4a <exception_handler>:

//lab5 请补充你在lab5中的代码

void exception_handler(struct trapframe *tf)
{
    switch (tf->cause)
ffffffffc0200c4a:	11853783          	ld	a5,280(a0)
{
ffffffffc0200c4e:	1141                	addi	sp,sp,-16
ffffffffc0200c50:	e022                	sd	s0,0(sp)
ffffffffc0200c52:	e406                	sd	ra,8(sp)
    switch (tf->cause)
ffffffffc0200c54:	470d                	li	a4,3
{
ffffffffc0200c56:	842a                	mv	s0,a0
    switch (tf->cause)
ffffffffc0200c58:	00e78c63          	beq	a5,a4,ffffffffc0200c70 <exception_handler+0x26>
ffffffffc0200c5c:	4721                	li	a4,8
ffffffffc0200c5e:	04e78b63          	beq	a5,a4,ffffffffc0200cb4 <exception_handler+0x6a>
ffffffffc0200c62:	4709                	li	a4,2
ffffffffc0200c64:	02e78f63          	beq	a5,a4,ffffffffc0200ca2 <exception_handler+0x58>
    }

    // Both instruction widths used in the lab start on a halfword boundary.
    uint16_t first_halfword = *(const volatile uint16_t *)tf->epc;
    tf->epc += (first_halfword & 3) == 3 ? 4 : 2;
}
ffffffffc0200c68:	6402                	ld	s0,0(sp)
ffffffffc0200c6a:	60a2                	ld	ra,8(sp)
ffffffffc0200c6c:	0141                	addi	sp,sp,16
        print_trapframe(tf);
ffffffffc0200c6e:	bdd5                	j	ffffffffc0200b62 <print_trapframe>
        cprintf("Breakpoint at %p\n", (void *)tf->epc);
ffffffffc0200c70:	10853583          	ld	a1,264(a0)
ffffffffc0200c74:	00007517          	auipc	a0,0x7
ffffffffc0200c78:	c6c50513          	addi	a0,a0,-916 # ffffffffc02078e0 <commands+0x5b0>
ffffffffc0200c7c:	d20ff0ef          	jal	ra,ffffffffc020019c <cprintf>
    uint16_t first_halfword = *(const volatile uint16_t *)tf->epc;
ffffffffc0200c80:	10843783          	ld	a5,264(s0)
    tf->epc += (first_halfword & 3) == 3 ? 4 : 2;
ffffffffc0200c84:	460d                	li	a2,3
ffffffffc0200c86:	4691                	li	a3,4
    uint16_t first_halfword = *(const volatile uint16_t *)tf->epc;
ffffffffc0200c88:	0007d703          	lhu	a4,0(a5)
    tf->epc += (first_halfword & 3) == 3 ? 4 : 2;
ffffffffc0200c8c:	8b0d                	andi	a4,a4,3
ffffffffc0200c8e:	00c70363          	beq	a4,a2,ffffffffc0200c94 <exception_handler+0x4a>
ffffffffc0200c92:	4689                	li	a3,2
ffffffffc0200c94:	97b6                	add	a5,a5,a3
}
ffffffffc0200c96:	60a2                	ld	ra,8(sp)
    tf->epc += (first_halfword & 3) == 3 ? 4 : 2;
ffffffffc0200c98:	10f43423          	sd	a5,264(s0)
}
ffffffffc0200c9c:	6402                	ld	s0,0(sp)
ffffffffc0200c9e:	0141                	addi	sp,sp,16
ffffffffc0200ca0:	8082                	ret
        cprintf("Illegal instruction at %p\n", (void *)tf->epc);
ffffffffc0200ca2:	10853583          	ld	a1,264(a0)
ffffffffc0200ca6:	00007517          	auipc	a0,0x7
ffffffffc0200caa:	c1a50513          	addi	a0,a0,-998 # ffffffffc02078c0 <commands+0x590>
ffffffffc0200cae:	ceeff0ef          	jal	ra,ffffffffc020019c <cprintf>
        break;
ffffffffc0200cb2:	b7f9                	j	ffffffffc0200c80 <exception_handler+0x36>
        tf->epc += 4;
ffffffffc0200cb4:	10853783          	ld	a5,264(a0)
}
ffffffffc0200cb8:	6402                	ld	s0,0(sp)
ffffffffc0200cba:	60a2                	ld	ra,8(sp)
        tf->epc += 4;
ffffffffc0200cbc:	0791                	addi	a5,a5,4
ffffffffc0200cbe:	10f53423          	sd	a5,264(a0)
}
ffffffffc0200cc2:	0141                	addi	sp,sp,16
        syscall();
ffffffffc0200cc4:	6cd0506f          	j	ffffffffc0206b90 <syscall>

ffffffffc0200cc8 <trap>:
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
ffffffffc0200cc8:	1101                	addi	sp,sp,-32
ffffffffc0200cca:	e822                	sd	s0,16(sp)
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
ffffffffc0200ccc:	000c8417          	auipc	s0,0xc8
ffffffffc0200cd0:	0dc40413          	addi	s0,s0,220 # ffffffffc02c8da8 <current>
ffffffffc0200cd4:	6018                	ld	a4,0(s0)
{
ffffffffc0200cd6:	ec06                	sd	ra,24(sp)
ffffffffc0200cd8:	e426                	sd	s1,8(sp)
ffffffffc0200cda:	e04a                	sd	s2,0(sp)
    if ((intptr_t)tf->cause < 0)
ffffffffc0200cdc:	11853683          	ld	a3,280(a0)
    if (current == NULL)
ffffffffc0200ce0:	cf1d                	beqz	a4,ffffffffc0200d1e <trap+0x56>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200ce2:	10053483          	ld	s1,256(a0)
    {
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
ffffffffc0200ce6:	0a073903          	ld	s2,160(a4)
        current->tf = tf;
ffffffffc0200cea:	f348                	sd	a0,160(a4)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200cec:	1004f493          	andi	s1,s1,256
    if ((intptr_t)tf->cause < 0)
ffffffffc0200cf0:	0206c463          	bltz	a3,ffffffffc0200d18 <trap+0x50>
        exception_handler(tf);
ffffffffc0200cf4:	f57ff0ef          	jal	ra,ffffffffc0200c4a <exception_handler>

        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;
ffffffffc0200cf8:	601c                	ld	a5,0(s0)
ffffffffc0200cfa:	0b27b023          	sd	s2,160(a5)
        if (!in_kernel)
ffffffffc0200cfe:	e499                	bnez	s1,ffffffffc0200d0c <trap+0x44>
        {
            if (current->flags & PF_EXITING)
ffffffffc0200d00:	0b07a703          	lw	a4,176(a5)
ffffffffc0200d04:	8b05                	andi	a4,a4,1
ffffffffc0200d06:	e329                	bnez	a4,ffffffffc0200d48 <trap+0x80>
            {
                do_exit(-E_KILLED);
            }
            if (current->need_resched)
ffffffffc0200d08:	6f9c                	ld	a5,24(a5)
ffffffffc0200d0a:	eb85                	bnez	a5,ffffffffc0200d3a <trap+0x72>
            {
                schedule();
            }
        }
    }
}
ffffffffc0200d0c:	60e2                	ld	ra,24(sp)
ffffffffc0200d0e:	6442                	ld	s0,16(sp)
ffffffffc0200d10:	64a2                	ld	s1,8(sp)
ffffffffc0200d12:	6902                	ld	s2,0(sp)
ffffffffc0200d14:	6105                	addi	sp,sp,32
ffffffffc0200d16:	8082                	ret
        interrupt_handler(tf);
ffffffffc0200d18:	eadff0ef          	jal	ra,ffffffffc0200bc4 <interrupt_handler>
ffffffffc0200d1c:	bff1                	j	ffffffffc0200cf8 <trap+0x30>
    if ((intptr_t)tf->cause < 0)
ffffffffc0200d1e:	0006c863          	bltz	a3,ffffffffc0200d2e <trap+0x66>
}
ffffffffc0200d22:	6442                	ld	s0,16(sp)
ffffffffc0200d24:	60e2                	ld	ra,24(sp)
ffffffffc0200d26:	64a2                	ld	s1,8(sp)
ffffffffc0200d28:	6902                	ld	s2,0(sp)
ffffffffc0200d2a:	6105                	addi	sp,sp,32
        exception_handler(tf);
ffffffffc0200d2c:	bf39                	j	ffffffffc0200c4a <exception_handler>
}
ffffffffc0200d2e:	6442                	ld	s0,16(sp)
ffffffffc0200d30:	60e2                	ld	ra,24(sp)
ffffffffc0200d32:	64a2                	ld	s1,8(sp)
ffffffffc0200d34:	6902                	ld	s2,0(sp)
ffffffffc0200d36:	6105                	addi	sp,sp,32
        interrupt_handler(tf);
ffffffffc0200d38:	b571                	j	ffffffffc0200bc4 <interrupt_handler>
}
ffffffffc0200d3a:	6442                	ld	s0,16(sp)
ffffffffc0200d3c:	60e2                	ld	ra,24(sp)
ffffffffc0200d3e:	64a2                	ld	s1,8(sp)
ffffffffc0200d40:	6902                	ld	s2,0(sp)
ffffffffc0200d42:	6105                	addi	sp,sp,32
                schedule();
ffffffffc0200d44:	54f0406f          	j	ffffffffc0205a92 <schedule>
                do_exit(-E_KILLED);
ffffffffc0200d48:	555d                	li	a0,-9
ffffffffc0200d4a:	54e030ef          	jal	ra,ffffffffc0204298 <do_exit>
            if (current->need_resched)
ffffffffc0200d4e:	601c                	ld	a5,0(s0)
ffffffffc0200d50:	bf65                	j	ffffffffc0200d08 <trap+0x40>
	...

ffffffffc0200d54 <__alltraps>:
    LOAD x2, 2*REGBYTES(sp)
    .endm

    .globl __alltraps
__alltraps:
    SAVE_ALL
ffffffffc0200d54:	14011173          	csrrw	sp,sscratch,sp
ffffffffc0200d58:	00011463          	bnez	sp,ffffffffc0200d60 <__alltraps+0xc>
ffffffffc0200d5c:	14002173          	csrr	sp,sscratch
ffffffffc0200d60:	712d                	addi	sp,sp,-288
ffffffffc0200d62:	e002                	sd	zero,0(sp)
ffffffffc0200d64:	e406                	sd	ra,8(sp)
ffffffffc0200d66:	ec0e                	sd	gp,24(sp)
ffffffffc0200d68:	f012                	sd	tp,32(sp)
ffffffffc0200d6a:	f416                	sd	t0,40(sp)
ffffffffc0200d6c:	f81a                	sd	t1,48(sp)
ffffffffc0200d6e:	fc1e                	sd	t2,56(sp)
ffffffffc0200d70:	e0a2                	sd	s0,64(sp)
ffffffffc0200d72:	e4a6                	sd	s1,72(sp)
ffffffffc0200d74:	e8aa                	sd	a0,80(sp)
ffffffffc0200d76:	ecae                	sd	a1,88(sp)
ffffffffc0200d78:	f0b2                	sd	a2,96(sp)
ffffffffc0200d7a:	f4b6                	sd	a3,104(sp)
ffffffffc0200d7c:	f8ba                	sd	a4,112(sp)
ffffffffc0200d7e:	fcbe                	sd	a5,120(sp)
ffffffffc0200d80:	e142                	sd	a6,128(sp)
ffffffffc0200d82:	e546                	sd	a7,136(sp)
ffffffffc0200d84:	e94a                	sd	s2,144(sp)
ffffffffc0200d86:	ed4e                	sd	s3,152(sp)
ffffffffc0200d88:	f152                	sd	s4,160(sp)
ffffffffc0200d8a:	f556                	sd	s5,168(sp)
ffffffffc0200d8c:	f95a                	sd	s6,176(sp)
ffffffffc0200d8e:	fd5e                	sd	s7,184(sp)
ffffffffc0200d90:	e1e2                	sd	s8,192(sp)
ffffffffc0200d92:	e5e6                	sd	s9,200(sp)
ffffffffc0200d94:	e9ea                	sd	s10,208(sp)
ffffffffc0200d96:	edee                	sd	s11,216(sp)
ffffffffc0200d98:	f1f2                	sd	t3,224(sp)
ffffffffc0200d9a:	f5f6                	sd	t4,232(sp)
ffffffffc0200d9c:	f9fa                	sd	t5,240(sp)
ffffffffc0200d9e:	fdfe                	sd	t6,248(sp)
ffffffffc0200da0:	14001473          	csrrw	s0,sscratch,zero
ffffffffc0200da4:	100024f3          	csrr	s1,sstatus
ffffffffc0200da8:	14102973          	csrr	s2,sepc
ffffffffc0200dac:	143029f3          	csrr	s3,stval
ffffffffc0200db0:	14202a73          	csrr	s4,scause
ffffffffc0200db4:	e822                	sd	s0,16(sp)
ffffffffc0200db6:	e226                	sd	s1,256(sp)
ffffffffc0200db8:	e64a                	sd	s2,264(sp)
ffffffffc0200dba:	ea4e                	sd	s3,272(sp)
ffffffffc0200dbc:	ee52                	sd	s4,280(sp)

    #lab3:填写你在lab3中完成的代码

    mv s0, sp
ffffffffc0200dbe:	840a                	mv	s0,sp
    mv a0, sp
ffffffffc0200dc0:	850a                	mv	a0,sp
    call trap
ffffffffc0200dc2:	f07ff0ef          	jal	ra,ffffffffc0200cc8 <trap>
    mv sp, s0
ffffffffc0200dc6:	8122                	mv	sp,s0

ffffffffc0200dc8 <__trapret>:
    # sp should be the same as before "jal trap"

    .globl __trapret
__trapret:
    RESTORE_ALL
ffffffffc0200dc8:	6412                	ld	s0,256(sp)
ffffffffc0200dca:	64b2                	ld	s1,264(sp)
ffffffffc0200dcc:	10047293          	andi	t0,s0,256
ffffffffc0200dd0:	00029663          	bnez	t0,ffffffffc0200ddc <__trapret+0x14>
ffffffffc0200dd4:	12010293          	addi	t0,sp,288
ffffffffc0200dd8:	14029073          	csrw	sscratch,t0
ffffffffc0200ddc:	10041073          	csrw	sstatus,s0
ffffffffc0200de0:	14149073          	csrw	sepc,s1
ffffffffc0200de4:	60a2                	ld	ra,8(sp)
ffffffffc0200de6:	61e2                	ld	gp,24(sp)
ffffffffc0200de8:	7202                	ld	tp,32(sp)
ffffffffc0200dea:	72a2                	ld	t0,40(sp)
ffffffffc0200dec:	7342                	ld	t1,48(sp)
ffffffffc0200dee:	73e2                	ld	t2,56(sp)
ffffffffc0200df0:	6406                	ld	s0,64(sp)
ffffffffc0200df2:	64a6                	ld	s1,72(sp)
ffffffffc0200df4:	6546                	ld	a0,80(sp)
ffffffffc0200df6:	65e6                	ld	a1,88(sp)
ffffffffc0200df8:	7606                	ld	a2,96(sp)
ffffffffc0200dfa:	76a6                	ld	a3,104(sp)
ffffffffc0200dfc:	7746                	ld	a4,112(sp)
ffffffffc0200dfe:	77e6                	ld	a5,120(sp)
ffffffffc0200e00:	680a                	ld	a6,128(sp)
ffffffffc0200e02:	68aa                	ld	a7,136(sp)
ffffffffc0200e04:	694a                	ld	s2,144(sp)
ffffffffc0200e06:	69ea                	ld	s3,152(sp)
ffffffffc0200e08:	7a0a                	ld	s4,160(sp)
ffffffffc0200e0a:	7aaa                	ld	s5,168(sp)
ffffffffc0200e0c:	7b4a                	ld	s6,176(sp)
ffffffffc0200e0e:	7bea                	ld	s7,184(sp)
ffffffffc0200e10:	6c0e                	ld	s8,192(sp)
ffffffffc0200e12:	6cae                	ld	s9,200(sp)
ffffffffc0200e14:	6d4e                	ld	s10,208(sp)
ffffffffc0200e16:	6dee                	ld	s11,216(sp)
ffffffffc0200e18:	7e0e                	ld	t3,224(sp)
ffffffffc0200e1a:	7eae                	ld	t4,232(sp)
ffffffffc0200e1c:	7f4e                	ld	t5,240(sp)
ffffffffc0200e1e:	7fee                	ld	t6,248(sp)
ffffffffc0200e20:	6142                	ld	sp,16(sp)
    # return from supervisor call
    sret
ffffffffc0200e22:	10200073          	sret

ffffffffc0200e26 <forkrets>:
 
    .globl forkrets
forkrets:
    # set stack to this new process's trapframe
    move sp, a0
ffffffffc0200e26:	812a                	mv	sp,a0
    j __trapret
ffffffffc0200e28:	b745                	j	ffffffffc0200dc8 <__trapret>

ffffffffc0200e2a <default_init>:
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc0200e2a:	000c4797          	auipc	a5,0xc4
ffffffffc0200e2e:	ece78793          	addi	a5,a5,-306 # ffffffffc02c4cf8 <free_area>
ffffffffc0200e32:	e79c                	sd	a5,8(a5)
ffffffffc0200e34:	e39c                	sd	a5,0(a5)
#define nr_free (free_area.nr_free)

static void
default_init(void) {
    list_init(&free_list);
    nr_free = 0;
ffffffffc0200e36:	0007a823          	sw	zero,16(a5)
}
ffffffffc0200e3a:	8082                	ret

ffffffffc0200e3c <default_nr_free_pages>:
}

static size_t
default_nr_free_pages(void) {
    return nr_free;
}
ffffffffc0200e3c:	000c4517          	auipc	a0,0xc4
ffffffffc0200e40:	ecc56503          	lwu	a0,-308(a0) # ffffffffc02c4d08 <free_area+0x10>
ffffffffc0200e44:	8082                	ret

ffffffffc0200e46 <default_check>:

// LAB2: below code is used to check the first fit allocation algorithm (your EXERCISE 1)
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
default_check(void)
{
ffffffffc0200e46:	715d                	addi	sp,sp,-80
ffffffffc0200e48:	e0a2                	sd	s0,64(sp)
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc0200e4a:	000c4417          	auipc	s0,0xc4
ffffffffc0200e4e:	eae40413          	addi	s0,s0,-338 # ffffffffc02c4cf8 <free_area>
ffffffffc0200e52:	641c                	ld	a5,8(s0)
ffffffffc0200e54:	e486                	sd	ra,72(sp)
ffffffffc0200e56:	fc26                	sd	s1,56(sp)
ffffffffc0200e58:	f84a                	sd	s2,48(sp)
ffffffffc0200e5a:	f44e                	sd	s3,40(sp)
ffffffffc0200e5c:	f052                	sd	s4,32(sp)
ffffffffc0200e5e:	ec56                	sd	s5,24(sp)
ffffffffc0200e60:	e85a                	sd	s6,16(sp)
ffffffffc0200e62:	e45e                	sd	s7,8(sp)
ffffffffc0200e64:	e062                	sd	s8,0(sp)
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0200e66:	2a878d63          	beq	a5,s0,ffffffffc0201120 <default_check+0x2da>
    int count = 0, total = 0;
ffffffffc0200e6a:	4481                	li	s1,0
ffffffffc0200e6c:	4901                	li	s2,0
 * test_bit - Determine whether a bit is set
 * @nr:     the bit to test
 * @addr:   the address to count from
 * */
static inline bool test_bit(int nr, volatile void *addr) {
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0200e6e:	ff07b703          	ld	a4,-16(a5)
    {
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc0200e72:	8b09                	andi	a4,a4,2
ffffffffc0200e74:	2a070a63          	beqz	a4,ffffffffc0201128 <default_check+0x2e2>
        count++, total += p->property;
ffffffffc0200e78:	ff87a703          	lw	a4,-8(a5)
ffffffffc0200e7c:	679c                	ld	a5,8(a5)
ffffffffc0200e7e:	2905                	addiw	s2,s2,1
ffffffffc0200e80:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0200e82:	fe8796e3          	bne	a5,s0,ffffffffc0200e6e <default_check+0x28>
    }
    assert(total == nr_free_pages());
ffffffffc0200e86:	89a6                	mv	s3,s1
ffffffffc0200e88:	6b9000ef          	jal	ra,ffffffffc0201d40 <nr_free_pages>
ffffffffc0200e8c:	6f351e63          	bne	a0,s3,ffffffffc0201588 <default_check+0x742>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200e90:	4505                	li	a0,1
ffffffffc0200e92:	631000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200e96:	8aaa                	mv	s5,a0
ffffffffc0200e98:	42050863          	beqz	a0,ffffffffc02012c8 <default_check+0x482>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200e9c:	4505                	li	a0,1
ffffffffc0200e9e:	625000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200ea2:	89aa                	mv	s3,a0
ffffffffc0200ea4:	70050263          	beqz	a0,ffffffffc02015a8 <default_check+0x762>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200ea8:	4505                	li	a0,1
ffffffffc0200eaa:	619000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200eae:	8a2a                	mv	s4,a0
ffffffffc0200eb0:	48050c63          	beqz	a0,ffffffffc0201348 <default_check+0x502>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200eb4:	293a8a63          	beq	s5,s3,ffffffffc0201148 <default_check+0x302>
ffffffffc0200eb8:	28aa8863          	beq	s5,a0,ffffffffc0201148 <default_check+0x302>
ffffffffc0200ebc:	28a98663          	beq	s3,a0,ffffffffc0201148 <default_check+0x302>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200ec0:	000aa783          	lw	a5,0(s5)
ffffffffc0200ec4:	2a079263          	bnez	a5,ffffffffc0201168 <default_check+0x322>
ffffffffc0200ec8:	0009a783          	lw	a5,0(s3)
ffffffffc0200ecc:	28079e63          	bnez	a5,ffffffffc0201168 <default_check+0x322>
ffffffffc0200ed0:	411c                	lw	a5,0(a0)
ffffffffc0200ed2:	28079b63          	bnez	a5,ffffffffc0201168 <default_check+0x322>
extern uint_t va_pa_offset;

static inline ppn_t
page2ppn(struct Page *page)
{
    return page - pages + nbase;
ffffffffc0200ed6:	000c8797          	auipc	a5,0xc8
ffffffffc0200eda:	eba7b783          	ld	a5,-326(a5) # ffffffffc02c8d90 <pages>
ffffffffc0200ede:	40fa8733          	sub	a4,s5,a5
ffffffffc0200ee2:	00009617          	auipc	a2,0x9
ffffffffc0200ee6:	39e63603          	ld	a2,926(a2) # ffffffffc020a280 <nbase>
ffffffffc0200eea:	8719                	srai	a4,a4,0x6
ffffffffc0200eec:	9732                	add	a4,a4,a2
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0200eee:	000c8697          	auipc	a3,0xc8
ffffffffc0200ef2:	e9a6b683          	ld	a3,-358(a3) # ffffffffc02c8d88 <npage>
ffffffffc0200ef6:	06b2                	slli	a3,a3,0xc
}

static inline uintptr_t
page2pa(struct Page *page)
{
    return page2ppn(page) << PGSHIFT;
ffffffffc0200ef8:	0732                	slli	a4,a4,0xc
ffffffffc0200efa:	28d77763          	bgeu	a4,a3,ffffffffc0201188 <default_check+0x342>
    return page - pages + nbase;
ffffffffc0200efe:	40f98733          	sub	a4,s3,a5
ffffffffc0200f02:	8719                	srai	a4,a4,0x6
ffffffffc0200f04:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0200f06:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0200f08:	4cd77063          	bgeu	a4,a3,ffffffffc02013c8 <default_check+0x582>
    return page - pages + nbase;
ffffffffc0200f0c:	40f507b3          	sub	a5,a0,a5
ffffffffc0200f10:	8799                	srai	a5,a5,0x6
ffffffffc0200f12:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0200f14:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0200f16:	30d7f963          	bgeu	a5,a3,ffffffffc0201228 <default_check+0x3e2>
    assert(alloc_page() == NULL);
ffffffffc0200f1a:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0200f1c:	00043c03          	ld	s8,0(s0)
ffffffffc0200f20:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc0200f24:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc0200f28:	e400                	sd	s0,8(s0)
ffffffffc0200f2a:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc0200f2c:	000c4797          	auipc	a5,0xc4
ffffffffc0200f30:	dc07ae23          	sw	zero,-548(a5) # ffffffffc02c4d08 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc0200f34:	58f000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f38:	2c051863          	bnez	a0,ffffffffc0201208 <default_check+0x3c2>
    free_page(p0);
ffffffffc0200f3c:	4585                	li	a1,1
ffffffffc0200f3e:	8556                	mv	a0,s5
ffffffffc0200f40:	5c1000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_page(p1);
ffffffffc0200f44:	4585                	li	a1,1
ffffffffc0200f46:	854e                	mv	a0,s3
ffffffffc0200f48:	5b9000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_page(p2);
ffffffffc0200f4c:	4585                	li	a1,1
ffffffffc0200f4e:	8552                	mv	a0,s4
ffffffffc0200f50:	5b1000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    assert(nr_free == 3);
ffffffffc0200f54:	4818                	lw	a4,16(s0)
ffffffffc0200f56:	478d                	li	a5,3
ffffffffc0200f58:	28f71863          	bne	a4,a5,ffffffffc02011e8 <default_check+0x3a2>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200f5c:	4505                	li	a0,1
ffffffffc0200f5e:	565000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f62:	89aa                	mv	s3,a0
ffffffffc0200f64:	26050263          	beqz	a0,ffffffffc02011c8 <default_check+0x382>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200f68:	4505                	li	a0,1
ffffffffc0200f6a:	559000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f6e:	8aaa                	mv	s5,a0
ffffffffc0200f70:	3a050c63          	beqz	a0,ffffffffc0201328 <default_check+0x4e2>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200f74:	4505                	li	a0,1
ffffffffc0200f76:	54d000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f7a:	8a2a                	mv	s4,a0
ffffffffc0200f7c:	38050663          	beqz	a0,ffffffffc0201308 <default_check+0x4c2>
    assert(alloc_page() == NULL);
ffffffffc0200f80:	4505                	li	a0,1
ffffffffc0200f82:	541000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f86:	36051163          	bnez	a0,ffffffffc02012e8 <default_check+0x4a2>
    free_page(p0);
ffffffffc0200f8a:	4585                	li	a1,1
ffffffffc0200f8c:	854e                	mv	a0,s3
ffffffffc0200f8e:	573000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    assert(!list_empty(&free_list));
ffffffffc0200f92:	641c                	ld	a5,8(s0)
ffffffffc0200f94:	20878a63          	beq	a5,s0,ffffffffc02011a8 <default_check+0x362>
    assert((p = alloc_page()) == p0);
ffffffffc0200f98:	4505                	li	a0,1
ffffffffc0200f9a:	529000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200f9e:	30a99563          	bne	s3,a0,ffffffffc02012a8 <default_check+0x462>
    assert(alloc_page() == NULL);
ffffffffc0200fa2:	4505                	li	a0,1
ffffffffc0200fa4:	51f000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200fa8:	2e051063          	bnez	a0,ffffffffc0201288 <default_check+0x442>
    assert(nr_free == 0);
ffffffffc0200fac:	481c                	lw	a5,16(s0)
ffffffffc0200fae:	2a079d63          	bnez	a5,ffffffffc0201268 <default_check+0x422>
    free_page(p);
ffffffffc0200fb2:	854e                	mv	a0,s3
ffffffffc0200fb4:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc0200fb6:	01843023          	sd	s8,0(s0)
ffffffffc0200fba:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc0200fbe:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc0200fc2:	53f000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_page(p1);
ffffffffc0200fc6:	4585                	li	a1,1
ffffffffc0200fc8:	8556                	mv	a0,s5
ffffffffc0200fca:	537000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_page(p2);
ffffffffc0200fce:	4585                	li	a1,1
ffffffffc0200fd0:	8552                	mv	a0,s4
ffffffffc0200fd2:	52f000ef          	jal	ra,ffffffffc0201d00 <free_pages>

    basic_check();

    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc0200fd6:	4515                	li	a0,5
ffffffffc0200fd8:	4eb000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200fdc:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc0200fde:	26050563          	beqz	a0,ffffffffc0201248 <default_check+0x402>
ffffffffc0200fe2:	651c                	ld	a5,8(a0)
ffffffffc0200fe4:	8385                	srli	a5,a5,0x1
ffffffffc0200fe6:	8b85                	andi	a5,a5,1
    assert(!PageProperty(p0));
ffffffffc0200fe8:	54079063          	bnez	a5,ffffffffc0201528 <default_check+0x6e2>

    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc0200fec:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0200fee:	00043b03          	ld	s6,0(s0)
ffffffffc0200ff2:	00843a83          	ld	s5,8(s0)
ffffffffc0200ff6:	e000                	sd	s0,0(s0)
ffffffffc0200ff8:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc0200ffa:	4c9000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0200ffe:	50051563          	bnez	a0,ffffffffc0201508 <default_check+0x6c2>

    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    free_pages(p0 + 2, 3);
ffffffffc0201002:	08098a13          	addi	s4,s3,128
ffffffffc0201006:	8552                	mv	a0,s4
ffffffffc0201008:	458d                	li	a1,3
    unsigned int nr_free_store = nr_free;
ffffffffc020100a:	01042b83          	lw	s7,16(s0)
    nr_free = 0;
ffffffffc020100e:	000c4797          	auipc	a5,0xc4
ffffffffc0201012:	ce07ad23          	sw	zero,-774(a5) # ffffffffc02c4d08 <free_area+0x10>
    free_pages(p0 + 2, 3);
ffffffffc0201016:	4eb000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc020101a:	4511                	li	a0,4
ffffffffc020101c:	4a7000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0201020:	4c051463          	bnez	a0,ffffffffc02014e8 <default_check+0x6a2>
ffffffffc0201024:	0889b783          	ld	a5,136(s3)
ffffffffc0201028:	8385                	srli	a5,a5,0x1
ffffffffc020102a:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc020102c:	48078e63          	beqz	a5,ffffffffc02014c8 <default_check+0x682>
ffffffffc0201030:	0909a703          	lw	a4,144(s3)
ffffffffc0201034:	478d                	li	a5,3
ffffffffc0201036:	48f71963          	bne	a4,a5,ffffffffc02014c8 <default_check+0x682>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc020103a:	450d                	li	a0,3
ffffffffc020103c:	487000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0201040:	8c2a                	mv	s8,a0
ffffffffc0201042:	46050363          	beqz	a0,ffffffffc02014a8 <default_check+0x662>
    assert(alloc_page() == NULL);
ffffffffc0201046:	4505                	li	a0,1
ffffffffc0201048:	47b000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc020104c:	42051e63          	bnez	a0,ffffffffc0201488 <default_check+0x642>
    assert(p0 + 2 == p1);
ffffffffc0201050:	418a1c63          	bne	s4,s8,ffffffffc0201468 <default_check+0x622>

    p2 = p0 + 1;
    free_page(p0);
ffffffffc0201054:	4585                	li	a1,1
ffffffffc0201056:	854e                	mv	a0,s3
ffffffffc0201058:	4a9000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_pages(p1, 3);
ffffffffc020105c:	458d                	li	a1,3
ffffffffc020105e:	8552                	mv	a0,s4
ffffffffc0201060:	4a1000ef          	jal	ra,ffffffffc0201d00 <free_pages>
ffffffffc0201064:	0089b783          	ld	a5,8(s3)
    p2 = p0 + 1;
ffffffffc0201068:	04098c13          	addi	s8,s3,64
ffffffffc020106c:	8385                	srli	a5,a5,0x1
ffffffffc020106e:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201070:	3c078c63          	beqz	a5,ffffffffc0201448 <default_check+0x602>
ffffffffc0201074:	0109a703          	lw	a4,16(s3)
ffffffffc0201078:	4785                	li	a5,1
ffffffffc020107a:	3cf71763          	bne	a4,a5,ffffffffc0201448 <default_check+0x602>
ffffffffc020107e:	008a3783          	ld	a5,8(s4)
ffffffffc0201082:	8385                	srli	a5,a5,0x1
ffffffffc0201084:	8b85                	andi	a5,a5,1
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201086:	3a078163          	beqz	a5,ffffffffc0201428 <default_check+0x5e2>
ffffffffc020108a:	010a2703          	lw	a4,16(s4)
ffffffffc020108e:	478d                	li	a5,3
ffffffffc0201090:	38f71c63          	bne	a4,a5,ffffffffc0201428 <default_check+0x5e2>

    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc0201094:	4505                	li	a0,1
ffffffffc0201096:	42d000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc020109a:	36a99763          	bne	s3,a0,ffffffffc0201408 <default_check+0x5c2>
    free_page(p0);
ffffffffc020109e:	4585                	li	a1,1
ffffffffc02010a0:	461000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02010a4:	4509                	li	a0,2
ffffffffc02010a6:	41d000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc02010aa:	32aa1f63          	bne	s4,a0,ffffffffc02013e8 <default_check+0x5a2>

    free_pages(p0, 2);
ffffffffc02010ae:	4589                	li	a1,2
ffffffffc02010b0:	451000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    free_page(p2);
ffffffffc02010b4:	4585                	li	a1,1
ffffffffc02010b6:	8562                	mv	a0,s8
ffffffffc02010b8:	449000ef          	jal	ra,ffffffffc0201d00 <free_pages>

    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc02010bc:	4515                	li	a0,5
ffffffffc02010be:	405000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc02010c2:	89aa                	mv	s3,a0
ffffffffc02010c4:	48050263          	beqz	a0,ffffffffc0201548 <default_check+0x702>
    assert(alloc_page() == NULL);
ffffffffc02010c8:	4505                	li	a0,1
ffffffffc02010ca:	3f9000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc02010ce:	2c051d63          	bnez	a0,ffffffffc02013a8 <default_check+0x562>

    assert(nr_free == 0);
ffffffffc02010d2:	481c                	lw	a5,16(s0)
ffffffffc02010d4:	2a079a63          	bnez	a5,ffffffffc0201388 <default_check+0x542>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc02010d8:	4595                	li	a1,5
ffffffffc02010da:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc02010dc:	01742823          	sw	s7,16(s0)
    free_list = free_list_store;
ffffffffc02010e0:	01643023          	sd	s6,0(s0)
ffffffffc02010e4:	01543423          	sd	s5,8(s0)
    free_pages(p0, 5);
ffffffffc02010e8:	419000ef          	jal	ra,ffffffffc0201d00 <free_pages>
    return listelm->next;
ffffffffc02010ec:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc02010ee:	00878963          	beq	a5,s0,ffffffffc0201100 <default_check+0x2ba>
    {
        struct Page *p = le2page(le, page_link);
        count--, total -= p->property;
ffffffffc02010f2:	ff87a703          	lw	a4,-8(a5)
ffffffffc02010f6:	679c                	ld	a5,8(a5)
ffffffffc02010f8:	397d                	addiw	s2,s2,-1
ffffffffc02010fa:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc02010fc:	fe879be3          	bne	a5,s0,ffffffffc02010f2 <default_check+0x2ac>
    }
    assert(count == 0);
ffffffffc0201100:	26091463          	bnez	s2,ffffffffc0201368 <default_check+0x522>
    assert(total == 0);
ffffffffc0201104:	46049263          	bnez	s1,ffffffffc0201568 <default_check+0x722>
}
ffffffffc0201108:	60a6                	ld	ra,72(sp)
ffffffffc020110a:	6406                	ld	s0,64(sp)
ffffffffc020110c:	74e2                	ld	s1,56(sp)
ffffffffc020110e:	7942                	ld	s2,48(sp)
ffffffffc0201110:	79a2                	ld	s3,40(sp)
ffffffffc0201112:	7a02                	ld	s4,32(sp)
ffffffffc0201114:	6ae2                	ld	s5,24(sp)
ffffffffc0201116:	6b42                	ld	s6,16(sp)
ffffffffc0201118:	6ba2                	ld	s7,8(sp)
ffffffffc020111a:	6c02                	ld	s8,0(sp)
ffffffffc020111c:	6161                	addi	sp,sp,80
ffffffffc020111e:	8082                	ret
    while ((le = list_next(le)) != &free_list)
ffffffffc0201120:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc0201122:	4481                	li	s1,0
ffffffffc0201124:	4901                	li	s2,0
ffffffffc0201126:	b38d                	j	ffffffffc0200e88 <default_check+0x42>
        assert(PageProperty(p));
ffffffffc0201128:	00007697          	auipc	a3,0x7
ffffffffc020112c:	9a868693          	addi	a3,a3,-1624 # ffffffffc0207ad0 <messages.0+0x70>
ffffffffc0201130:	00007617          	auipc	a2,0x7
ffffffffc0201134:	9b060613          	addi	a2,a2,-1616 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201138:	0c400593          	li	a1,196
ffffffffc020113c:	00007517          	auipc	a0,0x7
ffffffffc0201140:	9bc50513          	addi	a0,a0,-1604 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201144:	b12ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0201148:	00007697          	auipc	a3,0x7
ffffffffc020114c:	a4868693          	addi	a3,a3,-1464 # ffffffffc0207b90 <messages.0+0x130>
ffffffffc0201150:	00007617          	auipc	a2,0x7
ffffffffc0201154:	99060613          	addi	a2,a2,-1648 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201158:	08f00593          	li	a1,143
ffffffffc020115c:	00007517          	auipc	a0,0x7
ffffffffc0201160:	99c50513          	addi	a0,a0,-1636 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201164:	af2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0201168:	00007697          	auipc	a3,0x7
ffffffffc020116c:	a5068693          	addi	a3,a3,-1456 # ffffffffc0207bb8 <messages.0+0x158>
ffffffffc0201170:	00007617          	auipc	a2,0x7
ffffffffc0201174:	97060613          	addi	a2,a2,-1680 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201178:	09000593          	li	a1,144
ffffffffc020117c:	00007517          	auipc	a0,0x7
ffffffffc0201180:	97c50513          	addi	a0,a0,-1668 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201184:	ad2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0201188:	00007697          	auipc	a3,0x7
ffffffffc020118c:	a7068693          	addi	a3,a3,-1424 # ffffffffc0207bf8 <messages.0+0x198>
ffffffffc0201190:	00007617          	auipc	a2,0x7
ffffffffc0201194:	95060613          	addi	a2,a2,-1712 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201198:	09200593          	li	a1,146
ffffffffc020119c:	00007517          	auipc	a0,0x7
ffffffffc02011a0:	95c50513          	addi	a0,a0,-1700 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02011a4:	ab2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(!list_empty(&free_list));
ffffffffc02011a8:	00007697          	auipc	a3,0x7
ffffffffc02011ac:	ad868693          	addi	a3,a3,-1320 # ffffffffc0207c80 <messages.0+0x220>
ffffffffc02011b0:	00007617          	auipc	a2,0x7
ffffffffc02011b4:	93060613          	addi	a2,a2,-1744 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02011b8:	0ab00593          	li	a1,171
ffffffffc02011bc:	00007517          	auipc	a0,0x7
ffffffffc02011c0:	93c50513          	addi	a0,a0,-1732 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02011c4:	a92ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02011c8:	00007697          	auipc	a3,0x7
ffffffffc02011cc:	96868693          	addi	a3,a3,-1688 # ffffffffc0207b30 <messages.0+0xd0>
ffffffffc02011d0:	00007617          	auipc	a2,0x7
ffffffffc02011d4:	91060613          	addi	a2,a2,-1776 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02011d8:	0a400593          	li	a1,164
ffffffffc02011dc:	00007517          	auipc	a0,0x7
ffffffffc02011e0:	91c50513          	addi	a0,a0,-1764 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02011e4:	a72ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(nr_free == 3);
ffffffffc02011e8:	00007697          	auipc	a3,0x7
ffffffffc02011ec:	a8868693          	addi	a3,a3,-1400 # ffffffffc0207c70 <messages.0+0x210>
ffffffffc02011f0:	00007617          	auipc	a2,0x7
ffffffffc02011f4:	8f060613          	addi	a2,a2,-1808 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02011f8:	0a200593          	li	a1,162
ffffffffc02011fc:	00007517          	auipc	a0,0x7
ffffffffc0201200:	8fc50513          	addi	a0,a0,-1796 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201204:	a52ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201208:	00007697          	auipc	a3,0x7
ffffffffc020120c:	a5068693          	addi	a3,a3,-1456 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc0201210:	00007617          	auipc	a2,0x7
ffffffffc0201214:	8d060613          	addi	a2,a2,-1840 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201218:	09d00593          	li	a1,157
ffffffffc020121c:	00007517          	auipc	a0,0x7
ffffffffc0201220:	8dc50513          	addi	a0,a0,-1828 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201224:	a32ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0201228:	00007697          	auipc	a3,0x7
ffffffffc020122c:	a1068693          	addi	a3,a3,-1520 # ffffffffc0207c38 <messages.0+0x1d8>
ffffffffc0201230:	00007617          	auipc	a2,0x7
ffffffffc0201234:	8b060613          	addi	a2,a2,-1872 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201238:	09400593          	li	a1,148
ffffffffc020123c:	00007517          	auipc	a0,0x7
ffffffffc0201240:	8bc50513          	addi	a0,a0,-1860 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201244:	a12ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(p0 != NULL);
ffffffffc0201248:	00007697          	auipc	a3,0x7
ffffffffc020124c:	a8068693          	addi	a3,a3,-1408 # ffffffffc0207cc8 <messages.0+0x268>
ffffffffc0201250:	00007617          	auipc	a2,0x7
ffffffffc0201254:	89060613          	addi	a2,a2,-1904 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201258:	0cc00593          	li	a1,204
ffffffffc020125c:	00007517          	auipc	a0,0x7
ffffffffc0201260:	89c50513          	addi	a0,a0,-1892 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201264:	9f2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(nr_free == 0);
ffffffffc0201268:	00007697          	auipc	a3,0x7
ffffffffc020126c:	a5068693          	addi	a3,a3,-1456 # ffffffffc0207cb8 <messages.0+0x258>
ffffffffc0201270:	00007617          	auipc	a2,0x7
ffffffffc0201274:	87060613          	addi	a2,a2,-1936 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201278:	0b100593          	li	a1,177
ffffffffc020127c:	00007517          	auipc	a0,0x7
ffffffffc0201280:	87c50513          	addi	a0,a0,-1924 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201284:	9d2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201288:	00007697          	auipc	a3,0x7
ffffffffc020128c:	9d068693          	addi	a3,a3,-1584 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc0201290:	00007617          	auipc	a2,0x7
ffffffffc0201294:	85060613          	addi	a2,a2,-1968 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201298:	0af00593          	li	a1,175
ffffffffc020129c:	00007517          	auipc	a0,0x7
ffffffffc02012a0:	85c50513          	addi	a0,a0,-1956 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02012a4:	9b2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc02012a8:	00007697          	auipc	a3,0x7
ffffffffc02012ac:	9f068693          	addi	a3,a3,-1552 # ffffffffc0207c98 <messages.0+0x238>
ffffffffc02012b0:	00007617          	auipc	a2,0x7
ffffffffc02012b4:	83060613          	addi	a2,a2,-2000 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02012b8:	0ae00593          	li	a1,174
ffffffffc02012bc:	00007517          	auipc	a0,0x7
ffffffffc02012c0:	83c50513          	addi	a0,a0,-1988 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02012c4:	992ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02012c8:	00007697          	auipc	a3,0x7
ffffffffc02012cc:	86868693          	addi	a3,a3,-1944 # ffffffffc0207b30 <messages.0+0xd0>
ffffffffc02012d0:	00007617          	auipc	a2,0x7
ffffffffc02012d4:	81060613          	addi	a2,a2,-2032 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02012d8:	08b00593          	li	a1,139
ffffffffc02012dc:	00007517          	auipc	a0,0x7
ffffffffc02012e0:	81c50513          	addi	a0,a0,-2020 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02012e4:	972ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc02012e8:	00007697          	auipc	a3,0x7
ffffffffc02012ec:	97068693          	addi	a3,a3,-1680 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc02012f0:	00006617          	auipc	a2,0x6
ffffffffc02012f4:	7f060613          	addi	a2,a2,2032 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02012f8:	0a800593          	li	a1,168
ffffffffc02012fc:	00006517          	auipc	a0,0x6
ffffffffc0201300:	7fc50513          	addi	a0,a0,2044 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201304:	952ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201308:	00007697          	auipc	a3,0x7
ffffffffc020130c:	86868693          	addi	a3,a3,-1944 # ffffffffc0207b70 <messages.0+0x110>
ffffffffc0201310:	00006617          	auipc	a2,0x6
ffffffffc0201314:	7d060613          	addi	a2,a2,2000 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201318:	0a600593          	li	a1,166
ffffffffc020131c:	00006517          	auipc	a0,0x6
ffffffffc0201320:	7dc50513          	addi	a0,a0,2012 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201324:	932ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0201328:	00007697          	auipc	a3,0x7
ffffffffc020132c:	82868693          	addi	a3,a3,-2008 # ffffffffc0207b50 <messages.0+0xf0>
ffffffffc0201330:	00006617          	auipc	a2,0x6
ffffffffc0201334:	7b060613          	addi	a2,a2,1968 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201338:	0a500593          	li	a1,165
ffffffffc020133c:	00006517          	auipc	a0,0x6
ffffffffc0201340:	7bc50513          	addi	a0,a0,1980 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201344:	912ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0201348:	00007697          	auipc	a3,0x7
ffffffffc020134c:	82868693          	addi	a3,a3,-2008 # ffffffffc0207b70 <messages.0+0x110>
ffffffffc0201350:	00006617          	auipc	a2,0x6
ffffffffc0201354:	79060613          	addi	a2,a2,1936 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201358:	08d00593          	li	a1,141
ffffffffc020135c:	00006517          	auipc	a0,0x6
ffffffffc0201360:	79c50513          	addi	a0,a0,1948 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201364:	8f2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(count == 0);
ffffffffc0201368:	00007697          	auipc	a3,0x7
ffffffffc020136c:	ab068693          	addi	a3,a3,-1360 # ffffffffc0207e18 <messages.0+0x3b8>
ffffffffc0201370:	00006617          	auipc	a2,0x6
ffffffffc0201374:	77060613          	addi	a2,a2,1904 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201378:	0fa00593          	li	a1,250
ffffffffc020137c:	00006517          	auipc	a0,0x6
ffffffffc0201380:	77c50513          	addi	a0,a0,1916 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201384:	8d2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(nr_free == 0);
ffffffffc0201388:	00007697          	auipc	a3,0x7
ffffffffc020138c:	93068693          	addi	a3,a3,-1744 # ffffffffc0207cb8 <messages.0+0x258>
ffffffffc0201390:	00006617          	auipc	a2,0x6
ffffffffc0201394:	75060613          	addi	a2,a2,1872 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201398:	0ee00593          	li	a1,238
ffffffffc020139c:	00006517          	auipc	a0,0x6
ffffffffc02013a0:	75c50513          	addi	a0,a0,1884 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02013a4:	8b2ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc02013a8:	00007697          	auipc	a3,0x7
ffffffffc02013ac:	8b068693          	addi	a3,a3,-1872 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc02013b0:	00006617          	auipc	a2,0x6
ffffffffc02013b4:	73060613          	addi	a2,a2,1840 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02013b8:	0ec00593          	li	a1,236
ffffffffc02013bc:	00006517          	auipc	a0,0x6
ffffffffc02013c0:	73c50513          	addi	a0,a0,1852 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02013c4:	892ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc02013c8:	00007697          	auipc	a3,0x7
ffffffffc02013cc:	85068693          	addi	a3,a3,-1968 # ffffffffc0207c18 <messages.0+0x1b8>
ffffffffc02013d0:	00006617          	auipc	a2,0x6
ffffffffc02013d4:	71060613          	addi	a2,a2,1808 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02013d8:	09300593          	li	a1,147
ffffffffc02013dc:	00006517          	auipc	a0,0x6
ffffffffc02013e0:	71c50513          	addi	a0,a0,1820 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02013e4:	872ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02013e8:	00007697          	auipc	a3,0x7
ffffffffc02013ec:	9f068693          	addi	a3,a3,-1552 # ffffffffc0207dd8 <messages.0+0x378>
ffffffffc02013f0:	00006617          	auipc	a2,0x6
ffffffffc02013f4:	6f060613          	addi	a2,a2,1776 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02013f8:	0e600593          	li	a1,230
ffffffffc02013fc:	00006517          	auipc	a0,0x6
ffffffffc0201400:	6fc50513          	addi	a0,a0,1788 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201404:	852ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc0201408:	00007697          	auipc	a3,0x7
ffffffffc020140c:	9b068693          	addi	a3,a3,-1616 # ffffffffc0207db8 <messages.0+0x358>
ffffffffc0201410:	00006617          	auipc	a2,0x6
ffffffffc0201414:	6d060613          	addi	a2,a2,1744 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201418:	0e400593          	li	a1,228
ffffffffc020141c:	00006517          	auipc	a0,0x6
ffffffffc0201420:	6dc50513          	addi	a0,a0,1756 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201424:	832ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc0201428:	00007697          	auipc	a3,0x7
ffffffffc020142c:	96868693          	addi	a3,a3,-1688 # ffffffffc0207d90 <messages.0+0x330>
ffffffffc0201430:	00006617          	auipc	a2,0x6
ffffffffc0201434:	6b060613          	addi	a2,a2,1712 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201438:	0e200593          	li	a1,226
ffffffffc020143c:	00006517          	auipc	a0,0x6
ffffffffc0201440:	6bc50513          	addi	a0,a0,1724 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201444:	812ff0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0201448:	00007697          	auipc	a3,0x7
ffffffffc020144c:	92068693          	addi	a3,a3,-1760 # ffffffffc0207d68 <messages.0+0x308>
ffffffffc0201450:	00006617          	auipc	a2,0x6
ffffffffc0201454:	69060613          	addi	a2,a2,1680 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201458:	0e100593          	li	a1,225
ffffffffc020145c:	00006517          	auipc	a0,0x6
ffffffffc0201460:	69c50513          	addi	a0,a0,1692 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201464:	ff3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(p0 + 2 == p1);
ffffffffc0201468:	00007697          	auipc	a3,0x7
ffffffffc020146c:	8f068693          	addi	a3,a3,-1808 # ffffffffc0207d58 <messages.0+0x2f8>
ffffffffc0201470:	00006617          	auipc	a2,0x6
ffffffffc0201474:	67060613          	addi	a2,a2,1648 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201478:	0dc00593          	li	a1,220
ffffffffc020147c:	00006517          	auipc	a0,0x6
ffffffffc0201480:	67c50513          	addi	a0,a0,1660 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201484:	fd3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201488:	00006697          	auipc	a3,0x6
ffffffffc020148c:	7d068693          	addi	a3,a3,2000 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc0201490:	00006617          	auipc	a2,0x6
ffffffffc0201494:	65060613          	addi	a2,a2,1616 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201498:	0db00593          	li	a1,219
ffffffffc020149c:	00006517          	auipc	a0,0x6
ffffffffc02014a0:	65c50513          	addi	a0,a0,1628 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02014a4:	fb3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc02014a8:	00007697          	auipc	a3,0x7
ffffffffc02014ac:	89068693          	addi	a3,a3,-1904 # ffffffffc0207d38 <messages.0+0x2d8>
ffffffffc02014b0:	00006617          	auipc	a2,0x6
ffffffffc02014b4:	63060613          	addi	a2,a2,1584 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02014b8:	0da00593          	li	a1,218
ffffffffc02014bc:	00006517          	auipc	a0,0x6
ffffffffc02014c0:	63c50513          	addi	a0,a0,1596 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02014c4:	f93fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc02014c8:	00007697          	auipc	a3,0x7
ffffffffc02014cc:	84068693          	addi	a3,a3,-1984 # ffffffffc0207d08 <messages.0+0x2a8>
ffffffffc02014d0:	00006617          	auipc	a2,0x6
ffffffffc02014d4:	61060613          	addi	a2,a2,1552 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02014d8:	0d900593          	li	a1,217
ffffffffc02014dc:	00006517          	auipc	a0,0x6
ffffffffc02014e0:	61c50513          	addi	a0,a0,1564 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02014e4:	f73fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc02014e8:	00007697          	auipc	a3,0x7
ffffffffc02014ec:	80868693          	addi	a3,a3,-2040 # ffffffffc0207cf0 <messages.0+0x290>
ffffffffc02014f0:	00006617          	auipc	a2,0x6
ffffffffc02014f4:	5f060613          	addi	a2,a2,1520 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02014f8:	0d800593          	li	a1,216
ffffffffc02014fc:	00006517          	auipc	a0,0x6
ffffffffc0201500:	5fc50513          	addi	a0,a0,1532 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201504:	f53fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0201508:	00006697          	auipc	a3,0x6
ffffffffc020150c:	75068693          	addi	a3,a3,1872 # ffffffffc0207c58 <messages.0+0x1f8>
ffffffffc0201510:	00006617          	auipc	a2,0x6
ffffffffc0201514:	5d060613          	addi	a2,a2,1488 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201518:	0d200593          	li	a1,210
ffffffffc020151c:	00006517          	auipc	a0,0x6
ffffffffc0201520:	5dc50513          	addi	a0,a0,1500 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201524:	f33fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(!PageProperty(p0));
ffffffffc0201528:	00006697          	auipc	a3,0x6
ffffffffc020152c:	7b068693          	addi	a3,a3,1968 # ffffffffc0207cd8 <messages.0+0x278>
ffffffffc0201530:	00006617          	auipc	a2,0x6
ffffffffc0201534:	5b060613          	addi	a2,a2,1456 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201538:	0cd00593          	li	a1,205
ffffffffc020153c:	00006517          	auipc	a0,0x6
ffffffffc0201540:	5bc50513          	addi	a0,a0,1468 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201544:	f13fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0201548:	00007697          	auipc	a3,0x7
ffffffffc020154c:	8b068693          	addi	a3,a3,-1872 # ffffffffc0207df8 <messages.0+0x398>
ffffffffc0201550:	00006617          	auipc	a2,0x6
ffffffffc0201554:	59060613          	addi	a2,a2,1424 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201558:	0eb00593          	li	a1,235
ffffffffc020155c:	00006517          	auipc	a0,0x6
ffffffffc0201560:	59c50513          	addi	a0,a0,1436 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201564:	ef3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(total == 0);
ffffffffc0201568:	00007697          	auipc	a3,0x7
ffffffffc020156c:	8c068693          	addi	a3,a3,-1856 # ffffffffc0207e28 <messages.0+0x3c8>
ffffffffc0201570:	00006617          	auipc	a2,0x6
ffffffffc0201574:	57060613          	addi	a2,a2,1392 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201578:	0fb00593          	li	a1,251
ffffffffc020157c:	00006517          	auipc	a0,0x6
ffffffffc0201580:	57c50513          	addi	a0,a0,1404 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201584:	ed3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(total == nr_free_pages());
ffffffffc0201588:	00006697          	auipc	a3,0x6
ffffffffc020158c:	58868693          	addi	a3,a3,1416 # ffffffffc0207b10 <messages.0+0xb0>
ffffffffc0201590:	00006617          	auipc	a2,0x6
ffffffffc0201594:	55060613          	addi	a2,a2,1360 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201598:	0c700593          	li	a1,199
ffffffffc020159c:	00006517          	auipc	a0,0x6
ffffffffc02015a0:	55c50513          	addi	a0,a0,1372 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02015a4:	eb3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02015a8:	00006697          	auipc	a3,0x6
ffffffffc02015ac:	5a868693          	addi	a3,a3,1448 # ffffffffc0207b50 <messages.0+0xf0>
ffffffffc02015b0:	00006617          	auipc	a2,0x6
ffffffffc02015b4:	53060613          	addi	a2,a2,1328 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02015b8:	08c00593          	li	a1,140
ffffffffc02015bc:	00006517          	auipc	a0,0x6
ffffffffc02015c0:	53c50513          	addi	a0,a0,1340 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02015c4:	e93fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02015c8 <default_free_pages>:
default_free_pages(struct Page *base, size_t n) {
ffffffffc02015c8:	1141                	addi	sp,sp,-16
ffffffffc02015ca:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02015cc:	14058163          	beqz	a1,ffffffffc020170e <default_free_pages+0x146>
    for (; p != base + n; p ++) {
ffffffffc02015d0:	00659693          	slli	a3,a1,0x6
ffffffffc02015d4:	96aa                	add	a3,a3,a0
ffffffffc02015d6:	87aa                	mv	a5,a0
ffffffffc02015d8:	02d50263          	beq	a0,a3,ffffffffc02015fc <default_free_pages+0x34>
ffffffffc02015dc:	6798                	ld	a4,8(a5)
ffffffffc02015de:	8b05                	andi	a4,a4,1
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02015e0:	10071763          	bnez	a4,ffffffffc02016ee <default_free_pages+0x126>
ffffffffc02015e4:	6798                	ld	a4,8(a5)
ffffffffc02015e6:	8b09                	andi	a4,a4,2
ffffffffc02015e8:	10071363          	bnez	a4,ffffffffc02016ee <default_free_pages+0x126>
        p->flags = 0;
ffffffffc02015ec:	0007b423          	sd	zero,8(a5)
}

static inline void
set_page_ref(struct Page *page, int val)
{
    page->ref = val;
ffffffffc02015f0:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc02015f4:	04078793          	addi	a5,a5,64
ffffffffc02015f8:	fed792e3          	bne	a5,a3,ffffffffc02015dc <default_free_pages+0x14>
    base->property = n;
ffffffffc02015fc:	2581                	sext.w	a1,a1
ffffffffc02015fe:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc0201600:	00850813          	addi	a6,a0,8
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201604:	4789                	li	a5,2
ffffffffc0201606:	40f8302f          	amoor.d	zero,a5,(a6)
    nr_free += n;
ffffffffc020160a:	000c3617          	auipc	a2,0xc3
ffffffffc020160e:	6ee60613          	addi	a2,a2,1774 # ffffffffc02c4cf8 <free_area>
ffffffffc0201612:	4a18                	lw	a4,16(a2)
    return list->next == list;
ffffffffc0201614:	661c                	ld	a5,8(a2)
ffffffffc0201616:	9db9                	addw	a1,a1,a4
ffffffffc0201618:	ca0c                	sw	a1,16(a2)
    if (list_empty(&free_list)) {
ffffffffc020161a:	00c79763          	bne	a5,a2,ffffffffc0201628 <default_free_pages+0x60>
ffffffffc020161e:	a8b1                	j	ffffffffc020167a <default_free_pages+0xb2>
    return listelm->next;
ffffffffc0201620:	6794                	ld	a3,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0201622:	06c68563          	beq	a3,a2,ffffffffc020168c <default_free_pages+0xc4>
ffffffffc0201626:	87b6                	mv	a5,a3
            struct Page* page = le2page(le, page_link);
ffffffffc0201628:	fe878713          	addi	a4,a5,-24
ffffffffc020162c:	86ba                	mv	a3,a4
            if (base < page) {
ffffffffc020162e:	fee579e3          	bgeu	a0,a4,ffffffffc0201620 <default_free_pages+0x58>
    __list_add(elm, listelm->prev, listelm);
ffffffffc0201632:	638c                	ld	a1,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc0201634:	01850713          	addi	a4,a0,24
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc0201638:	e398                	sd	a4,0(a5)
ffffffffc020163a:	e598                	sd	a4,8(a1)
    elm->next = next;
ffffffffc020163c:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc020163e:	ed0c                	sd	a1,24(a0)
    if (le != &free_list) {
ffffffffc0201640:	02c58263          	beq	a1,a2,ffffffffc0201664 <default_free_pages+0x9c>
        if (p + p->property == base) {
ffffffffc0201644:	ff85a683          	lw	a3,-8(a1)
        p = le2page(le, page_link);
ffffffffc0201648:	fe858713          	addi	a4,a1,-24
        if (p + p->property == base) {
ffffffffc020164c:	02069893          	slli	a7,a3,0x20
ffffffffc0201650:	01a8d793          	srli	a5,a7,0x1a
ffffffffc0201654:	97ba                	add	a5,a5,a4
ffffffffc0201656:	04f50b63          	beq	a0,a5,ffffffffc02016ac <default_free_pages+0xe4>
    return listelm->next;
ffffffffc020165a:	711c                	ld	a5,32(a0)
    if (le != &free_list) {
ffffffffc020165c:	fe878693          	addi	a3,a5,-24
ffffffffc0201660:	00c78a63          	beq	a5,a2,ffffffffc0201674 <default_free_pages+0xac>
        if (base + base->property == p) {
ffffffffc0201664:	4910                	lw	a2,16(a0)
ffffffffc0201666:	02061593          	slli	a1,a2,0x20
ffffffffc020166a:	01a5d713          	srli	a4,a1,0x1a
ffffffffc020166e:	972a                	add	a4,a4,a0
ffffffffc0201670:	04e68f63          	beq	a3,a4,ffffffffc02016ce <default_free_pages+0x106>
}
ffffffffc0201674:	60a2                	ld	ra,8(sp)
ffffffffc0201676:	0141                	addi	sp,sp,16
ffffffffc0201678:	8082                	ret
ffffffffc020167a:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc020167c:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc0201680:	e398                	sd	a4,0(a5)
ffffffffc0201682:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc0201684:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201686:	ed1c                	sd	a5,24(a0)
}
ffffffffc0201688:	0141                	addi	sp,sp,16
ffffffffc020168a:	8082                	ret
                list_add(le, &(base->page_link));
ffffffffc020168c:	01850693          	addi	a3,a0,24
ffffffffc0201690:	85be                	mv	a1,a5
    prev->next = next->prev = elm;
ffffffffc0201692:	e794                	sd	a3,8(a5)
ffffffffc0201694:	e214                	sd	a3,0(a2)
        if (p + p->property == base) {
ffffffffc0201696:	ff85a683          	lw	a3,-8(a1)
    elm->prev = prev;
ffffffffc020169a:	ed1c                	sd	a5,24(a0)
    elm->next = next;
ffffffffc020169c:	f110                	sd	a2,32(a0)
ffffffffc020169e:	02069893          	slli	a7,a3,0x20
ffffffffc02016a2:	01a8d793          	srli	a5,a7,0x1a
ffffffffc02016a6:	97ba                	add	a5,a5,a4
ffffffffc02016a8:	faf519e3          	bne	a0,a5,ffffffffc020165a <default_free_pages+0x92>
            p->property += base->property;
ffffffffc02016ac:	491c                	lw	a5,16(a0)
ffffffffc02016ae:	9ebd                	addw	a3,a3,a5
ffffffffc02016b0:	fed5ac23          	sw	a3,-8(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02016b4:	57f5                	li	a5,-3
ffffffffc02016b6:	60f8302f          	amoand.d	zero,a5,(a6)
    __list_del(listelm->prev, listelm->next);
ffffffffc02016ba:	01853803          	ld	a6,24(a0)
ffffffffc02016be:	7114                	ld	a3,32(a0)
            base = p;
ffffffffc02016c0:	853a                	mv	a0,a4
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc02016c2:	00d83423          	sd	a3,8(a6)
    return listelm->next;
ffffffffc02016c6:	659c                	ld	a5,8(a1)
    next->prev = prev;
ffffffffc02016c8:	0106b023          	sd	a6,0(a3)
ffffffffc02016cc:	bf41                	j	ffffffffc020165c <default_free_pages+0x94>
            base->property += p->property;
ffffffffc02016ce:	ff87a703          	lw	a4,-8(a5)
ffffffffc02016d2:	ff078693          	addi	a3,a5,-16
ffffffffc02016d6:	9e39                	addw	a2,a2,a4
ffffffffc02016d8:	c910                	sw	a2,16(a0)
ffffffffc02016da:	5775                	li	a4,-3
ffffffffc02016dc:	60e6b02f          	amoand.d	zero,a4,(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc02016e0:	6398                	ld	a4,0(a5)
ffffffffc02016e2:	679c                	ld	a5,8(a5)
}
ffffffffc02016e4:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc02016e6:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc02016e8:	e398                	sd	a4,0(a5)
ffffffffc02016ea:	0141                	addi	sp,sp,16
ffffffffc02016ec:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02016ee:	00006697          	auipc	a3,0x6
ffffffffc02016f2:	75268693          	addi	a3,a3,1874 # ffffffffc0207e40 <messages.0+0x3e0>
ffffffffc02016f6:	00006617          	auipc	a2,0x6
ffffffffc02016fa:	3ea60613          	addi	a2,a2,1002 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02016fe:	05300593          	li	a1,83
ffffffffc0201702:	00006517          	auipc	a0,0x6
ffffffffc0201706:	3f650513          	addi	a0,a0,1014 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc020170a:	d4dfe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(n > 0);
ffffffffc020170e:	00006697          	auipc	a3,0x6
ffffffffc0201712:	72a68693          	addi	a3,a3,1834 # ffffffffc0207e38 <messages.0+0x3d8>
ffffffffc0201716:	00006617          	auipc	a2,0x6
ffffffffc020171a:	3ca60613          	addi	a2,a2,970 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020171e:	05000593          	li	a1,80
ffffffffc0201722:	00006517          	auipc	a0,0x6
ffffffffc0201726:	3d650513          	addi	a0,a0,982 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc020172a:	d2dfe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc020172e <default_alloc_pages>:
    assert(n > 0);
ffffffffc020172e:	c941                	beqz	a0,ffffffffc02017be <default_alloc_pages+0x90>
    if (n > nr_free) {
ffffffffc0201730:	000c3597          	auipc	a1,0xc3
ffffffffc0201734:	5c858593          	addi	a1,a1,1480 # ffffffffc02c4cf8 <free_area>
ffffffffc0201738:	0105a803          	lw	a6,16(a1)
ffffffffc020173c:	872a                	mv	a4,a0
ffffffffc020173e:	02081793          	slli	a5,a6,0x20
ffffffffc0201742:	9381                	srli	a5,a5,0x20
ffffffffc0201744:	00a7ee63          	bltu	a5,a0,ffffffffc0201760 <default_alloc_pages+0x32>
    list_entry_t *le = &free_list;
ffffffffc0201748:	87ae                	mv	a5,a1
ffffffffc020174a:	a801                	j	ffffffffc020175a <default_alloc_pages+0x2c>
        if (p->property >= n) {
ffffffffc020174c:	ff87a683          	lw	a3,-8(a5)
ffffffffc0201750:	02069613          	slli	a2,a3,0x20
ffffffffc0201754:	9201                	srli	a2,a2,0x20
ffffffffc0201756:	00e67763          	bgeu	a2,a4,ffffffffc0201764 <default_alloc_pages+0x36>
    return listelm->next;
ffffffffc020175a:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list) {
ffffffffc020175c:	feb798e3          	bne	a5,a1,ffffffffc020174c <default_alloc_pages+0x1e>
        return NULL;
ffffffffc0201760:	4501                	li	a0,0
}
ffffffffc0201762:	8082                	ret
    return listelm->prev;
ffffffffc0201764:	0007b883          	ld	a7,0(a5)
    __list_del(listelm->prev, listelm->next);
ffffffffc0201768:	0087b303          	ld	t1,8(a5)
        struct Page *p = le2page(le, page_link);
ffffffffc020176c:	fe878513          	addi	a0,a5,-24
            p->property = page->property - n;
ffffffffc0201770:	00070e1b          	sext.w	t3,a4
    prev->next = next;
ffffffffc0201774:	0068b423          	sd	t1,8(a7)
    next->prev = prev;
ffffffffc0201778:	01133023          	sd	a7,0(t1)
        if (page->property > n) {
ffffffffc020177c:	02c77863          	bgeu	a4,a2,ffffffffc02017ac <default_alloc_pages+0x7e>
            struct Page *p = page + n;
ffffffffc0201780:	071a                	slli	a4,a4,0x6
ffffffffc0201782:	972a                	add	a4,a4,a0
            p->property = page->property - n;
ffffffffc0201784:	41c686bb          	subw	a3,a3,t3
ffffffffc0201788:	cb14                	sw	a3,16(a4)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc020178a:	00870613          	addi	a2,a4,8
ffffffffc020178e:	4689                	li	a3,2
ffffffffc0201790:	40d6302f          	amoor.d	zero,a3,(a2)
    __list_add(elm, listelm, listelm->next);
ffffffffc0201794:	0088b683          	ld	a3,8(a7)
            list_add(prev, &(p->page_link));
ffffffffc0201798:	01870613          	addi	a2,a4,24
        nr_free -= n;
ffffffffc020179c:	0105a803          	lw	a6,16(a1)
    prev->next = next->prev = elm;
ffffffffc02017a0:	e290                	sd	a2,0(a3)
ffffffffc02017a2:	00c8b423          	sd	a2,8(a7)
    elm->next = next;
ffffffffc02017a6:	f314                	sd	a3,32(a4)
    elm->prev = prev;
ffffffffc02017a8:	01173c23          	sd	a7,24(a4)
ffffffffc02017ac:	41c8083b          	subw	a6,a6,t3
ffffffffc02017b0:	0105a823          	sw	a6,16(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc02017b4:	5775                	li	a4,-3
ffffffffc02017b6:	17c1                	addi	a5,a5,-16
ffffffffc02017b8:	60e7b02f          	amoand.d	zero,a4,(a5)
}
ffffffffc02017bc:	8082                	ret
default_alloc_pages(size_t n) {
ffffffffc02017be:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc02017c0:	00006697          	auipc	a3,0x6
ffffffffc02017c4:	67868693          	addi	a3,a3,1656 # ffffffffc0207e38 <messages.0+0x3d8>
ffffffffc02017c8:	00006617          	auipc	a2,0x6
ffffffffc02017cc:	31860613          	addi	a2,a2,792 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02017d0:	03200593          	li	a1,50
ffffffffc02017d4:	00006517          	auipc	a0,0x6
ffffffffc02017d8:	32450513          	addi	a0,a0,804 # ffffffffc0207af8 <messages.0+0x98>
default_alloc_pages(size_t n) {
ffffffffc02017dc:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02017de:	c79fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02017e2 <default_init_memmap>:
default_init_memmap(struct Page *base, size_t n) {
ffffffffc02017e2:	1141                	addi	sp,sp,-16
ffffffffc02017e4:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02017e6:	c9cd                	beqz	a1,ffffffffc0201898 <default_init_memmap+0xb6>
    for (; p != base + n; p ++) {
ffffffffc02017e8:	00659693          	slli	a3,a1,0x6
ffffffffc02017ec:	96aa                	add	a3,a3,a0
ffffffffc02017ee:	87aa                	mv	a5,a0
ffffffffc02017f0:	00d50f63          	beq	a0,a3,ffffffffc020180e <default_init_memmap+0x2c>
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc02017f4:	6798                	ld	a4,8(a5)
ffffffffc02017f6:	8b05                	andi	a4,a4,1
        assert(PageReserved(p));
ffffffffc02017f8:	c349                	beqz	a4,ffffffffc020187a <default_init_memmap+0x98>
        p->flags = p->property = 0;
ffffffffc02017fa:	0007a823          	sw	zero,16(a5)
ffffffffc02017fe:	0007b423          	sd	zero,8(a5)
ffffffffc0201802:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc0201806:	04078793          	addi	a5,a5,64
ffffffffc020180a:	fed795e3          	bne	a5,a3,ffffffffc02017f4 <default_init_memmap+0x12>
    base->property = n;
ffffffffc020180e:	2581                	sext.w	a1,a1
ffffffffc0201810:	c90c                	sw	a1,16(a0)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201812:	4789                	li	a5,2
ffffffffc0201814:	00850713          	addi	a4,a0,8
ffffffffc0201818:	40f7302f          	amoor.d	zero,a5,(a4)
    nr_free += n;
ffffffffc020181c:	000c3697          	auipc	a3,0xc3
ffffffffc0201820:	4dc68693          	addi	a3,a3,1244 # ffffffffc02c4cf8 <free_area>
ffffffffc0201824:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc0201826:	669c                	ld	a5,8(a3)
ffffffffc0201828:	9db9                	addw	a1,a1,a4
ffffffffc020182a:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list)) {
ffffffffc020182c:	00d79763          	bne	a5,a3,ffffffffc020183a <default_init_memmap+0x58>
ffffffffc0201830:	a01d                	j	ffffffffc0201856 <default_init_memmap+0x74>
    return listelm->next;
ffffffffc0201832:	6798                	ld	a4,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0201834:	02d70a63          	beq	a4,a3,ffffffffc0201868 <default_init_memmap+0x86>
ffffffffc0201838:	87ba                	mv	a5,a4
            struct Page* page = le2page(le, page_link);
ffffffffc020183a:	fe878713          	addi	a4,a5,-24
            if (base < page) {
ffffffffc020183e:	fee57ae3          	bgeu	a0,a4,ffffffffc0201832 <default_init_memmap+0x50>
    __list_add(elm, listelm->prev, listelm);
ffffffffc0201842:	6398                	ld	a4,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc0201844:	01850693          	addi	a3,a0,24
    prev->next = next->prev = elm;
ffffffffc0201848:	e394                	sd	a3,0(a5)
}
ffffffffc020184a:	60a2                	ld	ra,8(sp)
ffffffffc020184c:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc020184e:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201850:	ed18                	sd	a4,24(a0)
ffffffffc0201852:	0141                	addi	sp,sp,16
ffffffffc0201854:	8082                	ret
ffffffffc0201856:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc0201858:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020185c:	e398                	sd	a4,0(a5)
ffffffffc020185e:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc0201860:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0201862:	ed1c                	sd	a5,24(a0)
}
ffffffffc0201864:	0141                	addi	sp,sp,16
ffffffffc0201866:	8082                	ret
ffffffffc0201868:	60a2                	ld	ra,8(sp)
                list_add(le, &(base->page_link));
ffffffffc020186a:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020186e:	e798                	sd	a4,8(a5)
ffffffffc0201870:	e298                	sd	a4,0(a3)
    elm->next = next;
ffffffffc0201872:	f114                	sd	a3,32(a0)
    elm->prev = prev;
ffffffffc0201874:	ed1c                	sd	a5,24(a0)
}
ffffffffc0201876:	0141                	addi	sp,sp,16
ffffffffc0201878:	8082                	ret
        assert(PageReserved(p));
ffffffffc020187a:	00006697          	auipc	a3,0x6
ffffffffc020187e:	5ee68693          	addi	a3,a3,1518 # ffffffffc0207e68 <messages.0+0x408>
ffffffffc0201882:	00006617          	auipc	a2,0x6
ffffffffc0201886:	25e60613          	addi	a2,a2,606 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020188a:	45e1                	li	a1,24
ffffffffc020188c:	00006517          	auipc	a0,0x6
ffffffffc0201890:	26c50513          	addi	a0,a0,620 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc0201894:	bc3fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(n > 0);
ffffffffc0201898:	00006697          	auipc	a3,0x6
ffffffffc020189c:	5a068693          	addi	a3,a3,1440 # ffffffffc0207e38 <messages.0+0x3d8>
ffffffffc02018a0:	00006617          	auipc	a2,0x6
ffffffffc02018a4:	24060613          	addi	a2,a2,576 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02018a8:	45d5                	li	a1,21
ffffffffc02018aa:	00006517          	auipc	a0,0x6
ffffffffc02018ae:	24e50513          	addi	a0,a0,590 # ffffffffc0207af8 <messages.0+0x98>
ffffffffc02018b2:	ba5fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02018b6 <slob_free>:
static void slob_free(void *block, int size)
{
	slob_t *cur, *b = (slob_t *)block;
	unsigned long flags;

	if (!block)
ffffffffc02018b6:	c94d                	beqz	a0,ffffffffc0201968 <slob_free+0xb2>
{
ffffffffc02018b8:	1141                	addi	sp,sp,-16
ffffffffc02018ba:	e022                	sd	s0,0(sp)
ffffffffc02018bc:	e406                	sd	ra,8(sp)
ffffffffc02018be:	842a                	mv	s0,a0
		return;

	if (size)
ffffffffc02018c0:	e9c1                	bnez	a1,ffffffffc0201950 <slob_free+0x9a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02018c2:	100027f3          	csrr	a5,sstatus
ffffffffc02018c6:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02018c8:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02018ca:	ebd9                	bnez	a5,ffffffffc0201960 <slob_free+0xaa>
		b->units = SLOB_UNITS(size);

	/* Find reinsertion point */
	spin_lock_irqsave(&slob_lock, flags);
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02018cc:	000c3617          	auipc	a2,0xc3
ffffffffc02018d0:	01c60613          	addi	a2,a2,28 # ffffffffc02c48e8 <slobfree>
ffffffffc02018d4:	621c                	ld	a5,0(a2)
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02018d6:	873e                	mv	a4,a5
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc02018d8:	679c                	ld	a5,8(a5)
ffffffffc02018da:	02877a63          	bgeu	a4,s0,ffffffffc020190e <slob_free+0x58>
ffffffffc02018de:	00f46463          	bltu	s0,a5,ffffffffc02018e6 <slob_free+0x30>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc02018e2:	fef76ae3          	bltu	a4,a5,ffffffffc02018d6 <slob_free+0x20>
			break;

	if (b + b->units == cur->next)
ffffffffc02018e6:	400c                	lw	a1,0(s0)
ffffffffc02018e8:	00459693          	slli	a3,a1,0x4
ffffffffc02018ec:	96a2                	add	a3,a3,s0
ffffffffc02018ee:	02d78a63          	beq	a5,a3,ffffffffc0201922 <slob_free+0x6c>
		b->next = cur->next->next;
	}
	else
		b->next = cur->next;

	if (cur + cur->units == b)
ffffffffc02018f2:	4314                	lw	a3,0(a4)
		b->next = cur->next;
ffffffffc02018f4:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc02018f6:	00469793          	slli	a5,a3,0x4
ffffffffc02018fa:	97ba                	add	a5,a5,a4
ffffffffc02018fc:	02f40e63          	beq	s0,a5,ffffffffc0201938 <slob_free+0x82>
	{
		cur->units += b->units;
		cur->next = b->next;
	}
	else
		cur->next = b;
ffffffffc0201900:	e700                	sd	s0,8(a4)

	slobfree = cur;
ffffffffc0201902:	e218                	sd	a4,0(a2)
    if (flag)
ffffffffc0201904:	e129                	bnez	a0,ffffffffc0201946 <slob_free+0x90>

	spin_unlock_irqrestore(&slob_lock, flags);
}
ffffffffc0201906:	60a2                	ld	ra,8(sp)
ffffffffc0201908:	6402                	ld	s0,0(sp)
ffffffffc020190a:	0141                	addi	sp,sp,16
ffffffffc020190c:	8082                	ret
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc020190e:	fcf764e3          	bltu	a4,a5,ffffffffc02018d6 <slob_free+0x20>
ffffffffc0201912:	fcf472e3          	bgeu	s0,a5,ffffffffc02018d6 <slob_free+0x20>
	if (b + b->units == cur->next)
ffffffffc0201916:	400c                	lw	a1,0(s0)
ffffffffc0201918:	00459693          	slli	a3,a1,0x4
ffffffffc020191c:	96a2                	add	a3,a3,s0
ffffffffc020191e:	fcd79ae3          	bne	a5,a3,ffffffffc02018f2 <slob_free+0x3c>
		b->units += cur->next->units;
ffffffffc0201922:	4394                	lw	a3,0(a5)
		b->next = cur->next->next;
ffffffffc0201924:	679c                	ld	a5,8(a5)
		b->units += cur->next->units;
ffffffffc0201926:	9db5                	addw	a1,a1,a3
ffffffffc0201928:	c00c                	sw	a1,0(s0)
	if (cur + cur->units == b)
ffffffffc020192a:	4314                	lw	a3,0(a4)
		b->next = cur->next->next;
ffffffffc020192c:	e41c                	sd	a5,8(s0)
	if (cur + cur->units == b)
ffffffffc020192e:	00469793          	slli	a5,a3,0x4
ffffffffc0201932:	97ba                	add	a5,a5,a4
ffffffffc0201934:	fcf416e3          	bne	s0,a5,ffffffffc0201900 <slob_free+0x4a>
		cur->units += b->units;
ffffffffc0201938:	401c                	lw	a5,0(s0)
		cur->next = b->next;
ffffffffc020193a:	640c                	ld	a1,8(s0)
	slobfree = cur;
ffffffffc020193c:	e218                	sd	a4,0(a2)
		cur->units += b->units;
ffffffffc020193e:	9ebd                	addw	a3,a3,a5
ffffffffc0201940:	c314                	sw	a3,0(a4)
		cur->next = b->next;
ffffffffc0201942:	e70c                	sd	a1,8(a4)
ffffffffc0201944:	d169                	beqz	a0,ffffffffc0201906 <slob_free+0x50>
}
ffffffffc0201946:	6402                	ld	s0,0(sp)
ffffffffc0201948:	60a2                	ld	ra,8(sp)
ffffffffc020194a:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc020194c:	820ff06f          	j	ffffffffc020096c <intr_enable>
		b->units = SLOB_UNITS(size);
ffffffffc0201950:	25bd                	addiw	a1,a1,15
ffffffffc0201952:	8191                	srli	a1,a1,0x4
ffffffffc0201954:	c10c                	sw	a1,0(a0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201956:	100027f3          	csrr	a5,sstatus
ffffffffc020195a:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020195c:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020195e:	d7bd                	beqz	a5,ffffffffc02018cc <slob_free+0x16>
        intr_disable();
ffffffffc0201960:	812ff0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc0201964:	4505                	li	a0,1
ffffffffc0201966:	b79d                	j	ffffffffc02018cc <slob_free+0x16>
ffffffffc0201968:	8082                	ret

ffffffffc020196a <__slob_get_free_pages.constprop.0>:
	struct Page *page = alloc_pages(1 << order);
ffffffffc020196a:	4785                	li	a5,1
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc020196c:	1141                	addi	sp,sp,-16
	struct Page *page = alloc_pages(1 << order);
ffffffffc020196e:	00a7953b          	sllw	a0,a5,a0
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0201972:	e406                	sd	ra,8(sp)
	struct Page *page = alloc_pages(1 << order);
ffffffffc0201974:	34e000ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
	if (!page)
ffffffffc0201978:	c91d                	beqz	a0,ffffffffc02019ae <__slob_get_free_pages.constprop.0+0x44>
    return page - pages + nbase;
ffffffffc020197a:	000c7697          	auipc	a3,0xc7
ffffffffc020197e:	4166b683          	ld	a3,1046(a3) # ffffffffc02c8d90 <pages>
ffffffffc0201982:	8d15                	sub	a0,a0,a3
ffffffffc0201984:	8519                	srai	a0,a0,0x6
ffffffffc0201986:	00009697          	auipc	a3,0x9
ffffffffc020198a:	8fa6b683          	ld	a3,-1798(a3) # ffffffffc020a280 <nbase>
ffffffffc020198e:	9536                	add	a0,a0,a3
    return KADDR(page2pa(page));
ffffffffc0201990:	00c51793          	slli	a5,a0,0xc
ffffffffc0201994:	83b1                	srli	a5,a5,0xc
ffffffffc0201996:	000c7717          	auipc	a4,0xc7
ffffffffc020199a:	3f273703          	ld	a4,1010(a4) # ffffffffc02c8d88 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc020199e:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc02019a0:	00e7fa63          	bgeu	a5,a4,ffffffffc02019b4 <__slob_get_free_pages.constprop.0+0x4a>
ffffffffc02019a4:	000c7697          	auipc	a3,0xc7
ffffffffc02019a8:	3fc6b683          	ld	a3,1020(a3) # ffffffffc02c8da0 <va_pa_offset>
ffffffffc02019ac:	9536                	add	a0,a0,a3
}
ffffffffc02019ae:	60a2                	ld	ra,8(sp)
ffffffffc02019b0:	0141                	addi	sp,sp,16
ffffffffc02019b2:	8082                	ret
ffffffffc02019b4:	86aa                	mv	a3,a0
ffffffffc02019b6:	00006617          	auipc	a2,0x6
ffffffffc02019ba:	51260613          	addi	a2,a2,1298 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc02019be:	07100593          	li	a1,113
ffffffffc02019c2:	00006517          	auipc	a0,0x6
ffffffffc02019c6:	52e50513          	addi	a0,a0,1326 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02019ca:	a8dfe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02019ce <slob_alloc.constprop.0>:
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc02019ce:	1101                	addi	sp,sp,-32
ffffffffc02019d0:	ec06                	sd	ra,24(sp)
ffffffffc02019d2:	e822                	sd	s0,16(sp)
ffffffffc02019d4:	e426                	sd	s1,8(sp)
ffffffffc02019d6:	e04a                	sd	s2,0(sp)
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc02019d8:	01050713          	addi	a4,a0,16
ffffffffc02019dc:	6785                	lui	a5,0x1
ffffffffc02019de:	0cf77363          	bgeu	a4,a5,ffffffffc0201aa4 <slob_alloc.constprop.0+0xd6>
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc02019e2:	00f50493          	addi	s1,a0,15
ffffffffc02019e6:	8091                	srli	s1,s1,0x4
ffffffffc02019e8:	2481                	sext.w	s1,s1
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02019ea:	10002673          	csrr	a2,sstatus
ffffffffc02019ee:	8a09                	andi	a2,a2,2
ffffffffc02019f0:	e25d                	bnez	a2,ffffffffc0201a96 <slob_alloc.constprop.0+0xc8>
	prev = slobfree;
ffffffffc02019f2:	000c3917          	auipc	s2,0xc3
ffffffffc02019f6:	ef690913          	addi	s2,s2,-266 # ffffffffc02c48e8 <slobfree>
ffffffffc02019fa:	00093683          	ld	a3,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc02019fe:	669c                	ld	a5,8(a3)
		if (cur->units >= units + delta)
ffffffffc0201a00:	4398                	lw	a4,0(a5)
ffffffffc0201a02:	08975e63          	bge	a4,s1,ffffffffc0201a9e <slob_alloc.constprop.0+0xd0>
		if (cur == slobfree)
ffffffffc0201a06:	00f68b63          	beq	a3,a5,ffffffffc0201a1c <slob_alloc.constprop.0+0x4e>
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201a0a:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201a0c:	4018                	lw	a4,0(s0)
ffffffffc0201a0e:	02975a63          	bge	a4,s1,ffffffffc0201a42 <slob_alloc.constprop.0+0x74>
		if (cur == slobfree)
ffffffffc0201a12:	00093683          	ld	a3,0(s2)
ffffffffc0201a16:	87a2                	mv	a5,s0
ffffffffc0201a18:	fef699e3          	bne	a3,a5,ffffffffc0201a0a <slob_alloc.constprop.0+0x3c>
    if (flag)
ffffffffc0201a1c:	ee31                	bnez	a2,ffffffffc0201a78 <slob_alloc.constprop.0+0xaa>
			cur = (slob_t *)__slob_get_free_page(gfp);
ffffffffc0201a1e:	4501                	li	a0,0
ffffffffc0201a20:	f4bff0ef          	jal	ra,ffffffffc020196a <__slob_get_free_pages.constprop.0>
ffffffffc0201a24:	842a                	mv	s0,a0
			if (!cur)
ffffffffc0201a26:	cd05                	beqz	a0,ffffffffc0201a5e <slob_alloc.constprop.0+0x90>
			slob_free(cur, PAGE_SIZE);
ffffffffc0201a28:	6585                	lui	a1,0x1
ffffffffc0201a2a:	e8dff0ef          	jal	ra,ffffffffc02018b6 <slob_free>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201a2e:	10002673          	csrr	a2,sstatus
ffffffffc0201a32:	8a09                	andi	a2,a2,2
ffffffffc0201a34:	ee05                	bnez	a2,ffffffffc0201a6c <slob_alloc.constprop.0+0x9e>
			cur = slobfree;
ffffffffc0201a36:	00093783          	ld	a5,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0201a3a:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0201a3c:	4018                	lw	a4,0(s0)
ffffffffc0201a3e:	fc974ae3          	blt	a4,s1,ffffffffc0201a12 <slob_alloc.constprop.0+0x44>
			if (cur->units == units)	/* exact fit? */
ffffffffc0201a42:	04e48763          	beq	s1,a4,ffffffffc0201a90 <slob_alloc.constprop.0+0xc2>
				prev->next = cur + units;
ffffffffc0201a46:	00449693          	slli	a3,s1,0x4
ffffffffc0201a4a:	96a2                	add	a3,a3,s0
ffffffffc0201a4c:	e794                	sd	a3,8(a5)
				prev->next->next = cur->next;
ffffffffc0201a4e:	640c                	ld	a1,8(s0)
				prev->next->units = cur->units - units;
ffffffffc0201a50:	9f05                	subw	a4,a4,s1
ffffffffc0201a52:	c298                	sw	a4,0(a3)
				prev->next->next = cur->next;
ffffffffc0201a54:	e68c                	sd	a1,8(a3)
				cur->units = units;
ffffffffc0201a56:	c004                	sw	s1,0(s0)
			slobfree = prev;
ffffffffc0201a58:	00f93023          	sd	a5,0(s2)
    if (flag)
ffffffffc0201a5c:	e20d                	bnez	a2,ffffffffc0201a7e <slob_alloc.constprop.0+0xb0>
}
ffffffffc0201a5e:	60e2                	ld	ra,24(sp)
ffffffffc0201a60:	8522                	mv	a0,s0
ffffffffc0201a62:	6442                	ld	s0,16(sp)
ffffffffc0201a64:	64a2                	ld	s1,8(sp)
ffffffffc0201a66:	6902                	ld	s2,0(sp)
ffffffffc0201a68:	6105                	addi	sp,sp,32
ffffffffc0201a6a:	8082                	ret
        intr_disable();
ffffffffc0201a6c:	f07fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
			cur = slobfree;
ffffffffc0201a70:	00093783          	ld	a5,0(s2)
        return 1;
ffffffffc0201a74:	4605                	li	a2,1
ffffffffc0201a76:	b7d1                	j	ffffffffc0201a3a <slob_alloc.constprop.0+0x6c>
        intr_enable();
ffffffffc0201a78:	ef5fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0201a7c:	b74d                	j	ffffffffc0201a1e <slob_alloc.constprop.0+0x50>
ffffffffc0201a7e:	eeffe0ef          	jal	ra,ffffffffc020096c <intr_enable>
}
ffffffffc0201a82:	60e2                	ld	ra,24(sp)
ffffffffc0201a84:	8522                	mv	a0,s0
ffffffffc0201a86:	6442                	ld	s0,16(sp)
ffffffffc0201a88:	64a2                	ld	s1,8(sp)
ffffffffc0201a8a:	6902                	ld	s2,0(sp)
ffffffffc0201a8c:	6105                	addi	sp,sp,32
ffffffffc0201a8e:	8082                	ret
				prev->next = cur->next; /* unlink */
ffffffffc0201a90:	6418                	ld	a4,8(s0)
ffffffffc0201a92:	e798                	sd	a4,8(a5)
ffffffffc0201a94:	b7d1                	j	ffffffffc0201a58 <slob_alloc.constprop.0+0x8a>
        intr_disable();
ffffffffc0201a96:	eddfe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc0201a9a:	4605                	li	a2,1
ffffffffc0201a9c:	bf99                	j	ffffffffc02019f2 <slob_alloc.constprop.0+0x24>
		if (cur->units >= units + delta)
ffffffffc0201a9e:	843e                	mv	s0,a5
ffffffffc0201aa0:	87b6                	mv	a5,a3
ffffffffc0201aa2:	b745                	j	ffffffffc0201a42 <slob_alloc.constprop.0+0x74>
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0201aa4:	00006697          	auipc	a3,0x6
ffffffffc0201aa8:	45c68693          	addi	a3,a3,1116 # ffffffffc0207f00 <default_pmm_manager+0x70>
ffffffffc0201aac:	00006617          	auipc	a2,0x6
ffffffffc0201ab0:	03460613          	addi	a2,a2,52 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0201ab4:	06300593          	li	a1,99
ffffffffc0201ab8:	00006517          	auipc	a0,0x6
ffffffffc0201abc:	46850513          	addi	a0,a0,1128 # ffffffffc0207f20 <default_pmm_manager+0x90>
ffffffffc0201ac0:	997fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0201ac4 <kmalloc_init>:
	cprintf("use SLOB allocator\n");
}

inline void
kmalloc_init(void)
{
ffffffffc0201ac4:	1141                	addi	sp,sp,-16
	cprintf("use SLOB allocator\n");
ffffffffc0201ac6:	00006517          	auipc	a0,0x6
ffffffffc0201aca:	47250513          	addi	a0,a0,1138 # ffffffffc0207f38 <default_pmm_manager+0xa8>
{
ffffffffc0201ace:	e406                	sd	ra,8(sp)
	cprintf("use SLOB allocator\n");
ffffffffc0201ad0:	eccfe0ef          	jal	ra,ffffffffc020019c <cprintf>
	slob_init();
	cprintf("kmalloc_init() succeeded!\n");
}
ffffffffc0201ad4:	60a2                	ld	ra,8(sp)
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201ad6:	00006517          	auipc	a0,0x6
ffffffffc0201ada:	47a50513          	addi	a0,a0,1146 # ffffffffc0207f50 <default_pmm_manager+0xc0>
}
ffffffffc0201ade:	0141                	addi	sp,sp,16
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0201ae0:	ebcfe06f          	j	ffffffffc020019c <cprintf>

ffffffffc0201ae4 <kmalloc>:
	return 0;
}

void *
kmalloc(size_t size)
{
ffffffffc0201ae4:	1101                	addi	sp,sp,-32
ffffffffc0201ae6:	e04a                	sd	s2,0(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201ae8:	6905                	lui	s2,0x1
{
ffffffffc0201aea:	e822                	sd	s0,16(sp)
ffffffffc0201aec:	ec06                	sd	ra,24(sp)
ffffffffc0201aee:	e426                	sd	s1,8(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201af0:	fef90793          	addi	a5,s2,-17 # fef <_binary_obj___user_faultread_out_size-0x8f61>
{
ffffffffc0201af4:	842a                	mv	s0,a0
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0201af6:	04a7f963          	bgeu	a5,a0,ffffffffc0201b48 <kmalloc+0x64>
	bb = slob_alloc(sizeof(bigblock_t), gfp, 0);
ffffffffc0201afa:	4561                	li	a0,24
ffffffffc0201afc:	ed3ff0ef          	jal	ra,ffffffffc02019ce <slob_alloc.constprop.0>
ffffffffc0201b00:	84aa                	mv	s1,a0
	if (!bb)
ffffffffc0201b02:	c929                	beqz	a0,ffffffffc0201b54 <kmalloc+0x70>
	bb->order = find_order(size);
ffffffffc0201b04:	0004079b          	sext.w	a5,s0
	int order = 0;
ffffffffc0201b08:	4501                	li	a0,0
	for (; size > 4096; size >>= 1)
ffffffffc0201b0a:	00f95763          	bge	s2,a5,ffffffffc0201b18 <kmalloc+0x34>
ffffffffc0201b0e:	6705                	lui	a4,0x1
ffffffffc0201b10:	8785                	srai	a5,a5,0x1
		order++;
ffffffffc0201b12:	2505                	addiw	a0,a0,1
	for (; size > 4096; size >>= 1)
ffffffffc0201b14:	fef74ee3          	blt	a4,a5,ffffffffc0201b10 <kmalloc+0x2c>
	bb->order = find_order(size);
ffffffffc0201b18:	c088                	sw	a0,0(s1)
	bb->pages = (void *)__slob_get_free_pages(gfp, bb->order);
ffffffffc0201b1a:	e51ff0ef          	jal	ra,ffffffffc020196a <__slob_get_free_pages.constprop.0>
ffffffffc0201b1e:	e488                	sd	a0,8(s1)
ffffffffc0201b20:	842a                	mv	s0,a0
	if (bb->pages)
ffffffffc0201b22:	c525                	beqz	a0,ffffffffc0201b8a <kmalloc+0xa6>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201b24:	100027f3          	csrr	a5,sstatus
ffffffffc0201b28:	8b89                	andi	a5,a5,2
ffffffffc0201b2a:	ef8d                	bnez	a5,ffffffffc0201b64 <kmalloc+0x80>
		bb->next = bigblocks;
ffffffffc0201b2c:	000c7797          	auipc	a5,0xc7
ffffffffc0201b30:	24478793          	addi	a5,a5,580 # ffffffffc02c8d70 <bigblocks>
ffffffffc0201b34:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201b36:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201b38:	e898                	sd	a4,16(s1)
	return __kmalloc(size, 0);
}
ffffffffc0201b3a:	60e2                	ld	ra,24(sp)
ffffffffc0201b3c:	8522                	mv	a0,s0
ffffffffc0201b3e:	6442                	ld	s0,16(sp)
ffffffffc0201b40:	64a2                	ld	s1,8(sp)
ffffffffc0201b42:	6902                	ld	s2,0(sp)
ffffffffc0201b44:	6105                	addi	sp,sp,32
ffffffffc0201b46:	8082                	ret
		m = slob_alloc(size + SLOB_UNIT, gfp, 0);
ffffffffc0201b48:	0541                	addi	a0,a0,16
ffffffffc0201b4a:	e85ff0ef          	jal	ra,ffffffffc02019ce <slob_alloc.constprop.0>
		return m ? (void *)(m + 1) : 0;
ffffffffc0201b4e:	01050413          	addi	s0,a0,16
ffffffffc0201b52:	f565                	bnez	a0,ffffffffc0201b3a <kmalloc+0x56>
ffffffffc0201b54:	4401                	li	s0,0
}
ffffffffc0201b56:	60e2                	ld	ra,24(sp)
ffffffffc0201b58:	8522                	mv	a0,s0
ffffffffc0201b5a:	6442                	ld	s0,16(sp)
ffffffffc0201b5c:	64a2                	ld	s1,8(sp)
ffffffffc0201b5e:	6902                	ld	s2,0(sp)
ffffffffc0201b60:	6105                	addi	sp,sp,32
ffffffffc0201b62:	8082                	ret
        intr_disable();
ffffffffc0201b64:	e0ffe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
		bb->next = bigblocks;
ffffffffc0201b68:	000c7797          	auipc	a5,0xc7
ffffffffc0201b6c:	20878793          	addi	a5,a5,520 # ffffffffc02c8d70 <bigblocks>
ffffffffc0201b70:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0201b72:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0201b74:	e898                	sd	a4,16(s1)
        intr_enable();
ffffffffc0201b76:	df7fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
		return bb->pages;
ffffffffc0201b7a:	6480                	ld	s0,8(s1)
}
ffffffffc0201b7c:	60e2                	ld	ra,24(sp)
ffffffffc0201b7e:	64a2                	ld	s1,8(sp)
ffffffffc0201b80:	8522                	mv	a0,s0
ffffffffc0201b82:	6442                	ld	s0,16(sp)
ffffffffc0201b84:	6902                	ld	s2,0(sp)
ffffffffc0201b86:	6105                	addi	sp,sp,32
ffffffffc0201b88:	8082                	ret
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0201b8a:	45e1                	li	a1,24
ffffffffc0201b8c:	8526                	mv	a0,s1
ffffffffc0201b8e:	d29ff0ef          	jal	ra,ffffffffc02018b6 <slob_free>
	return __kmalloc(size, 0);
ffffffffc0201b92:	b765                	j	ffffffffc0201b3a <kmalloc+0x56>

ffffffffc0201b94 <kfree>:
void kfree(void *block)
{
	bigblock_t *bb, **last = &bigblocks;
	unsigned long flags;

	if (!block)
ffffffffc0201b94:	c169                	beqz	a0,ffffffffc0201c56 <kfree+0xc2>
{
ffffffffc0201b96:	1101                	addi	sp,sp,-32
ffffffffc0201b98:	e822                	sd	s0,16(sp)
ffffffffc0201b9a:	ec06                	sd	ra,24(sp)
ffffffffc0201b9c:	e426                	sd	s1,8(sp)
		return;

	if (!((unsigned long)block & (PAGE_SIZE - 1)))
ffffffffc0201b9e:	03451793          	slli	a5,a0,0x34
ffffffffc0201ba2:	842a                	mv	s0,a0
ffffffffc0201ba4:	e3d9                	bnez	a5,ffffffffc0201c2a <kfree+0x96>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201ba6:	100027f3          	csrr	a5,sstatus
ffffffffc0201baa:	8b89                	andi	a5,a5,2
ffffffffc0201bac:	e7d9                	bnez	a5,ffffffffc0201c3a <kfree+0xa6>
	{
		/* might be on the big block list */
		spin_lock_irqsave(&block_lock, flags);
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201bae:	000c7797          	auipc	a5,0xc7
ffffffffc0201bb2:	1c27b783          	ld	a5,450(a5) # ffffffffc02c8d70 <bigblocks>
    return 0;
ffffffffc0201bb6:	4601                	li	a2,0
ffffffffc0201bb8:	cbad                	beqz	a5,ffffffffc0201c2a <kfree+0x96>
	bigblock_t *bb, **last = &bigblocks;
ffffffffc0201bba:	000c7697          	auipc	a3,0xc7
ffffffffc0201bbe:	1b668693          	addi	a3,a3,438 # ffffffffc02c8d70 <bigblocks>
ffffffffc0201bc2:	a021                	j	ffffffffc0201bca <kfree+0x36>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201bc4:	01048693          	addi	a3,s1,16
ffffffffc0201bc8:	c3a5                	beqz	a5,ffffffffc0201c28 <kfree+0x94>
		{
			if (bb->pages == block)
ffffffffc0201bca:	6798                	ld	a4,8(a5)
ffffffffc0201bcc:	84be                	mv	s1,a5
			{
				*last = bb->next;
ffffffffc0201bce:	6b9c                	ld	a5,16(a5)
			if (bb->pages == block)
ffffffffc0201bd0:	fe871ae3          	bne	a4,s0,ffffffffc0201bc4 <kfree+0x30>
				*last = bb->next;
ffffffffc0201bd4:	e29c                	sd	a5,0(a3)
    if (flag)
ffffffffc0201bd6:	ee2d                	bnez	a2,ffffffffc0201c50 <kfree+0xbc>
    return pa2page(PADDR(kva));
ffffffffc0201bd8:	c02007b7          	lui	a5,0xc0200
				spin_unlock_irqrestore(&block_lock, flags);
				__slob_free_pages((unsigned long)block, bb->order);
ffffffffc0201bdc:	4098                	lw	a4,0(s1)
ffffffffc0201bde:	08f46963          	bltu	s0,a5,ffffffffc0201c70 <kfree+0xdc>
ffffffffc0201be2:	000c7697          	auipc	a3,0xc7
ffffffffc0201be6:	1be6b683          	ld	a3,446(a3) # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0201bea:	8c15                	sub	s0,s0,a3
    if (PPN(pa) >= npage)
ffffffffc0201bec:	8031                	srli	s0,s0,0xc
ffffffffc0201bee:	000c7797          	auipc	a5,0xc7
ffffffffc0201bf2:	19a7b783          	ld	a5,410(a5) # ffffffffc02c8d88 <npage>
ffffffffc0201bf6:	06f47163          	bgeu	s0,a5,ffffffffc0201c58 <kfree+0xc4>
    return &pages[PPN(pa) - nbase];
ffffffffc0201bfa:	00008517          	auipc	a0,0x8
ffffffffc0201bfe:	68653503          	ld	a0,1670(a0) # ffffffffc020a280 <nbase>
ffffffffc0201c02:	8c09                	sub	s0,s0,a0
ffffffffc0201c04:	041a                	slli	s0,s0,0x6
	free_pages(kva2page(kva), 1 << order);
ffffffffc0201c06:	000c7517          	auipc	a0,0xc7
ffffffffc0201c0a:	18a53503          	ld	a0,394(a0) # ffffffffc02c8d90 <pages>
ffffffffc0201c0e:	4585                	li	a1,1
ffffffffc0201c10:	9522                	add	a0,a0,s0
ffffffffc0201c12:	00e595bb          	sllw	a1,a1,a4
ffffffffc0201c16:	0ea000ef          	jal	ra,ffffffffc0201d00 <free_pages>
		spin_unlock_irqrestore(&block_lock, flags);
	}

	slob_free((slob_t *)block - 1, 0);
	return;
}
ffffffffc0201c1a:	6442                	ld	s0,16(sp)
ffffffffc0201c1c:	60e2                	ld	ra,24(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201c1e:	8526                	mv	a0,s1
}
ffffffffc0201c20:	64a2                	ld	s1,8(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0201c22:	45e1                	li	a1,24
}
ffffffffc0201c24:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201c26:	b941                	j	ffffffffc02018b6 <slob_free>
ffffffffc0201c28:	e20d                	bnez	a2,ffffffffc0201c4a <kfree+0xb6>
ffffffffc0201c2a:	ff040513          	addi	a0,s0,-16
}
ffffffffc0201c2e:	6442                	ld	s0,16(sp)
ffffffffc0201c30:	60e2                	ld	ra,24(sp)
ffffffffc0201c32:	64a2                	ld	s1,8(sp)
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201c34:	4581                	li	a1,0
}
ffffffffc0201c36:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0201c38:	b9bd                	j	ffffffffc02018b6 <slob_free>
        intr_disable();
ffffffffc0201c3a:	d39fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0201c3e:	000c7797          	auipc	a5,0xc7
ffffffffc0201c42:	1327b783          	ld	a5,306(a5) # ffffffffc02c8d70 <bigblocks>
        return 1;
ffffffffc0201c46:	4605                	li	a2,1
ffffffffc0201c48:	fbad                	bnez	a5,ffffffffc0201bba <kfree+0x26>
        intr_enable();
ffffffffc0201c4a:	d23fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0201c4e:	bff1                	j	ffffffffc0201c2a <kfree+0x96>
ffffffffc0201c50:	d1dfe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0201c54:	b751                	j	ffffffffc0201bd8 <kfree+0x44>
ffffffffc0201c56:	8082                	ret
        panic("pa2page called with invalid pa");
ffffffffc0201c58:	00006617          	auipc	a2,0x6
ffffffffc0201c5c:	34060613          	addi	a2,a2,832 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc0201c60:	06900593          	li	a1,105
ffffffffc0201c64:	00006517          	auipc	a0,0x6
ffffffffc0201c68:	28c50513          	addi	a0,a0,652 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0201c6c:	feafe0ef          	jal	ra,ffffffffc0200456 <__panic>
    return pa2page(PADDR(kva));
ffffffffc0201c70:	86a2                	mv	a3,s0
ffffffffc0201c72:	00006617          	auipc	a2,0x6
ffffffffc0201c76:	2fe60613          	addi	a2,a2,766 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0201c7a:	07700593          	li	a1,119
ffffffffc0201c7e:	00006517          	auipc	a0,0x6
ffffffffc0201c82:	27250513          	addi	a0,a0,626 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0201c86:	fd0fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0201c8a <pa2page.part.0>:
pa2page(uintptr_t pa)
ffffffffc0201c8a:	1141                	addi	sp,sp,-16
        panic("pa2page called with invalid pa");
ffffffffc0201c8c:	00006617          	auipc	a2,0x6
ffffffffc0201c90:	30c60613          	addi	a2,a2,780 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc0201c94:	06900593          	li	a1,105
ffffffffc0201c98:	00006517          	auipc	a0,0x6
ffffffffc0201c9c:	25850513          	addi	a0,a0,600 # ffffffffc0207ef0 <default_pmm_manager+0x60>
pa2page(uintptr_t pa)
ffffffffc0201ca0:	e406                	sd	ra,8(sp)
        panic("pa2page called with invalid pa");
ffffffffc0201ca2:	fb4fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0201ca6 <pte2page.part.0>:
pte2page(pte_t pte)
ffffffffc0201ca6:	1141                	addi	sp,sp,-16
        panic("pte2page called with invalid pte");
ffffffffc0201ca8:	00006617          	auipc	a2,0x6
ffffffffc0201cac:	31060613          	addi	a2,a2,784 # ffffffffc0207fb8 <default_pmm_manager+0x128>
ffffffffc0201cb0:	07f00593          	li	a1,127
ffffffffc0201cb4:	00006517          	auipc	a0,0x6
ffffffffc0201cb8:	23c50513          	addi	a0,a0,572 # ffffffffc0207ef0 <default_pmm_manager+0x60>
pte2page(pte_t pte)
ffffffffc0201cbc:	e406                	sd	ra,8(sp)
        panic("pte2page called with invalid pte");
ffffffffc0201cbe:	f98fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0201cc2 <alloc_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201cc2:	100027f3          	csrr	a5,sstatus
ffffffffc0201cc6:	8b89                	andi	a5,a5,2
ffffffffc0201cc8:	e799                	bnez	a5,ffffffffc0201cd6 <alloc_pages+0x14>
{
    struct Page *page = NULL;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        page = pmm_manager->alloc_pages(n);
ffffffffc0201cca:	000c7797          	auipc	a5,0xc7
ffffffffc0201cce:	0ce7b783          	ld	a5,206(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201cd2:	6f9c                	ld	a5,24(a5)
ffffffffc0201cd4:	8782                	jr	a5
{
ffffffffc0201cd6:	1141                	addi	sp,sp,-16
ffffffffc0201cd8:	e406                	sd	ra,8(sp)
ffffffffc0201cda:	e022                	sd	s0,0(sp)
ffffffffc0201cdc:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0201cde:	c95fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201ce2:	000c7797          	auipc	a5,0xc7
ffffffffc0201ce6:	0b67b783          	ld	a5,182(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201cea:	6f9c                	ld	a5,24(a5)
ffffffffc0201cec:	8522                	mv	a0,s0
ffffffffc0201cee:	9782                	jalr	a5
ffffffffc0201cf0:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201cf2:	c7bfe0ef          	jal	ra,ffffffffc020096c <intr_enable>
    }
    local_intr_restore(intr_flag);
    return page;
}
ffffffffc0201cf6:	60a2                	ld	ra,8(sp)
ffffffffc0201cf8:	8522                	mv	a0,s0
ffffffffc0201cfa:	6402                	ld	s0,0(sp)
ffffffffc0201cfc:	0141                	addi	sp,sp,16
ffffffffc0201cfe:	8082                	ret

ffffffffc0201d00 <free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201d00:	100027f3          	csrr	a5,sstatus
ffffffffc0201d04:	8b89                	andi	a5,a5,2
ffffffffc0201d06:	e799                	bnez	a5,ffffffffc0201d14 <free_pages+0x14>
void free_pages(struct Page *base, size_t n)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        pmm_manager->free_pages(base, n);
ffffffffc0201d08:	000c7797          	auipc	a5,0xc7
ffffffffc0201d0c:	0907b783          	ld	a5,144(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201d10:	739c                	ld	a5,32(a5)
ffffffffc0201d12:	8782                	jr	a5
{
ffffffffc0201d14:	1101                	addi	sp,sp,-32
ffffffffc0201d16:	ec06                	sd	ra,24(sp)
ffffffffc0201d18:	e822                	sd	s0,16(sp)
ffffffffc0201d1a:	e426                	sd	s1,8(sp)
ffffffffc0201d1c:	842a                	mv	s0,a0
ffffffffc0201d1e:	84ae                	mv	s1,a1
        intr_disable();
ffffffffc0201d20:	c53fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0201d24:	000c7797          	auipc	a5,0xc7
ffffffffc0201d28:	0747b783          	ld	a5,116(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201d2c:	739c                	ld	a5,32(a5)
ffffffffc0201d2e:	85a6                	mv	a1,s1
ffffffffc0201d30:	8522                	mv	a0,s0
ffffffffc0201d32:	9782                	jalr	a5
    }
    local_intr_restore(intr_flag);
}
ffffffffc0201d34:	6442                	ld	s0,16(sp)
ffffffffc0201d36:	60e2                	ld	ra,24(sp)
ffffffffc0201d38:	64a2                	ld	s1,8(sp)
ffffffffc0201d3a:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0201d3c:	c31fe06f          	j	ffffffffc020096c <intr_enable>

ffffffffc0201d40 <nr_free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201d40:	100027f3          	csrr	a5,sstatus
ffffffffc0201d44:	8b89                	andi	a5,a5,2
ffffffffc0201d46:	e799                	bnez	a5,ffffffffc0201d54 <nr_free_pages+0x14>
{
    size_t ret;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        ret = pmm_manager->nr_free_pages();
ffffffffc0201d48:	000c7797          	auipc	a5,0xc7
ffffffffc0201d4c:	0507b783          	ld	a5,80(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201d50:	779c                	ld	a5,40(a5)
ffffffffc0201d52:	8782                	jr	a5
{
ffffffffc0201d54:	1141                	addi	sp,sp,-16
ffffffffc0201d56:	e406                	sd	ra,8(sp)
ffffffffc0201d58:	e022                	sd	s0,0(sp)
        intr_disable();
ffffffffc0201d5a:	c19fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0201d5e:	000c7797          	auipc	a5,0xc7
ffffffffc0201d62:	03a7b783          	ld	a5,58(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201d66:	779c                	ld	a5,40(a5)
ffffffffc0201d68:	9782                	jalr	a5
ffffffffc0201d6a:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201d6c:	c01fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
    }
    local_intr_restore(intr_flag);
    return ret;
}
ffffffffc0201d70:	60a2                	ld	ra,8(sp)
ffffffffc0201d72:	8522                	mv	a0,s0
ffffffffc0201d74:	6402                	ld	s0,0(sp)
ffffffffc0201d76:	0141                	addi	sp,sp,16
ffffffffc0201d78:	8082                	ret

ffffffffc0201d7a <get_pte>:
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)
{
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201d7a:	01e5d793          	srli	a5,a1,0x1e
ffffffffc0201d7e:	1ff7f793          	andi	a5,a5,511
{
ffffffffc0201d82:	7139                	addi	sp,sp,-64
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201d84:	078e                	slli	a5,a5,0x3
{
ffffffffc0201d86:	f426                	sd	s1,40(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0201d88:	00f504b3          	add	s1,a0,a5
    if (!(*pdep1 & PTE_V))
ffffffffc0201d8c:	6094                	ld	a3,0(s1)
{
ffffffffc0201d8e:	f04a                	sd	s2,32(sp)
ffffffffc0201d90:	ec4e                	sd	s3,24(sp)
ffffffffc0201d92:	e852                	sd	s4,16(sp)
ffffffffc0201d94:	fc06                	sd	ra,56(sp)
ffffffffc0201d96:	f822                	sd	s0,48(sp)
ffffffffc0201d98:	e456                	sd	s5,8(sp)
ffffffffc0201d9a:	e05a                	sd	s6,0(sp)
    if (!(*pdep1 & PTE_V))
ffffffffc0201d9c:	0016f793          	andi	a5,a3,1
{
ffffffffc0201da0:	892e                	mv	s2,a1
ffffffffc0201da2:	8a32                	mv	s4,a2
ffffffffc0201da4:	000c7997          	auipc	s3,0xc7
ffffffffc0201da8:	fe498993          	addi	s3,s3,-28 # ffffffffc02c8d88 <npage>
    if (!(*pdep1 & PTE_V))
ffffffffc0201dac:	efbd                	bnez	a5,ffffffffc0201e2a <get_pte+0xb0>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201dae:	14060c63          	beqz	a2,ffffffffc0201f06 <get_pte+0x18c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0201db2:	100027f3          	csrr	a5,sstatus
ffffffffc0201db6:	8b89                	andi	a5,a5,2
ffffffffc0201db8:	14079963          	bnez	a5,ffffffffc0201f0a <get_pte+0x190>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201dbc:	000c7797          	auipc	a5,0xc7
ffffffffc0201dc0:	fdc7b783          	ld	a5,-36(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201dc4:	6f9c                	ld	a5,24(a5)
ffffffffc0201dc6:	4505                	li	a0,1
ffffffffc0201dc8:	9782                	jalr	a5
ffffffffc0201dca:	842a                	mv	s0,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201dcc:	12040d63          	beqz	s0,ffffffffc0201f06 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201dd0:	000c7b17          	auipc	s6,0xc7
ffffffffc0201dd4:	fc0b0b13          	addi	s6,s6,-64 # ffffffffc02c8d90 <pages>
ffffffffc0201dd8:	000b3503          	ld	a0,0(s6)
ffffffffc0201ddc:	00080ab7          	lui	s5,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201de0:	000c7997          	auipc	s3,0xc7
ffffffffc0201de4:	fa898993          	addi	s3,s3,-88 # ffffffffc02c8d88 <npage>
ffffffffc0201de8:	40a40533          	sub	a0,s0,a0
ffffffffc0201dec:	8519                	srai	a0,a0,0x6
ffffffffc0201dee:	9556                	add	a0,a0,s5
ffffffffc0201df0:	0009b703          	ld	a4,0(s3)
ffffffffc0201df4:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201df8:	4685                	li	a3,1
ffffffffc0201dfa:	c014                	sw	a3,0(s0)
ffffffffc0201dfc:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201dfe:	0532                	slli	a0,a0,0xc
ffffffffc0201e00:	16e7f763          	bgeu	a5,a4,ffffffffc0201f6e <get_pte+0x1f4>
ffffffffc0201e04:	000c7797          	auipc	a5,0xc7
ffffffffc0201e08:	f9c7b783          	ld	a5,-100(a5) # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0201e0c:	6605                	lui	a2,0x1
ffffffffc0201e0e:	4581                	li	a1,0
ffffffffc0201e10:	953e                	add	a0,a0,a5
ffffffffc0201e12:	28c050ef          	jal	ra,ffffffffc020709e <memset>
    return page - pages + nbase;
ffffffffc0201e16:	000b3683          	ld	a3,0(s6)
ffffffffc0201e1a:	40d406b3          	sub	a3,s0,a3
ffffffffc0201e1e:	8699                	srai	a3,a3,0x6
ffffffffc0201e20:	96d6                	add	a3,a3,s5
}

// construct PTE from a page and permission bits
static inline pte_t pte_create(uintptr_t ppn, int type)
{
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201e22:	06aa                	slli	a3,a3,0xa
ffffffffc0201e24:	0116e693          	ori	a3,a3,17
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0201e28:	e094                	sd	a3,0(s1)
    }

    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0201e2a:	77fd                	lui	a5,0xfffff
ffffffffc0201e2c:	068a                	slli	a3,a3,0x2
ffffffffc0201e2e:	0009b703          	ld	a4,0(s3)
ffffffffc0201e32:	8efd                	and	a3,a3,a5
ffffffffc0201e34:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201e38:	10e7ff63          	bgeu	a5,a4,ffffffffc0201f56 <get_pte+0x1dc>
ffffffffc0201e3c:	000c7a97          	auipc	s5,0xc7
ffffffffc0201e40:	f64a8a93          	addi	s5,s5,-156 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0201e44:	000ab403          	ld	s0,0(s5)
ffffffffc0201e48:	01595793          	srli	a5,s2,0x15
ffffffffc0201e4c:	1ff7f793          	andi	a5,a5,511
ffffffffc0201e50:	96a2                	add	a3,a3,s0
ffffffffc0201e52:	00379413          	slli	s0,a5,0x3
ffffffffc0201e56:	9436                	add	s0,s0,a3
    if (!(*pdep0 & PTE_V))
ffffffffc0201e58:	6014                	ld	a3,0(s0)
ffffffffc0201e5a:	0016f793          	andi	a5,a3,1
ffffffffc0201e5e:	ebad                	bnez	a5,ffffffffc0201ed0 <get_pte+0x156>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201e60:	0a0a0363          	beqz	s4,ffffffffc0201f06 <get_pte+0x18c>
ffffffffc0201e64:	100027f3          	csrr	a5,sstatus
ffffffffc0201e68:	8b89                	andi	a5,a5,2
ffffffffc0201e6a:	efcd                	bnez	a5,ffffffffc0201f24 <get_pte+0x1aa>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201e6c:	000c7797          	auipc	a5,0xc7
ffffffffc0201e70:	f2c7b783          	ld	a5,-212(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201e74:	6f9c                	ld	a5,24(a5)
ffffffffc0201e76:	4505                	li	a0,1
ffffffffc0201e78:	9782                	jalr	a5
ffffffffc0201e7a:	84aa                	mv	s1,a0
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0201e7c:	c4c9                	beqz	s1,ffffffffc0201f06 <get_pte+0x18c>
    return page - pages + nbase;
ffffffffc0201e7e:	000c7b17          	auipc	s6,0xc7
ffffffffc0201e82:	f12b0b13          	addi	s6,s6,-238 # ffffffffc02c8d90 <pages>
ffffffffc0201e86:	000b3503          	ld	a0,0(s6)
ffffffffc0201e8a:	00080a37          	lui	s4,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201e8e:	0009b703          	ld	a4,0(s3)
ffffffffc0201e92:	40a48533          	sub	a0,s1,a0
ffffffffc0201e96:	8519                	srai	a0,a0,0x6
ffffffffc0201e98:	9552                	add	a0,a0,s4
ffffffffc0201e9a:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0201e9e:	4685                	li	a3,1
ffffffffc0201ea0:	c094                	sw	a3,0(s1)
ffffffffc0201ea2:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201ea4:	0532                	slli	a0,a0,0xc
ffffffffc0201ea6:	0ee7f163          	bgeu	a5,a4,ffffffffc0201f88 <get_pte+0x20e>
ffffffffc0201eaa:	000ab783          	ld	a5,0(s5)
ffffffffc0201eae:	6605                	lui	a2,0x1
ffffffffc0201eb0:	4581                	li	a1,0
ffffffffc0201eb2:	953e                	add	a0,a0,a5
ffffffffc0201eb4:	1ea050ef          	jal	ra,ffffffffc020709e <memset>
    return page - pages + nbase;
ffffffffc0201eb8:	000b3683          	ld	a3,0(s6)
ffffffffc0201ebc:	40d486b3          	sub	a3,s1,a3
ffffffffc0201ec0:	8699                	srai	a3,a3,0x6
ffffffffc0201ec2:	96d2                	add	a3,a3,s4
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201ec4:	06aa                	slli	a3,a3,0xa
ffffffffc0201ec6:	0116e693          	ori	a3,a3,17
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0201eca:	e014                	sd	a3,0(s0)
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0201ecc:	0009b703          	ld	a4,0(s3)
ffffffffc0201ed0:	068a                	slli	a3,a3,0x2
ffffffffc0201ed2:	757d                	lui	a0,0xfffff
ffffffffc0201ed4:	8ee9                	and	a3,a3,a0
ffffffffc0201ed6:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201eda:	06e7f263          	bgeu	a5,a4,ffffffffc0201f3e <get_pte+0x1c4>
ffffffffc0201ede:	000ab503          	ld	a0,0(s5)
ffffffffc0201ee2:	00c95913          	srli	s2,s2,0xc
ffffffffc0201ee6:	1ff97913          	andi	s2,s2,511
ffffffffc0201eea:	96aa                	add	a3,a3,a0
ffffffffc0201eec:	00391513          	slli	a0,s2,0x3
ffffffffc0201ef0:	9536                	add	a0,a0,a3
}
ffffffffc0201ef2:	70e2                	ld	ra,56(sp)
ffffffffc0201ef4:	7442                	ld	s0,48(sp)
ffffffffc0201ef6:	74a2                	ld	s1,40(sp)
ffffffffc0201ef8:	7902                	ld	s2,32(sp)
ffffffffc0201efa:	69e2                	ld	s3,24(sp)
ffffffffc0201efc:	6a42                	ld	s4,16(sp)
ffffffffc0201efe:	6aa2                	ld	s5,8(sp)
ffffffffc0201f00:	6b02                	ld	s6,0(sp)
ffffffffc0201f02:	6121                	addi	sp,sp,64
ffffffffc0201f04:	8082                	ret
            return NULL;
ffffffffc0201f06:	4501                	li	a0,0
ffffffffc0201f08:	b7ed                	j	ffffffffc0201ef2 <get_pte+0x178>
        intr_disable();
ffffffffc0201f0a:	a69fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0201f0e:	000c7797          	auipc	a5,0xc7
ffffffffc0201f12:	e8a7b783          	ld	a5,-374(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201f16:	6f9c                	ld	a5,24(a5)
ffffffffc0201f18:	4505                	li	a0,1
ffffffffc0201f1a:	9782                	jalr	a5
ffffffffc0201f1c:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0201f1e:	a4ffe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0201f22:	b56d                	j	ffffffffc0201dcc <get_pte+0x52>
        intr_disable();
ffffffffc0201f24:	a4ffe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0201f28:	000c7797          	auipc	a5,0xc7
ffffffffc0201f2c:	e707b783          	ld	a5,-400(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0201f30:	6f9c                	ld	a5,24(a5)
ffffffffc0201f32:	4505                	li	a0,1
ffffffffc0201f34:	9782                	jalr	a5
ffffffffc0201f36:	84aa                	mv	s1,a0
        intr_enable();
ffffffffc0201f38:	a35fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0201f3c:	b781                	j	ffffffffc0201e7c <get_pte+0x102>
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0201f3e:	00006617          	auipc	a2,0x6
ffffffffc0201f42:	f8a60613          	addi	a2,a2,-118 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0201f46:	0fd00593          	li	a1,253
ffffffffc0201f4a:	00006517          	auipc	a0,0x6
ffffffffc0201f4e:	09650513          	addi	a0,a0,150 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0201f52:	d04fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0201f56:	00006617          	auipc	a2,0x6
ffffffffc0201f5a:	f7260613          	addi	a2,a2,-142 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0201f5e:	0f000593          	li	a1,240
ffffffffc0201f62:	00006517          	auipc	a0,0x6
ffffffffc0201f66:	07e50513          	addi	a0,a0,126 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0201f6a:	cecfe0ef          	jal	ra,ffffffffc0200456 <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201f6e:	86aa                	mv	a3,a0
ffffffffc0201f70:	00006617          	auipc	a2,0x6
ffffffffc0201f74:	f5860613          	addi	a2,a2,-168 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0201f78:	0ec00593          	li	a1,236
ffffffffc0201f7c:	00006517          	auipc	a0,0x6
ffffffffc0201f80:	06450513          	addi	a0,a0,100 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0201f84:	cd2fe0ef          	jal	ra,ffffffffc0200456 <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0201f88:	86aa                	mv	a3,a0
ffffffffc0201f8a:	00006617          	auipc	a2,0x6
ffffffffc0201f8e:	f3e60613          	addi	a2,a2,-194 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0201f92:	0fa00593          	li	a1,250
ffffffffc0201f96:	00006517          	auipc	a0,0x6
ffffffffc0201f9a:	04a50513          	addi	a0,a0,74 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0201f9e:	cb8fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0201fa2 <get_page>:

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
{
ffffffffc0201fa2:	1141                	addi	sp,sp,-16
ffffffffc0201fa4:	e022                	sd	s0,0(sp)
ffffffffc0201fa6:	8432                	mv	s0,a2
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0201fa8:	4601                	li	a2,0
{
ffffffffc0201faa:	e406                	sd	ra,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0201fac:	dcfff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
    if (ptep_store != NULL)
ffffffffc0201fb0:	c011                	beqz	s0,ffffffffc0201fb4 <get_page+0x12>
    {
        *ptep_store = ptep;
ffffffffc0201fb2:	e008                	sd	a0,0(s0)
    }
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc0201fb4:	c511                	beqz	a0,ffffffffc0201fc0 <get_page+0x1e>
ffffffffc0201fb6:	611c                	ld	a5,0(a0)
    {
        return pte2page(*ptep);
    }
    return NULL;
ffffffffc0201fb8:	4501                	li	a0,0
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc0201fba:	0017f713          	andi	a4,a5,1
ffffffffc0201fbe:	e709                	bnez	a4,ffffffffc0201fc8 <get_page+0x26>
}
ffffffffc0201fc0:	60a2                	ld	ra,8(sp)
ffffffffc0201fc2:	6402                	ld	s0,0(sp)
ffffffffc0201fc4:	0141                	addi	sp,sp,16
ffffffffc0201fc6:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0201fc8:	078a                	slli	a5,a5,0x2
ffffffffc0201fca:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0201fcc:	000c7717          	auipc	a4,0xc7
ffffffffc0201fd0:	dbc73703          	ld	a4,-580(a4) # ffffffffc02c8d88 <npage>
ffffffffc0201fd4:	00e7ff63          	bgeu	a5,a4,ffffffffc0201ff2 <get_page+0x50>
ffffffffc0201fd8:	60a2                	ld	ra,8(sp)
ffffffffc0201fda:	6402                	ld	s0,0(sp)
    return &pages[PPN(pa) - nbase];
ffffffffc0201fdc:	fff80537          	lui	a0,0xfff80
ffffffffc0201fe0:	97aa                	add	a5,a5,a0
ffffffffc0201fe2:	079a                	slli	a5,a5,0x6
ffffffffc0201fe4:	000c7517          	auipc	a0,0xc7
ffffffffc0201fe8:	dac53503          	ld	a0,-596(a0) # ffffffffc02c8d90 <pages>
ffffffffc0201fec:	953e                	add	a0,a0,a5
ffffffffc0201fee:	0141                	addi	sp,sp,16
ffffffffc0201ff0:	8082                	ret
ffffffffc0201ff2:	c99ff0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>

ffffffffc0201ff6 <unmap_range>:
        tlb_invalidate(pgdir, la); //(6) flush tlb
    }
}

void unmap_range(pde_t *pgdir, uintptr_t start, uintptr_t end)
{
ffffffffc0201ff6:	7159                	addi	sp,sp,-112
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0201ff8:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0201ffc:	f486                	sd	ra,104(sp)
ffffffffc0201ffe:	f0a2                	sd	s0,96(sp)
ffffffffc0202000:	eca6                	sd	s1,88(sp)
ffffffffc0202002:	e8ca                	sd	s2,80(sp)
ffffffffc0202004:	e4ce                	sd	s3,72(sp)
ffffffffc0202006:	e0d2                	sd	s4,64(sp)
ffffffffc0202008:	fc56                	sd	s5,56(sp)
ffffffffc020200a:	f85a                	sd	s6,48(sp)
ffffffffc020200c:	f45e                	sd	s7,40(sp)
ffffffffc020200e:	f062                	sd	s8,32(sp)
ffffffffc0202010:	ec66                	sd	s9,24(sp)
ffffffffc0202012:	e86a                	sd	s10,16(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202014:	17d2                	slli	a5,a5,0x34
ffffffffc0202016:	e3ed                	bnez	a5,ffffffffc02020f8 <unmap_range+0x102>
    assert(USER_ACCESS(start, end));
ffffffffc0202018:	002007b7          	lui	a5,0x200
ffffffffc020201c:	842e                	mv	s0,a1
ffffffffc020201e:	0ef5ed63          	bltu	a1,a5,ffffffffc0202118 <unmap_range+0x122>
ffffffffc0202022:	8932                	mv	s2,a2
ffffffffc0202024:	0ec5fa63          	bgeu	a1,a2,ffffffffc0202118 <unmap_range+0x122>
ffffffffc0202028:	4785                	li	a5,1
ffffffffc020202a:	07fe                	slli	a5,a5,0x1f
ffffffffc020202c:	0ec7e663          	bltu	a5,a2,ffffffffc0202118 <unmap_range+0x122>
ffffffffc0202030:	89aa                	mv	s3,a0
        }
        if (*ptep != 0)
        {
            page_remove_pte(pgdir, start, ptep);
        }
        start += PGSIZE;
ffffffffc0202032:	6a05                	lui	s4,0x1
    if (PPN(pa) >= npage)
ffffffffc0202034:	000c7c97          	auipc	s9,0xc7
ffffffffc0202038:	d54c8c93          	addi	s9,s9,-684 # ffffffffc02c8d88 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc020203c:	000c7c17          	auipc	s8,0xc7
ffffffffc0202040:	d54c0c13          	addi	s8,s8,-684 # ffffffffc02c8d90 <pages>
ffffffffc0202044:	fff80bb7          	lui	s7,0xfff80
        pmm_manager->free_pages(base, n);
ffffffffc0202048:	000c7d17          	auipc	s10,0xc7
ffffffffc020204c:	d50d0d13          	addi	s10,s10,-688 # ffffffffc02c8d98 <pmm_manager>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc0202050:	00200b37          	lui	s6,0x200
ffffffffc0202054:	ffe00ab7          	lui	s5,0xffe00
        pte_t *ptep = get_pte(pgdir, start, 0);
ffffffffc0202058:	4601                	li	a2,0
ffffffffc020205a:	85a2                	mv	a1,s0
ffffffffc020205c:	854e                	mv	a0,s3
ffffffffc020205e:	d1dff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc0202062:	84aa                	mv	s1,a0
        if (ptep == NULL)
ffffffffc0202064:	cd29                	beqz	a0,ffffffffc02020be <unmap_range+0xc8>
        if (*ptep != 0)
ffffffffc0202066:	611c                	ld	a5,0(a0)
ffffffffc0202068:	e395                	bnez	a5,ffffffffc020208c <unmap_range+0x96>
        start += PGSIZE;
ffffffffc020206a:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc020206c:	ff2466e3          	bltu	s0,s2,ffffffffc0202058 <unmap_range+0x62>
}
ffffffffc0202070:	70a6                	ld	ra,104(sp)
ffffffffc0202072:	7406                	ld	s0,96(sp)
ffffffffc0202074:	64e6                	ld	s1,88(sp)
ffffffffc0202076:	6946                	ld	s2,80(sp)
ffffffffc0202078:	69a6                	ld	s3,72(sp)
ffffffffc020207a:	6a06                	ld	s4,64(sp)
ffffffffc020207c:	7ae2                	ld	s5,56(sp)
ffffffffc020207e:	7b42                	ld	s6,48(sp)
ffffffffc0202080:	7ba2                	ld	s7,40(sp)
ffffffffc0202082:	7c02                	ld	s8,32(sp)
ffffffffc0202084:	6ce2                	ld	s9,24(sp)
ffffffffc0202086:	6d42                	ld	s10,16(sp)
ffffffffc0202088:	6165                	addi	sp,sp,112
ffffffffc020208a:	8082                	ret
    if (*ptep & PTE_V)
ffffffffc020208c:	0017f713          	andi	a4,a5,1
ffffffffc0202090:	df69                	beqz	a4,ffffffffc020206a <unmap_range+0x74>
    if (PPN(pa) >= npage)
ffffffffc0202092:	000cb703          	ld	a4,0(s9)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202096:	078a                	slli	a5,a5,0x2
ffffffffc0202098:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020209a:	08e7ff63          	bgeu	a5,a4,ffffffffc0202138 <unmap_range+0x142>
    return &pages[PPN(pa) - nbase];
ffffffffc020209e:	000c3503          	ld	a0,0(s8)
ffffffffc02020a2:	97de                	add	a5,a5,s7
ffffffffc02020a4:	079a                	slli	a5,a5,0x6
ffffffffc02020a6:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc02020a8:	411c                	lw	a5,0(a0)
ffffffffc02020aa:	fff7871b          	addiw	a4,a5,-1
ffffffffc02020ae:	c118                	sw	a4,0(a0)
        if (page_ref(page) ==
ffffffffc02020b0:	cf11                	beqz	a4,ffffffffc02020cc <unmap_range+0xd6>
        *ptep = 0;                 //(5) clear second page table entry
ffffffffc02020b2:	0004b023          	sd	zero,0(s1)

// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02020b6:	12040073          	sfence.vma	s0
        start += PGSIZE;
ffffffffc02020ba:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc02020bc:	bf45                	j	ffffffffc020206c <unmap_range+0x76>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02020be:	945a                	add	s0,s0,s6
ffffffffc02020c0:	01547433          	and	s0,s0,s5
    } while (start != 0 && start < end);
ffffffffc02020c4:	d455                	beqz	s0,ffffffffc0202070 <unmap_range+0x7a>
ffffffffc02020c6:	f92469e3          	bltu	s0,s2,ffffffffc0202058 <unmap_range+0x62>
ffffffffc02020ca:	b75d                	j	ffffffffc0202070 <unmap_range+0x7a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02020cc:	100027f3          	csrr	a5,sstatus
ffffffffc02020d0:	8b89                	andi	a5,a5,2
ffffffffc02020d2:	e799                	bnez	a5,ffffffffc02020e0 <unmap_range+0xea>
        pmm_manager->free_pages(base, n);
ffffffffc02020d4:	000d3783          	ld	a5,0(s10)
ffffffffc02020d8:	4585                	li	a1,1
ffffffffc02020da:	739c                	ld	a5,32(a5)
ffffffffc02020dc:	9782                	jalr	a5
    if (flag)
ffffffffc02020de:	bfd1                	j	ffffffffc02020b2 <unmap_range+0xbc>
ffffffffc02020e0:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc02020e2:	891fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc02020e6:	000d3783          	ld	a5,0(s10)
ffffffffc02020ea:	6522                	ld	a0,8(sp)
ffffffffc02020ec:	4585                	li	a1,1
ffffffffc02020ee:	739c                	ld	a5,32(a5)
ffffffffc02020f0:	9782                	jalr	a5
        intr_enable();
ffffffffc02020f2:	87bfe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc02020f6:	bf75                	j	ffffffffc02020b2 <unmap_range+0xbc>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc02020f8:	00006697          	auipc	a3,0x6
ffffffffc02020fc:	ef868693          	addi	a3,a3,-264 # ffffffffc0207ff0 <default_pmm_manager+0x160>
ffffffffc0202100:	00006617          	auipc	a2,0x6
ffffffffc0202104:	9e060613          	addi	a2,a2,-1568 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202108:	12500593          	li	a1,293
ffffffffc020210c:	00006517          	auipc	a0,0x6
ffffffffc0202110:	ed450513          	addi	a0,a0,-300 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202114:	b42fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc0202118:	00006697          	auipc	a3,0x6
ffffffffc020211c:	53868693          	addi	a3,a3,1336 # ffffffffc0208650 <default_pmm_manager+0x7c0>
ffffffffc0202120:	00006617          	auipc	a2,0x6
ffffffffc0202124:	9c060613          	addi	a2,a2,-1600 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202128:	12600593          	li	a1,294
ffffffffc020212c:	00006517          	auipc	a0,0x6
ffffffffc0202130:	eb450513          	addi	a0,a0,-332 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202134:	b22fe0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0202138:	b53ff0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>

ffffffffc020213c <exit_range>:
{
ffffffffc020213c:	7175                	addi	sp,sp,-144
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020213e:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0202142:	e506                	sd	ra,136(sp)
ffffffffc0202144:	e122                	sd	s0,128(sp)
ffffffffc0202146:	fca6                	sd	s1,120(sp)
ffffffffc0202148:	f8ca                	sd	s2,112(sp)
ffffffffc020214a:	f4ce                	sd	s3,104(sp)
ffffffffc020214c:	f0d2                	sd	s4,96(sp)
ffffffffc020214e:	ecd6                	sd	s5,88(sp)
ffffffffc0202150:	e8da                	sd	s6,80(sp)
ffffffffc0202152:	e4de                	sd	s7,72(sp)
ffffffffc0202154:	e0e2                	sd	s8,64(sp)
ffffffffc0202156:	fc66                	sd	s9,56(sp)
ffffffffc0202158:	f86a                	sd	s10,48(sp)
ffffffffc020215a:	f46e                	sd	s11,40(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020215c:	17d2                	slli	a5,a5,0x34
ffffffffc020215e:	1e079d63          	bnez	a5,ffffffffc0202358 <exit_range+0x21c>
    assert(USER_ACCESS(start, end));
ffffffffc0202162:	002007b7          	lui	a5,0x200
ffffffffc0202166:	22f5e763          	bltu	a1,a5,ffffffffc0202394 <exit_range+0x258>
ffffffffc020216a:	8ab2                	mv	s5,a2
ffffffffc020216c:	22c5f463          	bgeu	a1,a2,ffffffffc0202394 <exit_range+0x258>
ffffffffc0202170:	4785                	li	a5,1
ffffffffc0202172:	07fe                	slli	a5,a5,0x1f
ffffffffc0202174:	22c7e063          	bltu	a5,a2,ffffffffc0202394 <exit_range+0x258>
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc0202178:	c0000a37          	lui	s4,0xc0000
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc020217c:	ffe00437          	lui	s0,0xffe00
    return KADDR(page2pa(page));
ffffffffc0202180:	5bfd                	li	s7,-1
ffffffffc0202182:	8b2a                	mv	s6,a0
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc0202184:	0145fa33          	and	s4,a1,s4
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc0202188:	8c6d                	and	s0,s0,a1
    if (PPN(pa) >= npage)
ffffffffc020218a:	000c7c17          	auipc	s8,0xc7
ffffffffc020218e:	bfec0c13          	addi	s8,s8,-1026 # ffffffffc02c8d88 <npage>
    return KADDR(page2pa(page));
ffffffffc0202192:	00cbdb93          	srli	s7,s7,0xc
    return &pages[PPN(pa) - nbase];
ffffffffc0202196:	000c7d17          	auipc	s10,0xc7
ffffffffc020219a:	bfad0d13          	addi	s10,s10,-1030 # ffffffffc02c8d90 <pages>
        pmm_manager->free_pages(base, n);
ffffffffc020219e:	000c7c97          	auipc	s9,0xc7
ffffffffc02021a2:	bfac8c93          	addi	s9,s9,-1030 # ffffffffc02c8d98 <pmm_manager>
ffffffffc02021a6:	a809                	j	ffffffffc02021b8 <exit_range+0x7c>
        d1start += PDSIZE;
ffffffffc02021a8:	40000437          	lui	s0,0x40000
ffffffffc02021ac:	9452                	add	s0,s0,s4
    } while (d1start != 0 && d1start < end);
ffffffffc02021ae:	12040e63          	beqz	s0,ffffffffc02022ea <exit_range+0x1ae>
ffffffffc02021b2:	13547c63          	bgeu	s0,s5,ffffffffc02022ea <exit_range+0x1ae>
ffffffffc02021b6:	8a22                	mv	s4,s0
        pde1 = pgdir[PDX1(d1start)];
ffffffffc02021b8:	01ea5993          	srli	s3,s4,0x1e
ffffffffc02021bc:	1ff9f993          	andi	s3,s3,511
ffffffffc02021c0:	098e                	slli	s3,s3,0x3
ffffffffc02021c2:	99da                	add	s3,s3,s6
ffffffffc02021c4:	0009bd83          	ld	s11,0(s3)
        if (pde1 & PTE_V)
ffffffffc02021c8:	001df793          	andi	a5,s11,1
ffffffffc02021cc:	dff1                	beqz	a5,ffffffffc02021a8 <exit_range+0x6c>
    if (PPN(pa) >= npage)
ffffffffc02021ce:	000c3783          	ld	a5,0(s8)
    return pa2page(PDE_ADDR(pde));
ffffffffc02021d2:	0d8a                	slli	s11,s11,0x2
ffffffffc02021d4:	00cddd93          	srli	s11,s11,0xc
    if (PPN(pa) >= npage)
ffffffffc02021d8:	1afdfc63          	bgeu	s11,a5,ffffffffc0202390 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc02021dc:	fff80737          	lui	a4,0xfff80
ffffffffc02021e0:	976e                	add	a4,a4,s11
    return page - pages + nbase;
ffffffffc02021e2:	000806b7          	lui	a3,0x80
ffffffffc02021e6:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc02021e8:	0176f633          	and	a2,a3,s7
    return &pages[PPN(pa) - nbase];
ffffffffc02021ec:	071a                	slli	a4,a4,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc02021ee:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02021f0:	18f67463          	bgeu	a2,a5,ffffffffc0202378 <exit_range+0x23c>
ffffffffc02021f4:	000c7817          	auipc	a6,0xc7
ffffffffc02021f8:	bac80813          	addi	a6,a6,-1108 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc02021fc:	00083483          	ld	s1,0(a6)
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202200:	40000637          	lui	a2,0x40000
    return &pages[PPN(pa) - nbase];
ffffffffc0202204:	fff808b7          	lui	a7,0xfff80
    return KADDR(page2pa(page));
ffffffffc0202208:	94b6                	add	s1,s1,a3
    return page - pages + nbase;
ffffffffc020220a:	00080337          	lui	t1,0x80
ffffffffc020220e:	9652                	add	a2,a2,s4
ffffffffc0202210:	a809                	j	ffffffffc0202222 <exit_range+0xe6>
                d0start += PTSIZE;
ffffffffc0202212:	002007b7          	lui	a5,0x200
ffffffffc0202216:	943e                	add	s0,s0,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc0202218:	c849                	beqz	s0,ffffffffc02022aa <exit_range+0x16e>
ffffffffc020221a:	08c47863          	bgeu	s0,a2,ffffffffc02022aa <exit_range+0x16e>
ffffffffc020221e:	09547663          	bgeu	s0,s5,ffffffffc02022aa <exit_range+0x16e>
                pde0 = pd0[PDX0(d0start)];
ffffffffc0202222:	01545913          	srli	s2,s0,0x15
ffffffffc0202226:	1ff97913          	andi	s2,s2,511
ffffffffc020222a:	090e                	slli	s2,s2,0x3
ffffffffc020222c:	9926                	add	s2,s2,s1
ffffffffc020222e:	00093783          	ld	a5,0(s2)
                if (pde0 & PTE_V)
ffffffffc0202232:	0017f693          	andi	a3,a5,1
ffffffffc0202236:	def1                	beqz	a3,ffffffffc0202212 <exit_range+0xd6>
    if (PPN(pa) >= npage)
ffffffffc0202238:	000c3583          	ld	a1,0(s8)
    return pa2page(PDE_ADDR(pde));
ffffffffc020223c:	078a                	slli	a5,a5,0x2
ffffffffc020223e:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202240:	14b7f863          	bgeu	a5,a1,ffffffffc0202390 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc0202244:	97c6                	add	a5,a5,a7
    return page - pages + nbase;
ffffffffc0202246:	006786b3          	add	a3,a5,t1
    return KADDR(page2pa(page));
ffffffffc020224a:	0176fe33          	and	t3,a3,s7
    return &pages[PPN(pa) - nbase];
ffffffffc020224e:	00679513          	slli	a0,a5,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc0202252:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202254:	12be7263          	bgeu	t3,a1,ffffffffc0202378 <exit_range+0x23c>
ffffffffc0202258:	00083783          	ld	a5,0(a6)
ffffffffc020225c:	6585                	lui	a1,0x1
ffffffffc020225e:	96be                	add	a3,a3,a5
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc0202260:	95b6                	add	a1,a1,a3
                        if (pt[i] & PTE_V)
ffffffffc0202262:	629c                	ld	a5,0(a3)
ffffffffc0202264:	8b85                	andi	a5,a5,1
ffffffffc0202266:	f7d5                	bnez	a5,ffffffffc0202212 <exit_range+0xd6>
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc0202268:	06a1                	addi	a3,a3,8
ffffffffc020226a:	fed59ce3          	bne	a1,a3,ffffffffc0202262 <exit_range+0x126>
    return &pages[PPN(pa) - nbase];
ffffffffc020226e:	000d3783          	ld	a5,0(s10)
ffffffffc0202272:	953e                	add	a0,a0,a5
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202274:	100027f3          	csrr	a5,sstatus
ffffffffc0202278:	8b89                	andi	a5,a5,2
ffffffffc020227a:	e7d9                	bnez	a5,ffffffffc0202308 <exit_range+0x1cc>
        pmm_manager->free_pages(base, n);
ffffffffc020227c:	000cb783          	ld	a5,0(s9)
ffffffffc0202280:	4585                	li	a1,1
ffffffffc0202282:	e832                	sd	a2,16(sp)
ffffffffc0202284:	739c                	ld	a5,32(a5)
ffffffffc0202286:	e43a                	sd	a4,8(sp)
ffffffffc0202288:	9782                	jalr	a5
    if (flag)
ffffffffc020228a:	6722                	ld	a4,8(sp)
ffffffffc020228c:	6642                	ld	a2,16(sp)
                        pd0[PDX0(d0start)] = 0;
ffffffffc020228e:	000c7817          	auipc	a6,0xc7
ffffffffc0202292:	b1280813          	addi	a6,a6,-1262 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0202296:	fff808b7          	lui	a7,0xfff80
ffffffffc020229a:	00080337          	lui	t1,0x80
ffffffffc020229e:	00093023          	sd	zero,0(s2)
                d0start += PTSIZE;
ffffffffc02022a2:	002007b7          	lui	a5,0x200
ffffffffc02022a6:	943e                	add	s0,s0,a5
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc02022a8:	f82d                	bnez	s0,ffffffffc020221a <exit_range+0xde>
ffffffffc02022aa:	6685                	lui	a3,0x1
ffffffffc02022ac:	96a6                	add	a3,a3,s1
                if (pd0[i] & PTE_V)
ffffffffc02022ae:	609c                	ld	a5,0(s1)
ffffffffc02022b0:	8b85                	andi	a5,a5,1
ffffffffc02022b2:	ee079be3          	bnez	a5,ffffffffc02021a8 <exit_range+0x6c>
            for (int i = 0; i < NPDEENTRY; ++i)
ffffffffc02022b6:	04a1                	addi	s1,s1,8
ffffffffc02022b8:	fe969be3          	bne	a3,s1,ffffffffc02022ae <exit_range+0x172>
    if (PPN(pa) >= npage)
ffffffffc02022bc:	000c3783          	ld	a5,0(s8)
ffffffffc02022c0:	0cfdf863          	bgeu	s11,a5,ffffffffc0202390 <exit_range+0x254>
    return &pages[PPN(pa) - nbase];
ffffffffc02022c4:	000d3503          	ld	a0,0(s10)
ffffffffc02022c8:	953a                	add	a0,a0,a4
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02022ca:	100027f3          	csrr	a5,sstatus
ffffffffc02022ce:	8b89                	andi	a5,a5,2
ffffffffc02022d0:	e7b5                	bnez	a5,ffffffffc020233c <exit_range+0x200>
        pmm_manager->free_pages(base, n);
ffffffffc02022d2:	000cb783          	ld	a5,0(s9)
ffffffffc02022d6:	4585                	li	a1,1
ffffffffc02022d8:	739c                	ld	a5,32(a5)
ffffffffc02022da:	9782                	jalr	a5
                pgdir[PDX1(d1start)] = 0;
ffffffffc02022dc:	0009b023          	sd	zero,0(s3)
        d1start += PDSIZE;
ffffffffc02022e0:	40000437          	lui	s0,0x40000
ffffffffc02022e4:	9452                	add	s0,s0,s4
    } while (d1start != 0 && d1start < end);
ffffffffc02022e6:	ec0416e3          	bnez	s0,ffffffffc02021b2 <exit_range+0x76>
}
ffffffffc02022ea:	60aa                	ld	ra,136(sp)
ffffffffc02022ec:	640a                	ld	s0,128(sp)
ffffffffc02022ee:	74e6                	ld	s1,120(sp)
ffffffffc02022f0:	7946                	ld	s2,112(sp)
ffffffffc02022f2:	79a6                	ld	s3,104(sp)
ffffffffc02022f4:	7a06                	ld	s4,96(sp)
ffffffffc02022f6:	6ae6                	ld	s5,88(sp)
ffffffffc02022f8:	6b46                	ld	s6,80(sp)
ffffffffc02022fa:	6ba6                	ld	s7,72(sp)
ffffffffc02022fc:	6c06                	ld	s8,64(sp)
ffffffffc02022fe:	7ce2                	ld	s9,56(sp)
ffffffffc0202300:	7d42                	ld	s10,48(sp)
ffffffffc0202302:	7da2                	ld	s11,40(sp)
ffffffffc0202304:	6149                	addi	sp,sp,144
ffffffffc0202306:	8082                	ret
ffffffffc0202308:	ec32                	sd	a2,24(sp)
ffffffffc020230a:	e43a                	sd	a4,8(sp)
        intr_disable();
ffffffffc020230c:	e82a                	sd	a0,16(sp)
ffffffffc020230e:	e64fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202312:	000cb783          	ld	a5,0(s9)
ffffffffc0202316:	6542                	ld	a0,16(sp)
ffffffffc0202318:	4585                	li	a1,1
ffffffffc020231a:	739c                	ld	a5,32(a5)
ffffffffc020231c:	9782                	jalr	a5
        intr_enable();
ffffffffc020231e:	e4efe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202322:	6662                	ld	a2,24(sp)
ffffffffc0202324:	6722                	ld	a4,8(sp)
ffffffffc0202326:	00080337          	lui	t1,0x80
ffffffffc020232a:	fff808b7          	lui	a7,0xfff80
ffffffffc020232e:	000c7817          	auipc	a6,0xc7
ffffffffc0202332:	a7280813          	addi	a6,a6,-1422 # ffffffffc02c8da0 <va_pa_offset>
                        pd0[PDX0(d0start)] = 0;
ffffffffc0202336:	00093023          	sd	zero,0(s2)
ffffffffc020233a:	b7a5                	j	ffffffffc02022a2 <exit_range+0x166>
ffffffffc020233c:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc020233e:	e34fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202342:	000cb783          	ld	a5,0(s9)
ffffffffc0202346:	6522                	ld	a0,8(sp)
ffffffffc0202348:	4585                	li	a1,1
ffffffffc020234a:	739c                	ld	a5,32(a5)
ffffffffc020234c:	9782                	jalr	a5
        intr_enable();
ffffffffc020234e:	e1efe0ef          	jal	ra,ffffffffc020096c <intr_enable>
                pgdir[PDX1(d1start)] = 0;
ffffffffc0202352:	0009b023          	sd	zero,0(s3)
ffffffffc0202356:	b769                	j	ffffffffc02022e0 <exit_range+0x1a4>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0202358:	00006697          	auipc	a3,0x6
ffffffffc020235c:	c9868693          	addi	a3,a3,-872 # ffffffffc0207ff0 <default_pmm_manager+0x160>
ffffffffc0202360:	00005617          	auipc	a2,0x5
ffffffffc0202364:	78060613          	addi	a2,a2,1920 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202368:	13a00593          	li	a1,314
ffffffffc020236c:	00006517          	auipc	a0,0x6
ffffffffc0202370:	c7450513          	addi	a0,a0,-908 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202374:	8e2fe0ef          	jal	ra,ffffffffc0200456 <__panic>
    return KADDR(page2pa(page));
ffffffffc0202378:	00006617          	auipc	a2,0x6
ffffffffc020237c:	b5060613          	addi	a2,a2,-1200 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0202380:	07100593          	li	a1,113
ffffffffc0202384:	00006517          	auipc	a0,0x6
ffffffffc0202388:	b6c50513          	addi	a0,a0,-1172 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc020238c:	8cafe0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0202390:	8fbff0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>
    assert(USER_ACCESS(start, end));
ffffffffc0202394:	00006697          	auipc	a3,0x6
ffffffffc0202398:	2bc68693          	addi	a3,a3,700 # ffffffffc0208650 <default_pmm_manager+0x7c0>
ffffffffc020239c:	00005617          	auipc	a2,0x5
ffffffffc02023a0:	74460613          	addi	a2,a2,1860 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02023a4:	13b00593          	li	a1,315
ffffffffc02023a8:	00006517          	auipc	a0,0x6
ffffffffc02023ac:	c3850513          	addi	a0,a0,-968 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02023b0:	8a6fe0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02023b4 <page_insert>:
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc02023b4:	01e65793          	srli	a5,a2,0x1e
{
ffffffffc02023b8:	7179                	addi	sp,sp,-48
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc02023ba:	1ff7f793          	andi	a5,a5,511
{
ffffffffc02023be:	e44e                	sd	s3,8(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc02023c0:	078e                	slli	a5,a5,0x3
{
ffffffffc02023c2:	89b2                	mv	s3,a2
ffffffffc02023c4:	f022                	sd	s0,32(sp)
ffffffffc02023c6:	e84a                	sd	s2,16(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc02023c8:	00f50433          	add	s0,a0,a5
{
ffffffffc02023cc:	892e                	mv	s2,a1
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02023ce:	4605                	li	a2,1
ffffffffc02023d0:	85ce                	mv	a1,s3
{
ffffffffc02023d2:	ec26                	sd	s1,24(sp)
ffffffffc02023d4:	e052                	sd	s4,0(sp)
ffffffffc02023d6:	f406                	sd	ra,40(sp)
    bool need_pd0 = !(*pdep1 & PTE_V);
ffffffffc02023d8:	00043a03          	ld	s4,0(s0) # 40000000 <_binary_obj___user_matrix_out_size+0x3fff38e0>
{
ffffffffc02023dc:	84b6                	mv	s1,a3
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02023de:	99dff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
    if (ptep == NULL)
ffffffffc02023e2:	cd4d                	beqz	a0,ffffffffc020249c <page_insert+0xe8>
    if (*ptep & PTE_V)
ffffffffc02023e4:	611c                	ld	a5,0(a0)
ffffffffc02023e6:	0017f713          	andi	a4,a5,1
ffffffffc02023ea:	ef29                	bnez	a4,ffffffffc0202444 <page_insert+0x90>
    return &pages[PPN(pa) - nbase];
ffffffffc02023ec:	000c7797          	auipc	a5,0xc7
ffffffffc02023f0:	9a47b783          	ld	a5,-1628(a5) # ffffffffc02c8d90 <pages>
    struct Page *old_page = NULL;
ffffffffc02023f4:	4401                	li	s0,0
    if (old_page != page)
ffffffffc02023f6:	01240763          	beq	s0,s2,ffffffffc0202404 <page_insert+0x50>
    page->ref += 1;
ffffffffc02023fa:	00092703          	lw	a4,0(s2)
ffffffffc02023fe:	2705                	addiw	a4,a4,1
ffffffffc0202400:	00e92023          	sw	a4,0(s2)
    return page - pages + nbase;
ffffffffc0202404:	40f907b3          	sub	a5,s2,a5
ffffffffc0202408:	000806b7          	lui	a3,0x80
ffffffffc020240c:	8799                	srai	a5,a5,0x6
ffffffffc020240e:	97b6                	add	a5,a5,a3
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0202410:	07aa                	slli	a5,a5,0xa
ffffffffc0202412:	0097e6b3          	or	a3,a5,s1
ffffffffc0202416:	0016e693          	ori	a3,a3,1
    *ptep = pte_create(page2ppn(page), perm);
ffffffffc020241a:	e114                	sd	a3,0(a0)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc020241c:	12098073          	sfence.vma	s3
    if (old_page != NULL && old_page != page && page_ref_dec(old_page) == 0)
ffffffffc0202420:	c801                	beqz	s0,ffffffffc0202430 <page_insert+0x7c>
ffffffffc0202422:	01240763          	beq	s0,s2,ffffffffc0202430 <page_insert+0x7c>
    page->ref -= 1;
ffffffffc0202426:	401c                	lw	a5,0(s0)
ffffffffc0202428:	fff7849b          	addiw	s1,a5,-1
ffffffffc020242c:	c004                	sw	s1,0(s0)
ffffffffc020242e:	cc8d                	beqz	s1,ffffffffc0202468 <page_insert+0xb4>
    return 0;
ffffffffc0202430:	4481                	li	s1,0
}
ffffffffc0202432:	70a2                	ld	ra,40(sp)
ffffffffc0202434:	7402                	ld	s0,32(sp)
ffffffffc0202436:	6942                	ld	s2,16(sp)
ffffffffc0202438:	69a2                	ld	s3,8(sp)
ffffffffc020243a:	6a02                	ld	s4,0(sp)
ffffffffc020243c:	8526                	mv	a0,s1
ffffffffc020243e:	64e2                	ld	s1,24(sp)
ffffffffc0202440:	6145                	addi	sp,sp,48
ffffffffc0202442:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0202444:	078a                	slli	a5,a5,0x2
ffffffffc0202446:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202448:	000c7717          	auipc	a4,0xc7
ffffffffc020244c:	94073703          	ld	a4,-1728(a4) # ffffffffc02c8d88 <npage>
ffffffffc0202450:	08e7fa63          	bgeu	a5,a4,ffffffffc02024e4 <page_insert+0x130>
    return &pages[PPN(pa) - nbase];
ffffffffc0202454:	fff80437          	lui	s0,0xfff80
ffffffffc0202458:	943e                	add	s0,s0,a5
ffffffffc020245a:	041a                	slli	s0,s0,0x6
ffffffffc020245c:	000c7797          	auipc	a5,0xc7
ffffffffc0202460:	9347b783          	ld	a5,-1740(a5) # ffffffffc02c8d90 <pages>
ffffffffc0202464:	943e                	add	s0,s0,a5
ffffffffc0202466:	bf41                	j	ffffffffc02023f6 <page_insert+0x42>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202468:	100027f3          	csrr	a5,sstatus
ffffffffc020246c:	8b89                	andi	a5,a5,2
ffffffffc020246e:	eb91                	bnez	a5,ffffffffc0202482 <page_insert+0xce>
        pmm_manager->free_pages(base, n);
ffffffffc0202470:	000c7797          	auipc	a5,0xc7
ffffffffc0202474:	9287b783          	ld	a5,-1752(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0202478:	739c                	ld	a5,32(a5)
ffffffffc020247a:	4585                	li	a1,1
ffffffffc020247c:	8522                	mv	a0,s0
ffffffffc020247e:	9782                	jalr	a5
    if (flag)
ffffffffc0202480:	bf4d                	j	ffffffffc0202432 <page_insert+0x7e>
        intr_disable();
ffffffffc0202482:	cf0fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202486:	000c7797          	auipc	a5,0xc7
ffffffffc020248a:	9127b783          	ld	a5,-1774(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc020248e:	739c                	ld	a5,32(a5)
ffffffffc0202490:	4585                	li	a1,1
ffffffffc0202492:	8522                	mv	a0,s0
ffffffffc0202494:	9782                	jalr	a5
        intr_enable();
ffffffffc0202496:	cd6fe0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc020249a:	bf61                	j	ffffffffc0202432 <page_insert+0x7e>
    bool need_pd0 = !(*pdep1 & PTE_V);
ffffffffc020249c:	001a7a13          	andi	s4,s4,1
        if (need_pd0 && (*pdep1 & PTE_V))
ffffffffc02024a0:	040a1063          	bnez	s4,ffffffffc02024e0 <page_insert+0x12c>
ffffffffc02024a4:	601c                	ld	a5,0(s0)
        return -E_NO_MEM;
ffffffffc02024a6:	54f1                	li	s1,-4
        if (need_pd0 && (*pdep1 & PTE_V))
ffffffffc02024a8:	0017f713          	andi	a4,a5,1
ffffffffc02024ac:	d359                	beqz	a4,ffffffffc0202432 <page_insert+0x7e>
    return pa2page(PDE_ADDR(pde));
ffffffffc02024ae:	078a                	slli	a5,a5,0x2
ffffffffc02024b0:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02024b2:	000c7717          	auipc	a4,0xc7
ffffffffc02024b6:	8d673703          	ld	a4,-1834(a4) # ffffffffc02c8d88 <npage>
ffffffffc02024ba:	02e7f563          	bgeu	a5,a4,ffffffffc02024e4 <page_insert+0x130>
    return &pages[PPN(pa) - nbase];
ffffffffc02024be:	fff80737          	lui	a4,0xfff80
ffffffffc02024c2:	97ba                	add	a5,a5,a4
ffffffffc02024c4:	000c7517          	auipc	a0,0xc7
ffffffffc02024c8:	8cc53503          	ld	a0,-1844(a0) # ffffffffc02c8d90 <pages>
ffffffffc02024cc:	079a                	slli	a5,a5,0x6
ffffffffc02024ce:	953e                	add	a0,a0,a5
            *pdep1 = 0;
ffffffffc02024d0:	00043023          	sd	zero,0(s0) # fffffffffff80000 <end+0x3fcb7228>
    page->ref = val;
ffffffffc02024d4:	00052023          	sw	zero,0(a0)
            free_page(pd0_page);
ffffffffc02024d8:	4585                	li	a1,1
ffffffffc02024da:	827ff0ef          	jal	ra,ffffffffc0201d00 <free_pages>
ffffffffc02024de:	bf91                	j	ffffffffc0202432 <page_insert+0x7e>
        return -E_NO_MEM;
ffffffffc02024e0:	54f1                	li	s1,-4
ffffffffc02024e2:	bf81                	j	ffffffffc0202432 <page_insert+0x7e>
ffffffffc02024e4:	fa6ff0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>

ffffffffc02024e8 <page_remove>:
{
ffffffffc02024e8:	1101                	addi	sp,sp,-32
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02024ea:	4601                	li	a2,0
{
ffffffffc02024ec:	e426                	sd	s1,8(sp)
ffffffffc02024ee:	ec06                	sd	ra,24(sp)
ffffffffc02024f0:	e822                	sd	s0,16(sp)
ffffffffc02024f2:	84ae                	mv	s1,a1
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc02024f4:	887ff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
    if (ptep == NULL || !(*ptep & PTE_V))
ffffffffc02024f8:	c509                	beqz	a0,ffffffffc0202502 <page_remove+0x1a>
ffffffffc02024fa:	611c                	ld	a5,0(a0)
ffffffffc02024fc:	0017f713          	andi	a4,a5,1
ffffffffc0202500:	e711                	bnez	a4,ffffffffc020250c <page_remove+0x24>
}
ffffffffc0202502:	60e2                	ld	ra,24(sp)
ffffffffc0202504:	6442                	ld	s0,16(sp)
ffffffffc0202506:	64a2                	ld	s1,8(sp)
ffffffffc0202508:	6105                	addi	sp,sp,32
ffffffffc020250a:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc020250c:	078a                	slli	a5,a5,0x2
ffffffffc020250e:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202510:	000c7717          	auipc	a4,0xc7
ffffffffc0202514:	87873703          	ld	a4,-1928(a4) # ffffffffc02c8d88 <npage>
ffffffffc0202518:	06e7f463          	bgeu	a5,a4,ffffffffc0202580 <page_remove+0x98>
    return &pages[PPN(pa) - nbase];
ffffffffc020251c:	fff80737          	lui	a4,0xfff80
ffffffffc0202520:	97ba                	add	a5,a5,a4
ffffffffc0202522:	000c7417          	auipc	s0,0xc7
ffffffffc0202526:	86e43403          	ld	s0,-1938(s0) # ffffffffc02c8d90 <pages>
ffffffffc020252a:	079a                	slli	a5,a5,0x6
ffffffffc020252c:	943e                	add	s0,s0,a5
    *ptep = 0;
ffffffffc020252e:	00053023          	sd	zero,0(a0)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0202532:	12048073          	sfence.vma	s1
    page->ref -= 1;
ffffffffc0202536:	401c                	lw	a5,0(s0)
ffffffffc0202538:	fff7871b          	addiw	a4,a5,-1
ffffffffc020253c:	c018                	sw	a4,0(s0)
    if (page_ref_dec(page) == 0)
ffffffffc020253e:	f371                	bnez	a4,ffffffffc0202502 <page_remove+0x1a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202540:	100027f3          	csrr	a5,sstatus
ffffffffc0202544:	8b89                	andi	a5,a5,2
ffffffffc0202546:	ef89                	bnez	a5,ffffffffc0202560 <page_remove+0x78>
        pmm_manager->free_pages(base, n);
ffffffffc0202548:	000c7797          	auipc	a5,0xc7
ffffffffc020254c:	8507b783          	ld	a5,-1968(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc0202550:	8522                	mv	a0,s0
}
ffffffffc0202552:	6442                	ld	s0,16(sp)
ffffffffc0202554:	60e2                	ld	ra,24(sp)
ffffffffc0202556:	64a2                	ld	s1,8(sp)
        pmm_manager->free_pages(base, n);
ffffffffc0202558:	739c                	ld	a5,32(a5)
ffffffffc020255a:	4585                	li	a1,1
}
ffffffffc020255c:	6105                	addi	sp,sp,32
        pmm_manager->free_pages(base, n);
ffffffffc020255e:	8782                	jr	a5
        intr_disable();
ffffffffc0202560:	c12fe0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202564:	000c7797          	auipc	a5,0xc7
ffffffffc0202568:	8347b783          	ld	a5,-1996(a5) # ffffffffc02c8d98 <pmm_manager>
ffffffffc020256c:	739c                	ld	a5,32(a5)
ffffffffc020256e:	8522                	mv	a0,s0
ffffffffc0202570:	4585                	li	a1,1
ffffffffc0202572:	9782                	jalr	a5
}
ffffffffc0202574:	6442                	ld	s0,16(sp)
ffffffffc0202576:	60e2                	ld	ra,24(sp)
ffffffffc0202578:	64a2                	ld	s1,8(sp)
ffffffffc020257a:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc020257c:	bf0fe06f          	j	ffffffffc020096c <intr_enable>
ffffffffc0202580:	f0aff0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>

ffffffffc0202584 <pmm_init>:
    pmm_manager = &default_pmm_manager;
ffffffffc0202584:	00006797          	auipc	a5,0x6
ffffffffc0202588:	90c78793          	addi	a5,a5,-1780 # ffffffffc0207e90 <default_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc020258c:	638c                	ld	a1,0(a5)
{
ffffffffc020258e:	7159                	addi	sp,sp,-112
ffffffffc0202590:	f85a                	sd	s6,48(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0202592:	00006517          	auipc	a0,0x6
ffffffffc0202596:	a8e50513          	addi	a0,a0,-1394 # ffffffffc0208020 <default_pmm_manager+0x190>
    pmm_manager = &default_pmm_manager;
ffffffffc020259a:	000c6b17          	auipc	s6,0xc6
ffffffffc020259e:	7feb0b13          	addi	s6,s6,2046 # ffffffffc02c8d98 <pmm_manager>
{
ffffffffc02025a2:	f486                	sd	ra,104(sp)
ffffffffc02025a4:	eca6                	sd	s1,88(sp)
    pmm_manager = &default_pmm_manager;
ffffffffc02025a6:	00fb3023          	sd	a5,0(s6)
{
ffffffffc02025aa:	f0a2                	sd	s0,96(sp)
ffffffffc02025ac:	e8ca                	sd	s2,80(sp)
ffffffffc02025ae:	e4ce                	sd	s3,72(sp)
ffffffffc02025b0:	e0d2                	sd	s4,64(sp)
ffffffffc02025b2:	fc56                	sd	s5,56(sp)
ffffffffc02025b4:	f45e                	sd	s7,40(sp)
ffffffffc02025b6:	f062                	sd	s8,32(sp)
ffffffffc02025b8:	ec66                	sd	s9,24(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc02025ba:	be3fd0ef          	jal	ra,ffffffffc020019c <cprintf>
    pmm_manager->init();
ffffffffc02025be:	000b3783          	ld	a5,0(s6)
ffffffffc02025c2:	679c                	ld	a5,8(a5)
ffffffffc02025c4:	9782                	jalr	a5
    uint64_t mem_base = get_memory_base();
ffffffffc02025c6:	b92fe0ef          	jal	ra,ffffffffc0200958 <get_memory_base>
ffffffffc02025ca:	84aa                	mv	s1,a0
    uint64_t mem_size = get_memory_size();
ffffffffc02025cc:	b96fe0ef          	jal	ra,ffffffffc0200962 <get_memory_size>
    if (mem_base != DRAM_BASE || mem_size == 0 ||
ffffffffc02025d0:	4785                	li	a5,1
ffffffffc02025d2:	07fe                	slli	a5,a5,0x1f
ffffffffc02025d4:	28f498e3          	bne	s1,a5,ffffffffc0203064 <pmm_init+0xae0>
ffffffffc02025d8:	800007b7          	lui	a5,0x80000
ffffffffc02025dc:	fff50713          	addi	a4,a0,-1
ffffffffc02025e0:	17f9                	addi	a5,a5,-2
ffffffffc02025e2:	862a                	mv	a2,a0
ffffffffc02025e4:	28e7e0e3          	bltu	a5,a4,ffffffffc0203064 <pmm_init+0xae0>
    uint64_t mem_end = mem_base + mem_size;  // exclusive end
ffffffffc02025e8:	00950433          	add	s0,a0,s1
    cprintf("physical memory: base 0x%016lx, size 0x%016lx, "
ffffffffc02025ec:	8722                	mv	a4,s0
ffffffffc02025ee:	86a6                	mv	a3,s1
ffffffffc02025f0:	85a6                	mv	a1,s1
ffffffffc02025f2:	00006517          	auipc	a0,0x6
ffffffffc02025f6:	a7650513          	addi	a0,a0,-1418 # ffffffffc0208068 <default_pmm_manager+0x1d8>
ffffffffc02025fa:	ba3fd0ef          	jal	ra,ffffffffc020019c <cprintf>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc02025fe:	57f5                	li	a5,-3
ffffffffc0202600:	07fa                	slli	a5,a5,0x1e
ffffffffc0202602:	000c6997          	auipc	s3,0xc6
ffffffffc0202606:	79e98993          	addi	s3,s3,1950 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc020260a:	00f9b023          	sd	a5,0(s3)
    uint64_t managed_end = mem_end < map_end ? mem_end : map_end;
ffffffffc020260e:	47c5                	li	a5,17
ffffffffc0202610:	07ee                	slli	a5,a5,0x1b
ffffffffc0202612:	8722                	mv	a4,s0
ffffffffc0202614:	5687e363          	bltu	a5,s0,ffffffffc0202b7a <pmm_init+0x5f6>
    managed_end = ROUNDDOWN(managed_end, PGSIZE);
ffffffffc0202618:	757d                	lui	a0,0xfffff
    if (managed_end <= mem_base) {
ffffffffc020261a:	4785                	li	a5,1
    managed_end = ROUNDDOWN(managed_end, PGSIZE);
ffffffffc020261c:	00a775b3          	and	a1,a4,a0
    if (managed_end <= mem_base) {
ffffffffc0202620:	07fe                	slli	a5,a5,0x1f
ffffffffc0202622:	70f58863          	beq	a1,a5,ffffffffc0202d32 <pmm_init+0x7ae>
    npage = PPN(managed_end);
ffffffffc0202626:	000c7697          	auipc	a3,0xc7
ffffffffc020262a:	7b168693          	addi	a3,a3,1969 # ffffffffc02c9dd7 <end+0xfff>
ffffffffc020262e:	00c5d613          	srli	a2,a1,0xc
ffffffffc0202632:	000c6917          	auipc	s2,0xc6
ffffffffc0202636:	75690913          	addi	s2,s2,1878 # ffffffffc02c8d88 <npage>
ffffffffc020263a:	8ee9                	and	a3,a3,a0
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc020263c:	000c6b97          	auipc	s7,0xc6
ffffffffc0202640:	754b8b93          	addi	s7,s7,1876 # ffffffffc02c8d90 <pages>
    size_t page_count = npage - nbase;
ffffffffc0202644:	fff80737          	lui	a4,0xfff80
    npage = PPN(managed_end);
ffffffffc0202648:	00c93023          	sd	a2,0(s2)
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc020264c:	00dbb023          	sd	a3,0(s7)
    uintptr_t pages_pa = PADDR(pages);
ffffffffc0202650:	c02007b7          	lui	a5,0xc0200
    size_t page_count = npage - nbase;
ffffffffc0202654:	9732                	add	a4,a4,a2
    uintptr_t pages_pa = PADDR(pages);
ffffffffc0202656:	30f6e3e3          	bltu	a3,a5,ffffffffc020315c <pmm_init+0xbd8>
ffffffffc020265a:	478d                	li	a5,3
ffffffffc020265c:	07fa                	slli	a5,a5,0x1e
ffffffffc020265e:	97b6                	add	a5,a5,a3
    if (pages_pa < PADDR(KERNBASE) || pages_pa > managed_end ||
ffffffffc0202660:	6ef5e563          	bltu	a1,a5,ffffffffc0202d4a <pmm_init+0x7c6>
        page_count > (managed_end - pages_pa) / sizeof(struct Page)) {
ffffffffc0202664:	57f5                	li	a5,-3
ffffffffc0202666:	07fa                	slli	a5,a5,0x1e
ffffffffc0202668:	8f95                	sub	a5,a5,a3
ffffffffc020266a:	97ae                	add	a5,a5,a1
ffffffffc020266c:	8399                	srli	a5,a5,0x6
    if (pages_pa < PADDR(KERNBASE) || pages_pa > managed_end ||
ffffffffc020266e:	6ce7ee63          	bltu	a5,a4,ffffffffc0202d4a <pmm_init+0x7c6>
    uintptr_t free_start = ROUNDUP(pages_pa + page_count * sizeof(struct Page),
ffffffffc0202672:	00008817          	auipc	a6,0x8
ffffffffc0202676:	bfe83803          	ld	a6,-1026(a6) # ffffffffc020a270 <error_string+0xc8>
ffffffffc020267a:	9836                	add	a6,a6,a3
ffffffffc020267c:	00671793          	slli	a5,a4,0x6
ffffffffc0202680:	983e                	add	a6,a6,a5
ffffffffc0202682:	00a87833          	and	a6,a6,a0
    for (size_t i = 0; i < page_count; i++) {
ffffffffc0202686:	62070563          	beqz	a4,ffffffffc0202cb0 <pmm_init+0x72c>
ffffffffc020268a:	fe0007b7          	lui	a5,0xfe000
ffffffffc020268e:	061a                	slli	a2,a2,0x6
ffffffffc0202690:	963e                	add	a2,a2,a5
ffffffffc0202692:	4505                	li	a0,1
ffffffffc0202694:	4781                	li	a5,0
ffffffffc0202696:	a019                	j	ffffffffc020269c <pmm_init+0x118>
        struct Page *page = &pages[i];
ffffffffc0202698:	000bb683          	ld	a3,0(s7)
ffffffffc020269c:	96be                	add	a3,a3,a5
        page->flags = 0;
ffffffffc020269e:	0006b423          	sd	zero,8(a3)
ffffffffc02026a2:	00868713          	addi	a4,a3,8
ffffffffc02026a6:	40a7302f          	amoor.d	zero,a0,(a4)
        list_init(&page->page_link);
ffffffffc02026aa:	01868713          	addi	a4,a3,24
    page->ref = val;
ffffffffc02026ae:	0006a023          	sw	zero,0(a3)
        page->property = 0;
ffffffffc02026b2:	0006a823          	sw	zero,16(a3)
    elm->prev = elm->next = elm;
ffffffffc02026b6:	f298                	sd	a4,32(a3)
ffffffffc02026b8:	ee98                	sd	a4,24(a3)
    for (size_t i = 0; i < page_count; i++) {
ffffffffc02026ba:	04078793          	addi	a5,a5,64 # fffffffffe000040 <end+0x3dd37268>
ffffffffc02026be:	fcf61de3          	bne	a2,a5,ffffffffc0202698 <pmm_init+0x114>
    if (free_start < managed_end) {
ffffffffc02026c2:	4eb86e63          	bltu	a6,a1,ffffffffc0202bbe <pmm_init+0x63a>
    return page;
}

static void check_alloc_page(void)
{
    pmm_manager->check();
ffffffffc02026c6:	000b3783          	ld	a5,0(s6)
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc02026ca:	000c6497          	auipc	s1,0xc6
ffffffffc02026ce:	6b648493          	addi	s1,s1,1718 # ffffffffc02c8d80 <boot_pgdir_va>
    pmm_manager->check();
ffffffffc02026d2:	7b9c                	ld	a5,48(a5)
ffffffffc02026d4:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc02026d6:	00006517          	auipc	a0,0x6
ffffffffc02026da:	a4a50513          	addi	a0,a0,-1462 # ffffffffc0208120 <default_pmm_manager+0x290>
ffffffffc02026de:	abffd0ef          	jal	ra,ffffffffc020019c <cprintf>
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc02026e2:	0000b697          	auipc	a3,0xb
ffffffffc02026e6:	91e68693          	addi	a3,a3,-1762 # ffffffffc020d000 <boot_page_table_sv39>
ffffffffc02026ea:	e094                	sd	a3,0(s1)
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc02026ec:	c02007b7          	lui	a5,0xc0200
ffffffffc02026f0:	68f6e963          	bltu	a3,a5,ffffffffc0202d82 <pmm_init+0x7fe>
ffffffffc02026f4:	0009b783          	ld	a5,0(s3)
ffffffffc02026f8:	8e9d                	sub	a3,a3,a5
ffffffffc02026fa:	000c6797          	auipc	a5,0xc6
ffffffffc02026fe:	66d7bf23          	sd	a3,1662(a5) # ffffffffc02c8d78 <boot_pgdir_pa>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202702:	100027f3          	csrr	a5,sstatus
ffffffffc0202706:	8b89                	andi	a5,a5,2
ffffffffc0202708:	4a079163          	bnez	a5,ffffffffc0202baa <pmm_init+0x626>
        ret = pmm_manager->nr_free_pages();
ffffffffc020270c:	000b3783          	ld	a5,0(s6)
ffffffffc0202710:	779c                	ld	a5,40(a5)
ffffffffc0202712:	9782                	jalr	a5
ffffffffc0202714:	842a                	mv	s0,a0
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();

    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0202716:	00093703          	ld	a4,0(s2)
ffffffffc020271a:	c80007b7          	lui	a5,0xc8000
ffffffffc020271e:	83b1                	srli	a5,a5,0xc
ffffffffc0202720:	18e7eee3          	bltu	a5,a4,ffffffffc02030bc <pmm_init+0xb38>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0202724:	6088                	ld	a0,0(s1)
ffffffffc0202726:	14050be3          	beqz	a0,ffffffffc020307c <pmm_init+0xaf8>
ffffffffc020272a:	03451793          	slli	a5,a0,0x34
ffffffffc020272e:	140797e3          	bnez	a5,ffffffffc020307c <pmm_init+0xaf8>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0202732:	4601                	li	a2,0
ffffffffc0202734:	4581                	li	a1,0
ffffffffc0202736:	86dff0ef          	jal	ra,ffffffffc0201fa2 <get_page>
ffffffffc020273a:	26051fe3          	bnez	a0,ffffffffc02031b8 <pmm_init+0xc34>
ffffffffc020273e:	100027f3          	csrr	a5,sstatus
ffffffffc0202742:	8b89                	andi	a5,a5,2
ffffffffc0202744:	44079863          	bnez	a5,ffffffffc0202b94 <pmm_init+0x610>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202748:	000b3783          	ld	a5,0(s6)
ffffffffc020274c:	4505                	li	a0,1
ffffffffc020274e:	6f9c                	ld	a5,24(a5)
ffffffffc0202750:	9782                	jalr	a5
ffffffffc0202752:	8a2a                	mv	s4,a0

    struct Page *p1, *p2;
    p1 = alloc_page();
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0202754:	6088                	ld	a0,0(s1)
ffffffffc0202756:	4681                	li	a3,0
ffffffffc0202758:	4601                	li	a2,0
ffffffffc020275a:	85d2                	mv	a1,s4
ffffffffc020275c:	c59ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0202760:	12051ee3          	bnez	a0,ffffffffc020309c <pmm_init+0xb18>

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0202764:	6088                	ld	a0,0(s1)
ffffffffc0202766:	4601                	li	a2,0
ffffffffc0202768:	4581                	li	a1,0
ffffffffc020276a:	e10ff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc020276e:	220505e3          	beqz	a0,ffffffffc0203198 <pmm_init+0xc14>
    assert(pte2page(*ptep) == p1);
ffffffffc0202772:	611c                	ld	a5,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202774:	0017f713          	andi	a4,a5,1
ffffffffc0202778:	20070ee3          	beqz	a4,ffffffffc0203194 <pmm_init+0xc10>
    if (PPN(pa) >= npage)
ffffffffc020277c:	00093703          	ld	a4,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202780:	078a                	slli	a5,a5,0x2
ffffffffc0202782:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202784:	52e7f863          	bgeu	a5,a4,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc0202788:	000bb683          	ld	a3,0(s7)
ffffffffc020278c:	fff80637          	lui	a2,0xfff80
ffffffffc0202790:	97b2                	add	a5,a5,a2
ffffffffc0202792:	079a                	slli	a5,a5,0x6
ffffffffc0202794:	97b6                	add	a5,a5,a3
ffffffffc0202796:	1cfa1fe3          	bne	s4,a5,ffffffffc0203174 <pmm_init+0xbf0>
    assert(page_ref(p1) == 1);
ffffffffc020279a:	000a2683          	lw	a3,0(s4) # ffffffffc0000000 <_binary_obj___user_matrix_out_size+0xffffffffbfff38e0>
ffffffffc020279e:	4785                	li	a5,1
ffffffffc02027a0:	72f69963          	bne	a3,a5,ffffffffc0202ed2 <pmm_init+0x94e>

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc02027a4:	6088                	ld	a0,0(s1)
ffffffffc02027a6:	77fd                	lui	a5,0xfffff
ffffffffc02027a8:	6114                	ld	a3,0(a0)
ffffffffc02027aa:	068a                	slli	a3,a3,0x2
ffffffffc02027ac:	8efd                	and	a3,a3,a5
ffffffffc02027ae:	00c6d613          	srli	a2,a3,0xc
ffffffffc02027b2:	06e67de3          	bgeu	a2,a4,ffffffffc020302c <pmm_init+0xaa8>
ffffffffc02027b6:	0009bc03          	ld	s8,0(s3)
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc02027ba:	96e2                	add	a3,a3,s8
ffffffffc02027bc:	0006ba83          	ld	s5,0(a3)
ffffffffc02027c0:	0a8a                	slli	s5,s5,0x2
ffffffffc02027c2:	00fafab3          	and	s5,s5,a5
ffffffffc02027c6:	00cad793          	srli	a5,s5,0xc
ffffffffc02027ca:	04e7f4e3          	bgeu	a5,a4,ffffffffc0203012 <pmm_init+0xa8e>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc02027ce:	4601                	li	a2,0
ffffffffc02027d0:	6585                	lui	a1,0x1
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc02027d2:	9ae2                	add	s5,s5,s8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc02027d4:	da6ff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc02027d8:	0aa1                	addi	s5,s5,8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc02027da:	01551ce3          	bne	a0,s5,ffffffffc0202ff2 <pmm_init+0xa6e>
ffffffffc02027de:	100027f3          	csrr	a5,sstatus
ffffffffc02027e2:	8b89                	andi	a5,a5,2
ffffffffc02027e4:	38079d63          	bnez	a5,ffffffffc0202b7e <pmm_init+0x5fa>
        page = pmm_manager->alloc_pages(n);
ffffffffc02027e8:	000b3783          	ld	a5,0(s6)
ffffffffc02027ec:	4505                	li	a0,1
ffffffffc02027ee:	6f9c                	ld	a5,24(a5)
ffffffffc02027f0:	9782                	jalr	a5
ffffffffc02027f2:	8c2a                	mv	s8,a0

    p2 = alloc_page();
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc02027f4:	6088                	ld	a0,0(s1)
ffffffffc02027f6:	46d1                	li	a3,20
ffffffffc02027f8:	6605                	lui	a2,0x1
ffffffffc02027fa:	85e2                	mv	a1,s8
ffffffffc02027fc:	bb9ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0202800:	78051963          	bnez	a0,ffffffffc0202f92 <pmm_init+0xa0e>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202804:	6088                	ld	a0,0(s1)
ffffffffc0202806:	4601                	li	a2,0
ffffffffc0202808:	6585                	lui	a1,0x1
ffffffffc020280a:	d70ff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc020280e:	7c050263          	beqz	a0,ffffffffc0202fd2 <pmm_init+0xa4e>
    assert(*ptep & PTE_U);
ffffffffc0202812:	611c                	ld	a5,0(a0)
ffffffffc0202814:	0107f713          	andi	a4,a5,16
ffffffffc0202818:	78070d63          	beqz	a4,ffffffffc0202fb2 <pmm_init+0xa2e>
    assert(*ptep & PTE_W);
ffffffffc020281c:	8b91                	andi	a5,a5,4
ffffffffc020281e:	4e078a63          	beqz	a5,ffffffffc0202d12 <pmm_init+0x78e>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0202822:	6088                	ld	a0,0(s1)
ffffffffc0202824:	611c                	ld	a5,0(a0)
ffffffffc0202826:	8bc1                	andi	a5,a5,16
ffffffffc0202828:	70078563          	beqz	a5,ffffffffc0202f32 <pmm_init+0x9ae>
    assert(page_ref(p2) == 1);
ffffffffc020282c:	000c2703          	lw	a4,0(s8)
ffffffffc0202830:	4785                	li	a5,1
ffffffffc0202832:	6ef71063          	bne	a4,a5,ffffffffc0202f12 <pmm_init+0x98e>

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0202836:	4681                	li	a3,0
ffffffffc0202838:	6605                	lui	a2,0x1
ffffffffc020283a:	85d2                	mv	a1,s4
ffffffffc020283c:	b79ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0202840:	72051963          	bnez	a0,ffffffffc0202f72 <pmm_init+0x9ee>
    assert(page_ref(p1) == 2);
ffffffffc0202844:	000a2703          	lw	a4,0(s4)
ffffffffc0202848:	4789                	li	a5,2
ffffffffc020284a:	70f71463          	bne	a4,a5,ffffffffc0202f52 <pmm_init+0x9ce>
    assert(page_ref(p2) == 0);
ffffffffc020284e:	000c2783          	lw	a5,0(s8)
ffffffffc0202852:	1a0793e3          	bnez	a5,ffffffffc02031f8 <pmm_init+0xc74>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202856:	6088                	ld	a0,0(s1)
ffffffffc0202858:	4601                	li	a2,0
ffffffffc020285a:	6585                	lui	a1,0x1
ffffffffc020285c:	d1eff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc0202860:	16050ce3          	beqz	a0,ffffffffc02031d8 <pmm_init+0xc54>
    assert(pte2page(*ptep) == p1);
ffffffffc0202864:	6118                	ld	a4,0(a0)
    if (!(pte & PTE_V))
ffffffffc0202866:	00177793          	andi	a5,a4,1
ffffffffc020286a:	120785e3          	beqz	a5,ffffffffc0203194 <pmm_init+0xc10>
    if (PPN(pa) >= npage)
ffffffffc020286e:	00093683          	ld	a3,0(s2)
    return pa2page(PTE_ADDR(pte));
ffffffffc0202872:	00271793          	slli	a5,a4,0x2
ffffffffc0202876:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202878:	42d7fe63          	bgeu	a5,a3,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc020287c:	000bb683          	ld	a3,0(s7)
ffffffffc0202880:	fff80ab7          	lui	s5,0xfff80
ffffffffc0202884:	97d6                	add	a5,a5,s5
ffffffffc0202886:	079a                	slli	a5,a5,0x6
ffffffffc0202888:	97b6                	add	a5,a5,a3
ffffffffc020288a:	66fa1463          	bne	s4,a5,ffffffffc0202ef2 <pmm_init+0x96e>
    assert((*ptep & PTE_U) == 0);
ffffffffc020288e:	8b41                	andi	a4,a4,16
ffffffffc0202890:	7a071a63          	bnez	a4,ffffffffc0203044 <pmm_init+0xac0>

    page_remove(boot_pgdir_va, 0x0);
ffffffffc0202894:	6088                	ld	a0,0(s1)
ffffffffc0202896:	4581                	li	a1,0
ffffffffc0202898:	c51ff0ef          	jal	ra,ffffffffc02024e8 <page_remove>
    assert(page_ref(p1) == 1);
ffffffffc020289c:	000a2c83          	lw	s9,0(s4)
ffffffffc02028a0:	4785                	li	a5,1
ffffffffc02028a2:	58fc9c63          	bne	s9,a5,ffffffffc0202e3a <pmm_init+0x8b6>
    assert(page_ref(p2) == 0);
ffffffffc02028a6:	000c2783          	lw	a5,0(s8)
ffffffffc02028aa:	56079863          	bnez	a5,ffffffffc0202e1a <pmm_init+0x896>

    page_remove(boot_pgdir_va, PGSIZE);
ffffffffc02028ae:	6088                	ld	a0,0(s1)
ffffffffc02028b0:	6585                	lui	a1,0x1
ffffffffc02028b2:	c37ff0ef          	jal	ra,ffffffffc02024e8 <page_remove>
    assert(page_ref(p1) == 0);
ffffffffc02028b6:	000a2783          	lw	a5,0(s4)
ffffffffc02028ba:	54079063          	bnez	a5,ffffffffc0202dfa <pmm_init+0x876>
    assert(page_ref(p2) == 0);
ffffffffc02028be:	000c2783          	lw	a5,0(s8)
ffffffffc02028c2:	50079c63          	bnez	a5,ffffffffc0202dda <pmm_init+0x856>

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc02028c6:	0004ba03          	ld	s4,0(s1)
    if (PPN(pa) >= npage)
ffffffffc02028ca:	00093583          	ld	a1,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc02028ce:	000a3683          	ld	a3,0(s4)
ffffffffc02028d2:	068a                	slli	a3,a3,0x2
ffffffffc02028d4:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc02028d6:	3cb6ff63          	bgeu	a3,a1,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc02028da:	000bb503          	ld	a0,0(s7)
ffffffffc02028de:	96d6                	add	a3,a3,s5
ffffffffc02028e0:	069a                	slli	a3,a3,0x6
    return page->ref;
ffffffffc02028e2:	00d507b3          	add	a5,a0,a3
ffffffffc02028e6:	439c                	lw	a5,0(a5)
ffffffffc02028e8:	4d979963          	bne	a5,s9,ffffffffc0202dba <pmm_init+0x836>
    return page - pages + nbase;
ffffffffc02028ec:	8699                	srai	a3,a3,0x6
ffffffffc02028ee:	00080637          	lui	a2,0x80
ffffffffc02028f2:	96b2                	add	a3,a3,a2
    return KADDR(page2pa(page));
ffffffffc02028f4:	00c69713          	slli	a4,a3,0xc
ffffffffc02028f8:	8331                	srli	a4,a4,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc02028fa:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02028fc:	56b77f63          	bgeu	a4,a1,ffffffffc0202e7a <pmm_init+0x8f6>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
ffffffffc0202900:	0009b703          	ld	a4,0(s3)
ffffffffc0202904:	96ba                	add	a3,a3,a4
    return pa2page(PDE_ADDR(pde));
ffffffffc0202906:	629c                	ld	a5,0(a3)
ffffffffc0202908:	078a                	slli	a5,a5,0x2
ffffffffc020290a:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020290c:	3ab7f463          	bgeu	a5,a1,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc0202910:	8f91                	sub	a5,a5,a2
ffffffffc0202912:	079a                	slli	a5,a5,0x6
ffffffffc0202914:	953e                	add	a0,a0,a5
ffffffffc0202916:	100027f3          	csrr	a5,sstatus
ffffffffc020291a:	8b89                	andi	a5,a5,2
ffffffffc020291c:	30079663          	bnez	a5,ffffffffc0202c28 <pmm_init+0x6a4>
        pmm_manager->free_pages(base, n);
ffffffffc0202920:	000b3783          	ld	a5,0(s6)
ffffffffc0202924:	4585                	li	a1,1
ffffffffc0202926:	739c                	ld	a5,32(a5)
ffffffffc0202928:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc020292a:	000a3783          	ld	a5,0(s4)
    if (PPN(pa) >= npage)
ffffffffc020292e:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202932:	078a                	slli	a5,a5,0x2
ffffffffc0202934:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202936:	36e7ff63          	bgeu	a5,a4,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc020293a:	000bb503          	ld	a0,0(s7)
ffffffffc020293e:	fff80737          	lui	a4,0xfff80
ffffffffc0202942:	97ba                	add	a5,a5,a4
ffffffffc0202944:	079a                	slli	a5,a5,0x6
ffffffffc0202946:	953e                	add	a0,a0,a5
ffffffffc0202948:	100027f3          	csrr	a5,sstatus
ffffffffc020294c:	8b89                	andi	a5,a5,2
ffffffffc020294e:	2c079163          	bnez	a5,ffffffffc0202c10 <pmm_init+0x68c>
ffffffffc0202952:	000b3783          	ld	a5,0(s6)
ffffffffc0202956:	4585                	li	a1,1
ffffffffc0202958:	739c                	ld	a5,32(a5)
ffffffffc020295a:	9782                	jalr	a5
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc020295c:	609c                	ld	a5,0(s1)
ffffffffc020295e:	0007b023          	sd	zero,0(a5) # fffffffffffff000 <end+0x3fd36228>
    asm volatile("sfence.vma");
ffffffffc0202962:	12000073          	sfence.vma
ffffffffc0202966:	100027f3          	csrr	a5,sstatus
ffffffffc020296a:	8b89                	andi	a5,a5,2
ffffffffc020296c:	28079863          	bnez	a5,ffffffffc0202bfc <pmm_init+0x678>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202970:	000b3783          	ld	a5,0(s6)
ffffffffc0202974:	779c                	ld	a5,40(a5)
ffffffffc0202976:	9782                	jalr	a5
ffffffffc0202978:	8a2a                	mv	s4,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc020297a:	43441063          	bne	s0,s4,ffffffffc0202d9a <pmm_init+0x816>

    cprintf("check_pgdir() succeeded!\n");
ffffffffc020297e:	00006517          	auipc	a0,0x6
ffffffffc0202982:	aca50513          	addi	a0,a0,-1334 # ffffffffc0208448 <default_pmm_manager+0x5b8>
ffffffffc0202986:	817fd0ef          	jal	ra,ffffffffc020019c <cprintf>
ffffffffc020298a:	100027f3          	csrr	a5,sstatus
ffffffffc020298e:	8b89                	andi	a5,a5,2
ffffffffc0202990:	24079c63          	bnez	a5,ffffffffc0202be8 <pmm_init+0x664>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202994:	000b3783          	ld	a5,0(s6)
ffffffffc0202998:	779c                	ld	a5,40(a5)
ffffffffc020299a:	9782                	jalr	a5
ffffffffc020299c:	8c2a                	mv	s8,a0
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc020299e:	00093703          	ld	a4,0(s2)
ffffffffc02029a2:	c0200437          	lui	s0,0xc0200
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
ffffffffc02029a6:	7afd                	lui	s5,0xfffff
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc02029a8:	00c71793          	slli	a5,a4,0xc
ffffffffc02029ac:	6a05                	lui	s4,0x1
ffffffffc02029ae:	02f47c63          	bgeu	s0,a5,ffffffffc02029e6 <pmm_init+0x462>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc02029b2:	00c45793          	srli	a5,s0,0xc
ffffffffc02029b6:	6088                	ld	a0,0(s1)
ffffffffc02029b8:	30e7f063          	bgeu	a5,a4,ffffffffc0202cb8 <pmm_init+0x734>
ffffffffc02029bc:	0009b583          	ld	a1,0(s3)
ffffffffc02029c0:	4601                	li	a2,0
ffffffffc02029c2:	95a2                	add	a1,a1,s0
ffffffffc02029c4:	bb6ff0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc02029c8:	32050563          	beqz	a0,ffffffffc0202cf2 <pmm_init+0x76e>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc02029cc:	611c                	ld	a5,0(a0)
ffffffffc02029ce:	078a                	slli	a5,a5,0x2
ffffffffc02029d0:	0157f7b3          	and	a5,a5,s5
ffffffffc02029d4:	2e879f63          	bne	a5,s0,ffffffffc0202cd2 <pmm_init+0x74e>
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc02029d8:	00093703          	ld	a4,0(s2)
ffffffffc02029dc:	9452                	add	s0,s0,s4
ffffffffc02029de:	00c71793          	slli	a5,a4,0xc
ffffffffc02029e2:	fcf468e3          	bltu	s0,a5,ffffffffc02029b2 <pmm_init+0x42e>
    }

    assert(boot_pgdir_va[0] == 0);
ffffffffc02029e6:	609c                	ld	a5,0(s1)
ffffffffc02029e8:	639c                	ld	a5,0(a5)
ffffffffc02029ea:	46079863          	bnez	a5,ffffffffc0202e5a <pmm_init+0x8d6>
ffffffffc02029ee:	100027f3          	csrr	a5,sstatus
ffffffffc02029f2:	8b89                	andi	a5,a5,2
ffffffffc02029f4:	24079663          	bnez	a5,ffffffffc0202c40 <pmm_init+0x6bc>
        page = pmm_manager->alloc_pages(n);
ffffffffc02029f8:	000b3783          	ld	a5,0(s6)
ffffffffc02029fc:	4505                	li	a0,1
ffffffffc02029fe:	6f9c                	ld	a5,24(a5)
ffffffffc0202a00:	9782                	jalr	a5
ffffffffc0202a02:	8a2a                	mv	s4,a0

    struct Page *p;
    p = alloc_page();
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0202a04:	6088                	ld	a0,0(s1)
ffffffffc0202a06:	4699                	li	a3,6
ffffffffc0202a08:	10000613          	li	a2,256
ffffffffc0202a0c:	85d2                	mv	a1,s4
ffffffffc0202a0e:	9a7ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0202a12:	48051063          	bnez	a0,ffffffffc0202e92 <pmm_init+0x90e>
    assert(page_ref(p) == 1);
ffffffffc0202a16:	000a2703          	lw	a4,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x8f50>
ffffffffc0202a1a:	4785                	li	a5,1
ffffffffc0202a1c:	34f71363          	bne	a4,a5,ffffffffc0202d62 <pmm_init+0x7de>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0202a20:	6088                	ld	a0,0(s1)
ffffffffc0202a22:	6405                	lui	s0,0x1
ffffffffc0202a24:	4699                	li	a3,6
ffffffffc0202a26:	10040613          	addi	a2,s0,256 # 1100 <_binary_obj___user_faultread_out_size-0x8e50>
ffffffffc0202a2a:	85d2                	mv	a1,s4
ffffffffc0202a2c:	989ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0202a30:	48051163          	bnez	a0,ffffffffc0202eb2 <pmm_init+0x92e>
    assert(page_ref(p) == 2);
ffffffffc0202a34:	000a2703          	lw	a4,0(s4)
ffffffffc0202a38:	4789                	li	a5,2
ffffffffc0202a3a:	6cf71163          	bne	a4,a5,ffffffffc02030fc <pmm_init+0xb78>

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
ffffffffc0202a3e:	00006597          	auipc	a1,0x6
ffffffffc0202a42:	b5258593          	addi	a1,a1,-1198 # ffffffffc0208590 <default_pmm_manager+0x700>
ffffffffc0202a46:	10000513          	li	a0,256
ffffffffc0202a4a:	5e8040ef          	jal	ra,ffffffffc0207032 <strcpy>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0202a4e:	10040593          	addi	a1,s0,256
ffffffffc0202a52:	10000513          	li	a0,256
ffffffffc0202a56:	5ee040ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc0202a5a:	68051163          	bnez	a0,ffffffffc02030dc <pmm_init+0xb58>
    return page - pages + nbase;
ffffffffc0202a5e:	000bb683          	ld	a3,0(s7)
ffffffffc0202a62:	00080737          	lui	a4,0x80
    return KADDR(page2pa(page));
ffffffffc0202a66:	547d                	li	s0,-1
    return page - pages + nbase;
ffffffffc0202a68:	40da06b3          	sub	a3,s4,a3
ffffffffc0202a6c:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0202a6e:	00093783          	ld	a5,0(s2)
    return page - pages + nbase;
ffffffffc0202a72:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0202a74:	8031                	srli	s0,s0,0xc
ffffffffc0202a76:	0086f733          	and	a4,a3,s0
    return page2ppn(page) << PGSHIFT;
ffffffffc0202a7a:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202a7c:	3ef77f63          	bgeu	a4,a5,ffffffffc0202e7a <pmm_init+0x8f6>

    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202a80:	0009b783          	ld	a5,0(s3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202a84:	10000513          	li	a0,256
    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0202a88:	96be                	add	a3,a3,a5
ffffffffc0202a8a:	10068023          	sb	zero,256(a3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0202a8e:	56e040ef          	jal	ra,ffffffffc0206ffc <strlen>
ffffffffc0202a92:	68051563          	bnez	a0,ffffffffc020311c <pmm_init+0xb98>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
ffffffffc0202a96:	0004ba83          	ld	s5,0(s1)
    if (PPN(pa) >= npage)
ffffffffc0202a9a:	00093783          	ld	a5,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202a9e:	000ab683          	ld	a3,0(s5) # fffffffffffff000 <end+0x3fd36228>
ffffffffc0202aa2:	068a                	slli	a3,a3,0x2
ffffffffc0202aa4:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0202aa6:	20f6f763          	bgeu	a3,a5,ffffffffc0202cb4 <pmm_init+0x730>
    return KADDR(page2pa(page));
ffffffffc0202aaa:	8c75                	and	s0,s0,a3
    return page2ppn(page) << PGSHIFT;
ffffffffc0202aac:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0202aae:	3cf47663          	bgeu	s0,a5,ffffffffc0202e7a <pmm_init+0x8f6>
ffffffffc0202ab2:	0009b403          	ld	s0,0(s3)
ffffffffc0202ab6:	9436                	add	s0,s0,a3
ffffffffc0202ab8:	100027f3          	csrr	a5,sstatus
ffffffffc0202abc:	8b89                	andi	a5,a5,2
ffffffffc0202abe:	18079c63          	bnez	a5,ffffffffc0202c56 <pmm_init+0x6d2>
        pmm_manager->free_pages(base, n);
ffffffffc0202ac2:	000b3783          	ld	a5,0(s6)
ffffffffc0202ac6:	4585                	li	a1,1
ffffffffc0202ac8:	8552                	mv	a0,s4
ffffffffc0202aca:	739c                	ld	a5,32(a5)
ffffffffc0202acc:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202ace:	601c                	ld	a5,0(s0)
    if (PPN(pa) >= npage)
ffffffffc0202ad0:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202ad4:	078a                	slli	a5,a5,0x2
ffffffffc0202ad6:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202ad8:	1ce7fe63          	bgeu	a5,a4,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc0202adc:	000bb503          	ld	a0,0(s7)
ffffffffc0202ae0:	fff80737          	lui	a4,0xfff80
ffffffffc0202ae4:	97ba                	add	a5,a5,a4
ffffffffc0202ae6:	079a                	slli	a5,a5,0x6
ffffffffc0202ae8:	953e                	add	a0,a0,a5
ffffffffc0202aea:	100027f3          	csrr	a5,sstatus
ffffffffc0202aee:	8b89                	andi	a5,a5,2
ffffffffc0202af0:	1a079463          	bnez	a5,ffffffffc0202c98 <pmm_init+0x714>
ffffffffc0202af4:	000b3783          	ld	a5,0(s6)
ffffffffc0202af8:	4585                	li	a1,1
ffffffffc0202afa:	739c                	ld	a5,32(a5)
ffffffffc0202afc:	9782                	jalr	a5
    return pa2page(PDE_ADDR(pde));
ffffffffc0202afe:	000ab783          	ld	a5,0(s5)
    if (PPN(pa) >= npage)
ffffffffc0202b02:	00093703          	ld	a4,0(s2)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202b06:	078a                	slli	a5,a5,0x2
ffffffffc0202b08:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0202b0a:	1ae7f563          	bgeu	a5,a4,ffffffffc0202cb4 <pmm_init+0x730>
    return &pages[PPN(pa) - nbase];
ffffffffc0202b0e:	000bb503          	ld	a0,0(s7)
ffffffffc0202b12:	fff80737          	lui	a4,0xfff80
ffffffffc0202b16:	97ba                	add	a5,a5,a4
ffffffffc0202b18:	079a                	slli	a5,a5,0x6
ffffffffc0202b1a:	953e                	add	a0,a0,a5
ffffffffc0202b1c:	100027f3          	csrr	a5,sstatus
ffffffffc0202b20:	8b89                	andi	a5,a5,2
ffffffffc0202b22:	14079f63          	bnez	a5,ffffffffc0202c80 <pmm_init+0x6fc>
ffffffffc0202b26:	000b3783          	ld	a5,0(s6)
ffffffffc0202b2a:	4585                	li	a1,1
ffffffffc0202b2c:	739c                	ld	a5,32(a5)
ffffffffc0202b2e:	9782                	jalr	a5
    free_page(p);
    free_page(pde2page(pd0[0]));
    free_page(pde2page(pd1[0]));
    boot_pgdir_va[0] = 0;
ffffffffc0202b30:	609c                	ld	a5,0(s1)
ffffffffc0202b32:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma");
ffffffffc0202b36:	12000073          	sfence.vma
ffffffffc0202b3a:	100027f3          	csrr	a5,sstatus
ffffffffc0202b3e:	8b89                	andi	a5,a5,2
ffffffffc0202b40:	12079663          	bnez	a5,ffffffffc0202c6c <pmm_init+0x6e8>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202b44:	000b3783          	ld	a5,0(s6)
ffffffffc0202b48:	779c                	ld	a5,40(a5)
ffffffffc0202b4a:	9782                	jalr	a5
ffffffffc0202b4c:	842a                	mv	s0,a0
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0202b4e:	5e8c1763          	bne	s8,s0,ffffffffc020313c <pmm_init+0xbb8>

    cprintf("check_boot_pgdir() succeeded!\n");
ffffffffc0202b52:	00006517          	auipc	a0,0x6
ffffffffc0202b56:	ab650513          	addi	a0,a0,-1354 # ffffffffc0208608 <default_pmm_manager+0x778>
ffffffffc0202b5a:	e42fd0ef          	jal	ra,ffffffffc020019c <cprintf>
}
ffffffffc0202b5e:	7406                	ld	s0,96(sp)
ffffffffc0202b60:	70a6                	ld	ra,104(sp)
ffffffffc0202b62:	64e6                	ld	s1,88(sp)
ffffffffc0202b64:	6946                	ld	s2,80(sp)
ffffffffc0202b66:	69a6                	ld	s3,72(sp)
ffffffffc0202b68:	6a06                	ld	s4,64(sp)
ffffffffc0202b6a:	7ae2                	ld	s5,56(sp)
ffffffffc0202b6c:	7b42                	ld	s6,48(sp)
ffffffffc0202b6e:	7ba2                	ld	s7,40(sp)
ffffffffc0202b70:	7c02                	ld	s8,32(sp)
ffffffffc0202b72:	6ce2                	ld	s9,24(sp)
ffffffffc0202b74:	6165                	addi	sp,sp,112
    kmalloc_init();
ffffffffc0202b76:	f4ffe06f          	j	ffffffffc0201ac4 <kmalloc_init>
    uint64_t managed_end = mem_end < map_end ? mem_end : map_end;
ffffffffc0202b7a:	873e                	mv	a4,a5
ffffffffc0202b7c:	bc71                	j	ffffffffc0202618 <pmm_init+0x94>
        intr_disable();
ffffffffc0202b7e:	df5fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202b82:	000b3783          	ld	a5,0(s6)
ffffffffc0202b86:	4505                	li	a0,1
ffffffffc0202b88:	6f9c                	ld	a5,24(a5)
ffffffffc0202b8a:	9782                	jalr	a5
ffffffffc0202b8c:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202b8e:	ddffd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202b92:	b18d                	j	ffffffffc02027f4 <pmm_init+0x270>
        intr_disable();
ffffffffc0202b94:	ddffd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202b98:	000b3783          	ld	a5,0(s6)
ffffffffc0202b9c:	4505                	li	a0,1
ffffffffc0202b9e:	6f9c                	ld	a5,24(a5)
ffffffffc0202ba0:	9782                	jalr	a5
ffffffffc0202ba2:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202ba4:	dc9fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202ba8:	b675                	j	ffffffffc0202754 <pmm_init+0x1d0>
        intr_disable();
ffffffffc0202baa:	dc9fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202bae:	000b3783          	ld	a5,0(s6)
ffffffffc0202bb2:	779c                	ld	a5,40(a5)
ffffffffc0202bb4:	9782                	jalr	a5
ffffffffc0202bb6:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202bb8:	db5fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202bbc:	bea9                	j	ffffffffc0202716 <pmm_init+0x192>
    if (PPN(pa) >= npage)
ffffffffc0202bbe:	00093703          	ld	a4,0(s2)
ffffffffc0202bc2:	00c85793          	srli	a5,a6,0xc
ffffffffc0202bc6:	0ee7f763          	bgeu	a5,a4,ffffffffc0202cb4 <pmm_init+0x730>
    pmm_manager->init_memmap(base, n);
ffffffffc0202bca:	000b3703          	ld	a4,0(s6)
    return &pages[PPN(pa) - nbase];
ffffffffc0202bce:	000bb503          	ld	a0,0(s7)
ffffffffc0202bd2:	fff806b7          	lui	a3,0xfff80
ffffffffc0202bd6:	97b6                	add	a5,a5,a3
ffffffffc0202bd8:	6b18                	ld	a4,16(a4)
        init_memmap(pa2page(free_start), (managed_end - free_start) / PGSIZE);
ffffffffc0202bda:	410585b3          	sub	a1,a1,a6
ffffffffc0202bde:	079a                	slli	a5,a5,0x6
    pmm_manager->init_memmap(base, n);
ffffffffc0202be0:	81b1                	srli	a1,a1,0xc
ffffffffc0202be2:	953e                	add	a0,a0,a5
ffffffffc0202be4:	9702                	jalr	a4
}
ffffffffc0202be6:	b4c5                	j	ffffffffc02026c6 <pmm_init+0x142>
        intr_disable();
ffffffffc0202be8:	d8bfd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202bec:	000b3783          	ld	a5,0(s6)
ffffffffc0202bf0:	779c                	ld	a5,40(a5)
ffffffffc0202bf2:	9782                	jalr	a5
ffffffffc0202bf4:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0202bf6:	d77fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202bfa:	b355                	j	ffffffffc020299e <pmm_init+0x41a>
        intr_disable();
ffffffffc0202bfc:	d77fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202c00:	000b3783          	ld	a5,0(s6)
ffffffffc0202c04:	779c                	ld	a5,40(a5)
ffffffffc0202c06:	9782                	jalr	a5
ffffffffc0202c08:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202c0a:	d63fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c0e:	b3b5                	j	ffffffffc020297a <pmm_init+0x3f6>
ffffffffc0202c10:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202c12:	d61fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202c16:	000b3783          	ld	a5,0(s6)
ffffffffc0202c1a:	6522                	ld	a0,8(sp)
ffffffffc0202c1c:	4585                	li	a1,1
ffffffffc0202c1e:	739c                	ld	a5,32(a5)
ffffffffc0202c20:	9782                	jalr	a5
        intr_enable();
ffffffffc0202c22:	d4bfd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c26:	bb1d                	j	ffffffffc020295c <pmm_init+0x3d8>
ffffffffc0202c28:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202c2a:	d49fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202c2e:	000b3783          	ld	a5,0(s6)
ffffffffc0202c32:	6522                	ld	a0,8(sp)
ffffffffc0202c34:	4585                	li	a1,1
ffffffffc0202c36:	739c                	ld	a5,32(a5)
ffffffffc0202c38:	9782                	jalr	a5
        intr_enable();
ffffffffc0202c3a:	d33fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c3e:	b1f5                	j	ffffffffc020292a <pmm_init+0x3a6>
        intr_disable();
ffffffffc0202c40:	d33fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0202c44:	000b3783          	ld	a5,0(s6)
ffffffffc0202c48:	4505                	li	a0,1
ffffffffc0202c4a:	6f9c                	ld	a5,24(a5)
ffffffffc0202c4c:	9782                	jalr	a5
ffffffffc0202c4e:	8a2a                	mv	s4,a0
        intr_enable();
ffffffffc0202c50:	d1dfd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c54:	bb45                	j	ffffffffc0202a04 <pmm_init+0x480>
        intr_disable();
ffffffffc0202c56:	d1dfd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202c5a:	000b3783          	ld	a5,0(s6)
ffffffffc0202c5e:	4585                	li	a1,1
ffffffffc0202c60:	8552                	mv	a0,s4
ffffffffc0202c62:	739c                	ld	a5,32(a5)
ffffffffc0202c64:	9782                	jalr	a5
        intr_enable();
ffffffffc0202c66:	d07fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c6a:	b595                	j	ffffffffc0202ace <pmm_init+0x54a>
        intr_disable();
ffffffffc0202c6c:	d07fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0202c70:	000b3783          	ld	a5,0(s6)
ffffffffc0202c74:	779c                	ld	a5,40(a5)
ffffffffc0202c76:	9782                	jalr	a5
ffffffffc0202c78:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0202c7a:	cf3fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c7e:	bdc1                	j	ffffffffc0202b4e <pmm_init+0x5ca>
ffffffffc0202c80:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202c82:	cf1fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0202c86:	000b3783          	ld	a5,0(s6)
ffffffffc0202c8a:	6522                	ld	a0,8(sp)
ffffffffc0202c8c:	4585                	li	a1,1
ffffffffc0202c8e:	739c                	ld	a5,32(a5)
ffffffffc0202c90:	9782                	jalr	a5
        intr_enable();
ffffffffc0202c92:	cdbfd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202c96:	bd69                	j	ffffffffc0202b30 <pmm_init+0x5ac>
ffffffffc0202c98:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0202c9a:	cd9fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc0202c9e:	000b3783          	ld	a5,0(s6)
ffffffffc0202ca2:	6522                	ld	a0,8(sp)
ffffffffc0202ca4:	4585                	li	a1,1
ffffffffc0202ca6:	739c                	ld	a5,32(a5)
ffffffffc0202ca8:	9782                	jalr	a5
        intr_enable();
ffffffffc0202caa:	cc3fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0202cae:	bd81                	j	ffffffffc0202afe <pmm_init+0x57a>
    if (free_start < managed_end) {
ffffffffc0202cb0:	a0b87be3          	bgeu	a6,a1,ffffffffc02026c6 <pmm_init+0x142>
ffffffffc0202cb4:	fd7fe0ef          	jal	ra,ffffffffc0201c8a <pa2page.part.0>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202cb8:	86a2                	mv	a3,s0
ffffffffc0202cba:	00005617          	auipc	a2,0x5
ffffffffc0202cbe:	20e60613          	addi	a2,a2,526 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0202cc2:	24800593          	li	a1,584
ffffffffc0202cc6:	00005517          	auipc	a0,0x5
ffffffffc0202cca:	31a50513          	addi	a0,a0,794 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202cce:	f88fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0202cd2:	00005697          	auipc	a3,0x5
ffffffffc0202cd6:	7d668693          	addi	a3,a3,2006 # ffffffffc02084a8 <default_pmm_manager+0x618>
ffffffffc0202cda:	00005617          	auipc	a2,0x5
ffffffffc0202cde:	e0660613          	addi	a2,a2,-506 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202ce2:	24900593          	li	a1,585
ffffffffc0202ce6:	00005517          	auipc	a0,0x5
ffffffffc0202cea:	2fa50513          	addi	a0,a0,762 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202cee:	f68fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0202cf2:	00005697          	auipc	a3,0x5
ffffffffc0202cf6:	77668693          	addi	a3,a3,1910 # ffffffffc0208468 <default_pmm_manager+0x5d8>
ffffffffc0202cfa:	00005617          	auipc	a2,0x5
ffffffffc0202cfe:	de660613          	addi	a2,a2,-538 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202d02:	24800593          	li	a1,584
ffffffffc0202d06:	00005517          	auipc	a0,0x5
ffffffffc0202d0a:	2da50513          	addi	a0,a0,730 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d0e:	f48fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(*ptep & PTE_W);
ffffffffc0202d12:	00005697          	auipc	a3,0x5
ffffffffc0202d16:	60668693          	addi	a3,a3,1542 # ffffffffc0208318 <default_pmm_manager+0x488>
ffffffffc0202d1a:	00005617          	auipc	a2,0x5
ffffffffc0202d1e:	dc660613          	addi	a2,a2,-570 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202d22:	21e00593          	li	a1,542
ffffffffc0202d26:	00005517          	auipc	a0,0x5
ffffffffc0202d2a:	2ba50513          	addi	a0,a0,698 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d2e:	f28fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("no complete physical page in the managed range");
ffffffffc0202d32:	00005617          	auipc	a2,0x5
ffffffffc0202d36:	38660613          	addi	a2,a2,902 # ffffffffc02080b8 <default_pmm_manager+0x228>
ffffffffc0202d3a:	07100593          	li	a1,113
ffffffffc0202d3e:	00005517          	auipc	a0,0x5
ffffffffc0202d42:	2a250513          	addi	a0,a0,674 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d46:	f10fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("kernel and page descriptors exceed managed memory");
ffffffffc0202d4a:	00005617          	auipc	a2,0x5
ffffffffc0202d4e:	39e60613          	addi	a2,a2,926 # ffffffffc02080e8 <default_pmm_manager+0x258>
ffffffffc0202d52:	07c00593          	li	a1,124
ffffffffc0202d56:	00005517          	auipc	a0,0x5
ffffffffc0202d5a:	28a50513          	addi	a0,a0,650 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d5e:	ef8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p) == 1);
ffffffffc0202d62:	00005697          	auipc	a3,0x5
ffffffffc0202d66:	7b668693          	addi	a3,a3,1974 # ffffffffc0208518 <default_pmm_manager+0x688>
ffffffffc0202d6a:	00005617          	auipc	a2,0x5
ffffffffc0202d6e:	d7660613          	addi	a2,a2,-650 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202d72:	25100593          	li	a1,593
ffffffffc0202d76:	00005517          	auipc	a0,0x5
ffffffffc0202d7a:	26a50513          	addi	a0,a0,618 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d7e:	ed8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0202d82:	00005617          	auipc	a2,0x5
ffffffffc0202d86:	1ee60613          	addi	a2,a2,494 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0202d8a:	0cc00593          	li	a1,204
ffffffffc0202d8e:	00005517          	auipc	a0,0x5
ffffffffc0202d92:	25250513          	addi	a0,a0,594 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202d96:	ec0fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0202d9a:	00005697          	auipc	a3,0x5
ffffffffc0202d9e:	68668693          	addi	a3,a3,1670 # ffffffffc0208420 <default_pmm_manager+0x590>
ffffffffc0202da2:	00005617          	auipc	a2,0x5
ffffffffc0202da6:	d3e60613          	addi	a2,a2,-706 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202daa:	23900593          	li	a1,569
ffffffffc0202dae:	00005517          	auipc	a0,0x5
ffffffffc0202db2:	23250513          	addi	a0,a0,562 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202db6:	ea0fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0202dba:	00005697          	auipc	a3,0x5
ffffffffc0202dbe:	63668693          	addi	a3,a3,1590 # ffffffffc02083f0 <default_pmm_manager+0x560>
ffffffffc0202dc2:	00005617          	auipc	a2,0x5
ffffffffc0202dc6:	d1e60613          	addi	a2,a2,-738 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202dca:	23100593          	li	a1,561
ffffffffc0202dce:	00005517          	auipc	a0,0x5
ffffffffc0202dd2:	21250513          	addi	a0,a0,530 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202dd6:	e80fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0202dda:	00005697          	auipc	a3,0x5
ffffffffc0202dde:	5ce68693          	addi	a3,a3,1486 # ffffffffc02083a8 <default_pmm_manager+0x518>
ffffffffc0202de2:	00005617          	auipc	a2,0x5
ffffffffc0202de6:	cfe60613          	addi	a2,a2,-770 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202dea:	22f00593          	li	a1,559
ffffffffc0202dee:	00005517          	auipc	a0,0x5
ffffffffc0202df2:	1f250513          	addi	a0,a0,498 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202df6:	e60fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p1) == 0);
ffffffffc0202dfa:	00005697          	auipc	a3,0x5
ffffffffc0202dfe:	5de68693          	addi	a3,a3,1502 # ffffffffc02083d8 <default_pmm_manager+0x548>
ffffffffc0202e02:	00005617          	auipc	a2,0x5
ffffffffc0202e06:	cde60613          	addi	a2,a2,-802 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202e0a:	22e00593          	li	a1,558
ffffffffc0202e0e:	00005517          	auipc	a0,0x5
ffffffffc0202e12:	1d250513          	addi	a0,a0,466 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202e16:	e40fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0202e1a:	00005697          	auipc	a3,0x5
ffffffffc0202e1e:	58e68693          	addi	a3,a3,1422 # ffffffffc02083a8 <default_pmm_manager+0x518>
ffffffffc0202e22:	00005617          	auipc	a2,0x5
ffffffffc0202e26:	cbe60613          	addi	a2,a2,-834 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202e2a:	22b00593          	li	a1,555
ffffffffc0202e2e:	00005517          	auipc	a0,0x5
ffffffffc0202e32:	1b250513          	addi	a0,a0,434 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202e36:	e20fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0202e3a:	00005697          	auipc	a3,0x5
ffffffffc0202e3e:	40e68693          	addi	a3,a3,1038 # ffffffffc0208248 <default_pmm_manager+0x3b8>
ffffffffc0202e42:	00005617          	auipc	a2,0x5
ffffffffc0202e46:	c9e60613          	addi	a2,a2,-866 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202e4a:	22a00593          	li	a1,554
ffffffffc0202e4e:	00005517          	auipc	a0,0x5
ffffffffc0202e52:	19250513          	addi	a0,a0,402 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202e56:	e00fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(boot_pgdir_va[0] == 0);
ffffffffc0202e5a:	00005697          	auipc	a3,0x5
ffffffffc0202e5e:	66668693          	addi	a3,a3,1638 # ffffffffc02084c0 <default_pmm_manager+0x630>
ffffffffc0202e62:	00005617          	auipc	a2,0x5
ffffffffc0202e66:	c7e60613          	addi	a2,a2,-898 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202e6a:	24c00593          	li	a1,588
ffffffffc0202e6e:	00005517          	auipc	a0,0x5
ffffffffc0202e72:	17250513          	addi	a0,a0,370 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202e76:	de0fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    return KADDR(page2pa(page));
ffffffffc0202e7a:	00005617          	auipc	a2,0x5
ffffffffc0202e7e:	04e60613          	addi	a2,a2,78 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0202e82:	07100593          	li	a1,113
ffffffffc0202e86:	00005517          	auipc	a0,0x5
ffffffffc0202e8a:	06a50513          	addi	a0,a0,106 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0202e8e:	dc8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0202e92:	00005697          	auipc	a3,0x5
ffffffffc0202e96:	64668693          	addi	a3,a3,1606 # ffffffffc02084d8 <default_pmm_manager+0x648>
ffffffffc0202e9a:	00005617          	auipc	a2,0x5
ffffffffc0202e9e:	c4660613          	addi	a2,a2,-954 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202ea2:	25000593          	li	a1,592
ffffffffc0202ea6:	00005517          	auipc	a0,0x5
ffffffffc0202eaa:	13a50513          	addi	a0,a0,314 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202eae:	da8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0202eb2:	00005697          	auipc	a3,0x5
ffffffffc0202eb6:	67e68693          	addi	a3,a3,1662 # ffffffffc0208530 <default_pmm_manager+0x6a0>
ffffffffc0202eba:	00005617          	auipc	a2,0x5
ffffffffc0202ebe:	c2660613          	addi	a2,a2,-986 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202ec2:	25200593          	li	a1,594
ffffffffc0202ec6:	00005517          	auipc	a0,0x5
ffffffffc0202eca:	11a50513          	addi	a0,a0,282 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202ece:	d88fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0202ed2:	00005697          	auipc	a3,0x5
ffffffffc0202ed6:	37668693          	addi	a3,a3,886 # ffffffffc0208248 <default_pmm_manager+0x3b8>
ffffffffc0202eda:	00005617          	auipc	a2,0x5
ffffffffc0202ede:	c0660613          	addi	a2,a2,-1018 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202ee2:	21400593          	li	a1,532
ffffffffc0202ee6:	00005517          	auipc	a0,0x5
ffffffffc0202eea:	0fa50513          	addi	a0,a0,250 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202eee:	d68fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc0202ef2:	00005697          	auipc	a3,0x5
ffffffffc0202ef6:	33e68693          	addi	a3,a3,830 # ffffffffc0208230 <default_pmm_manager+0x3a0>
ffffffffc0202efa:	00005617          	auipc	a2,0x5
ffffffffc0202efe:	be660613          	addi	a2,a2,-1050 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202f02:	22600593          	li	a1,550
ffffffffc0202f06:	00005517          	auipc	a0,0x5
ffffffffc0202f0a:	0da50513          	addi	a0,a0,218 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202f0e:	d48fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p2) == 1);
ffffffffc0202f12:	00005697          	auipc	a3,0x5
ffffffffc0202f16:	43668693          	addi	a3,a3,1078 # ffffffffc0208348 <default_pmm_manager+0x4b8>
ffffffffc0202f1a:	00005617          	auipc	a2,0x5
ffffffffc0202f1e:	bc660613          	addi	a2,a2,-1082 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202f22:	22000593          	li	a1,544
ffffffffc0202f26:	00005517          	auipc	a0,0x5
ffffffffc0202f2a:	0ba50513          	addi	a0,a0,186 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202f2e:	d28fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0202f32:	00005697          	auipc	a3,0x5
ffffffffc0202f36:	3f668693          	addi	a3,a3,1014 # ffffffffc0208328 <default_pmm_manager+0x498>
ffffffffc0202f3a:	00005617          	auipc	a2,0x5
ffffffffc0202f3e:	ba660613          	addi	a2,a2,-1114 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202f42:	21f00593          	li	a1,543
ffffffffc0202f46:	00005517          	auipc	a0,0x5
ffffffffc0202f4a:	09a50513          	addi	a0,a0,154 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202f4e:	d08fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p1) == 2);
ffffffffc0202f52:	00005697          	auipc	a3,0x5
ffffffffc0202f56:	43e68693          	addi	a3,a3,1086 # ffffffffc0208390 <default_pmm_manager+0x500>
ffffffffc0202f5a:	00005617          	auipc	a2,0x5
ffffffffc0202f5e:	b8660613          	addi	a2,a2,-1146 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202f62:	22300593          	li	a1,547
ffffffffc0202f66:	00005517          	auipc	a0,0x5
ffffffffc0202f6a:	07a50513          	addi	a0,a0,122 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202f6e:	ce8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0202f72:	00005697          	auipc	a3,0x5
ffffffffc0202f76:	3ee68693          	addi	a3,a3,1006 # ffffffffc0208360 <default_pmm_manager+0x4d0>
ffffffffc0202f7a:	00005617          	auipc	a2,0x5
ffffffffc0202f7e:	b6660613          	addi	a2,a2,-1178 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202f82:	22200593          	li	a1,546
ffffffffc0202f86:	00005517          	auipc	a0,0x5
ffffffffc0202f8a:	05a50513          	addi	a0,a0,90 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202f8e:	cc8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0202f92:	00005697          	auipc	a3,0x5
ffffffffc0202f96:	2fe68693          	addi	a3,a3,766 # ffffffffc0208290 <default_pmm_manager+0x400>
ffffffffc0202f9a:	00005617          	auipc	a2,0x5
ffffffffc0202f9e:	b4660613          	addi	a2,a2,-1210 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202fa2:	21b00593          	li	a1,539
ffffffffc0202fa6:	00005517          	auipc	a0,0x5
ffffffffc0202faa:	03a50513          	addi	a0,a0,58 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202fae:	ca8fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(*ptep & PTE_U);
ffffffffc0202fb2:	00005697          	auipc	a3,0x5
ffffffffc0202fb6:	35668693          	addi	a3,a3,854 # ffffffffc0208308 <default_pmm_manager+0x478>
ffffffffc0202fba:	00005617          	auipc	a2,0x5
ffffffffc0202fbe:	b2660613          	addi	a2,a2,-1242 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202fc2:	21d00593          	li	a1,541
ffffffffc0202fc6:	00005517          	auipc	a0,0x5
ffffffffc0202fca:	01a50513          	addi	a0,a0,26 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202fce:	c88fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0202fd2:	00005697          	auipc	a3,0x5
ffffffffc0202fd6:	2fe68693          	addi	a3,a3,766 # ffffffffc02082d0 <default_pmm_manager+0x440>
ffffffffc0202fda:	00005617          	auipc	a2,0x5
ffffffffc0202fde:	b0660613          	addi	a2,a2,-1274 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0202fe2:	21c00593          	li	a1,540
ffffffffc0202fe6:	00005517          	auipc	a0,0x5
ffffffffc0202fea:	ffa50513          	addi	a0,a0,-6 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0202fee:	c68fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0202ff2:	00005697          	auipc	a3,0x5
ffffffffc0202ff6:	26e68693          	addi	a3,a3,622 # ffffffffc0208260 <default_pmm_manager+0x3d0>
ffffffffc0202ffa:	00005617          	auipc	a2,0x5
ffffffffc0202ffe:	ae660613          	addi	a2,a2,-1306 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203002:	21800593          	li	a1,536
ffffffffc0203006:	00005517          	auipc	a0,0x5
ffffffffc020300a:	fda50513          	addi	a0,a0,-38 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc020300e:	c48fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0203012:	86d6                	mv	a3,s5
ffffffffc0203014:	00005617          	auipc	a2,0x5
ffffffffc0203018:	eb460613          	addi	a2,a2,-332 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc020301c:	21700593          	li	a1,535
ffffffffc0203020:	00005517          	auipc	a0,0x5
ffffffffc0203024:	fc050513          	addi	a0,a0,-64 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203028:	c2efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc020302c:	00005617          	auipc	a2,0x5
ffffffffc0203030:	e9c60613          	addi	a2,a2,-356 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0203034:	21600593          	li	a1,534
ffffffffc0203038:	00005517          	auipc	a0,0x5
ffffffffc020303c:	fa850513          	addi	a0,a0,-88 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203040:	c16fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((*ptep & PTE_U) == 0);
ffffffffc0203044:	00005697          	auipc	a3,0x5
ffffffffc0203048:	37c68693          	addi	a3,a3,892 # ffffffffc02083c0 <default_pmm_manager+0x530>
ffffffffc020304c:	00005617          	auipc	a2,0x5
ffffffffc0203050:	a9460613          	addi	a2,a2,-1388 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203054:	22700593          	li	a1,551
ffffffffc0203058:	00005517          	auipc	a0,0x5
ffffffffc020305c:	f8850513          	addi	a0,a0,-120 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203060:	bf6fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("invalid physical memory range from device tree");
ffffffffc0203064:	00005617          	auipc	a2,0x5
ffffffffc0203068:	fd460613          	addi	a2,a2,-44 # ffffffffc0208038 <default_pmm_manager+0x1a8>
ffffffffc020306c:	06300593          	li	a1,99
ffffffffc0203070:	00005517          	auipc	a0,0x5
ffffffffc0203074:	f7050513          	addi	a0,a0,-144 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203078:	bdefd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc020307c:	00005697          	auipc	a3,0x5
ffffffffc0203080:	0e468693          	addi	a3,a3,228 # ffffffffc0208160 <default_pmm_manager+0x2d0>
ffffffffc0203084:	00005617          	auipc	a2,0x5
ffffffffc0203088:	a5c60613          	addi	a2,a2,-1444 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020308c:	20a00593          	li	a1,522
ffffffffc0203090:	00005517          	auipc	a0,0x5
ffffffffc0203094:	f5050513          	addi	a0,a0,-176 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203098:	bbefd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc020309c:	00005697          	auipc	a3,0x5
ffffffffc02030a0:	13468693          	addi	a3,a3,308 # ffffffffc02081d0 <default_pmm_manager+0x340>
ffffffffc02030a4:	00005617          	auipc	a2,0x5
ffffffffc02030a8:	a3c60613          	addi	a2,a2,-1476 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02030ac:	20f00593          	li	a1,527
ffffffffc02030b0:	00005517          	auipc	a0,0x5
ffffffffc02030b4:	f3050513          	addi	a0,a0,-208 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02030b8:	b9efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc02030bc:	00005697          	auipc	a3,0x5
ffffffffc02030c0:	08468693          	addi	a3,a3,132 # ffffffffc0208140 <default_pmm_manager+0x2b0>
ffffffffc02030c4:	00005617          	auipc	a2,0x5
ffffffffc02030c8:	a1c60613          	addi	a2,a2,-1508 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02030cc:	20900593          	li	a1,521
ffffffffc02030d0:	00005517          	auipc	a0,0x5
ffffffffc02030d4:	f1050513          	addi	a0,a0,-240 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02030d8:	b7efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc02030dc:	00005697          	auipc	a3,0x5
ffffffffc02030e0:	4cc68693          	addi	a3,a3,1228 # ffffffffc02085a8 <default_pmm_manager+0x718>
ffffffffc02030e4:	00005617          	auipc	a2,0x5
ffffffffc02030e8:	9fc60613          	addi	a2,a2,-1540 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02030ec:	25700593          	li	a1,599
ffffffffc02030f0:	00005517          	auipc	a0,0x5
ffffffffc02030f4:	ef050513          	addi	a0,a0,-272 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02030f8:	b5efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p) == 2);
ffffffffc02030fc:	00005697          	auipc	a3,0x5
ffffffffc0203100:	47c68693          	addi	a3,a3,1148 # ffffffffc0208578 <default_pmm_manager+0x6e8>
ffffffffc0203104:	00005617          	auipc	a2,0x5
ffffffffc0203108:	9dc60613          	addi	a2,a2,-1572 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020310c:	25300593          	li	a1,595
ffffffffc0203110:	00005517          	auipc	a0,0x5
ffffffffc0203114:	ed050513          	addi	a0,a0,-304 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203118:	b3efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(strlen((const char *)0x100) == 0);
ffffffffc020311c:	00005697          	auipc	a3,0x5
ffffffffc0203120:	4c468693          	addi	a3,a3,1220 # ffffffffc02085e0 <default_pmm_manager+0x750>
ffffffffc0203124:	00005617          	auipc	a2,0x5
ffffffffc0203128:	9bc60613          	addi	a2,a2,-1604 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020312c:	25a00593          	li	a1,602
ffffffffc0203130:	00005517          	auipc	a0,0x5
ffffffffc0203134:	eb050513          	addi	a0,a0,-336 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203138:	b1efd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc020313c:	00005697          	auipc	a3,0x5
ffffffffc0203140:	2e468693          	addi	a3,a3,740 # ffffffffc0208420 <default_pmm_manager+0x590>
ffffffffc0203144:	00005617          	auipc	a2,0x5
ffffffffc0203148:	99c60613          	addi	a2,a2,-1636 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020314c:	26300593          	li	a1,611
ffffffffc0203150:	00005517          	auipc	a0,0x5
ffffffffc0203154:	e9050513          	addi	a0,a0,-368 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203158:	afefd0ef          	jal	ra,ffffffffc0200456 <__panic>
    uintptr_t pages_pa = PADDR(pages);
ffffffffc020315c:	00005617          	auipc	a2,0x5
ffffffffc0203160:	e1460613          	addi	a2,a2,-492 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0203164:	07900593          	li	a1,121
ffffffffc0203168:	00005517          	auipc	a0,0x5
ffffffffc020316c:	e7850513          	addi	a0,a0,-392 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203170:	ae6fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc0203174:	00005697          	auipc	a3,0x5
ffffffffc0203178:	0bc68693          	addi	a3,a3,188 # ffffffffc0208230 <default_pmm_manager+0x3a0>
ffffffffc020317c:	00005617          	auipc	a2,0x5
ffffffffc0203180:	96460613          	addi	a2,a2,-1692 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203184:	21300593          	li	a1,531
ffffffffc0203188:	00005517          	auipc	a0,0x5
ffffffffc020318c:	e5850513          	addi	a0,a0,-424 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203190:	ac6fd0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0203194:	b13fe0ef          	jal	ra,ffffffffc0201ca6 <pte2page.part.0>
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0203198:	00005697          	auipc	a3,0x5
ffffffffc020319c:	06868693          	addi	a3,a3,104 # ffffffffc0208200 <default_pmm_manager+0x370>
ffffffffc02031a0:	00005617          	auipc	a2,0x5
ffffffffc02031a4:	94060613          	addi	a2,a2,-1728 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02031a8:	21200593          	li	a1,530
ffffffffc02031ac:	00005517          	auipc	a0,0x5
ffffffffc02031b0:	e3450513          	addi	a0,a0,-460 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02031b4:	aa2fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc02031b8:	00005697          	auipc	a3,0x5
ffffffffc02031bc:	fe868693          	addi	a3,a3,-24 # ffffffffc02081a0 <default_pmm_manager+0x310>
ffffffffc02031c0:	00005617          	auipc	a2,0x5
ffffffffc02031c4:	92060613          	addi	a2,a2,-1760 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02031c8:	20b00593          	li	a1,523
ffffffffc02031cc:	00005517          	auipc	a0,0x5
ffffffffc02031d0:	e1450513          	addi	a0,a0,-492 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02031d4:	a82fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc02031d8:	00005697          	auipc	a3,0x5
ffffffffc02031dc:	0f868693          	addi	a3,a3,248 # ffffffffc02082d0 <default_pmm_manager+0x440>
ffffffffc02031e0:	00005617          	auipc	a2,0x5
ffffffffc02031e4:	90060613          	addi	a2,a2,-1792 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02031e8:	22500593          	li	a1,549
ffffffffc02031ec:	00005517          	auipc	a0,0x5
ffffffffc02031f0:	df450513          	addi	a0,a0,-524 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02031f4:	a62fd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(page_ref(p2) == 0);
ffffffffc02031f8:	00005697          	auipc	a3,0x5
ffffffffc02031fc:	1b068693          	addi	a3,a3,432 # ffffffffc02083a8 <default_pmm_manager+0x518>
ffffffffc0203200:	00005617          	auipc	a2,0x5
ffffffffc0203204:	8e060613          	addi	a2,a2,-1824 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203208:	22400593          	li	a1,548
ffffffffc020320c:	00005517          	auipc	a0,0x5
ffffffffc0203210:	dd450513          	addi	a0,a0,-556 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc0203214:	a42fd0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203218 <copy_range>:
{
ffffffffc0203218:	7159                	addi	sp,sp,-112
ffffffffc020321a:	f486                	sd	ra,104(sp)
ffffffffc020321c:	f0a2                	sd	s0,96(sp)
ffffffffc020321e:	eca6                	sd	s1,88(sp)
ffffffffc0203220:	e8ca                	sd	s2,80(sp)
ffffffffc0203222:	e4ce                	sd	s3,72(sp)
ffffffffc0203224:	e0d2                	sd	s4,64(sp)
ffffffffc0203226:	fc56                	sd	s5,56(sp)
ffffffffc0203228:	f85a                	sd	s6,48(sp)
ffffffffc020322a:	f45e                	sd	s7,40(sp)
ffffffffc020322c:	f062                	sd	s8,32(sp)
ffffffffc020322e:	ec66                	sd	s9,24(sp)
ffffffffc0203230:	e86a                	sd	s10,16(sp)
ffffffffc0203232:	e46e                	sd	s11,8(sp)
    assert(!share && to != from);
ffffffffc0203234:	1e071663          	bnez	a4,ffffffffc0203420 <copy_range+0x208>
ffffffffc0203238:	8b2a                	mv	s6,a0
ffffffffc020323a:	89ae                	mv	s3,a1
ffffffffc020323c:	1eb50263          	beq	a0,a1,ffffffffc0203420 <copy_range+0x208>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0203240:	00d667b3          	or	a5,a2,a3
ffffffffc0203244:	17d2                	slli	a5,a5,0x34
ffffffffc0203246:	84b2                	mv	s1,a2
ffffffffc0203248:	8936                	mv	s2,a3
ffffffffc020324a:	1a079b63          	bnez	a5,ffffffffc0203400 <copy_range+0x1e8>
    assert(start == end || USER_ACCESS(start, end));
ffffffffc020324e:	04d60b63          	beq	a2,a3,ffffffffc02032a4 <copy_range+0x8c>
ffffffffc0203252:	002007b7          	lui	a5,0x200
ffffffffc0203256:	18f66563          	bltu	a2,a5,ffffffffc02033e0 <copy_range+0x1c8>
ffffffffc020325a:	18d67363          	bgeu	a2,a3,ffffffffc02033e0 <copy_range+0x1c8>
ffffffffc020325e:	4785                	li	a5,1
ffffffffc0203260:	07fe                	slli	a5,a5,0x1f
ffffffffc0203262:	16d7ef63          	bltu	a5,a3,ffffffffc02033e0 <copy_range+0x1c8>
ffffffffc0203266:	5afd                	li	s5,-1
        start += PGSIZE;
ffffffffc0203268:	6a05                	lui	s4,0x1
    return page - pages + nbase;
ffffffffc020326a:	000c6d97          	auipc	s11,0xc6
ffffffffc020326e:	b26d8d93          	addi	s11,s11,-1242 # ffffffffc02c8d90 <pages>
ffffffffc0203272:	00080d37          	lui	s10,0x80
    return KADDR(page2pa(page));
ffffffffc0203276:	000c6c97          	auipc	s9,0xc6
ffffffffc020327a:	b12c8c93          	addi	s9,s9,-1262 # ffffffffc02c8d88 <npage>
ffffffffc020327e:	00cada93          	srli	s5,s5,0xc
        page = pmm_manager->alloc_pages(n);
ffffffffc0203282:	000c6b97          	auipc	s7,0xc6
ffffffffc0203286:	b16b8b93          	addi	s7,s7,-1258 # ffffffffc02c8d98 <pmm_manager>
        pte_t *pte = get_pte(from, start, 0);
ffffffffc020328a:	4601                	li	a2,0
ffffffffc020328c:	85a6                	mv	a1,s1
ffffffffc020328e:	854e                	mv	a0,s3
ffffffffc0203290:	aebfe0ef          	jal	ra,ffffffffc0201d7a <get_pte>
ffffffffc0203294:	842a                	mv	s0,a0
        if (pte == NULL)
ffffffffc0203296:	cd55                	beqz	a0,ffffffffc0203352 <copy_range+0x13a>
        if (*pte & PTE_V)
ffffffffc0203298:	611c                	ld	a5,0(a0)
ffffffffc020329a:	8b85                	andi	a5,a5,1
ffffffffc020329c:	e78d                	bnez	a5,ffffffffc02032c6 <copy_range+0xae>
        start += PGSIZE;
ffffffffc020329e:	94d2                	add	s1,s1,s4
    while (start < end)
ffffffffc02032a0:	ff24e5e3          	bltu	s1,s2,ffffffffc020328a <copy_range+0x72>
    return 0;
ffffffffc02032a4:	4401                	li	s0,0
}
ffffffffc02032a6:	70a6                	ld	ra,104(sp)
ffffffffc02032a8:	8522                	mv	a0,s0
ffffffffc02032aa:	7406                	ld	s0,96(sp)
ffffffffc02032ac:	64e6                	ld	s1,88(sp)
ffffffffc02032ae:	6946                	ld	s2,80(sp)
ffffffffc02032b0:	69a6                	ld	s3,72(sp)
ffffffffc02032b2:	6a06                	ld	s4,64(sp)
ffffffffc02032b4:	7ae2                	ld	s5,56(sp)
ffffffffc02032b6:	7b42                	ld	s6,48(sp)
ffffffffc02032b8:	7ba2                	ld	s7,40(sp)
ffffffffc02032ba:	7c02                	ld	s8,32(sp)
ffffffffc02032bc:	6ce2                	ld	s9,24(sp)
ffffffffc02032be:	6d42                	ld	s10,16(sp)
ffffffffc02032c0:	6da2                	ld	s11,8(sp)
ffffffffc02032c2:	6165                	addi	sp,sp,112
ffffffffc02032c4:	8082                	ret
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02032c6:	100027f3          	csrr	a5,sstatus
ffffffffc02032ca:	8b89                	andi	a5,a5,2
ffffffffc02032cc:	efc1                	bnez	a5,ffffffffc0203364 <copy_range+0x14c>
        page = pmm_manager->alloc_pages(n);
ffffffffc02032ce:	000bb783          	ld	a5,0(s7)
ffffffffc02032d2:	4505                	li	a0,1
ffffffffc02032d4:	6f9c                	ld	a5,24(a5)
ffffffffc02032d6:	9782                	jalr	a5
ffffffffc02032d8:	8c2a                	mv	s8,a0
            if (page == NULL)
ffffffffc02032da:	0a0c0163          	beqz	s8,ffffffffc020337c <copy_range+0x164>
    return page - pages + nbase;
ffffffffc02032de:	000db683          	ld	a3,0(s11)
    return KADDR(page2pa(page));
ffffffffc02032e2:	000cb603          	ld	a2,0(s9)
    return page - pages + nbase;
ffffffffc02032e6:	40dc06b3          	sub	a3,s8,a3
ffffffffc02032ea:	8699                	srai	a3,a3,0x6
ffffffffc02032ec:	96ea                	add	a3,a3,s10
    return KADDR(page2pa(page));
ffffffffc02032ee:	0156f7b3          	and	a5,a3,s5
    return page2ppn(page) << PGSHIFT;
ffffffffc02032f2:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02032f4:	0ac7f263          	bgeu	a5,a2,ffffffffc0203398 <copy_range+0x180>
            memcpy(page2kva(page), page2kva(pte2page(*pte)), PGSIZE);
ffffffffc02032f8:	601c                	ld	a5,0(s0)
ffffffffc02032fa:	000c6717          	auipc	a4,0xc6
ffffffffc02032fe:	aa670713          	addi	a4,a4,-1370 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0203302:	630c                	ld	a1,0(a4)
    if (!(pte & PTE_V))
ffffffffc0203304:	0017f813          	andi	a6,a5,1
    return KADDR(page2pa(page));
ffffffffc0203308:	00b68533          	add	a0,a3,a1
    if (!(pte & PTE_V))
ffffffffc020330c:	0a080e63          	beqz	a6,ffffffffc02033c8 <copy_range+0x1b0>
    return pa2page(PTE_ADDR(pte));
ffffffffc0203310:	078a                	slli	a5,a5,0x2
ffffffffc0203312:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0203314:	08c7fe63          	bgeu	a5,a2,ffffffffc02033b0 <copy_range+0x198>
    return KADDR(page2pa(page));
ffffffffc0203318:	0157f6b3          	and	a3,a5,s5
    return page2ppn(page) << PGSHIFT;
ffffffffc020331c:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc020331e:	06c6fc63          	bgeu	a3,a2,ffffffffc0203396 <copy_range+0x17e>
ffffffffc0203322:	95be                	add	a1,a1,a5
ffffffffc0203324:	6605                	lui	a2,0x1
ffffffffc0203326:	58b030ef          	jal	ra,ffffffffc02070b0 <memcpy>
            int ret = page_insert(to, page, start, *pte & PTE_USER);
ffffffffc020332a:	6014                	ld	a3,0(s0)
ffffffffc020332c:	8626                	mv	a2,s1
ffffffffc020332e:	85e2                	mv	a1,s8
ffffffffc0203330:	8afd                	andi	a3,a3,31
ffffffffc0203332:	855a                	mv	a0,s6
ffffffffc0203334:	880ff0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc0203338:	842a                	mv	s0,a0
            if (ret != 0)
ffffffffc020333a:	d135                	beqz	a0,ffffffffc020329e <copy_range+0x86>
ffffffffc020333c:	100027f3          	csrr	a5,sstatus
ffffffffc0203340:	8b89                	andi	a5,a5,2
ffffffffc0203342:	ef9d                	bnez	a5,ffffffffc0203380 <copy_range+0x168>
        pmm_manager->free_pages(base, n);
ffffffffc0203344:	000bb783          	ld	a5,0(s7)
ffffffffc0203348:	4585                	li	a1,1
ffffffffc020334a:	8562                	mv	a0,s8
ffffffffc020334c:	739c                	ld	a5,32(a5)
ffffffffc020334e:	9782                	jalr	a5
    if (flag)
ffffffffc0203350:	bf99                	j	ffffffffc02032a6 <copy_range+0x8e>
            start = ROUNDDOWN(start, PTSIZE) + PTSIZE;
ffffffffc0203352:	ffe00637          	lui	a2,0xffe00
ffffffffc0203356:	8cf1                	and	s1,s1,a2
ffffffffc0203358:	00200637          	lui	a2,0x200
ffffffffc020335c:	94b2                	add	s1,s1,a2
    while (start < end)
ffffffffc020335e:	f324e6e3          	bltu	s1,s2,ffffffffc020328a <copy_range+0x72>
ffffffffc0203362:	b789                	j	ffffffffc02032a4 <copy_range+0x8c>
        intr_disable();
ffffffffc0203364:	e0efd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0203368:	000bb783          	ld	a5,0(s7)
ffffffffc020336c:	4505                	li	a0,1
ffffffffc020336e:	6f9c                	ld	a5,24(a5)
ffffffffc0203370:	9782                	jalr	a5
ffffffffc0203372:	8c2a                	mv	s8,a0
        intr_enable();
ffffffffc0203374:	df8fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
            if (page == NULL)
ffffffffc0203378:	f60c13e3          	bnez	s8,ffffffffc02032de <copy_range+0xc6>
                return -E_NO_MEM;
ffffffffc020337c:	5471                	li	s0,-4
ffffffffc020337e:	b725                	j	ffffffffc02032a6 <copy_range+0x8e>
        intr_disable();
ffffffffc0203380:	df2fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0203384:	000bb783          	ld	a5,0(s7)
ffffffffc0203388:	4585                	li	a1,1
ffffffffc020338a:	8562                	mv	a0,s8
ffffffffc020338c:	739c                	ld	a5,32(a5)
ffffffffc020338e:	9782                	jalr	a5
        intr_enable();
ffffffffc0203390:	ddcfd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0203394:	bf09                	j	ffffffffc02032a6 <copy_range+0x8e>
ffffffffc0203396:	86be                	mv	a3,a5
ffffffffc0203398:	00005617          	auipc	a2,0x5
ffffffffc020339c:	b3060613          	addi	a2,a2,-1232 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc02033a0:	07100593          	li	a1,113
ffffffffc02033a4:	00005517          	auipc	a0,0x5
ffffffffc02033a8:	b4c50513          	addi	a0,a0,-1204 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02033ac:	8aafd0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02033b0:	00005617          	auipc	a2,0x5
ffffffffc02033b4:	be860613          	addi	a2,a2,-1048 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc02033b8:	06900593          	li	a1,105
ffffffffc02033bc:	00005517          	auipc	a0,0x5
ffffffffc02033c0:	b3450513          	addi	a0,a0,-1228 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02033c4:	892fd0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("pte2page called with invalid pte");
ffffffffc02033c8:	00005617          	auipc	a2,0x5
ffffffffc02033cc:	bf060613          	addi	a2,a2,-1040 # ffffffffc0207fb8 <default_pmm_manager+0x128>
ffffffffc02033d0:	07f00593          	li	a1,127
ffffffffc02033d4:	00005517          	auipc	a0,0x5
ffffffffc02033d8:	b1c50513          	addi	a0,a0,-1252 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02033dc:	87afd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(start == end || USER_ACCESS(start, end));
ffffffffc02033e0:	00005697          	auipc	a3,0x5
ffffffffc02033e4:	26068693          	addi	a3,a3,608 # ffffffffc0208640 <default_pmm_manager+0x7b0>
ffffffffc02033e8:	00004617          	auipc	a2,0x4
ffffffffc02033ec:	6f860613          	addi	a2,a2,1784 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02033f0:	1bd00593          	li	a1,445
ffffffffc02033f4:	00005517          	auipc	a0,0x5
ffffffffc02033f8:	bec50513          	addi	a0,a0,-1044 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02033fc:	85afd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0203400:	00005697          	auipc	a3,0x5
ffffffffc0203404:	bf068693          	addi	a3,a3,-1040 # ffffffffc0207ff0 <default_pmm_manager+0x160>
ffffffffc0203408:	00004617          	auipc	a2,0x4
ffffffffc020340c:	6d860613          	addi	a2,a2,1752 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203410:	1bc00593          	li	a1,444
ffffffffc0203414:	00005517          	auipc	a0,0x5
ffffffffc0203418:	bcc50513          	addi	a0,a0,-1076 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc020341c:	83afd0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(!share && to != from);
ffffffffc0203420:	00005697          	auipc	a3,0x5
ffffffffc0203424:	20868693          	addi	a3,a3,520 # ffffffffc0208628 <default_pmm_manager+0x798>
ffffffffc0203428:	00004617          	auipc	a2,0x4
ffffffffc020342c:	6b860613          	addi	a2,a2,1720 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203430:	1bb00593          	li	a1,443
ffffffffc0203434:	00005517          	auipc	a0,0x5
ffffffffc0203438:	bac50513          	addi	a0,a0,-1108 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc020343c:	81afd0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203440 <pgdir_alloc_page>:
{
ffffffffc0203440:	7179                	addi	sp,sp,-48
ffffffffc0203442:	ec26                	sd	s1,24(sp)
ffffffffc0203444:	e84a                	sd	s2,16(sp)
ffffffffc0203446:	e052                	sd	s4,0(sp)
ffffffffc0203448:	f406                	sd	ra,40(sp)
ffffffffc020344a:	f022                	sd	s0,32(sp)
ffffffffc020344c:	e44e                	sd	s3,8(sp)
ffffffffc020344e:	8a2a                	mv	s4,a0
ffffffffc0203450:	84ae                	mv	s1,a1
ffffffffc0203452:	8932                	mv	s2,a2
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203454:	100027f3          	csrr	a5,sstatus
ffffffffc0203458:	8b89                	andi	a5,a5,2
        page = pmm_manager->alloc_pages(n);
ffffffffc020345a:	000c6997          	auipc	s3,0xc6
ffffffffc020345e:	93e98993          	addi	s3,s3,-1730 # ffffffffc02c8d98 <pmm_manager>
ffffffffc0203462:	ef8d                	bnez	a5,ffffffffc020349c <pgdir_alloc_page+0x5c>
ffffffffc0203464:	0009b783          	ld	a5,0(s3)
ffffffffc0203468:	4505                	li	a0,1
ffffffffc020346a:	6f9c                	ld	a5,24(a5)
ffffffffc020346c:	9782                	jalr	a5
ffffffffc020346e:	842a                	mv	s0,a0
    if (page != NULL)
ffffffffc0203470:	cc09                	beqz	s0,ffffffffc020348a <pgdir_alloc_page+0x4a>
        if (page_insert(pgdir, page, la, perm) != 0)
ffffffffc0203472:	86ca                	mv	a3,s2
ffffffffc0203474:	8626                	mv	a2,s1
ffffffffc0203476:	85a2                	mv	a1,s0
ffffffffc0203478:	8552                	mv	a0,s4
ffffffffc020347a:	f3bfe0ef          	jal	ra,ffffffffc02023b4 <page_insert>
ffffffffc020347e:	e915                	bnez	a0,ffffffffc02034b2 <pgdir_alloc_page+0x72>
        assert(page_ref(page) == 1);
ffffffffc0203480:	4018                	lw	a4,0(s0)
        page->pra_vaddr = la;
ffffffffc0203482:	fc04                	sd	s1,56(s0)
        assert(page_ref(page) == 1);
ffffffffc0203484:	4785                	li	a5,1
ffffffffc0203486:	04f71e63          	bne	a4,a5,ffffffffc02034e2 <pgdir_alloc_page+0xa2>
}
ffffffffc020348a:	70a2                	ld	ra,40(sp)
ffffffffc020348c:	8522                	mv	a0,s0
ffffffffc020348e:	7402                	ld	s0,32(sp)
ffffffffc0203490:	64e2                	ld	s1,24(sp)
ffffffffc0203492:	6942                	ld	s2,16(sp)
ffffffffc0203494:	69a2                	ld	s3,8(sp)
ffffffffc0203496:	6a02                	ld	s4,0(sp)
ffffffffc0203498:	6145                	addi	sp,sp,48
ffffffffc020349a:	8082                	ret
        intr_disable();
ffffffffc020349c:	cd6fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc02034a0:	0009b783          	ld	a5,0(s3)
ffffffffc02034a4:	4505                	li	a0,1
ffffffffc02034a6:	6f9c                	ld	a5,24(a5)
ffffffffc02034a8:	9782                	jalr	a5
ffffffffc02034aa:	842a                	mv	s0,a0
        intr_enable();
ffffffffc02034ac:	cc0fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc02034b0:	b7c1                	j	ffffffffc0203470 <pgdir_alloc_page+0x30>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02034b2:	100027f3          	csrr	a5,sstatus
ffffffffc02034b6:	8b89                	andi	a5,a5,2
ffffffffc02034b8:	eb89                	bnez	a5,ffffffffc02034ca <pgdir_alloc_page+0x8a>
        pmm_manager->free_pages(base, n);
ffffffffc02034ba:	0009b783          	ld	a5,0(s3)
ffffffffc02034be:	8522                	mv	a0,s0
ffffffffc02034c0:	4585                	li	a1,1
ffffffffc02034c2:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc02034c4:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc02034c6:	9782                	jalr	a5
    if (flag)
ffffffffc02034c8:	b7c9                	j	ffffffffc020348a <pgdir_alloc_page+0x4a>
        intr_disable();
ffffffffc02034ca:	ca8fd0ef          	jal	ra,ffffffffc0200972 <intr_disable>
ffffffffc02034ce:	0009b783          	ld	a5,0(s3)
ffffffffc02034d2:	8522                	mv	a0,s0
ffffffffc02034d4:	4585                	li	a1,1
ffffffffc02034d6:	739c                	ld	a5,32(a5)
            return NULL;
ffffffffc02034d8:	4401                	li	s0,0
        pmm_manager->free_pages(base, n);
ffffffffc02034da:	9782                	jalr	a5
        intr_enable();
ffffffffc02034dc:	c90fd0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc02034e0:	b76d                	j	ffffffffc020348a <pgdir_alloc_page+0x4a>
        assert(page_ref(page) == 1);
ffffffffc02034e2:	00005697          	auipc	a3,0x5
ffffffffc02034e6:	18668693          	addi	a3,a3,390 # ffffffffc0208668 <default_pmm_manager+0x7d8>
ffffffffc02034ea:	00004617          	auipc	a2,0x4
ffffffffc02034ee:	5f660613          	addi	a2,a2,1526 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02034f2:	1f000593          	li	a1,496
ffffffffc02034f6:	00005517          	auipc	a0,0x5
ffffffffc02034fa:	aea50513          	addi	a0,a0,-1302 # ffffffffc0207fe0 <default_pmm_manager+0x150>
ffffffffc02034fe:	f59fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203502 <check_vma_overlap.part.0>:
    return vma;
}

// check_vma_overlap - check if vma1 overlaps vma2 ?
static inline void
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0203502:	1141                	addi	sp,sp,-16
{
    assert(prev->vm_start < prev->vm_end);
    assert(prev->vm_end <= next->vm_start);
    assert(next->vm_start < next->vm_end);
ffffffffc0203504:	00005697          	auipc	a3,0x5
ffffffffc0203508:	17c68693          	addi	a3,a3,380 # ffffffffc0208680 <default_pmm_manager+0x7f0>
ffffffffc020350c:	00004617          	auipc	a2,0x4
ffffffffc0203510:	5d460613          	addi	a2,a2,1492 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203514:	07400593          	li	a1,116
ffffffffc0203518:	00005517          	auipc	a0,0x5
ffffffffc020351c:	18850513          	addi	a0,a0,392 # ffffffffc02086a0 <default_pmm_manager+0x810>
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0203520:	e406                	sd	ra,8(sp)
    assert(next->vm_start < next->vm_end);
ffffffffc0203522:	f35fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203526 <mm_create>:
{
ffffffffc0203526:	1141                	addi	sp,sp,-16
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203528:	04000513          	li	a0,64
{
ffffffffc020352c:	e406                	sd	ra,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc020352e:	db6fe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
    if (mm != NULL)
ffffffffc0203532:	cd19                	beqz	a0,ffffffffc0203550 <mm_create+0x2a>
ffffffffc0203534:	e508                	sd	a0,8(a0)
ffffffffc0203536:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc0203538:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc020353c:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203540:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc0203544:	02053423          	sd	zero,40(a0)
}

static inline void
set_mm_count(struct mm_struct *mm, int val)
{
    mm->mm_count = val;
ffffffffc0203548:	02052823          	sw	zero,48(a0)
typedef volatile bool lock_t;

static inline void
lock_init(lock_t *lock)
{
    *lock = 0;
ffffffffc020354c:	02053c23          	sd	zero,56(a0)
}
ffffffffc0203550:	60a2                	ld	ra,8(sp)
ffffffffc0203552:	0141                	addi	sp,sp,16
ffffffffc0203554:	8082                	ret

ffffffffc0203556 <find_vma>:
{
ffffffffc0203556:	86aa                	mv	a3,a0
    if (mm != NULL)
ffffffffc0203558:	c505                	beqz	a0,ffffffffc0203580 <find_vma+0x2a>
        vma = mm->mmap_cache;
ffffffffc020355a:	6908                	ld	a0,16(a0)
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc020355c:	c501                	beqz	a0,ffffffffc0203564 <find_vma+0xe>
ffffffffc020355e:	651c                	ld	a5,8(a0)
ffffffffc0203560:	02f5f263          	bgeu	a1,a5,ffffffffc0203584 <find_vma+0x2e>
    return listelm->next;
ffffffffc0203564:	669c                	ld	a5,8(a3)
            while ((le = list_next(le)) != list)
ffffffffc0203566:	00f68d63          	beq	a3,a5,ffffffffc0203580 <find_vma+0x2a>
                if (vma->vm_start <= addr && addr < vma->vm_end)
ffffffffc020356a:	fe87b703          	ld	a4,-24(a5) # 1fffe8 <_binary_obj___user_matrix_out_size+0x1f38c8>
ffffffffc020356e:	00e5e663          	bltu	a1,a4,ffffffffc020357a <find_vma+0x24>
ffffffffc0203572:	ff07b703          	ld	a4,-16(a5)
ffffffffc0203576:	00e5ec63          	bltu	a1,a4,ffffffffc020358e <find_vma+0x38>
ffffffffc020357a:	679c                	ld	a5,8(a5)
            while ((le = list_next(le)) != list)
ffffffffc020357c:	fef697e3          	bne	a3,a5,ffffffffc020356a <find_vma+0x14>
    struct vma_struct *vma = NULL;
ffffffffc0203580:	4501                	li	a0,0
}
ffffffffc0203582:	8082                	ret
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc0203584:	691c                	ld	a5,16(a0)
ffffffffc0203586:	fcf5ffe3          	bgeu	a1,a5,ffffffffc0203564 <find_vma+0xe>
            mm->mmap_cache = vma;
ffffffffc020358a:	ea88                	sd	a0,16(a3)
ffffffffc020358c:	8082                	ret
                vma = le2vma(le, list_link);
ffffffffc020358e:	fe078513          	addi	a0,a5,-32
            mm->mmap_cache = vma;
ffffffffc0203592:	ea88                	sd	a0,16(a3)
ffffffffc0203594:	8082                	ret

ffffffffc0203596 <insert_vma_struct>:
}

// insert_vma_struct -insert vma in mm's list link
void insert_vma_struct(struct mm_struct *mm, struct vma_struct *vma)
{
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203596:	6590                	ld	a2,8(a1)
ffffffffc0203598:	0105b803          	ld	a6,16(a1)
{
ffffffffc020359c:	1141                	addi	sp,sp,-16
ffffffffc020359e:	e406                	sd	ra,8(sp)
ffffffffc02035a0:	87aa                	mv	a5,a0
    assert(vma->vm_start < vma->vm_end);
ffffffffc02035a2:	01066763          	bltu	a2,a6,ffffffffc02035b0 <insert_vma_struct+0x1a>
ffffffffc02035a6:	a085                	j	ffffffffc0203606 <insert_vma_struct+0x70>

    list_entry_t *le = list;
    while ((le = list_next(le)) != list)
    {
        struct vma_struct *mmap_prev = le2vma(le, list_link);
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02035a8:	fe87b703          	ld	a4,-24(a5)
ffffffffc02035ac:	04e66863          	bltu	a2,a4,ffffffffc02035fc <insert_vma_struct+0x66>
ffffffffc02035b0:	86be                	mv	a3,a5
ffffffffc02035b2:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != list)
ffffffffc02035b4:	fef51ae3          	bne	a0,a5,ffffffffc02035a8 <insert_vma_struct+0x12>
    }

    le_next = list_next(le_prev);

    /* check overlap */
    if (le_prev != list)
ffffffffc02035b8:	02a68463          	beq	a3,a0,ffffffffc02035e0 <insert_vma_struct+0x4a>
    {
        check_vma_overlap(le2vma(le_prev, list_link), vma);
ffffffffc02035bc:	ff06b703          	ld	a4,-16(a3)
    assert(prev->vm_start < prev->vm_end);
ffffffffc02035c0:	fe86b883          	ld	a7,-24(a3)
ffffffffc02035c4:	08e8f163          	bgeu	a7,a4,ffffffffc0203646 <insert_vma_struct+0xb0>
    assert(prev->vm_end <= next->vm_start);
ffffffffc02035c8:	04e66f63          	bltu	a2,a4,ffffffffc0203626 <insert_vma_struct+0x90>
    }
    if (le_next != list)
ffffffffc02035cc:	00f50a63          	beq	a0,a5,ffffffffc02035e0 <insert_vma_struct+0x4a>
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02035d0:	fe87b703          	ld	a4,-24(a5)
    assert(prev->vm_end <= next->vm_start);
ffffffffc02035d4:	05076963          	bltu	a4,a6,ffffffffc0203626 <insert_vma_struct+0x90>
    assert(next->vm_start < next->vm_end);
ffffffffc02035d8:	ff07b603          	ld	a2,-16(a5)
ffffffffc02035dc:	02c77363          	bgeu	a4,a2,ffffffffc0203602 <insert_vma_struct+0x6c>
    }

    vma->vm_mm = mm;
    list_add_after(le_prev, &(vma->list_link));

    mm->map_count++;
ffffffffc02035e0:	5118                	lw	a4,32(a0)
    vma->vm_mm = mm;
ffffffffc02035e2:	e188                	sd	a0,0(a1)
    list_add_after(le_prev, &(vma->list_link));
ffffffffc02035e4:	02058613          	addi	a2,a1,32
    prev->next = next->prev = elm;
ffffffffc02035e8:	e390                	sd	a2,0(a5)
ffffffffc02035ea:	e690                	sd	a2,8(a3)
}
ffffffffc02035ec:	60a2                	ld	ra,8(sp)
    elm->next = next;
ffffffffc02035ee:	f59c                	sd	a5,40(a1)
    elm->prev = prev;
ffffffffc02035f0:	f194                	sd	a3,32(a1)
    mm->map_count++;
ffffffffc02035f2:	0017079b          	addiw	a5,a4,1
ffffffffc02035f6:	d11c                	sw	a5,32(a0)
}
ffffffffc02035f8:	0141                	addi	sp,sp,16
ffffffffc02035fa:	8082                	ret
    if (le_prev != list)
ffffffffc02035fc:	fca690e3          	bne	a3,a0,ffffffffc02035bc <insert_vma_struct+0x26>
ffffffffc0203600:	bfd1                	j	ffffffffc02035d4 <insert_vma_struct+0x3e>
ffffffffc0203602:	f01ff0ef          	jal	ra,ffffffffc0203502 <check_vma_overlap.part.0>
    assert(vma->vm_start < vma->vm_end);
ffffffffc0203606:	00005697          	auipc	a3,0x5
ffffffffc020360a:	0aa68693          	addi	a3,a3,170 # ffffffffc02086b0 <default_pmm_manager+0x820>
ffffffffc020360e:	00004617          	auipc	a2,0x4
ffffffffc0203612:	4d260613          	addi	a2,a2,1234 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203616:	07a00593          	li	a1,122
ffffffffc020361a:	00005517          	auipc	a0,0x5
ffffffffc020361e:	08650513          	addi	a0,a0,134 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203622:	e35fc0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(prev->vm_end <= next->vm_start);
ffffffffc0203626:	00005697          	auipc	a3,0x5
ffffffffc020362a:	0ca68693          	addi	a3,a3,202 # ffffffffc02086f0 <default_pmm_manager+0x860>
ffffffffc020362e:	00004617          	auipc	a2,0x4
ffffffffc0203632:	4b260613          	addi	a2,a2,1202 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203636:	07300593          	li	a1,115
ffffffffc020363a:	00005517          	auipc	a0,0x5
ffffffffc020363e:	06650513          	addi	a0,a0,102 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203642:	e15fc0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(prev->vm_start < prev->vm_end);
ffffffffc0203646:	00005697          	auipc	a3,0x5
ffffffffc020364a:	08a68693          	addi	a3,a3,138 # ffffffffc02086d0 <default_pmm_manager+0x840>
ffffffffc020364e:	00004617          	auipc	a2,0x4
ffffffffc0203652:	49260613          	addi	a2,a2,1170 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203656:	07200593          	li	a1,114
ffffffffc020365a:	00005517          	auipc	a0,0x5
ffffffffc020365e:	04650513          	addi	a0,a0,70 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203662:	df5fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203666 <mm_destroy>:

// mm_destroy - free mm and mm internal fields
void mm_destroy(struct mm_struct *mm)
{
    assert(mm_count(mm) == 0);
ffffffffc0203666:	591c                	lw	a5,48(a0)
{
ffffffffc0203668:	1141                	addi	sp,sp,-16
ffffffffc020366a:	e406                	sd	ra,8(sp)
ffffffffc020366c:	e022                	sd	s0,0(sp)
    assert(mm_count(mm) == 0);
ffffffffc020366e:	e78d                	bnez	a5,ffffffffc0203698 <mm_destroy+0x32>
ffffffffc0203670:	842a                	mv	s0,a0
    return listelm->next;
ffffffffc0203672:	6508                	ld	a0,8(a0)

    list_entry_t *list = &(mm->mmap_list), *le;
    while ((le = list_next(list)) != list)
ffffffffc0203674:	00a40c63          	beq	s0,a0,ffffffffc020368c <mm_destroy+0x26>
    __list_del(listelm->prev, listelm->next);
ffffffffc0203678:	6118                	ld	a4,0(a0)
ffffffffc020367a:	651c                	ld	a5,8(a0)
    {
        list_del(le);
        kfree(le2vma(le, list_link)); // kfree vma
ffffffffc020367c:	1501                	addi	a0,a0,-32
    prev->next = next;
ffffffffc020367e:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0203680:	e398                	sd	a4,0(a5)
ffffffffc0203682:	d12fe0ef          	jal	ra,ffffffffc0201b94 <kfree>
    return listelm->next;
ffffffffc0203686:	6408                	ld	a0,8(s0)
    while ((le = list_next(list)) != list)
ffffffffc0203688:	fea418e3          	bne	s0,a0,ffffffffc0203678 <mm_destroy+0x12>
    }
    kfree(mm); // kfree mm
ffffffffc020368c:	8522                	mv	a0,s0
    mm = NULL;
}
ffffffffc020368e:	6402                	ld	s0,0(sp)
ffffffffc0203690:	60a2                	ld	ra,8(sp)
ffffffffc0203692:	0141                	addi	sp,sp,16
    kfree(mm); // kfree mm
ffffffffc0203694:	d00fe06f          	j	ffffffffc0201b94 <kfree>
    assert(mm_count(mm) == 0);
ffffffffc0203698:	00005697          	auipc	a3,0x5
ffffffffc020369c:	07868693          	addi	a3,a3,120 # ffffffffc0208710 <default_pmm_manager+0x880>
ffffffffc02036a0:	00004617          	auipc	a2,0x4
ffffffffc02036a4:	44060613          	addi	a2,a2,1088 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02036a8:	09e00593          	li	a1,158
ffffffffc02036ac:	00005517          	auipc	a0,0x5
ffffffffc02036b0:	ff450513          	addi	a0,a0,-12 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc02036b4:	da3fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02036b8 <mm_map>:

int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags,
           struct vma_struct **vma_store)
{
ffffffffc02036b8:	7139                	addi	sp,sp,-64
ffffffffc02036ba:	f822                	sd	s0,48(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02036bc:	6405                	lui	s0,0x1
ffffffffc02036be:	147d                	addi	s0,s0,-1
ffffffffc02036c0:	77fd                	lui	a5,0xfffff
ffffffffc02036c2:	9622                	add	a2,a2,s0
ffffffffc02036c4:	962e                	add	a2,a2,a1
{
ffffffffc02036c6:	f426                	sd	s1,40(sp)
ffffffffc02036c8:	fc06                	sd	ra,56(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02036ca:	00f5f4b3          	and	s1,a1,a5
{
ffffffffc02036ce:	f04a                	sd	s2,32(sp)
ffffffffc02036d0:	ec4e                	sd	s3,24(sp)
ffffffffc02036d2:	e852                	sd	s4,16(sp)
ffffffffc02036d4:	e456                	sd	s5,8(sp)
    if (!USER_ACCESS(start, end))
ffffffffc02036d6:	002005b7          	lui	a1,0x200
ffffffffc02036da:	00f67433          	and	s0,a2,a5
ffffffffc02036de:	06b4e363          	bltu	s1,a1,ffffffffc0203744 <mm_map+0x8c>
ffffffffc02036e2:	0684f163          	bgeu	s1,s0,ffffffffc0203744 <mm_map+0x8c>
ffffffffc02036e6:	4785                	li	a5,1
ffffffffc02036e8:	07fe                	slli	a5,a5,0x1f
ffffffffc02036ea:	0487ed63          	bltu	a5,s0,ffffffffc0203744 <mm_map+0x8c>
ffffffffc02036ee:	89aa                	mv	s3,a0
    {
        return -E_INVAL;
    }

    assert(mm != NULL);
ffffffffc02036f0:	cd21                	beqz	a0,ffffffffc0203748 <mm_map+0x90>

    int ret = -E_INVAL;

    struct vma_struct *vma;
    if ((vma = find_vma(mm, start)) != NULL && end > vma->vm_start)
ffffffffc02036f2:	85a6                	mv	a1,s1
ffffffffc02036f4:	8ab6                	mv	s5,a3
ffffffffc02036f6:	8a3a                	mv	s4,a4
ffffffffc02036f8:	e5fff0ef          	jal	ra,ffffffffc0203556 <find_vma>
ffffffffc02036fc:	c501                	beqz	a0,ffffffffc0203704 <mm_map+0x4c>
ffffffffc02036fe:	651c                	ld	a5,8(a0)
ffffffffc0203700:	0487e263          	bltu	a5,s0,ffffffffc0203744 <mm_map+0x8c>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0203704:	03000513          	li	a0,48
ffffffffc0203708:	bdcfe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
ffffffffc020370c:	892a                	mv	s2,a0
    {
        goto out;
    }
    ret = -E_NO_MEM;
ffffffffc020370e:	5571                	li	a0,-4
    if (vma != NULL)
ffffffffc0203710:	02090163          	beqz	s2,ffffffffc0203732 <mm_map+0x7a>

    if ((vma = vma_create(start, end, vm_flags)) == NULL)
    {
        goto out;
    }
    insert_vma_struct(mm, vma);
ffffffffc0203714:	854e                	mv	a0,s3
        vma->vm_start = vm_start;
ffffffffc0203716:	00993423          	sd	s1,8(s2)
        vma->vm_end = vm_end;
ffffffffc020371a:	00893823          	sd	s0,16(s2)
        vma->vm_flags = vm_flags;
ffffffffc020371e:	01592c23          	sw	s5,24(s2)
    insert_vma_struct(mm, vma);
ffffffffc0203722:	85ca                	mv	a1,s2
ffffffffc0203724:	e73ff0ef          	jal	ra,ffffffffc0203596 <insert_vma_struct>
    if (vma_store != NULL)
    {
        *vma_store = vma;
    }
    ret = 0;
ffffffffc0203728:	4501                	li	a0,0
    if (vma_store != NULL)
ffffffffc020372a:	000a0463          	beqz	s4,ffffffffc0203732 <mm_map+0x7a>
        *vma_store = vma;
ffffffffc020372e:	012a3023          	sd	s2,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x8f50>

out:
    return ret;
}
ffffffffc0203732:	70e2                	ld	ra,56(sp)
ffffffffc0203734:	7442                	ld	s0,48(sp)
ffffffffc0203736:	74a2                	ld	s1,40(sp)
ffffffffc0203738:	7902                	ld	s2,32(sp)
ffffffffc020373a:	69e2                	ld	s3,24(sp)
ffffffffc020373c:	6a42                	ld	s4,16(sp)
ffffffffc020373e:	6aa2                	ld	s5,8(sp)
ffffffffc0203740:	6121                	addi	sp,sp,64
ffffffffc0203742:	8082                	ret
        return -E_INVAL;
ffffffffc0203744:	5575                	li	a0,-3
ffffffffc0203746:	b7f5                	j	ffffffffc0203732 <mm_map+0x7a>
    assert(mm != NULL);
ffffffffc0203748:	00005697          	auipc	a3,0x5
ffffffffc020374c:	fe068693          	addi	a3,a3,-32 # ffffffffc0208728 <default_pmm_manager+0x898>
ffffffffc0203750:	00004617          	auipc	a2,0x4
ffffffffc0203754:	39060613          	addi	a2,a2,912 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203758:	0b300593          	li	a1,179
ffffffffc020375c:	00005517          	auipc	a0,0x5
ffffffffc0203760:	f4450513          	addi	a0,a0,-188 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203764:	cf3fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203768 <dup_mmap>:

//lab5  请补充你在lab5中的代码

int
dup_mmap(struct mm_struct *to, struct mm_struct *from)
{
ffffffffc0203768:	7139                	addi	sp,sp,-64
ffffffffc020376a:	f426                	sd	s1,40(sp)
    return listelm->prev;
ffffffffc020376c:	6184                	ld	s1,0(a1)
ffffffffc020376e:	fc06                	sd	ra,56(sp)
ffffffffc0203770:	f822                	sd	s0,48(sp)
ffffffffc0203772:	f04a                	sd	s2,32(sp)
ffffffffc0203774:	ec4e                	sd	s3,24(sp)
ffffffffc0203776:	e852                	sd	s4,16(sp)
ffffffffc0203778:	e456                	sd	s5,8(sp)
ffffffffc020377a:	e05a                	sd	s6,0(sp)
    list_entry_t *head = &from->mmap_list;
    // Insert highest addresses first so each new VMA goes at the head.
    for (list_entry_t *le = list_prev(head); le != head; le = list_prev(le))
ffffffffc020377c:	06958363          	beq	a1,s1,ffffffffc02037e2 <dup_mmap+0x7a>
ffffffffc0203780:	892e                	mv	s2,a1
ffffffffc0203782:	89aa                	mv	s3,a0
ffffffffc0203784:	a035                	j	ffffffffc02037b0 <dup_mmap+0x48>
        vma->vm_start = vm_start;
ffffffffc0203786:	01643423          	sd	s6,8(s0) # 1008 <_binary_obj___user_faultread_out_size-0x8f48>
        vma->vm_end = vm_end;
ffffffffc020378a:	01543823          	sd	s5,16(s0)
        vma->vm_flags = vm_flags;
ffffffffc020378e:	01442c23          	sw	s4,24(s0)
        struct vma_struct *src = le2vma(le, list_link);
        struct vma_struct *dst = vma_create(src->vm_start, src->vm_end, src->vm_flags);
        if (dst == NULL)
            return -E_NO_MEM;
        // Link before copying so exit_mmap also covers a partially copied VMA.
        insert_vma_struct(to, dst);
ffffffffc0203792:	e05ff0ef          	jal	ra,ffffffffc0203596 <insert_vma_struct>
        int ret = copy_range(to->pgdir, from->pgdir, dst->vm_start, dst->vm_end, 0);
ffffffffc0203796:	6814                	ld	a3,16(s0)
ffffffffc0203798:	6410                	ld	a2,8(s0)
ffffffffc020379a:	01893583          	ld	a1,24(s2)
ffffffffc020379e:	0189b503          	ld	a0,24(s3)
ffffffffc02037a2:	4701                	li	a4,0
ffffffffc02037a4:	a75ff0ef          	jal	ra,ffffffffc0203218 <copy_range>
        if (ret != 0)
ffffffffc02037a8:	e11d                	bnez	a0,ffffffffc02037ce <dup_mmap+0x66>
ffffffffc02037aa:	6084                	ld	s1,0(s1)
    for (list_entry_t *le = list_prev(head); le != head; le = list_prev(le))
ffffffffc02037ac:	02990b63          	beq	s2,s1,ffffffffc02037e2 <dup_mmap+0x7a>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02037b0:	03000513          	li	a0,48
        struct vma_struct *dst = vma_create(src->vm_start, src->vm_end, src->vm_flags);
ffffffffc02037b4:	fe84bb03          	ld	s6,-24(s1)
ffffffffc02037b8:	ff04ba83          	ld	s5,-16(s1)
ffffffffc02037bc:	ff84aa03          	lw	s4,-8(s1)
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02037c0:	b24fe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
ffffffffc02037c4:	842a                	mv	s0,a0
        insert_vma_struct(to, dst);
ffffffffc02037c6:	85a2                	mv	a1,s0
ffffffffc02037c8:	854e                	mv	a0,s3
    if (vma != NULL)
ffffffffc02037ca:	fc55                	bnez	s0,ffffffffc0203786 <dup_mmap+0x1e>
            return -E_NO_MEM;
ffffffffc02037cc:	5571                	li	a0,-4
            return ret;
    }
    return 0;
}
ffffffffc02037ce:	70e2                	ld	ra,56(sp)
ffffffffc02037d0:	7442                	ld	s0,48(sp)
ffffffffc02037d2:	74a2                	ld	s1,40(sp)
ffffffffc02037d4:	7902                	ld	s2,32(sp)
ffffffffc02037d6:	69e2                	ld	s3,24(sp)
ffffffffc02037d8:	6a42                	ld	s4,16(sp)
ffffffffc02037da:	6aa2                	ld	s5,8(sp)
ffffffffc02037dc:	6b02                	ld	s6,0(sp)
ffffffffc02037de:	6121                	addi	sp,sp,64
ffffffffc02037e0:	8082                	ret
    return 0;
ffffffffc02037e2:	4501                	li	a0,0
ffffffffc02037e4:	b7ed                	j	ffffffffc02037ce <dup_mmap+0x66>

ffffffffc02037e6 <exit_mmap>:

void exit_mmap(struct mm_struct *mm)
{
ffffffffc02037e6:	1101                	addi	sp,sp,-32
ffffffffc02037e8:	ec06                	sd	ra,24(sp)
ffffffffc02037ea:	e822                	sd	s0,16(sp)
ffffffffc02037ec:	e426                	sd	s1,8(sp)
ffffffffc02037ee:	e04a                	sd	s2,0(sp)
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc02037f0:	c531                	beqz	a0,ffffffffc020383c <exit_mmap+0x56>
ffffffffc02037f2:	591c                	lw	a5,48(a0)
ffffffffc02037f4:	84aa                	mv	s1,a0
ffffffffc02037f6:	e3b9                	bnez	a5,ffffffffc020383c <exit_mmap+0x56>
    return listelm->next;
ffffffffc02037f8:	6500                	ld	s0,8(a0)
    pde_t *pgdir = mm->pgdir;
ffffffffc02037fa:	01853903          	ld	s2,24(a0)
    list_entry_t *list = &(mm->mmap_list), *le = list;
    while ((le = list_next(le)) != list)
ffffffffc02037fe:	02850663          	beq	a0,s0,ffffffffc020382a <exit_mmap+0x44>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        unmap_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0203802:	ff043603          	ld	a2,-16(s0)
ffffffffc0203806:	fe843583          	ld	a1,-24(s0)
ffffffffc020380a:	854a                	mv	a0,s2
ffffffffc020380c:	feafe0ef          	jal	ra,ffffffffc0201ff6 <unmap_range>
ffffffffc0203810:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0203812:	fe8498e3          	bne	s1,s0,ffffffffc0203802 <exit_mmap+0x1c>
ffffffffc0203816:	6400                	ld	s0,8(s0)
    }
    while ((le = list_next(le)) != list)
ffffffffc0203818:	00848c63          	beq	s1,s0,ffffffffc0203830 <exit_mmap+0x4a>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        exit_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc020381c:	ff043603          	ld	a2,-16(s0)
ffffffffc0203820:	fe843583          	ld	a1,-24(s0)
ffffffffc0203824:	854a                	mv	a0,s2
ffffffffc0203826:	917fe0ef          	jal	ra,ffffffffc020213c <exit_range>
ffffffffc020382a:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc020382c:	fe8498e3          	bne	s1,s0,ffffffffc020381c <exit_mmap+0x36>
    }
}
ffffffffc0203830:	60e2                	ld	ra,24(sp)
ffffffffc0203832:	6442                	ld	s0,16(sp)
ffffffffc0203834:	64a2                	ld	s1,8(sp)
ffffffffc0203836:	6902                	ld	s2,0(sp)
ffffffffc0203838:	6105                	addi	sp,sp,32
ffffffffc020383a:	8082                	ret
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc020383c:	00005697          	auipc	a3,0x5
ffffffffc0203840:	efc68693          	addi	a3,a3,-260 # ffffffffc0208738 <default_pmm_manager+0x8a8>
ffffffffc0203844:	00004617          	auipc	a2,0x4
ffffffffc0203848:	29c60613          	addi	a2,a2,668 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020384c:	0e500593          	li	a1,229
ffffffffc0203850:	00005517          	auipc	a0,0x5
ffffffffc0203854:	e5050513          	addi	a0,a0,-432 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203858:	bfffc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc020385c <vmm_init>:
}

// vmm_init - initialize virtual memory management
//          - now just call check_vmm to check correctness of vmm
void vmm_init(void)
{
ffffffffc020385c:	7139                	addi	sp,sp,-64
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc020385e:	04000513          	li	a0,64
{
ffffffffc0203862:	fc06                	sd	ra,56(sp)
ffffffffc0203864:	f822                	sd	s0,48(sp)
ffffffffc0203866:	f426                	sd	s1,40(sp)
ffffffffc0203868:	f04a                	sd	s2,32(sp)
ffffffffc020386a:	ec4e                	sd	s3,24(sp)
ffffffffc020386c:	e852                	sd	s4,16(sp)
ffffffffc020386e:	e456                	sd	s5,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0203870:	a74fe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
    if (mm != NULL)
ffffffffc0203874:	2e050663          	beqz	a0,ffffffffc0203b60 <vmm_init+0x304>
ffffffffc0203878:	84aa                	mv	s1,a0
    elm->prev = elm->next = elm;
ffffffffc020387a:	e508                	sd	a0,8(a0)
ffffffffc020387c:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc020387e:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0203882:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0203886:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc020388a:	02053423          	sd	zero,40(a0)
ffffffffc020388e:	02052823          	sw	zero,48(a0)
ffffffffc0203892:	02053c23          	sd	zero,56(a0)
ffffffffc0203896:	03200413          	li	s0,50
ffffffffc020389a:	a811                	j	ffffffffc02038ae <vmm_init+0x52>
        vma->vm_start = vm_start;
ffffffffc020389c:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc020389e:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc02038a0:	00052c23          	sw	zero,24(a0)
    assert(mm != NULL);

    int step1 = 10, step2 = step1 * 10;

    int i;
    for (i = step1; i >= 1; i--)
ffffffffc02038a4:	146d                	addi	s0,s0,-5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc02038a6:	8526                	mv	a0,s1
ffffffffc02038a8:	cefff0ef          	jal	ra,ffffffffc0203596 <insert_vma_struct>
    for (i = step1; i >= 1; i--)
ffffffffc02038ac:	c80d                	beqz	s0,ffffffffc02038de <vmm_init+0x82>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02038ae:	03000513          	li	a0,48
ffffffffc02038b2:	a32fe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
ffffffffc02038b6:	85aa                	mv	a1,a0
ffffffffc02038b8:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc02038bc:	f165                	bnez	a0,ffffffffc020389c <vmm_init+0x40>
        assert(vma != NULL);
ffffffffc02038be:	00005697          	auipc	a3,0x5
ffffffffc02038c2:	01268693          	addi	a3,a3,18 # ffffffffc02088d0 <default_pmm_manager+0xa40>
ffffffffc02038c6:	00004617          	auipc	a2,0x4
ffffffffc02038ca:	21a60613          	addi	a2,a2,538 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02038ce:	12900593          	li	a1,297
ffffffffc02038d2:	00005517          	auipc	a0,0x5
ffffffffc02038d6:	dce50513          	addi	a0,a0,-562 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc02038da:	b7dfc0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc02038de:	03700413          	li	s0,55
    }

    for (i = step1 + 1; i <= step2; i++)
ffffffffc02038e2:	1f900913          	li	s2,505
ffffffffc02038e6:	a819                	j	ffffffffc02038fc <vmm_init+0xa0>
        vma->vm_start = vm_start;
ffffffffc02038e8:	e500                	sd	s0,8(a0)
        vma->vm_end = vm_end;
ffffffffc02038ea:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc02038ec:	00052c23          	sw	zero,24(a0)
    for (i = step1 + 1; i <= step2; i++)
ffffffffc02038f0:	0415                	addi	s0,s0,5
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc02038f2:	8526                	mv	a0,s1
ffffffffc02038f4:	ca3ff0ef          	jal	ra,ffffffffc0203596 <insert_vma_struct>
    for (i = step1 + 1; i <= step2; i++)
ffffffffc02038f8:	03240a63          	beq	s0,s2,ffffffffc020392c <vmm_init+0xd0>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02038fc:	03000513          	li	a0,48
ffffffffc0203900:	9e4fe0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
ffffffffc0203904:	85aa                	mv	a1,a0
ffffffffc0203906:	00240793          	addi	a5,s0,2
    if (vma != NULL)
ffffffffc020390a:	fd79                	bnez	a0,ffffffffc02038e8 <vmm_init+0x8c>
        assert(vma != NULL);
ffffffffc020390c:	00005697          	auipc	a3,0x5
ffffffffc0203910:	fc468693          	addi	a3,a3,-60 # ffffffffc02088d0 <default_pmm_manager+0xa40>
ffffffffc0203914:	00004617          	auipc	a2,0x4
ffffffffc0203918:	1cc60613          	addi	a2,a2,460 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020391c:	13000593          	li	a1,304
ffffffffc0203920:	00005517          	auipc	a0,0x5
ffffffffc0203924:	d8050513          	addi	a0,a0,-640 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203928:	b2ffc0ef          	jal	ra,ffffffffc0200456 <__panic>
    return listelm->next;
ffffffffc020392c:	649c                	ld	a5,8(s1)
ffffffffc020392e:	471d                	li	a4,7
    }

    list_entry_t *le = list_next(&(mm->mmap_list));

    for (i = 1; i <= step2; i++)
ffffffffc0203930:	1fb00593          	li	a1,507
    {
        assert(le != &(mm->mmap_list));
ffffffffc0203934:	16f48663          	beq	s1,a5,ffffffffc0203aa0 <vmm_init+0x244>
        struct vma_struct *mmap = le2vma(le, list_link);
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203938:	fe87b603          	ld	a2,-24(a5) # ffffffffffffefe8 <end+0x3fd36210>
ffffffffc020393c:	ffe70693          	addi	a3,a4,-2
ffffffffc0203940:	10d61063          	bne	a2,a3,ffffffffc0203a40 <vmm_init+0x1e4>
ffffffffc0203944:	ff07b683          	ld	a3,-16(a5)
ffffffffc0203948:	0ed71c63          	bne	a4,a3,ffffffffc0203a40 <vmm_init+0x1e4>
    for (i = 1; i <= step2; i++)
ffffffffc020394c:	0715                	addi	a4,a4,5
ffffffffc020394e:	679c                	ld	a5,8(a5)
ffffffffc0203950:	feb712e3          	bne	a4,a1,ffffffffc0203934 <vmm_init+0xd8>
ffffffffc0203954:	4a1d                	li	s4,7
ffffffffc0203956:	4415                	li	s0,5
        le = list_next(le);
    }

    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc0203958:	1f900a93          	li	s5,505
    {
        struct vma_struct *vma1 = find_vma(mm, i);
ffffffffc020395c:	85a2                	mv	a1,s0
ffffffffc020395e:	8526                	mv	a0,s1
ffffffffc0203960:	bf7ff0ef          	jal	ra,ffffffffc0203556 <find_vma>
ffffffffc0203964:	892a                	mv	s2,a0
        assert(vma1 != NULL);
ffffffffc0203966:	16050d63          	beqz	a0,ffffffffc0203ae0 <vmm_init+0x284>
        struct vma_struct *vma2 = find_vma(mm, i + 1);
ffffffffc020396a:	00140593          	addi	a1,s0,1
ffffffffc020396e:	8526                	mv	a0,s1
ffffffffc0203970:	be7ff0ef          	jal	ra,ffffffffc0203556 <find_vma>
ffffffffc0203974:	89aa                	mv	s3,a0
        assert(vma2 != NULL);
ffffffffc0203976:	14050563          	beqz	a0,ffffffffc0203ac0 <vmm_init+0x264>
        struct vma_struct *vma3 = find_vma(mm, i + 2);
ffffffffc020397a:	85d2                	mv	a1,s4
ffffffffc020397c:	8526                	mv	a0,s1
ffffffffc020397e:	bd9ff0ef          	jal	ra,ffffffffc0203556 <find_vma>
        assert(vma3 == NULL);
ffffffffc0203982:	16051f63          	bnez	a0,ffffffffc0203b00 <vmm_init+0x2a4>
        struct vma_struct *vma4 = find_vma(mm, i + 3);
ffffffffc0203986:	00340593          	addi	a1,s0,3
ffffffffc020398a:	8526                	mv	a0,s1
ffffffffc020398c:	bcbff0ef          	jal	ra,ffffffffc0203556 <find_vma>
        assert(vma4 == NULL);
ffffffffc0203990:	1a051863          	bnez	a0,ffffffffc0203b40 <vmm_init+0x2e4>
        struct vma_struct *vma5 = find_vma(mm, i + 4);
ffffffffc0203994:	00440593          	addi	a1,s0,4
ffffffffc0203998:	8526                	mv	a0,s1
ffffffffc020399a:	bbdff0ef          	jal	ra,ffffffffc0203556 <find_vma>
        assert(vma5 == NULL);
ffffffffc020399e:	18051163          	bnez	a0,ffffffffc0203b20 <vmm_init+0x2c4>

        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc02039a2:	00893783          	ld	a5,8(s2)
ffffffffc02039a6:	0a879d63          	bne	a5,s0,ffffffffc0203a60 <vmm_init+0x204>
ffffffffc02039aa:	01093783          	ld	a5,16(s2)
ffffffffc02039ae:	0b479963          	bne	a5,s4,ffffffffc0203a60 <vmm_init+0x204>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc02039b2:	0089b783          	ld	a5,8(s3)
ffffffffc02039b6:	0c879563          	bne	a5,s0,ffffffffc0203a80 <vmm_init+0x224>
ffffffffc02039ba:	0109b783          	ld	a5,16(s3)
ffffffffc02039be:	0d479163          	bne	a5,s4,ffffffffc0203a80 <vmm_init+0x224>
    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc02039c2:	0415                	addi	s0,s0,5
ffffffffc02039c4:	0a15                	addi	s4,s4,5
ffffffffc02039c6:	f9541be3          	bne	s0,s5,ffffffffc020395c <vmm_init+0x100>
ffffffffc02039ca:	4411                	li	s0,4
    }

    for (i = 4; i >= 0; i--)
ffffffffc02039cc:	597d                	li	s2,-1
    {
        struct vma_struct *vma_below_5 = find_vma(mm, i);
ffffffffc02039ce:	85a2                	mv	a1,s0
ffffffffc02039d0:	8526                	mv	a0,s1
ffffffffc02039d2:	b85ff0ef          	jal	ra,ffffffffc0203556 <find_vma>
ffffffffc02039d6:	0004059b          	sext.w	a1,s0
        if (vma_below_5 != NULL)
ffffffffc02039da:	c90d                	beqz	a0,ffffffffc0203a0c <vmm_init+0x1b0>
        {
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
ffffffffc02039dc:	6914                	ld	a3,16(a0)
ffffffffc02039de:	6510                	ld	a2,8(a0)
ffffffffc02039e0:	00005517          	auipc	a0,0x5
ffffffffc02039e4:	e7850513          	addi	a0,a0,-392 # ffffffffc0208858 <default_pmm_manager+0x9c8>
ffffffffc02039e8:	fb4fc0ef          	jal	ra,ffffffffc020019c <cprintf>
        }
        assert(vma_below_5 == NULL);
ffffffffc02039ec:	00005697          	auipc	a3,0x5
ffffffffc02039f0:	e9468693          	addi	a3,a3,-364 # ffffffffc0208880 <default_pmm_manager+0x9f0>
ffffffffc02039f4:	00004617          	auipc	a2,0x4
ffffffffc02039f8:	0ec60613          	addi	a2,a2,236 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02039fc:	15600593          	li	a1,342
ffffffffc0203a00:	00005517          	auipc	a0,0x5
ffffffffc0203a04:	ca050513          	addi	a0,a0,-864 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203a08:	a4ffc0ef          	jal	ra,ffffffffc0200456 <__panic>
    for (i = 4; i >= 0; i--)
ffffffffc0203a0c:	147d                	addi	s0,s0,-1
ffffffffc0203a0e:	fd2410e3          	bne	s0,s2,ffffffffc02039ce <vmm_init+0x172>
    }

    mm_destroy(mm);
ffffffffc0203a12:	8526                	mv	a0,s1
ffffffffc0203a14:	c53ff0ef          	jal	ra,ffffffffc0203666 <mm_destroy>

    cprintf("check_vma_struct() succeeded!\n");
ffffffffc0203a18:	00005517          	auipc	a0,0x5
ffffffffc0203a1c:	e8050513          	addi	a0,a0,-384 # ffffffffc0208898 <default_pmm_manager+0xa08>
ffffffffc0203a20:	f7cfc0ef          	jal	ra,ffffffffc020019c <cprintf>
}
ffffffffc0203a24:	7442                	ld	s0,48(sp)
ffffffffc0203a26:	70e2                	ld	ra,56(sp)
ffffffffc0203a28:	74a2                	ld	s1,40(sp)
ffffffffc0203a2a:	7902                	ld	s2,32(sp)
ffffffffc0203a2c:	69e2                	ld	s3,24(sp)
ffffffffc0203a2e:	6a42                	ld	s4,16(sp)
ffffffffc0203a30:	6aa2                	ld	s5,8(sp)
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203a32:	00005517          	auipc	a0,0x5
ffffffffc0203a36:	e8650513          	addi	a0,a0,-378 # ffffffffc02088b8 <default_pmm_manager+0xa28>
}
ffffffffc0203a3a:	6121                	addi	sp,sp,64
    cprintf("check_vmm() succeeded.\n");
ffffffffc0203a3c:	f60fc06f          	j	ffffffffc020019c <cprintf>
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0203a40:	00005697          	auipc	a3,0x5
ffffffffc0203a44:	d3068693          	addi	a3,a3,-720 # ffffffffc0208770 <default_pmm_manager+0x8e0>
ffffffffc0203a48:	00004617          	auipc	a2,0x4
ffffffffc0203a4c:	09860613          	addi	a2,a2,152 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203a50:	13a00593          	li	a1,314
ffffffffc0203a54:	00005517          	auipc	a0,0x5
ffffffffc0203a58:	c4c50513          	addi	a0,a0,-948 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203a5c:	9fbfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0203a60:	00005697          	auipc	a3,0x5
ffffffffc0203a64:	d9868693          	addi	a3,a3,-616 # ffffffffc02087f8 <default_pmm_manager+0x968>
ffffffffc0203a68:	00004617          	auipc	a2,0x4
ffffffffc0203a6c:	07860613          	addi	a2,a2,120 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203a70:	14b00593          	li	a1,331
ffffffffc0203a74:	00005517          	auipc	a0,0x5
ffffffffc0203a78:	c2c50513          	addi	a0,a0,-980 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203a7c:	9dbfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0203a80:	00005697          	auipc	a3,0x5
ffffffffc0203a84:	da868693          	addi	a3,a3,-600 # ffffffffc0208828 <default_pmm_manager+0x998>
ffffffffc0203a88:	00004617          	auipc	a2,0x4
ffffffffc0203a8c:	05860613          	addi	a2,a2,88 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203a90:	14c00593          	li	a1,332
ffffffffc0203a94:	00005517          	auipc	a0,0x5
ffffffffc0203a98:	c0c50513          	addi	a0,a0,-1012 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203a9c:	9bbfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(le != &(mm->mmap_list));
ffffffffc0203aa0:	00005697          	auipc	a3,0x5
ffffffffc0203aa4:	cb868693          	addi	a3,a3,-840 # ffffffffc0208758 <default_pmm_manager+0x8c8>
ffffffffc0203aa8:	00004617          	auipc	a2,0x4
ffffffffc0203aac:	03860613          	addi	a2,a2,56 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203ab0:	13800593          	li	a1,312
ffffffffc0203ab4:	00005517          	auipc	a0,0x5
ffffffffc0203ab8:	bec50513          	addi	a0,a0,-1044 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203abc:	99bfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma2 != NULL);
ffffffffc0203ac0:	00005697          	auipc	a3,0x5
ffffffffc0203ac4:	cf868693          	addi	a3,a3,-776 # ffffffffc02087b8 <default_pmm_manager+0x928>
ffffffffc0203ac8:	00004617          	auipc	a2,0x4
ffffffffc0203acc:	01860613          	addi	a2,a2,24 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203ad0:	14300593          	li	a1,323
ffffffffc0203ad4:	00005517          	auipc	a0,0x5
ffffffffc0203ad8:	bcc50513          	addi	a0,a0,-1076 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203adc:	97bfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma1 != NULL);
ffffffffc0203ae0:	00005697          	auipc	a3,0x5
ffffffffc0203ae4:	cc868693          	addi	a3,a3,-824 # ffffffffc02087a8 <default_pmm_manager+0x918>
ffffffffc0203ae8:	00004617          	auipc	a2,0x4
ffffffffc0203aec:	ff860613          	addi	a2,a2,-8 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203af0:	14100593          	li	a1,321
ffffffffc0203af4:	00005517          	auipc	a0,0x5
ffffffffc0203af8:	bac50513          	addi	a0,a0,-1108 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203afc:	95bfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma3 == NULL);
ffffffffc0203b00:	00005697          	auipc	a3,0x5
ffffffffc0203b04:	cc868693          	addi	a3,a3,-824 # ffffffffc02087c8 <default_pmm_manager+0x938>
ffffffffc0203b08:	00004617          	auipc	a2,0x4
ffffffffc0203b0c:	fd860613          	addi	a2,a2,-40 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203b10:	14500593          	li	a1,325
ffffffffc0203b14:	00005517          	auipc	a0,0x5
ffffffffc0203b18:	b8c50513          	addi	a0,a0,-1140 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203b1c:	93bfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma5 == NULL);
ffffffffc0203b20:	00005697          	auipc	a3,0x5
ffffffffc0203b24:	cc868693          	addi	a3,a3,-824 # ffffffffc02087e8 <default_pmm_manager+0x958>
ffffffffc0203b28:	00004617          	auipc	a2,0x4
ffffffffc0203b2c:	fb860613          	addi	a2,a2,-72 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203b30:	14900593          	li	a1,329
ffffffffc0203b34:	00005517          	auipc	a0,0x5
ffffffffc0203b38:	b6c50513          	addi	a0,a0,-1172 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203b3c:	91bfc0ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(vma4 == NULL);
ffffffffc0203b40:	00005697          	auipc	a3,0x5
ffffffffc0203b44:	c9868693          	addi	a3,a3,-872 # ffffffffc02087d8 <default_pmm_manager+0x948>
ffffffffc0203b48:	00004617          	auipc	a2,0x4
ffffffffc0203b4c:	f9860613          	addi	a2,a2,-104 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203b50:	14700593          	li	a1,327
ffffffffc0203b54:	00005517          	auipc	a0,0x5
ffffffffc0203b58:	b4c50513          	addi	a0,a0,-1204 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203b5c:	8fbfc0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(mm != NULL);
ffffffffc0203b60:	00005697          	auipc	a3,0x5
ffffffffc0203b64:	bc868693          	addi	a3,a3,-1080 # ffffffffc0208728 <default_pmm_manager+0x898>
ffffffffc0203b68:	00004617          	auipc	a2,0x4
ffffffffc0203b6c:	f7860613          	addi	a2,a2,-136 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0203b70:	12100593          	li	a1,289
ffffffffc0203b74:	00005517          	auipc	a0,0x5
ffffffffc0203b78:	b2c50513          	addi	a0,a0,-1236 # ffffffffc02086a0 <default_pmm_manager+0x810>
ffffffffc0203b7c:	8dbfc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203b80 <user_mem_check>:
}
bool user_mem_check(struct mm_struct *mm, uintptr_t addr, size_t len, bool write)
{
ffffffffc0203b80:	7179                	addi	sp,sp,-48
ffffffffc0203b82:	f022                	sd	s0,32(sp)
ffffffffc0203b84:	f406                	sd	ra,40(sp)
ffffffffc0203b86:	ec26                	sd	s1,24(sp)
ffffffffc0203b88:	e84a                	sd	s2,16(sp)
ffffffffc0203b8a:	e44e                	sd	s3,8(sp)
ffffffffc0203b8c:	e052                	sd	s4,0(sp)
ffffffffc0203b8e:	842e                	mv	s0,a1
    if (mm != NULL)
ffffffffc0203b90:	c135                	beqz	a0,ffffffffc0203bf4 <user_mem_check+0x74>
    {
        if (!USER_ACCESS(addr, addr + len))
ffffffffc0203b92:	002007b7          	lui	a5,0x200
ffffffffc0203b96:	04f5e663          	bltu	a1,a5,ffffffffc0203be2 <user_mem_check+0x62>
ffffffffc0203b9a:	00c584b3          	add	s1,a1,a2
ffffffffc0203b9e:	0495f263          	bgeu	a1,s1,ffffffffc0203be2 <user_mem_check+0x62>
ffffffffc0203ba2:	4785                	li	a5,1
ffffffffc0203ba4:	07fe                	slli	a5,a5,0x1f
ffffffffc0203ba6:	0297ee63          	bltu	a5,s1,ffffffffc0203be2 <user_mem_check+0x62>
ffffffffc0203baa:	892a                	mv	s2,a0
ffffffffc0203bac:	89b6                	mv	s3,a3
            {
                return 0;
            }
            if (write && (vma->vm_flags & VM_STACK))
            {
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203bae:	6a05                	lui	s4,0x1
ffffffffc0203bb0:	a821                	j	ffffffffc0203bc8 <user_mem_check+0x48>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203bb2:	0027f693          	andi	a3,a5,2
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203bb6:	9752                	add	a4,a4,s4
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203bb8:	8ba1                	andi	a5,a5,8
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203bba:	c685                	beqz	a3,ffffffffc0203be2 <user_mem_check+0x62>
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc0203bbc:	c399                	beqz	a5,ffffffffc0203bc2 <user_mem_check+0x42>
                if (start < vma->vm_start + PGSIZE)
ffffffffc0203bbe:	02e46263          	bltu	s0,a4,ffffffffc0203be2 <user_mem_check+0x62>
                { // check stack start & size
                    return 0;
                }
            }
            start = vma->vm_end;
ffffffffc0203bc2:	6900                	ld	s0,16(a0)
        while (start < end)
ffffffffc0203bc4:	04947663          	bgeu	s0,s1,ffffffffc0203c10 <user_mem_check+0x90>
            if ((vma = find_vma(mm, start)) == NULL || start < vma->vm_start)
ffffffffc0203bc8:	85a2                	mv	a1,s0
ffffffffc0203bca:	854a                	mv	a0,s2
ffffffffc0203bcc:	98bff0ef          	jal	ra,ffffffffc0203556 <find_vma>
ffffffffc0203bd0:	c909                	beqz	a0,ffffffffc0203be2 <user_mem_check+0x62>
ffffffffc0203bd2:	6518                	ld	a4,8(a0)
ffffffffc0203bd4:	00e46763          	bltu	s0,a4,ffffffffc0203be2 <user_mem_check+0x62>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0203bd8:	4d1c                	lw	a5,24(a0)
ffffffffc0203bda:	fc099ce3          	bnez	s3,ffffffffc0203bb2 <user_mem_check+0x32>
ffffffffc0203bde:	8b85                	andi	a5,a5,1
ffffffffc0203be0:	f3ed                	bnez	a5,ffffffffc0203bc2 <user_mem_check+0x42>
            return 0;
ffffffffc0203be2:	4501                	li	a0,0
        }
        return 1;
    }
    return KERN_ACCESS(addr, addr + len);
}
ffffffffc0203be4:	70a2                	ld	ra,40(sp)
ffffffffc0203be6:	7402                	ld	s0,32(sp)
ffffffffc0203be8:	64e2                	ld	s1,24(sp)
ffffffffc0203bea:	6942                	ld	s2,16(sp)
ffffffffc0203bec:	69a2                	ld	s3,8(sp)
ffffffffc0203bee:	6a02                	ld	s4,0(sp)
ffffffffc0203bf0:	6145                	addi	sp,sp,48
ffffffffc0203bf2:	8082                	ret
    return KERN_ACCESS(addr, addr + len);
ffffffffc0203bf4:	c02007b7          	lui	a5,0xc0200
ffffffffc0203bf8:	4501                	li	a0,0
ffffffffc0203bfa:	fef5e5e3          	bltu	a1,a5,ffffffffc0203be4 <user_mem_check+0x64>
ffffffffc0203bfe:	962e                	add	a2,a2,a1
ffffffffc0203c00:	fec5f2e3          	bgeu	a1,a2,ffffffffc0203be4 <user_mem_check+0x64>
ffffffffc0203c04:	c8000537          	lui	a0,0xc8000
ffffffffc0203c08:	0505                	addi	a0,a0,1
ffffffffc0203c0a:	00a63533          	sltu	a0,a2,a0
ffffffffc0203c0e:	bfd9                	j	ffffffffc0203be4 <user_mem_check+0x64>
        return 1;
ffffffffc0203c10:	4505                	li	a0,1
ffffffffc0203c12:	bfc9                	j	ffffffffc0203be4 <user_mem_check+0x64>

ffffffffc0203c14 <kernel_thread_entry>:
.text
.globl kernel_thread_entry
kernel_thread_entry:        # void kernel_thread(void)
	move a0, s1
ffffffffc0203c14:	8526                	mv	a0,s1
	jalr s0
ffffffffc0203c16:	9402                	jalr	s0

	jal do_exit
ffffffffc0203c18:	680000ef          	jal	ra,ffffffffc0204298 <do_exit>

ffffffffc0203c1c <managed_page_refs>:
// page tables without counting that allocator cache as a process resource.
static size_t
managed_page_refs(void)
{
    size_t refs = 0;
    for (size_t i = 0; i < npage - nbase; ++i)
ffffffffc0203c1c:	000c5717          	auipc	a4,0xc5
ffffffffc0203c20:	16c73703          	ld	a4,364(a4) # ffffffffc02c8d88 <npage>
ffffffffc0203c24:	00006797          	auipc	a5,0x6
ffffffffc0203c28:	65c7b783          	ld	a5,1628(a5) # ffffffffc020a280 <nbase>
ffffffffc0203c2c:	40f70533          	sub	a0,a4,a5
ffffffffc0203c30:	02f70063          	beq	a4,a5,ffffffffc0203c50 <managed_page_refs+0x34>
ffffffffc0203c34:	051a                	slli	a0,a0,0x6
ffffffffc0203c36:	000c5797          	auipc	a5,0xc5
ffffffffc0203c3a:	15a7b783          	ld	a5,346(a5) # ffffffffc02c8d90 <pages>
ffffffffc0203c3e:	00f506b3          	add	a3,a0,a5
    size_t refs = 0;
ffffffffc0203c42:	4501                	li	a0,0
        refs += page_ref(&pages[i]);
ffffffffc0203c44:	4398                	lw	a4,0(a5)
    for (size_t i = 0; i < npage - nbase; ++i)
ffffffffc0203c46:	04078793          	addi	a5,a5,64
        refs += page_ref(&pages[i]);
ffffffffc0203c4a:	953a                	add	a0,a0,a4
    for (size_t i = 0; i < npage - nbase; ++i)
ffffffffc0203c4c:	fef69ce3          	bne	a3,a5,ffffffffc0203c44 <managed_page_refs+0x28>
    return refs;
}
ffffffffc0203c50:	8082                	ret

ffffffffc0203c52 <proc_buffer_access>:
{
ffffffffc0203c52:	7179                	addi	sp,sp,-48
ffffffffc0203c54:	f022                	sd	s0,32(sp)
ffffffffc0203c56:	e84a                	sd	s2,16(sp)
ffffffffc0203c58:	e44e                	sd	s3,8(sp)
ffffffffc0203c5a:	e052                	sd	s4,0(sp)
ffffffffc0203c5c:	f406                	sd	ra,40(sp)
ffffffffc0203c5e:	ec26                	sd	s1,24(sp)
ffffffffc0203c60:	89aa                	mv	s3,a0
ffffffffc0203c62:	892e                	mv	s2,a1
ffffffffc0203c64:	8a32                	mv	s4,a2
ffffffffc0203c66:	8436                	mv	s0,a3
    if (!user_mem_check(mm, addr, size, write))
ffffffffc0203c68:	f19ff0ef          	jal	ra,ffffffffc0203b80 <user_mem_check>
ffffffffc0203c6c:	cd05                	beqz	a0,ffffffffc0203ca4 <proc_buffer_access+0x52>
    if (mm != NULL)
ffffffffc0203c6e:	04098463          	beqz	s3,ffffffffc0203cb6 <proc_buffer_access+0x64>
        uintptr_t mask = PTE_V | PTE_U | (write ? PTE_W : PTE_R);
ffffffffc0203c72:	44d5                	li	s1,21
ffffffffc0203c74:	e011                	bnez	s0,ffffffffc0203c78 <proc_buffer_access+0x26>
ffffffffc0203c76:	44cd                	li	s1,19
        for (uintptr_t va = ROUNDDOWN(addr, PGSIZE); va < addr + size; va += PGSIZE)
ffffffffc0203c78:	747d                	lui	s0,0xfffff
ffffffffc0203c7a:	00897433          	and	s0,s2,s0
ffffffffc0203c7e:	9952                	add	s2,s2,s4
ffffffffc0203c80:	03247b63          	bgeu	s0,s2,ffffffffc0203cb6 <proc_buffer_access+0x64>
ffffffffc0203c84:	6a05                	lui	s4,0x1
ffffffffc0203c86:	a039                	j	ffffffffc0203c94 <proc_buffer_access+0x42>
            if (pte == NULL || (*pte & mask) != mask)
ffffffffc0203c88:	611c                	ld	a5,0(a0)
ffffffffc0203c8a:	8fe5                	and	a5,a5,s1
ffffffffc0203c8c:	00979c63          	bne	a5,s1,ffffffffc0203ca4 <proc_buffer_access+0x52>
        for (uintptr_t va = ROUNDDOWN(addr, PGSIZE); va < addr + size; va += PGSIZE)
ffffffffc0203c90:	03247363          	bgeu	s0,s2,ffffffffc0203cb6 <proc_buffer_access+0x64>
            pte_t *pte = get_pte(mm->pgdir, va, 0);
ffffffffc0203c94:	0189b503          	ld	a0,24(s3)
ffffffffc0203c98:	85a2                	mv	a1,s0
ffffffffc0203c9a:	4601                	li	a2,0
ffffffffc0203c9c:	8defe0ef          	jal	ra,ffffffffc0201d7a <get_pte>
        for (uintptr_t va = ROUNDDOWN(addr, PGSIZE); va < addr + size; va += PGSIZE)
ffffffffc0203ca0:	9452                	add	s0,s0,s4
            if (pte == NULL || (*pte & mask) != mask)
ffffffffc0203ca2:	f17d                	bnez	a0,ffffffffc0203c88 <proc_buffer_access+0x36>
}
ffffffffc0203ca4:	70a2                	ld	ra,40(sp)
ffffffffc0203ca6:	7402                	ld	s0,32(sp)
ffffffffc0203ca8:	64e2                	ld	s1,24(sp)
ffffffffc0203caa:	6942                	ld	s2,16(sp)
ffffffffc0203cac:	69a2                	ld	s3,8(sp)
ffffffffc0203cae:	6a02                	ld	s4,0(sp)
        return 0;
ffffffffc0203cb0:	4501                	li	a0,0
}
ffffffffc0203cb2:	6145                	addi	sp,sp,48
ffffffffc0203cb4:	8082                	ret
ffffffffc0203cb6:	70a2                	ld	ra,40(sp)
ffffffffc0203cb8:	7402                	ld	s0,32(sp)
ffffffffc0203cba:	64e2                	ld	s1,24(sp)
ffffffffc0203cbc:	6942                	ld	s2,16(sp)
ffffffffc0203cbe:	69a2                	ld	s3,8(sp)
ffffffffc0203cc0:	6a02                	ld	s4,0(sp)
    return 1;
ffffffffc0203cc2:	4505                	li	a0,1
}
ffffffffc0203cc4:	6145                	addi	sp,sp,48
ffffffffc0203cc6:	8082                	ret

ffffffffc0203cc8 <alloc_proc>:
{
ffffffffc0203cc8:	1141                	addi	sp,sp,-16
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc0203cca:	15000513          	li	a0,336
{
ffffffffc0203cce:	e022                	sd	s0,0(sp)
ffffffffc0203cd0:	e406                	sd	ra,8(sp)
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc0203cd2:	e13fd0ef          	jal	ra,ffffffffc0201ae4 <kmalloc>
ffffffffc0203cd6:	842a                	mv	s0,a0
    if (proc != NULL)
ffffffffc0203cd8:	c521                	beqz	a0,ffffffffc0203d20 <alloc_proc+0x58>
        memset(proc, 0, sizeof(*proc));
ffffffffc0203cda:	15000613          	li	a2,336
ffffffffc0203cde:	4581                	li	a1,0
ffffffffc0203ce0:	3be030ef          	jal	ra,ffffffffc020709e <memset>
        proc->state = PROC_UNINIT;
ffffffffc0203ce4:	57fd                	li	a5,-1
ffffffffc0203ce6:	1782                	slli	a5,a5,0x20
ffffffffc0203ce8:	e01c                	sd	a5,0(s0)
        list_init(&proc->run_link);
ffffffffc0203cea:	11040793          	addi	a5,s0,272 # fffffffffffff110 <end+0x3fd36338>
    elm->prev = elm->next = elm;
ffffffffc0203cee:	10f43c23          	sd	a5,280(s0)
ffffffffc0203cf2:	10f43823          	sd	a5,272(s0)
        proc->lab6_stride = 0;
ffffffffc0203cf6:	4785                	li	a5,1
        proc->pgdir = boot_pgdir_pa;
ffffffffc0203cf8:	000c5717          	auipc	a4,0xc5
ffffffffc0203cfc:	08073703          	ld	a4,128(a4) # ffffffffc02c8d78 <boot_pgdir_pa>
        proc->lab6_stride = 0;
ffffffffc0203d00:	1782                	slli	a5,a5,0x20
        proc->pgdir = boot_pgdir_pa;
ffffffffc0203d02:	f458                	sd	a4,168(s0)
        proc->rq = NULL;
ffffffffc0203d04:	10043423          	sd	zero,264(s0)
        proc->time_slice = 0;
ffffffffc0203d08:	12042023          	sw	zero,288(s0)
     compare_f comp) __attribute__((always_inline));

static inline void
skew_heap_init(skew_heap_entry_t *a)
{
     a->left = a->right = a->parent = NULL;
ffffffffc0203d0c:	12043423          	sd	zero,296(s0)
ffffffffc0203d10:	12043823          	sd	zero,304(s0)
ffffffffc0203d14:	12043c23          	sd	zero,312(s0)
        proc->lab6_stride = 0;
ffffffffc0203d18:	14f43023          	sd	a5,320(s0)
        proc->sjf_burst_ticks = 0;
ffffffffc0203d1c:	14042423          	sw	zero,328(s0)
}
ffffffffc0203d20:	60a2                	ld	ra,8(sp)
ffffffffc0203d22:	8522                	mv	a0,s0
ffffffffc0203d24:	6402                	ld	s0,0(sp)
ffffffffc0203d26:	0141                	addi	sp,sp,16
ffffffffc0203d28:	8082                	ret

ffffffffc0203d2a <forkret>:
    forkrets(current->tf);
ffffffffc0203d2a:	000c5797          	auipc	a5,0xc5
ffffffffc0203d2e:	07e7b783          	ld	a5,126(a5) # ffffffffc02c8da8 <current>
ffffffffc0203d32:	73c8                	ld	a0,160(a5)
ffffffffc0203d34:	8f2fd06f          	j	ffffffffc0200e26 <forkrets>

ffffffffc0203d38 <put_pgdir>:
    return pa2page(PADDR(kva));
ffffffffc0203d38:	6d14                	ld	a3,24(a0)
{
ffffffffc0203d3a:	1141                	addi	sp,sp,-16
ffffffffc0203d3c:	e406                	sd	ra,8(sp)
ffffffffc0203d3e:	c02007b7          	lui	a5,0xc0200
ffffffffc0203d42:	02f6ee63          	bltu	a3,a5,ffffffffc0203d7e <put_pgdir+0x46>
ffffffffc0203d46:	000c5517          	auipc	a0,0xc5
ffffffffc0203d4a:	05a53503          	ld	a0,90(a0) # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0203d4e:	8e89                	sub	a3,a3,a0
    if (PPN(pa) >= npage)
ffffffffc0203d50:	82b1                	srli	a3,a3,0xc
ffffffffc0203d52:	000c5797          	auipc	a5,0xc5
ffffffffc0203d56:	0367b783          	ld	a5,54(a5) # ffffffffc02c8d88 <npage>
ffffffffc0203d5a:	02f6fe63          	bgeu	a3,a5,ffffffffc0203d96 <put_pgdir+0x5e>
    return &pages[PPN(pa) - nbase];
ffffffffc0203d5e:	00006517          	auipc	a0,0x6
ffffffffc0203d62:	52253503          	ld	a0,1314(a0) # ffffffffc020a280 <nbase>
}
ffffffffc0203d66:	60a2                	ld	ra,8(sp)
ffffffffc0203d68:	8e89                	sub	a3,a3,a0
ffffffffc0203d6a:	069a                	slli	a3,a3,0x6
    free_page(kva2page(mm->pgdir));
ffffffffc0203d6c:	000c5517          	auipc	a0,0xc5
ffffffffc0203d70:	02453503          	ld	a0,36(a0) # ffffffffc02c8d90 <pages>
ffffffffc0203d74:	4585                	li	a1,1
ffffffffc0203d76:	9536                	add	a0,a0,a3
}
ffffffffc0203d78:	0141                	addi	sp,sp,16
    free_page(kva2page(mm->pgdir));
ffffffffc0203d7a:	f87fd06f          	j	ffffffffc0201d00 <free_pages>
    return pa2page(PADDR(kva));
ffffffffc0203d7e:	00004617          	auipc	a2,0x4
ffffffffc0203d82:	1f260613          	addi	a2,a2,498 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0203d86:	07700593          	li	a1,119
ffffffffc0203d8a:	00004517          	auipc	a0,0x4
ffffffffc0203d8e:	16650513          	addi	a0,a0,358 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0203d92:	ec4fc0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0203d96:	00004617          	auipc	a2,0x4
ffffffffc0203d9a:	20260613          	addi	a2,a2,514 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc0203d9e:	06900593          	li	a1,105
ffffffffc0203da2:	00004517          	auipc	a0,0x4
ffffffffc0203da6:	14e50513          	addi	a0,a0,334 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0203daa:	eacfc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0203dae <do_fork>:
{
ffffffffc0203dae:	7119                	addi	sp,sp,-128
ffffffffc0203db0:	ecce                	sd	s3,88(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc0203db2:	000c5997          	auipc	s3,0xc5
ffffffffc0203db6:	00e98993          	addi	s3,s3,14 # ffffffffc02c8dc0 <nr_process>
ffffffffc0203dba:	0009a703          	lw	a4,0(s3)
{
ffffffffc0203dbe:	fc86                	sd	ra,120(sp)
ffffffffc0203dc0:	f8a2                	sd	s0,112(sp)
ffffffffc0203dc2:	f4a6                	sd	s1,104(sp)
ffffffffc0203dc4:	f0ca                	sd	s2,96(sp)
ffffffffc0203dc6:	e8d2                	sd	s4,80(sp)
ffffffffc0203dc8:	e4d6                	sd	s5,72(sp)
ffffffffc0203dca:	e0da                	sd	s6,64(sp)
ffffffffc0203dcc:	fc5e                	sd	s7,56(sp)
ffffffffc0203dce:	f862                	sd	s8,48(sp)
ffffffffc0203dd0:	f466                	sd	s9,40(sp)
ffffffffc0203dd2:	f06a                	sd	s10,32(sp)
ffffffffc0203dd4:	ec6e                	sd	s11,24(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc0203dd6:	6785                	lui	a5,0x1
ffffffffc0203dd8:	3cf75063          	bge	a4,a5,ffffffffc0204198 <do_fork+0x3ea>
ffffffffc0203ddc:	84aa                	mv	s1,a0
ffffffffc0203dde:	892e                	mv	s2,a1
ffffffffc0203de0:	8432                	mv	s0,a2
    struct proc_struct *proc = alloc_proc();
ffffffffc0203de2:	ee7ff0ef          	jal	ra,ffffffffc0203cc8 <alloc_proc>
ffffffffc0203de6:	8aaa                	mv	s5,a0
    if (proc == NULL)
ffffffffc0203de8:	3c050463          	beqz	a0,ffffffffc02041b0 <do_fork+0x402>
    proc->parent = current;
ffffffffc0203dec:	000c5b97          	auipc	s7,0xc5
ffffffffc0203df0:	fbcb8b93          	addi	s7,s7,-68 # ffffffffc02c8da8 <current>
ffffffffc0203df4:	000bb783          	ld	a5,0(s7)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0203df8:	4509                	li	a0,2
    proc->parent = current;
ffffffffc0203dfa:	02fab023          	sd	a5,32(s5)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0203dfe:	ec5fd0ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
    if (page != NULL)
ffffffffc0203e02:	38050963          	beqz	a0,ffffffffc0204194 <do_fork+0x3e6>
    return page - pages + nbase;
ffffffffc0203e06:	000c5c17          	auipc	s8,0xc5
ffffffffc0203e0a:	f8ac0c13          	addi	s8,s8,-118 # ffffffffc02c8d90 <pages>
ffffffffc0203e0e:	000c3683          	ld	a3,0(s8)
ffffffffc0203e12:	00006a17          	auipc	s4,0x6
ffffffffc0203e16:	46ea0a13          	addi	s4,s4,1134 # ffffffffc020a280 <nbase>
ffffffffc0203e1a:	000a3703          	ld	a4,0(s4)
ffffffffc0203e1e:	40d506b3          	sub	a3,a0,a3
    return KADDR(page2pa(page));
ffffffffc0203e22:	000c5c97          	auipc	s9,0xc5
ffffffffc0203e26:	f66c8c93          	addi	s9,s9,-154 # ffffffffc02c8d88 <npage>
    return page - pages + nbase;
ffffffffc0203e2a:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0203e2c:	5b7d                	li	s6,-1
ffffffffc0203e2e:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0203e32:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0203e34:	00cb5b13          	srli	s6,s6,0xc
ffffffffc0203e38:	0166f633          	and	a2,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0203e3c:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0203e3e:	38f67863          	bgeu	a2,a5,ffffffffc02041ce <do_fork+0x420>
    struct mm_struct *from = current->mm;
ffffffffc0203e42:	000bb603          	ld	a2,0(s7)
ffffffffc0203e46:	000c5d17          	auipc	s10,0xc5
ffffffffc0203e4a:	f5ad0d13          	addi	s10,s10,-166 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0203e4e:	000d3783          	ld	a5,0(s10)
ffffffffc0203e52:	02863d83          	ld	s11,40(a2)
ffffffffc0203e56:	96be                	add	a3,a3,a5
        proc->kstack = (uintptr_t)page2kva(page);
ffffffffc0203e58:	00dab823          	sd	a3,16(s5)
    if (from == NULL)
ffffffffc0203e5c:	020d8a63          	beqz	s11,ffffffffc0203e90 <do_fork+0xe2>
    if (!(clone_flags & CLONE_VM))
ffffffffc0203e60:	1004f493          	andi	s1,s1,256
ffffffffc0203e64:	14048163          	beqz	s1,ffffffffc0203fa6 <do_fork+0x1f8>
}

static inline int
mm_count_inc(struct mm_struct *mm)
{
    mm->mm_count += 1;
ffffffffc0203e68:	030da703          	lw	a4,48(s11)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0203e6c:	018db783          	ld	a5,24(s11)
ffffffffc0203e70:	c02006b7          	lui	a3,0xc0200
ffffffffc0203e74:	2705                	addiw	a4,a4,1
ffffffffc0203e76:	02eda823          	sw	a4,48(s11)
    proc->mm = mm;
ffffffffc0203e7a:	03bab423          	sd	s11,40(s5)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0203e7e:	36d7e463          	bltu	a5,a3,ffffffffc02041e6 <do_fork+0x438>
ffffffffc0203e82:	000d3703          	ld	a4,0(s10)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc0203e86:	010ab683          	ld	a3,16(s5)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0203e8a:	8f99                	sub	a5,a5,a4
ffffffffc0203e8c:	0afab423          	sd	a5,168(s5)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc0203e90:	6789                	lui	a5,0x2
ffffffffc0203e92:	ee078793          	addi	a5,a5,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x8070>
ffffffffc0203e96:	96be                	add	a3,a3,a5
    if (stack == 0 && !(tf->status & SSTATUS_SPP))
ffffffffc0203e98:	04091663          	bnez	s2,ffffffffc0203ee4 <do_fork+0x136>
ffffffffc0203e9c:	10043783          	ld	a5,256(s0)
ffffffffc0203ea0:	1007f793          	andi	a5,a5,256
ffffffffc0203ea4:	28079363          	bnez	a5,ffffffffc020412a <do_fork+0x37c>
        stack = tf->gpr.sp;
ffffffffc0203ea8:	01043903          	ld	s2,16(s0)
    *proc->tf = *tf;
ffffffffc0203eac:	87a2                	mv	a5,s0
ffffffffc0203eae:	8736                	mv	a4,a3
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc0203eb0:	0adab023          	sd	a3,160(s5)
    *proc->tf = *tf;
ffffffffc0203eb4:	12040893          	addi	a7,s0,288
ffffffffc0203eb8:	0007b803          	ld	a6,0(a5)
ffffffffc0203ebc:	6788                	ld	a0,8(a5)
ffffffffc0203ebe:	6b8c                	ld	a1,16(a5)
ffffffffc0203ec0:	6f90                	ld	a2,24(a5)
ffffffffc0203ec2:	01073023          	sd	a6,0(a4)
ffffffffc0203ec6:	e708                	sd	a0,8(a4)
ffffffffc0203ec8:	eb0c                	sd	a1,16(a4)
ffffffffc0203eca:	ef10                	sd	a2,24(a4)
ffffffffc0203ecc:	02078793          	addi	a5,a5,32
ffffffffc0203ed0:	02070713          	addi	a4,a4,32
ffffffffc0203ed4:	ff1792e3          	bne	a5,a7,ffffffffc0203eb8 <do_fork+0x10a>
    proc->tf->gpr.a0 = 0;
ffffffffc0203ed8:	0406b823          	sd	zero,80(a3) # ffffffffc0200050 <kern_init+0x6>
    proc->tf->gpr.sp = stack == 0 ? (uintptr_t)proc->tf : stack;
ffffffffc0203edc:	02091963          	bnez	s2,ffffffffc0203f0e <do_fork+0x160>
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc0203ee0:	8936                	mv	s2,a3
ffffffffc0203ee2:	a035                	j	ffffffffc0203f0e <do_fork+0x160>
ffffffffc0203ee4:	0adab023          	sd	a3,160(s5)
    *proc->tf = *tf;
ffffffffc0203ee8:	87b6                	mv	a5,a3
ffffffffc0203eea:	12040813          	addi	a6,s0,288
ffffffffc0203eee:	6008                	ld	a0,0(s0)
ffffffffc0203ef0:	640c                	ld	a1,8(s0)
ffffffffc0203ef2:	6810                	ld	a2,16(s0)
ffffffffc0203ef4:	6c18                	ld	a4,24(s0)
ffffffffc0203ef6:	e388                	sd	a0,0(a5)
ffffffffc0203ef8:	e78c                	sd	a1,8(a5)
ffffffffc0203efa:	eb90                	sd	a2,16(a5)
ffffffffc0203efc:	ef98                	sd	a4,24(a5)
ffffffffc0203efe:	02040413          	addi	s0,s0,32
ffffffffc0203f02:	02078793          	addi	a5,a5,32
ffffffffc0203f06:	ff0414e3          	bne	s0,a6,ffffffffc0203eee <do_fork+0x140>
    proc->tf->gpr.a0 = 0;
ffffffffc0203f0a:	0406b823          	sd	zero,80(a3)
    proc->tf->gpr.sp = stack == 0 ? (uintptr_t)proc->tf : stack;
ffffffffc0203f0e:	0126b823          	sd	s2,16(a3)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc0203f12:	00000797          	auipc	a5,0x0
ffffffffc0203f16:	e1878793          	addi	a5,a5,-488 # ffffffffc0203d2a <forkret>
    proc->context.sp = (uintptr_t)proc->tf;
ffffffffc0203f1a:	02dabc23          	sd	a3,56(s5)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc0203f1e:	02fab823          	sd	a5,48(s5)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203f22:	100027f3          	csrr	a5,sstatus
ffffffffc0203f26:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0203f28:	4901                	li	s2,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203f2a:	22079763          	bnez	a5,ffffffffc0204158 <do_fork+0x3aa>
    if (nr_process >= MAX_PROCESS)
ffffffffc0203f2e:	0009a703          	lw	a4,0(s3)
ffffffffc0203f32:	6785                	lui	a5,0x1
ffffffffc0203f34:	0ef74e63          	blt	a4,a5,ffffffffc0204030 <do_fork+0x282>
        struct mm_struct *mm = proc->mm;
ffffffffc0203f38:	028ab403          	ld	s0,40(s5)
        if (mm != NULL && mm_count_dec(mm) == 0)
ffffffffc0203f3c:	c419                	beqz	s0,ffffffffc0203f4a <do_fork+0x19c>
}

static inline int
mm_count_dec(struct mm_struct *mm)
{
    mm->mm_count -= 1;
ffffffffc0203f3e:	581c                	lw	a5,48(s0)
ffffffffc0203f40:	fff7871b          	addiw	a4,a5,-1
ffffffffc0203f44:	d818                	sw	a4,48(s0)
ffffffffc0203f46:	22070863          	beqz	a4,ffffffffc0204176 <do_fork+0x3c8>
        ret = -E_NO_FREE_PROC;
ffffffffc0203f4a:	54ed                	li	s1,-5
    if (flag)
ffffffffc0203f4c:	20091a63          	bnez	s2,ffffffffc0204160 <do_fork+0x3b2>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0203f50:	010ab683          	ld	a3,16(s5)
    return pa2page(PADDR(kva));
ffffffffc0203f54:	c02007b7          	lui	a5,0xc0200
ffffffffc0203f58:	2cf6e063          	bltu	a3,a5,ffffffffc0204218 <do_fork+0x46a>
ffffffffc0203f5c:	000d3703          	ld	a4,0(s10)
    if (PPN(pa) >= npage)
ffffffffc0203f60:	000cb783          	ld	a5,0(s9)
    return pa2page(PADDR(kva));
ffffffffc0203f64:	8e99                	sub	a3,a3,a4
    if (PPN(pa) >= npage)
ffffffffc0203f66:	82b1                	srli	a3,a3,0xc
ffffffffc0203f68:	28f6fc63          	bgeu	a3,a5,ffffffffc0204200 <do_fork+0x452>
    return &pages[PPN(pa) - nbase];
ffffffffc0203f6c:	000a3783          	ld	a5,0(s4)
ffffffffc0203f70:	000c3503          	ld	a0,0(s8)
ffffffffc0203f74:	4589                	li	a1,2
ffffffffc0203f76:	8e9d                	sub	a3,a3,a5
ffffffffc0203f78:	069a                	slli	a3,a3,0x6
ffffffffc0203f7a:	9536                	add	a0,a0,a3
ffffffffc0203f7c:	d85fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    kfree(proc);
ffffffffc0203f80:	8556                	mv	a0,s5
ffffffffc0203f82:	c13fd0ef          	jal	ra,ffffffffc0201b94 <kfree>
}
ffffffffc0203f86:	70e6                	ld	ra,120(sp)
ffffffffc0203f88:	7446                	ld	s0,112(sp)
ffffffffc0203f8a:	7906                	ld	s2,96(sp)
ffffffffc0203f8c:	69e6                	ld	s3,88(sp)
ffffffffc0203f8e:	6a46                	ld	s4,80(sp)
ffffffffc0203f90:	6aa6                	ld	s5,72(sp)
ffffffffc0203f92:	6b06                	ld	s6,64(sp)
ffffffffc0203f94:	7be2                	ld	s7,56(sp)
ffffffffc0203f96:	7c42                	ld	s8,48(sp)
ffffffffc0203f98:	7ca2                	ld	s9,40(sp)
ffffffffc0203f9a:	7d02                	ld	s10,32(sp)
ffffffffc0203f9c:	6de2                	ld	s11,24(sp)
ffffffffc0203f9e:	8526                	mv	a0,s1
ffffffffc0203fa0:	74a6                	ld	s1,104(sp)
ffffffffc0203fa2:	6109                	addi	sp,sp,128
ffffffffc0203fa4:	8082                	ret
ffffffffc0203fa6:	e43a                	sd	a4,8(sp)
        mm = mm_create();
ffffffffc0203fa8:	d7eff0ef          	jal	ra,ffffffffc0203526 <mm_create>
ffffffffc0203fac:	8baa                	mv	s7,a0
        if (mm == NULL)
ffffffffc0203fae:	20050e63          	beqz	a0,ffffffffc02041ca <do_fork+0x41c>
    if ((page = alloc_page()) == NULL)
ffffffffc0203fb2:	4505                	li	a0,1
ffffffffc0203fb4:	d0ffd0ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0203fb8:	20050463          	beqz	a0,ffffffffc02041c0 <do_fork+0x412>
    return page - pages + nbase;
ffffffffc0203fbc:	000c3683          	ld	a3,0(s8)
ffffffffc0203fc0:	6722                	ld	a4,8(sp)
    return KADDR(page2pa(page));
ffffffffc0203fc2:	000cb783          	ld	a5,0(s9)
    return page - pages + nbase;
ffffffffc0203fc6:	40d506b3          	sub	a3,a0,a3
ffffffffc0203fca:	8699                	srai	a3,a3,0x6
ffffffffc0203fcc:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0203fce:	0166fb33          	and	s6,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0203fd2:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0203fd4:	1efb7d63          	bgeu	s6,a5,ffffffffc02041ce <do_fork+0x420>
ffffffffc0203fd8:	000d3483          	ld	s1,0(s10)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc0203fdc:	6605                	lui	a2,0x1
ffffffffc0203fde:	000c5597          	auipc	a1,0xc5
ffffffffc0203fe2:	da25b583          	ld	a1,-606(a1) # ffffffffc02c8d80 <boot_pgdir_va>
ffffffffc0203fe6:	94b6                	add	s1,s1,a3
ffffffffc0203fe8:	8526                	mv	a0,s1
ffffffffc0203fea:	0c6030ef          	jal	ra,ffffffffc02070b0 <memcpy>
static inline void
lock_mm(struct mm_struct *mm)
{
    if (mm != NULL)
    {
        lock(&(mm->mm_lock));
ffffffffc0203fee:	038d8b13          	addi	s6,s11,56
    mm->pgdir = pgdir;
ffffffffc0203ff2:	009bbc23          	sd	s1,24(s7)
 * test_and_set_bit - Atomically set a bit and return its old value
 * @nr:     the bit to set
 * @addr:   the address to count from
 * */
static inline bool test_and_set_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0203ff6:	4785                	li	a5,1
ffffffffc0203ff8:	40fb37af          	amoor.d	a5,a5,(s6)
}

static inline void
lock(lock_t *lock)
{
    while (!try_lock(lock))
ffffffffc0203ffc:	8b85                	andi	a5,a5,1
ffffffffc0203ffe:	4485                	li	s1,1
ffffffffc0204000:	c799                	beqz	a5,ffffffffc020400e <do_fork+0x260>
    {
        schedule();
ffffffffc0204002:	291010ef          	jal	ra,ffffffffc0205a92 <schedule>
ffffffffc0204006:	409b37af          	amoor.d	a5,s1,(s6)
    while (!try_lock(lock))
ffffffffc020400a:	8b85                	andi	a5,a5,1
ffffffffc020400c:	fbfd                	bnez	a5,ffffffffc0204002 <do_fork+0x254>
        ret = dup_mmap(mm, from);
ffffffffc020400e:	85ee                	mv	a1,s11
ffffffffc0204010:	855e                	mv	a0,s7
ffffffffc0204012:	f56ff0ef          	jal	ra,ffffffffc0203768 <dup_mmap>
ffffffffc0204016:	84aa                	mv	s1,a0
 * test_and_clear_bit - Atomically clear a bit and return its old value
 * @nr:     the bit to clear
 * @addr:   the address to count from
 * */
static inline bool test_and_clear_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204018:	57f9                	li	a5,-2
ffffffffc020401a:	60fb37af          	amoand.d	a5,a5,(s6)
ffffffffc020401e:	8b85                	andi	a5,a5,1
}

static inline void
unlock(lock_t *lock)
{
    if (!test_and_clear_bit(0, lock))
ffffffffc0204020:	20078863          	beqz	a5,ffffffffc0204230 <do_fork+0x482>
        if (ret != 0)
ffffffffc0204024:	16051c63          	bnez	a0,ffffffffc020419c <do_fork+0x3ee>
        asm volatile ("fence.i" ::: "memory");
ffffffffc0204028:	0000100f          	fence.i
ffffffffc020402c:	8dde                	mv	s11,s7
ffffffffc020402e:	bd2d                	j	ffffffffc0203e68 <do_fork+0xba>
    if (++last_pid >= MAX_PID)
ffffffffc0204030:	000c1517          	auipc	a0,0xc1
ffffffffc0204034:	8c050513          	addi	a0,a0,-1856 # ffffffffc02c48f0 <last_pid.3>
ffffffffc0204038:	411c                	lw	a5,0(a0)
ffffffffc020403a:	6709                	lui	a4,0x2
ffffffffc020403c:	0017849b          	addiw	s1,a5,1
ffffffffc0204040:	c104                	sw	s1,0(a0)
ffffffffc0204042:	12e4d263          	bge	s1,a4,ffffffffc0204166 <do_fork+0x3b8>
    if (last_pid >= next_safe)
ffffffffc0204046:	000c1897          	auipc	a7,0xc1
ffffffffc020404a:	8ae88893          	addi	a7,a7,-1874 # ffffffffc02c48f4 <next_safe.2>
ffffffffc020404e:	0008a783          	lw	a5,0(a7)
ffffffffc0204052:	000c5417          	auipc	s0,0xc5
ffffffffc0204056:	cbe40413          	addi	s0,s0,-834 # ffffffffc02c8d10 <proc_list>
ffffffffc020405a:	04f4cd63          	blt	s1,a5,ffffffffc02040b4 <do_fork+0x306>
    return listelm->next;
ffffffffc020405e:	000c5417          	auipc	s0,0xc5
ffffffffc0204062:	cb240413          	addi	s0,s0,-846 # ffffffffc02c8d10 <proc_list>
ffffffffc0204066:	00843303          	ld	t1,8(s0)
        next_safe = MAX_PID;
ffffffffc020406a:	6789                	lui	a5,0x2
ffffffffc020406c:	00f8a023          	sw	a5,0(a7)
ffffffffc0204070:	86a6                	mv	a3,s1
ffffffffc0204072:	4581                	li	a1,0
        while ((le = list_next(le)) != list)
ffffffffc0204074:	6e09                	lui	t3,0x2
ffffffffc0204076:	12830f63          	beq	t1,s0,ffffffffc02041b4 <do_fork+0x406>
ffffffffc020407a:	882e                	mv	a6,a1
ffffffffc020407c:	879a                	mv	a5,t1
ffffffffc020407e:	6609                	lui	a2,0x2
ffffffffc0204080:	a811                	j	ffffffffc0204094 <do_fork+0x2e6>
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc0204082:	00e6d663          	bge	a3,a4,ffffffffc020408e <do_fork+0x2e0>
ffffffffc0204086:	00c75463          	bge	a4,a2,ffffffffc020408e <do_fork+0x2e0>
ffffffffc020408a:	863a                	mv	a2,a4
ffffffffc020408c:	4805                	li	a6,1
ffffffffc020408e:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204090:	00878b63          	beq	a5,s0,ffffffffc02040a6 <do_fork+0x2f8>
            if (proc->pid == last_pid)
ffffffffc0204094:	f3c7a703          	lw	a4,-196(a5) # 1f3c <_binary_obj___user_faultread_out_size-0x8014>
ffffffffc0204098:	fed715e3          	bne	a4,a3,ffffffffc0204082 <do_fork+0x2d4>
                if (++last_pid >= next_safe)
ffffffffc020409c:	2685                	addiw	a3,a3,1
ffffffffc020409e:	0ec6d663          	bge	a3,a2,ffffffffc020418a <do_fork+0x3dc>
ffffffffc02040a2:	4585                	li	a1,1
ffffffffc02040a4:	b7ed                	j	ffffffffc020408e <do_fork+0x2e0>
ffffffffc02040a6:	c199                	beqz	a1,ffffffffc02040ac <do_fork+0x2fe>
ffffffffc02040a8:	c114                	sw	a3,0(a0)
        while ((le = list_next(le)) != list)
ffffffffc02040aa:	84b6                	mv	s1,a3
ffffffffc02040ac:	00080463          	beqz	a6,ffffffffc02040b4 <do_fork+0x306>
ffffffffc02040b0:	00c8a023          	sw	a2,0(a7)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc02040b4:	45a9                	li	a1,10
    int pid = proc->pid = get_pid();
ffffffffc02040b6:	009aa223          	sw	s1,4(s5)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc02040ba:	0004851b          	sext.w	a0,s1
ffffffffc02040be:	33b020ef          	jal	ra,ffffffffc0206bf8 <hash32>
ffffffffc02040c2:	02051793          	slli	a5,a0,0x20
ffffffffc02040c6:	01c7d513          	srli	a0,a5,0x1c
ffffffffc02040ca:	000c1797          	auipc	a5,0xc1
ffffffffc02040ce:	c4678793          	addi	a5,a5,-954 # ffffffffc02c4d10 <hash_list>
ffffffffc02040d2:	953e                	add	a0,a0,a5
    __list_add(elm, listelm, listelm->next);
ffffffffc02040d4:	650c                	ld	a1,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc02040d6:	020ab683          	ld	a3,32(s5)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc02040da:	0d8a8793          	addi	a5,s5,216
    prev->next = next->prev = elm;
ffffffffc02040de:	e19c                	sd	a5,0(a1)
    __list_add(elm, listelm, listelm->next);
ffffffffc02040e0:	6410                	ld	a2,8(s0)
    prev->next = next->prev = elm;
ffffffffc02040e2:	e51c                	sd	a5,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc02040e4:	7af8                	ld	a4,240(a3)
    list_add(&proc_list, &(proc->list_link));
ffffffffc02040e6:	0c8a8793          	addi	a5,s5,200
    elm->next = next;
ffffffffc02040ea:	0ebab023          	sd	a1,224(s5)
    elm->prev = prev;
ffffffffc02040ee:	0caabc23          	sd	a0,216(s5)
    prev->next = next->prev = elm;
ffffffffc02040f2:	e21c                	sd	a5,0(a2)
ffffffffc02040f4:	e41c                	sd	a5,8(s0)
    elm->next = next;
ffffffffc02040f6:	0ccab823          	sd	a2,208(s5)
    elm->prev = prev;
ffffffffc02040fa:	0c8ab423          	sd	s0,200(s5)
    proc->yptr = NULL;
ffffffffc02040fe:	0e0abc23          	sd	zero,248(s5)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204102:	10eab023          	sd	a4,256(s5)
ffffffffc0204106:	c319                	beqz	a4,ffffffffc020410c <do_fork+0x35e>
        proc->optr->yptr = proc;
ffffffffc0204108:	0f573c23          	sd	s5,248(a4) # 20f8 <_binary_obj___user_faultread_out_size-0x7e58>
    nr_process++;
ffffffffc020410c:	0009a783          	lw	a5,0(s3)
    proc->parent->cptr = proc;
ffffffffc0204110:	0f56b823          	sd	s5,240(a3)
    wakeup_proc(proc);
ffffffffc0204114:	8556                	mv	a0,s5
    nr_process++;
ffffffffc0204116:	2785                	addiw	a5,a5,1
ffffffffc0204118:	00f9a023          	sw	a5,0(s3)
    wakeup_proc(proc);
ffffffffc020411c:	0c5010ef          	jal	ra,ffffffffc02059e0 <wakeup_proc>
    if (flag)
ffffffffc0204120:	e60903e3          	beqz	s2,ffffffffc0203f86 <do_fork+0x1d8>
        intr_enable();
ffffffffc0204124:	849fc0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204128:	bdb9                	j	ffffffffc0203f86 <do_fork+0x1d8>
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc020412a:	0adab023          	sd	a3,160(s5)
    *proc->tf = *tf;
ffffffffc020412e:	87b6                	mv	a5,a3
ffffffffc0204130:	12040813          	addi	a6,s0,288
ffffffffc0204134:	6008                	ld	a0,0(s0)
ffffffffc0204136:	640c                	ld	a1,8(s0)
ffffffffc0204138:	6810                	ld	a2,16(s0)
ffffffffc020413a:	6c18                	ld	a4,24(s0)
ffffffffc020413c:	e388                	sd	a0,0(a5)
ffffffffc020413e:	e78c                	sd	a1,8(a5)
ffffffffc0204140:	eb90                	sd	a2,16(a5)
ffffffffc0204142:	ef98                	sd	a4,24(a5)
ffffffffc0204144:	02040413          	addi	s0,s0,32
ffffffffc0204148:	02078793          	addi	a5,a5,32
ffffffffc020414c:	ff0414e3          	bne	s0,a6,ffffffffc0204134 <do_fork+0x386>
    proc->tf->gpr.a0 = 0;
ffffffffc0204150:	0406b823          	sd	zero,80(a3)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(*tf));
ffffffffc0204154:	8936                	mv	s2,a3
ffffffffc0204156:	bb65                	j	ffffffffc0203f0e <do_fork+0x160>
        intr_disable();
ffffffffc0204158:	81bfc0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc020415c:	4905                	li	s2,1
ffffffffc020415e:	bbc1                	j	ffffffffc0203f2e <do_fork+0x180>
        intr_enable();
ffffffffc0204160:	80dfc0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204164:	b3f5                	j	ffffffffc0203f50 <do_fork+0x1a2>
        last_pid = 1;
ffffffffc0204166:	4785                	li	a5,1
ffffffffc0204168:	c11c                	sw	a5,0(a0)
        goto inside;
ffffffffc020416a:	4485                	li	s1,1
ffffffffc020416c:	000c0897          	auipc	a7,0xc0
ffffffffc0204170:	78888893          	addi	a7,a7,1928 # ffffffffc02c48f4 <next_safe.2>
ffffffffc0204174:	b5ed                	j	ffffffffc020405e <do_fork+0x2b0>
            exit_mmap(mm);
ffffffffc0204176:	8522                	mv	a0,s0
ffffffffc0204178:	e6eff0ef          	jal	ra,ffffffffc02037e6 <exit_mmap>
            put_pgdir(mm);
ffffffffc020417c:	8522                	mv	a0,s0
ffffffffc020417e:	bbbff0ef          	jal	ra,ffffffffc0203d38 <put_pgdir>
            mm_destroy(mm);
ffffffffc0204182:	8522                	mv	a0,s0
ffffffffc0204184:	ce2ff0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
ffffffffc0204188:	b3c9                	j	ffffffffc0203f4a <do_fork+0x19c>
                    if (last_pid >= MAX_PID)
ffffffffc020418a:	01c6c363          	blt	a3,t3,ffffffffc0204190 <do_fork+0x3e2>
                        last_pid = 1;
ffffffffc020418e:	4685                	li	a3,1
                    goto repeat;
ffffffffc0204190:	4585                	li	a1,1
ffffffffc0204192:	b5d5                	j	ffffffffc0204076 <do_fork+0x2c8>
    return -E_NO_MEM;
ffffffffc0204194:	54f1                	li	s1,-4
ffffffffc0204196:	b3ed                	j	ffffffffc0203f80 <do_fork+0x1d2>
        return -E_NO_FREE_PROC;
ffffffffc0204198:	54ed                	li	s1,-5
ffffffffc020419a:	b3f5                	j	ffffffffc0203f86 <do_fork+0x1d8>
            exit_mmap(mm);
ffffffffc020419c:	855e                	mv	a0,s7
ffffffffc020419e:	e48ff0ef          	jal	ra,ffffffffc02037e6 <exit_mmap>
            put_pgdir(mm);
ffffffffc02041a2:	855e                	mv	a0,s7
ffffffffc02041a4:	b95ff0ef          	jal	ra,ffffffffc0203d38 <put_pgdir>
            mm_destroy(mm);
ffffffffc02041a8:	855e                	mv	a0,s7
ffffffffc02041aa:	cbcff0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
    if (ret != 0)
ffffffffc02041ae:	b34d                	j	ffffffffc0203f50 <do_fork+0x1a2>
        return -E_NO_MEM;
ffffffffc02041b0:	54f1                	li	s1,-4
ffffffffc02041b2:	bbd1                	j	ffffffffc0203f86 <do_fork+0x1d8>
ffffffffc02041b4:	c581                	beqz	a1,ffffffffc02041bc <do_fork+0x40e>
ffffffffc02041b6:	c114                	sw	a3,0(a0)
    return last_pid;
ffffffffc02041b8:	84b6                	mv	s1,a3
ffffffffc02041ba:	bded                	j	ffffffffc02040b4 <do_fork+0x306>
ffffffffc02041bc:	4104                	lw	s1,0(a0)
ffffffffc02041be:	bddd                	j	ffffffffc02040b4 <do_fork+0x306>
            mm_destroy(mm);
ffffffffc02041c0:	855e                	mv	a0,s7
ffffffffc02041c2:	ca4ff0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
ffffffffc02041c6:	54f1                	li	s1,-4
ffffffffc02041c8:	b361                	j	ffffffffc0203f50 <do_fork+0x1a2>
            return -E_NO_MEM;
ffffffffc02041ca:	54f1                	li	s1,-4
ffffffffc02041cc:	b351                	j	ffffffffc0203f50 <do_fork+0x1a2>
ffffffffc02041ce:	00004617          	auipc	a2,0x4
ffffffffc02041d2:	cfa60613          	addi	a2,a2,-774 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc02041d6:	07100593          	li	a1,113
ffffffffc02041da:	00004517          	auipc	a0,0x4
ffffffffc02041de:	d1650513          	addi	a0,a0,-746 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02041e2:	a74fc0ef          	jal	ra,ffffffffc0200456 <__panic>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02041e6:	86be                	mv	a3,a5
ffffffffc02041e8:	00004617          	auipc	a2,0x4
ffffffffc02041ec:	d8860613          	addi	a2,a2,-632 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc02041f0:	15c00593          	li	a1,348
ffffffffc02041f4:	00004517          	auipc	a0,0x4
ffffffffc02041f8:	71450513          	addi	a0,a0,1812 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc02041fc:	a5afc0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204200:	00004617          	auipc	a2,0x4
ffffffffc0204204:	d9860613          	addi	a2,a2,-616 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc0204208:	06900593          	li	a1,105
ffffffffc020420c:	00004517          	auipc	a0,0x4
ffffffffc0204210:	ce450513          	addi	a0,a0,-796 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0204214:	a42fc0ef          	jal	ra,ffffffffc0200456 <__panic>
    return pa2page(PADDR(kva));
ffffffffc0204218:	00004617          	auipc	a2,0x4
ffffffffc020421c:	d5860613          	addi	a2,a2,-680 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0204220:	07700593          	li	a1,119
ffffffffc0204224:	00004517          	auipc	a0,0x4
ffffffffc0204228:	ccc50513          	addi	a0,a0,-820 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc020422c:	a2afc0ef          	jal	ra,ffffffffc0200456 <__panic>
    {
        panic("Unlock failed.\n");
ffffffffc0204230:	00004617          	auipc	a2,0x4
ffffffffc0204234:	6b060613          	addi	a2,a2,1712 # ffffffffc02088e0 <default_pmm_manager+0xa50>
ffffffffc0204238:	04000593          	li	a1,64
ffffffffc020423c:	00004517          	auipc	a0,0x4
ffffffffc0204240:	6b450513          	addi	a0,a0,1716 # ffffffffc02088f0 <default_pmm_manager+0xa60>
ffffffffc0204244:	a12fc0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0204248 <kernel_thread>:
{
ffffffffc0204248:	7129                	addi	sp,sp,-320
ffffffffc020424a:	fa22                	sd	s0,304(sp)
ffffffffc020424c:	f626                	sd	s1,296(sp)
ffffffffc020424e:	f24a                	sd	s2,288(sp)
ffffffffc0204250:	84ae                	mv	s1,a1
ffffffffc0204252:	892a                	mv	s2,a0
ffffffffc0204254:	8432                	mv	s0,a2
    struct trapframe tf = {0};
ffffffffc0204256:	4581                	li	a1,0
ffffffffc0204258:	12000613          	li	a2,288
ffffffffc020425c:	850a                	mv	a0,sp
{
ffffffffc020425e:	fe06                	sd	ra,312(sp)
    struct trapframe tf = {0};
ffffffffc0204260:	63f020ef          	jal	ra,ffffffffc020709e <memset>
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc0204264:	00000797          	auipc	a5,0x0
ffffffffc0204268:	9b078793          	addi	a5,a5,-1616 # ffffffffc0203c14 <kernel_thread_entry>
    tf.gpr.s0 = (uintptr_t)fn;
ffffffffc020426c:	e0ca                	sd	s2,64(sp)
    tf.gpr.s1 = (uintptr_t)arg;
ffffffffc020426e:	e4a6                	sd	s1,72(sp)
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc0204270:	e63e                	sd	a5,264(sp)
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
ffffffffc0204272:	100027f3          	csrr	a5,sstatus
ffffffffc0204276:	edd7f793          	andi	a5,a5,-291
ffffffffc020427a:	1207e793          	ori	a5,a5,288
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc020427e:	860a                	mv	a2,sp
ffffffffc0204280:	10046513          	ori	a0,s0,256
ffffffffc0204284:	4581                	li	a1,0
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
ffffffffc0204286:	e23e                	sd	a5,256(sp)
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc0204288:	b27ff0ef          	jal	ra,ffffffffc0203dae <do_fork>
}
ffffffffc020428c:	70f2                	ld	ra,312(sp)
ffffffffc020428e:	7452                	ld	s0,304(sp)
ffffffffc0204290:	74b2                	ld	s1,296(sp)
ffffffffc0204292:	7912                	ld	s2,288(sp)
ffffffffc0204294:	6131                	addi	sp,sp,320
ffffffffc0204296:	8082                	ret

ffffffffc0204298 <do_exit>:
{
ffffffffc0204298:	7179                	addi	sp,sp,-48
ffffffffc020429a:	f022                	sd	s0,32(sp)
    if (current == idleproc || current == initproc)
ffffffffc020429c:	000c5417          	auipc	s0,0xc5
ffffffffc02042a0:	b0c40413          	addi	s0,s0,-1268 # ffffffffc02c8da8 <current>
ffffffffc02042a4:	601c                	ld	a5,0(s0)
{
ffffffffc02042a6:	f406                	sd	ra,40(sp)
ffffffffc02042a8:	ec26                	sd	s1,24(sp)
ffffffffc02042aa:	e84a                	sd	s2,16(sp)
ffffffffc02042ac:	e44e                	sd	s3,8(sp)
ffffffffc02042ae:	e052                	sd	s4,0(sp)
    if (current == idleproc || current == initproc)
ffffffffc02042b0:	000c5717          	auipc	a4,0xc5
ffffffffc02042b4:	b0073703          	ld	a4,-1280(a4) # ffffffffc02c8db0 <idleproc>
ffffffffc02042b8:	0ee78863          	beq	a5,a4,ffffffffc02043a8 <do_exit+0x110>
ffffffffc02042bc:	000c5497          	auipc	s1,0xc5
ffffffffc02042c0:	afc48493          	addi	s1,s1,-1284 # ffffffffc02c8db8 <initproc>
ffffffffc02042c4:	6098                	ld	a4,0(s1)
ffffffffc02042c6:	0ee78163          	beq	a5,a4,ffffffffc02043a8 <do_exit+0x110>
    struct mm_struct *mm = current->mm;
ffffffffc02042ca:	0287ba03          	ld	s4,40(a5)
ffffffffc02042ce:	892a                	mv	s2,a0
    if (mm != NULL)
ffffffffc02042d0:	040a0363          	beqz	s4,ffffffffc0204316 <do_exit+0x7e>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02042d4:	100027f3          	csrr	a5,sstatus
ffffffffc02042d8:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02042da:	4681                	li	a3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02042dc:	10079c63          	bnez	a5,ffffffffc02043f4 <do_exit+0x15c>
        current->pgdir = boot_pgdir_pa;
ffffffffc02042e0:	6010                	ld	a2,0(s0)
ffffffffc02042e2:	000c5717          	auipc	a4,0xc5
ffffffffc02042e6:	a9673703          	ld	a4,-1386(a4) # ffffffffc02c8d78 <boot_pgdir_pa>
#define barrier() __asm__ __volatile__("fence" ::: "memory")

static inline void
lsatp(unsigned long pgdir)
{
  write_csr(satp, 0x8000000000000000 | (pgdir >> RISCV_PGSHIFT));
ffffffffc02042ea:	00c75793          	srli	a5,a4,0xc
ffffffffc02042ee:	f658                	sd	a4,168(a2)
ffffffffc02042f0:	577d                	li	a4,-1
ffffffffc02042f2:	177e                	slli	a4,a4,0x3f
ffffffffc02042f4:	8fd9                	or	a5,a5,a4
ffffffffc02042f6:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc02042fa:	12000073          	sfence.vma
    mm->mm_count -= 1;
ffffffffc02042fe:	030a2783          	lw	a5,48(s4)
        current->mm = NULL;
ffffffffc0204302:	6018                	ld	a4,0(s0)
ffffffffc0204304:	fff7899b          	addiw	s3,a5,-1
ffffffffc0204308:	02073423          	sd	zero,40(a4)
ffffffffc020430c:	033a2823          	sw	s3,48(s4)
    if (flag)
ffffffffc0204310:	e6f1                	bnez	a3,ffffffffc02043dc <do_exit+0x144>
        if (remaining == 0)
ffffffffc0204312:	0a098b63          	beqz	s3,ffffffffc02043c8 <do_exit+0x130>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204316:	100027f3          	csrr	a5,sstatus
ffffffffc020431a:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020431c:	4a01                	li	s4,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020431e:	e7e1                	bnez	a5,ffffffffc02043e6 <do_exit+0x14e>
    current->exit_code = error_code;
ffffffffc0204320:	601c                	ld	a5,0(s0)
    current->state = PROC_ZOMBIE;
ffffffffc0204322:	470d                	li	a4,3
    if (current->parent->wait_state == WT_CHILD)
ffffffffc0204324:	7388                	ld	a0,32(a5)
    current->state = PROC_ZOMBIE;
ffffffffc0204326:	c398                	sw	a4,0(a5)
    current->exit_code = error_code;
ffffffffc0204328:	0f27a423          	sw	s2,232(a5)
    if (current->parent->wait_state == WT_CHILD)
ffffffffc020432c:	0ec52703          	lw	a4,236(a0)
ffffffffc0204330:	800007b7          	lui	a5,0x80000
ffffffffc0204334:	0785                	addi	a5,a5,1
ffffffffc0204336:	0af70c63          	beq	a4,a5,ffffffffc02043ee <do_exit+0x156>
    while (current->cptr != NULL)
ffffffffc020433a:	6014                	ld	a3,0(s0)
ffffffffc020433c:	7afc                	ld	a5,240(a3)
ffffffffc020433e:	c3b9                	beqz	a5,ffffffffc0204384 <do_exit+0xec>
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc0204340:	800009b7          	lui	s3,0x80000
ffffffffc0204344:	490d                	li	s2,3
ffffffffc0204346:	0985                	addi	s3,s3,1
ffffffffc0204348:	a021                	j	ffffffffc0204350 <do_exit+0xb8>
    while (current->cptr != NULL)
ffffffffc020434a:	6014                	ld	a3,0(s0)
ffffffffc020434c:	7afc                	ld	a5,240(a3)
ffffffffc020434e:	cb9d                	beqz	a5,ffffffffc0204384 <do_exit+0xec>
        current->cptr = child->optr;
ffffffffc0204350:	1007b703          	ld	a4,256(a5) # ffffffff80000100 <_binary_obj___user_matrix_out_size+0xffffffff7fff39e0>
ffffffffc0204354:	faf8                	sd	a4,240(a3)
        if (current->cptr != NULL)
ffffffffc0204356:	c319                	beqz	a4,ffffffffc020435c <do_exit+0xc4>
            current->cptr->yptr = NULL;
ffffffffc0204358:	0e073c23          	sd	zero,248(a4)
        child->parent = initproc;
ffffffffc020435c:	6088                	ld	a0,0(s1)
        child->yptr = NULL;
ffffffffc020435e:	0e07bc23          	sd	zero,248(a5)
        child->optr = initproc->cptr;
ffffffffc0204362:	7978                	ld	a4,240(a0)
        child->parent = initproc;
ffffffffc0204364:	f388                	sd	a0,32(a5)
        child->optr = initproc->cptr;
ffffffffc0204366:	10e7b023          	sd	a4,256(a5)
        if (child->optr != NULL)
ffffffffc020436a:	c311                	beqz	a4,ffffffffc020436e <do_exit+0xd6>
            child->optr->yptr = child;
ffffffffc020436c:	ff7c                	sd	a5,248(a4)
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc020436e:	4398                	lw	a4,0(a5)
        initproc->cptr = child;
ffffffffc0204370:	f97c                	sd	a5,240(a0)
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD)
ffffffffc0204372:	fd271ce3          	bne	a4,s2,ffffffffc020434a <do_exit+0xb2>
ffffffffc0204376:	0ec52783          	lw	a5,236(a0)
ffffffffc020437a:	fd3798e3          	bne	a5,s3,ffffffffc020434a <do_exit+0xb2>
            wakeup_proc(initproc);
ffffffffc020437e:	662010ef          	jal	ra,ffffffffc02059e0 <wakeup_proc>
ffffffffc0204382:	b7e1                	j	ffffffffc020434a <do_exit+0xb2>
    if (flag)
ffffffffc0204384:	020a1f63          	bnez	s4,ffffffffc02043c2 <do_exit+0x12a>
    schedule();
ffffffffc0204388:	70a010ef          	jal	ra,ffffffffc0205a92 <schedule>
    panic("do_exit: zombie process %d resumed.\n", current->pid);
ffffffffc020438c:	601c                	ld	a5,0(s0)
ffffffffc020438e:	00004617          	auipc	a2,0x4
ffffffffc0204392:	5c260613          	addi	a2,a2,1474 # ffffffffc0208950 <default_pmm_manager+0xac0>
ffffffffc0204396:	2c200593          	li	a1,706
ffffffffc020439a:	43d4                	lw	a3,4(a5)
ffffffffc020439c:	00004517          	auipc	a0,0x4
ffffffffc02043a0:	56c50513          	addi	a0,a0,1388 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc02043a4:	8b2fc0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("do_exit: system process %d attempted to exit.\n", current->pid);
ffffffffc02043a8:	43d4                	lw	a3,4(a5)
ffffffffc02043aa:	00004617          	auipc	a2,0x4
ffffffffc02043ae:	57660613          	addi	a2,a2,1398 # ffffffffc0208920 <default_pmm_manager+0xa90>
ffffffffc02043b2:	29500593          	li	a1,661
ffffffffc02043b6:	00004517          	auipc	a0,0x4
ffffffffc02043ba:	55250513          	addi	a0,a0,1362 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc02043be:	898fc0ef          	jal	ra,ffffffffc0200456 <__panic>
        intr_enable();
ffffffffc02043c2:	daafc0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc02043c6:	b7c9                	j	ffffffffc0204388 <do_exit+0xf0>
            exit_mmap(mm);
ffffffffc02043c8:	8552                	mv	a0,s4
ffffffffc02043ca:	c1cff0ef          	jal	ra,ffffffffc02037e6 <exit_mmap>
            put_pgdir(mm);
ffffffffc02043ce:	8552                	mv	a0,s4
ffffffffc02043d0:	969ff0ef          	jal	ra,ffffffffc0203d38 <put_pgdir>
            mm_destroy(mm);
ffffffffc02043d4:	8552                	mv	a0,s4
ffffffffc02043d6:	a90ff0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
ffffffffc02043da:	bf35                	j	ffffffffc0204316 <do_exit+0x7e>
ffffffffc02043dc:	d90fc0ef          	jal	ra,ffffffffc020096c <intr_enable>
        if (remaining == 0)
ffffffffc02043e0:	f2099be3          	bnez	s3,ffffffffc0204316 <do_exit+0x7e>
ffffffffc02043e4:	b7d5                	j	ffffffffc02043c8 <do_exit+0x130>
        intr_disable();
ffffffffc02043e6:	d8cfc0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc02043ea:	4a05                	li	s4,1
ffffffffc02043ec:	bf15                	j	ffffffffc0204320 <do_exit+0x88>
        wakeup_proc(current->parent);
ffffffffc02043ee:	5f2010ef          	jal	ra,ffffffffc02059e0 <wakeup_proc>
ffffffffc02043f2:	b7a1                	j	ffffffffc020433a <do_exit+0xa2>
        intr_disable();
ffffffffc02043f4:	d7efc0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc02043f8:	4685                	li	a3,1
ffffffffc02043fa:	b5dd                	j	ffffffffc02042e0 <do_exit+0x48>

ffffffffc02043fc <do_execve>:
    struct mm_struct *old = current->mm;
ffffffffc02043fc:	000c5797          	auipc	a5,0xc5
ffffffffc0204400:	9ac78793          	addi	a5,a5,-1620 # ffffffffc02c8da8 <current>
ffffffffc0204404:	6398                	ld	a4,0(a5)
{
ffffffffc0204406:	7129                	addi	sp,sp,-320
ffffffffc0204408:	fa22                	sd	s0,304(sp)
ffffffffc020440a:	f626                	sd	s1,296(sp)
ffffffffc020440c:	f24a                	sd	s2,288(sp)
ffffffffc020440e:	ee4e                	sd	s3,280(sp)
ffffffffc0204410:	e656                	sd	s5,264(sp)
ffffffffc0204412:	fe06                	sd	ra,312(sp)
ffffffffc0204414:	ea52                	sd	s4,272(sp)
ffffffffc0204416:	e25a                	sd	s6,256(sp)
ffffffffc0204418:	fdde                	sd	s7,248(sp)
ffffffffc020441a:	f9e2                	sd	s8,240(sp)
ffffffffc020441c:	f5e6                	sd	s9,232(sp)
ffffffffc020441e:	f1ea                	sd	s10,224(sp)
ffffffffc0204420:	edee                	sd	s11,216(sp)
    char saved_name[PROC_NAME_LEN + 1] = {0};
ffffffffc0204422:	e482                	sd	zero,72(sp)
ffffffffc0204424:	e882                	sd	zero,80(sp)
ffffffffc0204426:	47bd                	li	a5,15
    struct mm_struct *old = current->mm;
ffffffffc0204428:	7704                	ld	s1,40(a4)
{
ffffffffc020442a:	89aa                	mv	s3,a0
ffffffffc020442c:	8432                	mv	s0,a2
ffffffffc020442e:	8ab6                	mv	s5,a3
ffffffffc0204430:	493d                	li	s2,15
ffffffffc0204432:	00b7e363          	bltu	a5,a1,ffffffffc0204438 <do_execve+0x3c>
ffffffffc0204436:	892e                	mv	s2,a1
    if (!proc_buffer_access(old, name, len, 0) ||
ffffffffc0204438:	4681                	li	a3,0
ffffffffc020443a:	864a                	mv	a2,s2
ffffffffc020443c:	85ce                	mv	a1,s3
ffffffffc020443e:	8526                	mv	a0,s1
ffffffffc0204440:	813ff0ef          	jal	ra,ffffffffc0203c52 <proc_buffer_access>
ffffffffc0204444:	4e050263          	beqz	a0,ffffffffc0204928 <do_execve+0x52c>
        !proc_buffer_access(old, binary, size, 0))
ffffffffc0204448:	4681                	li	a3,0
ffffffffc020444a:	8656                	mv	a2,s5
ffffffffc020444c:	85a2                	mv	a1,s0
ffffffffc020444e:	8526                	mv	a0,s1
ffffffffc0204450:	803ff0ef          	jal	ra,ffffffffc0203c52 <proc_buffer_access>
    if (!proc_buffer_access(old, name, len, 0) ||
ffffffffc0204454:	4c050a63          	beqz	a0,ffffffffc0204928 <do_execve+0x52c>
    memcpy(saved_name, name, len);
ffffffffc0204458:	864a                	mv	a2,s2
ffffffffc020445a:	85ce                	mv	a1,s3
ffffffffc020445c:	00a8                	addi	a0,sp,72
ffffffffc020445e:	453020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    if (old != NULL)
ffffffffc0204462:	2c048d63          	beqz	s1,ffffffffc020473c <do_execve+0x340>
        image_pages = ROUNDUP(size, PGSIZE) / PGSIZE;
ffffffffc0204466:	6785                	lui	a5,0x1
ffffffffc0204468:	17fd                	addi	a5,a5,-1
ffffffffc020446a:	97d6                	add	a5,a5,s5
ffffffffc020446c:	83b1                	srli	a5,a5,0xc
        image = alloc_pages(image_pages);
ffffffffc020446e:	853e                	mv	a0,a5
        image_pages = ROUNDUP(size, PGSIZE) / PGSIZE;
ffffffffc0204470:	e83e                	sd	a5,16(sp)
        image = alloc_pages(image_pages);
ffffffffc0204472:	851fd0ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0204476:	e42a                	sd	a0,8(sp)
ffffffffc0204478:	87aa                	mv	a5,a0
        if (image == NULL)
ffffffffc020447a:	4e050d63          	beqz	a0,ffffffffc0204974 <do_execve+0x578>
    return page - pages + nbase;
ffffffffc020447e:	000c5b97          	auipc	s7,0xc5
ffffffffc0204482:	912b8b93          	addi	s7,s7,-1774 # ffffffffc02c8d90 <pages>
ffffffffc0204486:	000bb503          	ld	a0,0(s7)
    return KADDR(page2pa(page));
ffffffffc020448a:	000c5b17          	auipc	s6,0xc5
ffffffffc020448e:	8feb0b13          	addi	s6,s6,-1794 # ffffffffc02c8d88 <npage>
    return page - pages + nbase;
ffffffffc0204492:	00006a17          	auipc	s4,0x6
ffffffffc0204496:	deea3a03          	ld	s4,-530(s4) # ffffffffc020a280 <nbase>
ffffffffc020449a:	40a78533          	sub	a0,a5,a0
ffffffffc020449e:	8519                	srai	a0,a0,0x6
    return KADDR(page2pa(page));
ffffffffc02044a0:	597d                	li	s2,-1
ffffffffc02044a2:	000b3783          	ld	a5,0(s6)
    return page - pages + nbase;
ffffffffc02044a6:	9552                	add	a0,a0,s4
    return KADDR(page2pa(page));
ffffffffc02044a8:	00c95913          	srli	s2,s2,0xc
ffffffffc02044ac:	01257733          	and	a4,a0,s2
    return page2ppn(page) << PGSHIFT;
ffffffffc02044b0:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc02044b2:	4cf77663          	bgeu	a4,a5,ffffffffc020497e <do_execve+0x582>
ffffffffc02044b6:	000c5997          	auipc	s3,0xc5
ffffffffc02044ba:	8ea98993          	addi	s3,s3,-1814 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc02044be:	0009b783          	ld	a5,0(s3)
        memcpy(page2kva(image), binary, size);
ffffffffc02044c2:	8656                	mv	a2,s5
ffffffffc02044c4:	85a2                	mv	a1,s0
ffffffffc02044c6:	953e                	add	a0,a0,a5
ffffffffc02044c8:	3e9020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    return page - pages + nbase;
ffffffffc02044cc:	000bb683          	ld	a3,0(s7)
ffffffffc02044d0:	6722                	ld	a4,8(sp)
    return KADDR(page2pa(page));
ffffffffc02044d2:	000b3783          	ld	a5,0(s6)
    return page - pages + nbase;
ffffffffc02044d6:	40d706b3          	sub	a3,a4,a3
ffffffffc02044da:	8699                	srai	a3,a3,0x6
ffffffffc02044dc:	96d2                	add	a3,a3,s4
    return KADDR(page2pa(page));
ffffffffc02044de:	0126f933          	and	s2,a3,s2
    return page2ppn(page) << PGSHIFT;
ffffffffc02044e2:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02044e4:	48f97e63          	bgeu	s2,a5,ffffffffc0204980 <do_execve+0x584>
ffffffffc02044e8:	0009b403          	ld	s0,0(s3)
ffffffffc02044ec:	9436                	add	s0,s0,a3
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02044ee:	100027f3          	csrr	a5,sstatus
ffffffffc02044f2:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02044f4:	4681                	li	a3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02044f6:	30079263          	bnez	a5,ffffffffc02047fa <do_execve+0x3fe>
        current->pgdir = boot_pgdir_pa;
ffffffffc02044fa:	000c5597          	auipc	a1,0xc5
ffffffffc02044fe:	8ae58593          	addi	a1,a1,-1874 # ffffffffc02c8da8 <current>
ffffffffc0204502:	6190                	ld	a2,0(a1)
ffffffffc0204504:	000c5717          	auipc	a4,0xc5
ffffffffc0204508:	87473703          	ld	a4,-1932(a4) # ffffffffc02c8d78 <boot_pgdir_pa>
ffffffffc020450c:	00c75793          	srli	a5,a4,0xc
ffffffffc0204510:	f658                	sd	a4,168(a2)
ffffffffc0204512:	577d                	li	a4,-1
ffffffffc0204514:	177e                	slli	a4,a4,0x3f
ffffffffc0204516:	8fd9                	or	a5,a5,a4
ffffffffc0204518:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc020451c:	12000073          	sfence.vma
ffffffffc0204520:	589c                	lw	a5,48(s1)
        current->mm = NULL;
ffffffffc0204522:	6198                	ld	a4,0(a1)
ffffffffc0204524:	fff7891b          	addiw	s2,a5,-1
ffffffffc0204528:	02073423          	sd	zero,40(a4)
ffffffffc020452c:	0324a823          	sw	s2,48(s1)
    if (flag)
ffffffffc0204530:	20069163          	bnez	a3,ffffffffc0204732 <do_execve+0x336>
        if (remaining == 0)
ffffffffc0204534:	1e090563          	beqz	s2,ffffffffc020471e <do_execve+0x322>
    if (size < sizeof(elf))
ffffffffc0204538:	03f00793          	li	a5,63
ffffffffc020453c:	3f57f863          	bgeu	a5,s5,ffffffffc020492c <do_execve+0x530>
    memcpy(&elf, binary, sizeof(elf));
ffffffffc0204540:	04000613          	li	a2,64
ffffffffc0204544:	85a2                	mv	a1,s0
ffffffffc0204546:	0908                	addi	a0,sp,144
ffffffffc0204548:	369020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    if (elf.e_magic != ELF_MAGIC || elf.e_phentsize != sizeof(struct proghdr) ||
ffffffffc020454c:	474a                	lw	a4,144(sp)
ffffffffc020454e:	464c47b7          	lui	a5,0x464c4
ffffffffc0204552:	57f78793          	addi	a5,a5,1407 # 464c457f <_binary_obj___user_matrix_out_size+0x464b7e5f>
ffffffffc0204556:	3cf71b63          	bne	a4,a5,ffffffffc020492c <do_execve+0x530>
ffffffffc020455a:	0c615703          	lhu	a4,198(sp)
ffffffffc020455e:	03800793          	li	a5,56
ffffffffc0204562:	3cf71563          	bne	a4,a5,ffffffffc020492c <do_execve+0x530>
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / elf.e_phentsize)
ffffffffc0204566:	77ca                	ld	a5,176(sp)
    if (elf.e_magic != ELF_MAGIC || elf.e_phentsize != sizeof(struct proghdr) ||
ffffffffc0204568:	3efae563          	bltu	s5,a5,ffffffffc0204952 <do_execve+0x556>
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / elf.e_phentsize)
ffffffffc020456c:	03800713          	li	a4,56
ffffffffc0204570:	40fa87b3          	sub	a5,s5,a5
ffffffffc0204574:	02e7d7b3          	divu	a5,a5,a4
ffffffffc0204578:	0c815703          	lhu	a4,200(sp)
ffffffffc020457c:	3ce7e063          	bltu	a5,a4,ffffffffc020493c <do_execve+0x540>
    struct mm_struct *mm = mm_create();
ffffffffc0204580:	fa7fe0ef          	jal	ra,ffffffffc0203526 <mm_create>
ffffffffc0204584:	892a                	mv	s2,a0
    if (mm == NULL)
ffffffffc0204586:	3e050063          	beqz	a0,ffffffffc0204966 <do_execve+0x56a>
    if ((page = alloc_page()) == NULL)
ffffffffc020458a:	4505                	li	a0,1
ffffffffc020458c:	f36fd0ef          	jal	ra,ffffffffc0201cc2 <alloc_pages>
ffffffffc0204590:	3c050963          	beqz	a0,ffffffffc0204962 <do_execve+0x566>
    return page - pages + nbase;
ffffffffc0204594:	000c4c17          	auipc	s8,0xc4
ffffffffc0204598:	7fcc0c13          	addi	s8,s8,2044 # ffffffffc02c8d90 <pages>
ffffffffc020459c:	000c3683          	ld	a3,0(s8)
ffffffffc02045a0:	00006717          	auipc	a4,0x6
ffffffffc02045a4:	ce073703          	ld	a4,-800(a4) # ffffffffc020a280 <nbase>
    return KADDR(page2pa(page));
ffffffffc02045a8:	000c4c97          	auipc	s9,0xc4
ffffffffc02045ac:	7e0c8c93          	addi	s9,s9,2016 # ffffffffc02c8d88 <npage>
    return page - pages + nbase;
ffffffffc02045b0:	40d506b3          	sub	a3,a0,a3
ffffffffc02045b4:	8699                	srai	a3,a3,0x6
ffffffffc02045b6:	96ba                	add	a3,a3,a4
ffffffffc02045b8:	f03a                	sd	a4,32(sp)
    return KADDR(page2pa(page));
ffffffffc02045ba:	000cb783          	ld	a5,0(s9)
ffffffffc02045be:	577d                	li	a4,-1
ffffffffc02045c0:	8331                	srli	a4,a4,0xc
ffffffffc02045c2:	e03a                	sd	a4,0(sp)
ffffffffc02045c4:	8f75                	and	a4,a4,a3
    return page2ppn(page) << PGSHIFT;
ffffffffc02045c6:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02045c8:	3af77c63          	bgeu	a4,a5,ffffffffc0204980 <do_execve+0x584>
ffffffffc02045cc:	000c4b97          	auipc	s7,0xc4
ffffffffc02045d0:	7d4b8b93          	addi	s7,s7,2004 # ffffffffc02c8da0 <va_pa_offset>
ffffffffc02045d4:	000bb483          	ld	s1,0(s7)
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc02045d8:	6605                	lui	a2,0x1
ffffffffc02045da:	000c4597          	auipc	a1,0xc4
ffffffffc02045de:	7a65b583          	ld	a1,1958(a1) # ffffffffc02c8d80 <boot_pgdir_va>
ffffffffc02045e2:	94b6                	add	s1,s1,a3
ffffffffc02045e4:	8526                	mv	a0,s1
ffffffffc02045e6:	2cb020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    for (unsigned int i = 0; i < elf.e_phnum; ++i)
ffffffffc02045ea:	0c815783          	lhu	a5,200(sp)
    mm->pgdir = pgdir;
ffffffffc02045ee:	00993c23          	sd	s1,24(s2)
    for (unsigned int i = 0; i < elf.e_phnum; ++i)
ffffffffc02045f2:	18078163          	beqz	a5,ffffffffc0204774 <do_execve+0x378>
ffffffffc02045f6:	4981                	li	s3,0
    bool entry_in_text = 0;
ffffffffc02045f8:	f402                	sd	zero,40(sp)
    uintptr_t next_page = USERBASE;
ffffffffc02045fa:	00200b37          	lui	s6,0x200
    for (unsigned int i = 0; i < elf.e_phnum; ++i)
ffffffffc02045fe:	4a01                	li	s4,0
        next_page = ROUNDUP(end, PGSIZE);
ffffffffc0204600:	ec56                	sd	s5,24(sp)
ffffffffc0204602:	a801                	j	ffffffffc0204612 <do_execve+0x216>
    for (unsigned int i = 0; i < elf.e_phnum; ++i)
ffffffffc0204604:	0c815783          	lhu	a5,200(sp)
ffffffffc0204608:	2a05                	addiw	s4,s4,1
ffffffffc020460a:	03898993          	addi	s3,s3,56
ffffffffc020460e:	16fa7163          	bgeu	s4,a5,ffffffffc0204770 <do_execve+0x374>
        memcpy(&ph, binary + elf.e_phoff + i * sizeof(ph), sizeof(ph));
ffffffffc0204612:	75ca                	ld	a1,176(sp)
ffffffffc0204614:	03800613          	li	a2,56
ffffffffc0204618:	08a8                	addi	a0,sp,88
ffffffffc020461a:	95ce                	add	a1,a1,s3
ffffffffc020461c:	95a2                	add	a1,a1,s0
ffffffffc020461e:	293020ef          	jal	ra,ffffffffc02070b0 <memcpy>
        if (ph.p_type != ELF_PT_LOAD)
ffffffffc0204622:	46e6                	lw	a3,88(sp)
ffffffffc0204624:	4785                	li	a5,1
ffffffffc0204626:	fcf69fe3          	bne	a3,a5,ffffffffc0204604 <do_execve+0x208>
        if (ph.p_filesz > ph.p_memsz)
ffffffffc020462a:	74e6                	ld	s1,120(sp)
ffffffffc020462c:	660a                	ld	a2,128(sp)
ffffffffc020462e:	14966363          	bltu	a2,s1,ffffffffc0204774 <do_execve+0x378>
        if (ph.p_memsz == 0)
ffffffffc0204632:	da69                	beqz	a2,ffffffffc0204604 <do_execve+0x208>
        if (ph.p_offset > size || ph.p_filesz > size - ph.p_offset ||
ffffffffc0204634:	7786                	ld	a5,96(sp)
ffffffffc0204636:	6762                	ld	a4,24(sp)
ffffffffc0204638:	12f76e63          	bltu	a4,a5,ffffffffc0204774 <do_execve+0x378>
ffffffffc020463c:	40f707b3          	sub	a5,a4,a5
ffffffffc0204640:	1297ea63          	bltu	a5,s1,ffffffffc0204774 <do_execve+0x378>
            ph.p_va < next_page || ph.p_va >= stack_base ||
ffffffffc0204644:	75a6                	ld	a1,104(sp)
        if (ph.p_offset > size || ph.p_filesz > size - ph.p_offset ||
ffffffffc0204646:	1365e763          	bltu	a1,s6,ffffffffc0204774 <do_execve+0x378>
            ph.p_va < next_page || ph.p_va >= stack_base ||
ffffffffc020464a:	7ff007b7          	lui	a5,0x7ff00
ffffffffc020464e:	12f5f363          	bgeu	a1,a5,ffffffffc0204774 <do_execve+0x378>
            ph.p_memsz > stack_base - ph.p_va)
ffffffffc0204652:	8f8d                	sub	a5,a5,a1
            ph.p_va < next_page || ph.p_va >= stack_base ||
ffffffffc0204654:	12c7e063          	bltu	a5,a2,ffffffffc0204774 <do_execve+0x378>
        if (ph.p_flags & ELF_PF_R)
ffffffffc0204658:	47f6                	lw	a5,92(sp)
        uintptr_t end = ph.p_va + ph.p_memsz;
ffffffffc020465a:	00b60b33          	add	s6,a2,a1
        uintptr_t file_end = ph.p_va + ph.p_filesz;
ffffffffc020465e:	94ae                	add	s1,s1,a1
        if (ph.p_flags & ELF_PF_R)
ffffffffc0204660:	0047f713          	andi	a4,a5,4
        if (ph.p_flags & ELF_PF_W)
ffffffffc0204664:	0027f513          	andi	a0,a5,2
        if (ph.p_flags & ELF_PF_X)
ffffffffc0204668:	8b85                	andi	a5,a5,1
        if (ph.p_flags & ELF_PF_R)
ffffffffc020466a:	c745                	beqz	a4,ffffffffc0204712 <do_execve+0x316>
        if (ph.p_flags & ELF_PF_W)
ffffffffc020466c:	16051d63          	bnez	a0,ffffffffc02047e6 <do_execve+0x3ea>
            perm |= PTE_R;
ffffffffc0204670:	4d49                	li	s10,18
        if (ph.p_flags & ELF_PF_X)
ffffffffc0204672:	cb91                	beqz	a5,ffffffffc0204686 <do_execve+0x28a>
ffffffffc0204674:	4d69                	li	s10,26
ffffffffc0204676:	4695                	li	a3,5
            if (ph.p_va <= elf.e_entry && elf.e_entry < end)
ffffffffc0204678:	77aa                	ld	a5,168(sp)
ffffffffc020467a:	00b7e663          	bltu	a5,a1,ffffffffc0204686 <do_execve+0x28a>
ffffffffc020467e:	0167f463          	bgeu	a5,s6,ffffffffc0204686 <do_execve+0x28a>
                entry_in_text = 1;
ffffffffc0204682:	4785                	li	a5,1
ffffffffc0204684:	f43e                	sd	a5,40(sp)
        ret = mm_map(mm, ph.p_va, ph.p_memsz, flags, NULL);
ffffffffc0204686:	4701                	li	a4,0
ffffffffc0204688:	854a                	mv	a0,s2
ffffffffc020468a:	82eff0ef          	jal	ra,ffffffffc02036b8 <mm_map>
        if (ret != 0)
ffffffffc020468e:	2c051063          	bnez	a0,ffffffffc020494e <do_execve+0x552>
        for (uintptr_t va = ROUNDDOWN(ph.p_va, PGSIZE); va < end; va += PGSIZE)
ffffffffc0204692:	7726                	ld	a4,104(sp)
ffffffffc0204694:	77fd                	lui	a5,0xfffff
ffffffffc0204696:	00e7fab3          	and	s5,a5,a4
ffffffffc020469a:	136aff63          	bgeu	s5,s6,ffffffffc02047d8 <do_execve+0x3dc>
            struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
ffffffffc020469e:	01893503          	ld	a0,24(s2)
ffffffffc02046a2:	fc4e                	sd	s3,56(sp)
ffffffffc02046a4:	89d6                	mv	s3,s5
ffffffffc02046a6:	866a                	mv	a2,s10
ffffffffc02046a8:	85ce                	mv	a1,s3
ffffffffc02046aa:	7d82                	ld	s11,32(sp)
ffffffffc02046ac:	f852                	sd	s4,48(sp)
ffffffffc02046ae:	d93fe0ef          	jal	ra,ffffffffc0203440 <pgdir_alloc_page>
            if (page == NULL)
ffffffffc02046b2:	cd31                	beqz	a0,ffffffffc020470e <do_execve+0x312>
    return page - pages + nbase;
ffffffffc02046b4:	000c3683          	ld	a3,0(s8)
    return KADDR(page2pa(page));
ffffffffc02046b8:	6782                	ld	a5,0(sp)
ffffffffc02046ba:	000cb703          	ld	a4,0(s9)
    return page - pages + nbase;
ffffffffc02046be:	8d15                	sub	a0,a0,a3
ffffffffc02046c0:	8519                	srai	a0,a0,0x6
ffffffffc02046c2:	956e                	add	a0,a0,s11
    return KADDR(page2pa(page));
ffffffffc02046c4:	00f576b3          	and	a3,a0,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc02046c8:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc02046ca:	2ae6fa63          	bgeu	a3,a4,ffffffffc020497e <do_execve+0x582>
ffffffffc02046ce:	000bba83          	ld	s5,0(s7)
            memset(dst, 0, PGSIZE);
ffffffffc02046d2:	4581                	li	a1,0
ffffffffc02046d4:	6605                	lui	a2,0x1
ffffffffc02046d6:	9aaa                	add	s5,s5,a0
ffffffffc02046d8:	8556                	mv	a0,s5
ffffffffc02046da:	1c5020ef          	jal	ra,ffffffffc020709e <memset>
            uintptr_t lo = va < ph.p_va ? ph.p_va : va;
ffffffffc02046de:	76a6                	ld	a3,104(sp)
ffffffffc02046e0:	85b6                	mv	a1,a3
ffffffffc02046e2:	0136f363          	bgeu	a3,s3,ffffffffc02046e8 <do_execve+0x2ec>
ffffffffc02046e6:	85ce                	mv	a1,s3
            uintptr_t hi = va + PGSIZE < file_end ? va + PGSIZE : file_end;
ffffffffc02046e8:	6785                	lui	a5,0x1
ffffffffc02046ea:	00f98a33          	add	s4,s3,a5
ffffffffc02046ee:	8626                	mv	a2,s1
ffffffffc02046f0:	009a7363          	bgeu	s4,s1,ffffffffc02046f6 <do_execve+0x2fa>
ffffffffc02046f4:	8652                	mv	a2,s4
            if (lo < hi)
ffffffffc02046f6:	0cc5e263          	bltu	a1,a2,ffffffffc02047ba <do_execve+0x3be>
        for (uintptr_t va = ROUNDDOWN(ph.p_va, PGSIZE); va < end; va += PGSIZE)
ffffffffc02046fa:	0d6a7d63          	bgeu	s4,s6,ffffffffc02047d4 <do_execve+0x3d8>
            struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
ffffffffc02046fe:	01893503          	ld	a0,24(s2)
ffffffffc0204702:	89d2                	mv	s3,s4
ffffffffc0204704:	866a                	mv	a2,s10
ffffffffc0204706:	85ce                	mv	a1,s3
ffffffffc0204708:	d39fe0ef          	jal	ra,ffffffffc0203440 <pgdir_alloc_page>
            if (page == NULL)
ffffffffc020470c:	f545                	bnez	a0,ffffffffc02046b4 <do_execve+0x2b8>
    ret = -E_NO_MEM;
ffffffffc020470e:	5df1                	li	s11,-4
ffffffffc0204710:	a09d                	j	ffffffffc0204776 <do_execve+0x37a>
        if (ph.p_flags & ELF_PF_W)
ffffffffc0204712:	0e051263          	bnez	a0,ffffffffc02047f6 <do_execve+0x3fa>
        if (ph.p_flags & ELF_PF_X)
ffffffffc0204716:	cfb9                	beqz	a5,ffffffffc0204774 <do_execve+0x378>
ffffffffc0204718:	4d61                	li	s10,24
ffffffffc020471a:	4691                	li	a3,4
ffffffffc020471c:	bfb1                	j	ffffffffc0204678 <do_execve+0x27c>
            exit_mmap(old);
ffffffffc020471e:	8526                	mv	a0,s1
ffffffffc0204720:	8c6ff0ef          	jal	ra,ffffffffc02037e6 <exit_mmap>
            put_pgdir(old);
ffffffffc0204724:	8526                	mv	a0,s1
ffffffffc0204726:	e12ff0ef          	jal	ra,ffffffffc0203d38 <put_pgdir>
            mm_destroy(old);
ffffffffc020472a:	8526                	mv	a0,s1
ffffffffc020472c:	f3bfe0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
ffffffffc0204730:	b521                	j	ffffffffc0204538 <do_execve+0x13c>
        intr_enable();
ffffffffc0204732:	a3afc0ef          	jal	ra,ffffffffc020096c <intr_enable>
        if (remaining == 0)
ffffffffc0204736:	e00911e3          	bnez	s2,ffffffffc0204538 <do_execve+0x13c>
ffffffffc020473a:	b7d5                	j	ffffffffc020471e <do_execve+0x322>
    if (size < sizeof(elf))
ffffffffc020473c:	03f00793          	li	a5,63
ffffffffc0204740:	1f57fc63          	bgeu	a5,s5,ffffffffc0204938 <do_execve+0x53c>
    memcpy(&elf, binary, sizeof(elf));
ffffffffc0204744:	04000613          	li	a2,64
ffffffffc0204748:	85a2                	mv	a1,s0
ffffffffc020474a:	0908                	addi	a0,sp,144
ffffffffc020474c:	165020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    if (elf.e_magic != ELF_MAGIC || elf.e_phentsize != sizeof(struct proghdr) ||
ffffffffc0204750:	474a                	lw	a4,144(sp)
ffffffffc0204752:	464c47b7          	lui	a5,0x464c4
ffffffffc0204756:	57f78793          	addi	a5,a5,1407 # 464c457f <_binary_obj___user_matrix_out_size+0x464b7e5f>
ffffffffc020475a:	1cf71f63          	bne	a4,a5,ffffffffc0204938 <do_execve+0x53c>
ffffffffc020475e:	0c615703          	lhu	a4,198(sp)
ffffffffc0204762:	03800793          	li	a5,56
ffffffffc0204766:	1cf71963          	bne	a4,a5,ffffffffc0204938 <do_execve+0x53c>
    struct Page *image = NULL;
ffffffffc020476a:	e402                	sd	zero,8(sp)
    size_t image_pages = 0;
ffffffffc020476c:	e802                	sd	zero,16(sp)
ffffffffc020476e:	bbe5                	j	ffffffffc0204566 <do_execve+0x16a>
    if (!entry_in_text)
ffffffffc0204770:	77a2                	ld	a5,40(sp)
ffffffffc0204772:	ebc1                	bnez	a5,ffffffffc0204802 <do_execve+0x406>
        ret = -E_INVAL_ELF;
ffffffffc0204774:	5de1                	li	s11,-8
    exit_mmap(mm);
ffffffffc0204776:	854a                	mv	a0,s2
ffffffffc0204778:	86eff0ef          	jal	ra,ffffffffc02037e6 <exit_mmap>
    put_pgdir(mm);
ffffffffc020477c:	854a                	mv	a0,s2
ffffffffc020477e:	dbaff0ef          	jal	ra,ffffffffc0203d38 <put_pgdir>
    mm_destroy(mm);
ffffffffc0204782:	854a                	mv	a0,s2
ffffffffc0204784:	ee3fe0ef          	jal	ra,ffffffffc0203666 <mm_destroy>
    if (image != NULL)
ffffffffc0204788:	67a2                	ld	a5,8(sp)
ffffffffc020478a:	c789                	beqz	a5,ffffffffc0204794 <do_execve+0x398>
        free_pages(image, image_pages);
ffffffffc020478c:	65c2                	ld	a1,16(sp)
ffffffffc020478e:	6522                	ld	a0,8(sp)
ffffffffc0204790:	d70fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    else if (image_pages != 0)
ffffffffc0204794:	67c2                	ld	a5,16(sp)
ffffffffc0204796:	22079a63          	bnez	a5,ffffffffc02049ca <do_execve+0x5ce>
}
ffffffffc020479a:	70f2                	ld	ra,312(sp)
ffffffffc020479c:	7452                	ld	s0,304(sp)
ffffffffc020479e:	74b2                	ld	s1,296(sp)
ffffffffc02047a0:	7912                	ld	s2,288(sp)
ffffffffc02047a2:	69f2                	ld	s3,280(sp)
ffffffffc02047a4:	6a52                	ld	s4,272(sp)
ffffffffc02047a6:	6ab2                	ld	s5,264(sp)
ffffffffc02047a8:	6b12                	ld	s6,256(sp)
ffffffffc02047aa:	7bee                	ld	s7,248(sp)
ffffffffc02047ac:	7c4e                	ld	s8,240(sp)
ffffffffc02047ae:	7cae                	ld	s9,232(sp)
ffffffffc02047b0:	7d0e                	ld	s10,224(sp)
ffffffffc02047b2:	856e                	mv	a0,s11
ffffffffc02047b4:	6dee                	ld	s11,216(sp)
ffffffffc02047b6:	6131                	addi	sp,sp,320
ffffffffc02047b8:	8082                	ret
                memcpy(dst + (lo - va), binary + ph.p_offset + (lo - ph.p_va), hi - lo);
ffffffffc02047ba:	7806                	ld	a6,96(sp)
ffffffffc02047bc:	41358533          	sub	a0,a1,s3
ffffffffc02047c0:	8e0d                	sub	a2,a2,a1
ffffffffc02047c2:	40d806b3          	sub	a3,a6,a3
ffffffffc02047c6:	95b6                	add	a1,a1,a3
ffffffffc02047c8:	95a2                	add	a1,a1,s0
ffffffffc02047ca:	9556                	add	a0,a0,s5
ffffffffc02047cc:	0e5020ef          	jal	ra,ffffffffc02070b0 <memcpy>
        for (uintptr_t va = ROUNDDOWN(ph.p_va, PGSIZE); va < end; va += PGSIZE)
ffffffffc02047d0:	f36a67e3          	bltu	s4,s6,ffffffffc02046fe <do_execve+0x302>
ffffffffc02047d4:	7a42                	ld	s4,48(sp)
ffffffffc02047d6:	79e2                	ld	s3,56(sp)
        next_page = ROUNDUP(end, PGSIZE);
ffffffffc02047d8:	6785                	lui	a5,0x1
ffffffffc02047da:	17fd                	addi	a5,a5,-1
ffffffffc02047dc:	9b3e                	add	s6,s6,a5
ffffffffc02047de:	77fd                	lui	a5,0xfffff
ffffffffc02047e0:	00fb7b33          	and	s6,s6,a5
ffffffffc02047e4:	b505                	j	ffffffffc0204604 <do_execve+0x208>
        if (ph.p_flags & ELF_PF_W)
ffffffffc02047e6:	468d                	li	a3,3
            perm |= PTE_R | PTE_W;
ffffffffc02047e8:	4d59                	li	s10,22
        if (ph.p_flags & ELF_PF_X)
ffffffffc02047ea:	e8078ee3          	beqz	a5,ffffffffc0204686 <do_execve+0x28a>
            flags |= VM_EXEC;
ffffffffc02047ee:	0046e693          	ori	a3,a3,4
ffffffffc02047f2:	4d79                	li	s10,30
ffffffffc02047f4:	b551                	j	ffffffffc0204678 <do_execve+0x27c>
        if (ph.p_flags & ELF_PF_W)
ffffffffc02047f6:	4689                	li	a3,2
ffffffffc02047f8:	bfc5                	j	ffffffffc02047e8 <do_execve+0x3ec>
        intr_disable();
ffffffffc02047fa:	978fc0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc02047fe:	4685                	li	a3,1
ffffffffc0204800:	b9ed                	j	ffffffffc02044fa <do_execve+0xfe>
    ret = mm_map(mm, stack_base, USTACKSIZE, VM_STACK | VM_READ | VM_WRITE, NULL);
ffffffffc0204802:	4701                	li	a4,0
ffffffffc0204804:	46ad                	li	a3,11
ffffffffc0204806:	00100637          	lui	a2,0x100
ffffffffc020480a:	7ff005b7          	lui	a1,0x7ff00
ffffffffc020480e:	854a                	mv	a0,s2
ffffffffc0204810:	ea9fe0ef          	jal	ra,ffffffffc02036b8 <mm_map>
ffffffffc0204814:	8daa                	mv	s11,a0
    if (ret != 0)
ffffffffc0204816:	f125                	bnez	a0,ffffffffc0204776 <do_execve+0x37a>
    for (uintptr_t va = USTACKTOP - 4 * PGSIZE; va < USTACKTOP; va += PGSIZE)
ffffffffc0204818:	7a02                	ld	s4,32(sp)
ffffffffc020481a:	54fd                	li	s1,-1
ffffffffc020481c:	4405                	li	s0,1
ffffffffc020481e:	7fffc9b7          	lui	s3,0x7fffc
ffffffffc0204822:	80b1                	srli	s1,s1,0xc
ffffffffc0204824:	047e                	slli	s0,s0,0x1f
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, PTE_U | PTE_R | PTE_W);
ffffffffc0204826:	01893503          	ld	a0,24(s2)
ffffffffc020482a:	4659                	li	a2,22
ffffffffc020482c:	85ce                	mv	a1,s3
ffffffffc020482e:	c13fe0ef          	jal	ra,ffffffffc0203440 <pgdir_alloc_page>
        if (page == NULL)
ffffffffc0204832:	ec050ee3          	beqz	a0,ffffffffc020470e <do_execve+0x312>
    return page - pages + nbase;
ffffffffc0204836:	000c3783          	ld	a5,0(s8)
    return KADDR(page2pa(page));
ffffffffc020483a:	000cb703          	ld	a4,0(s9)
    return page - pages + nbase;
ffffffffc020483e:	40f507b3          	sub	a5,a0,a5
ffffffffc0204842:	8799                	srai	a5,a5,0x6
ffffffffc0204844:	97d2                	add	a5,a5,s4
    return KADDR(page2pa(page));
ffffffffc0204846:	0097f633          	and	a2,a5,s1
    return page2ppn(page) << PGSHIFT;
ffffffffc020484a:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc020484c:	14e67663          	bgeu	a2,a4,ffffffffc0204998 <do_execve+0x59c>
ffffffffc0204850:	000bb503          	ld	a0,0(s7)
        memset(page2kva(page), 0, PGSIZE);
ffffffffc0204854:	6605                	lui	a2,0x1
ffffffffc0204856:	4581                	li	a1,0
ffffffffc0204858:	953e                	add	a0,a0,a5
ffffffffc020485a:	045020ef          	jal	ra,ffffffffc020709e <memset>
    for (uintptr_t va = USTACKTOP - 4 * PGSIZE; va < USTACKTOP; va += PGSIZE)
ffffffffc020485e:	6785                	lui	a5,0x1
ffffffffc0204860:	99be                	add	s3,s3,a5
ffffffffc0204862:	fc8992e3          	bne	s3,s0,ffffffffc0204826 <do_execve+0x42a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204866:	100027f3          	csrr	a5,sstatus
ffffffffc020486a:	8b89                	andi	a5,a5,2
ffffffffc020486c:	10079663          	bnez	a5,ffffffffc0204978 <do_execve+0x57c>
    return 0;
ffffffffc0204870:	f402                	sd	zero,40(sp)
    mm->mm_count += 1;
ffffffffc0204872:	03092783          	lw	a5,48(s2)
    current->mm = mm;
ffffffffc0204876:	000c4717          	auipc	a4,0xc4
ffffffffc020487a:	53270713          	addi	a4,a4,1330 # ffffffffc02c8da8 <current>
ffffffffc020487e:	6318                	ld	a4,0(a4)
ffffffffc0204880:	2785                	addiw	a5,a5,1
    current->pgdir = PADDR(mm->pgdir);
ffffffffc0204882:	01893683          	ld	a3,24(s2)
ffffffffc0204886:	02f92823          	sw	a5,48(s2)
    current->mm = mm;
ffffffffc020488a:	03273423          	sd	s2,40(a4)
    current->pgdir = PADDR(mm->pgdir);
ffffffffc020488e:	c02007b7          	lui	a5,0xc0200
ffffffffc0204892:	12f6e063          	bltu	a3,a5,ffffffffc02049b2 <do_execve+0x5b6>
ffffffffc0204896:	000bb783          	ld	a5,0(s7)
ffffffffc020489a:	8e9d                	sub	a3,a3,a5
ffffffffc020489c:	f754                	sd	a3,168(a4)
ffffffffc020489e:	577d                	li	a4,-1
ffffffffc02048a0:	00c6d793          	srli	a5,a3,0xc
ffffffffc02048a4:	177e                	slli	a4,a4,0x3f
ffffffffc02048a6:	8fd9                	or	a5,a5,a4
ffffffffc02048a8:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc02048ac:	12000073          	sfence.vma
    asm volatile ("fence.i" ::: "memory");
ffffffffc02048b0:	0000100f          	fence.i
    struct trapframe *tf = current->tf;
ffffffffc02048b4:	000c4797          	auipc	a5,0xc4
ffffffffc02048b8:	4f478793          	addi	a5,a5,1268 # ffffffffc02c8da8 <current>
ffffffffc02048bc:	639c                	ld	a5,0(a5)
    memset(tf, 0, sizeof(*tf));
ffffffffc02048be:	12000613          	li	a2,288
ffffffffc02048c2:	4581                	li	a1,0
    struct trapframe *tf = current->tf;
ffffffffc02048c4:	73c0                	ld	s0,160(a5)
    memset(tf, 0, sizeof(*tf));
ffffffffc02048c6:	8522                	mv	a0,s0
ffffffffc02048c8:	7d6020ef          	jal	ra,ffffffffc020709e <memset>
    tf->epc = elf.e_entry;
ffffffffc02048cc:	77aa                	ld	a5,168(sp)
ffffffffc02048ce:	10f43423          	sd	a5,264(s0)
    tf->gpr.sp = USTACKTOP;
ffffffffc02048d2:	4785                	li	a5,1
ffffffffc02048d4:	07fe                	slli	a5,a5,0x1f
ffffffffc02048d6:	e81c                	sd	a5,16(s0)
    tf->status = (read_csr(sstatus) | SSTATUS_SUM | SSTATUS_SPIE) &
ffffffffc02048d8:	100027f3          	csrr	a5,sstatus
ffffffffc02048dc:	fffc0737          	lui	a4,0xfffc0
ffffffffc02048e0:	edd70713          	addi	a4,a4,-291 # fffffffffffbfedd <end+0x3fcf7105>
ffffffffc02048e4:	8ff9                	and	a5,a5,a4
ffffffffc02048e6:	00040737          	lui	a4,0x40
ffffffffc02048ea:	02070713          	addi	a4,a4,32 # 40020 <_binary_obj___user_matrix_out_size+0x33900>
ffffffffc02048ee:	8fd9                	or	a5,a5,a4
ffffffffc02048f0:	10f43023          	sd	a5,256(s0)
    if (flag)
ffffffffc02048f4:	77a2                	ld	a5,40(sp)
ffffffffc02048f6:	efa5                	bnez	a5,ffffffffc020496e <do_execve+0x572>
    if (image != NULL)
ffffffffc02048f8:	67a2                	ld	a5,8(sp)
ffffffffc02048fa:	c789                	beqz	a5,ffffffffc0204904 <do_execve+0x508>
        free_pages(image, image_pages);
ffffffffc02048fc:	65c2                	ld	a1,16(sp)
ffffffffc02048fe:	6522                	ld	a0,8(sp)
ffffffffc0204900:	c00fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204904:	000c4797          	auipc	a5,0xc4
ffffffffc0204908:	4a478793          	addi	a5,a5,1188 # ffffffffc02c8da8 <current>
ffffffffc020490c:	6380                	ld	s0,0(a5)
ffffffffc020490e:	4641                	li	a2,16
ffffffffc0204910:	4581                	li	a1,0
ffffffffc0204912:	0b440413          	addi	s0,s0,180
ffffffffc0204916:	8522                	mv	a0,s0
ffffffffc0204918:	786020ef          	jal	ra,ffffffffc020709e <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc020491c:	463d                	li	a2,15
ffffffffc020491e:	00ac                	addi	a1,sp,72
ffffffffc0204920:	8522                	mv	a0,s0
ffffffffc0204922:	78e020ef          	jal	ra,ffffffffc02070b0 <memcpy>
ffffffffc0204926:	bd95                	j	ffffffffc020479a <do_execve+0x39e>
        return -E_INVAL;
ffffffffc0204928:	5df5                	li	s11,-3
ffffffffc020492a:	bd85                	j	ffffffffc020479a <do_execve+0x39e>
        free_pages(image, image_pages);
ffffffffc020492c:	65c2                	ld	a1,16(sp)
ffffffffc020492e:	6522                	ld	a0,8(sp)
        return -E_INVAL_ELF;
ffffffffc0204930:	5de1                	li	s11,-8
        free_pages(image, image_pages);
ffffffffc0204932:	bcefd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    if (ret == 0)
ffffffffc0204936:	bdb9                	j	ffffffffc0204794 <do_execve+0x398>
        return -E_INVAL_ELF;
ffffffffc0204938:	5de1                	li	s11,-8
ffffffffc020493a:	b585                	j	ffffffffc020479a <do_execve+0x39e>
    if (image != NULL)
ffffffffc020493c:	67a2                	ld	a5,8(sp)
        return -E_INVAL_ELF;
ffffffffc020493e:	5de1                	li	s11,-8
    if (image != NULL)
ffffffffc0204940:	e4078ae3          	beqz	a5,ffffffffc0204794 <do_execve+0x398>
        free_pages(image, image_pages);
ffffffffc0204944:	65c2                	ld	a1,16(sp)
ffffffffc0204946:	853e                	mv	a0,a5
ffffffffc0204948:	bb8fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    if (ret == 0)
ffffffffc020494c:	b5a1                	j	ffffffffc0204794 <do_execve+0x398>
ffffffffc020494e:	8daa                	mv	s11,a0
ffffffffc0204950:	b51d                	j	ffffffffc0204776 <do_execve+0x37a>
    if (image != NULL)
ffffffffc0204952:	6522                	ld	a0,8(sp)
        return -E_INVAL_ELF;
ffffffffc0204954:	5de1                	li	s11,-8
    if (image != NULL)
ffffffffc0204956:	e2050fe3          	beqz	a0,ffffffffc0204794 <do_execve+0x398>
        free_pages(image, image_pages);
ffffffffc020495a:	65c2                	ld	a1,16(sp)
ffffffffc020495c:	ba4fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
    if (ret == 0)
ffffffffc0204960:	bd15                	j	ffffffffc0204794 <do_execve+0x398>
        return -E_NO_MEM;
ffffffffc0204962:	5df1                	li	s11,-4
ffffffffc0204964:	bd39                	j	ffffffffc0204782 <do_execve+0x386>
    if (image != NULL)
ffffffffc0204966:	67a2                	ld	a5,8(sp)
        return -E_NO_MEM;
ffffffffc0204968:	5df1                	li	s11,-4
    if (image != NULL)
ffffffffc020496a:	ffe9                	bnez	a5,ffffffffc0204944 <do_execve+0x548>
ffffffffc020496c:	b525                	j	ffffffffc0204794 <do_execve+0x398>
        intr_enable();
ffffffffc020496e:	ffffb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204972:	b759                	j	ffffffffc02048f8 <do_execve+0x4fc>
            return -E_NO_MEM;
ffffffffc0204974:	5df1                	li	s11,-4
ffffffffc0204976:	b515                	j	ffffffffc020479a <do_execve+0x39e>
        intr_disable();
ffffffffc0204978:	ffbfb0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc020497c:	bddd                	j	ffffffffc0204872 <do_execve+0x476>
    return KADDR(page2pa(page));
ffffffffc020497e:	86aa                	mv	a3,a0
ffffffffc0204980:	00003617          	auipc	a2,0x3
ffffffffc0204984:	54860613          	addi	a2,a2,1352 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc0204988:	07100593          	li	a1,113
ffffffffc020498c:	00003517          	auipc	a0,0x3
ffffffffc0204990:	56450513          	addi	a0,a0,1380 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0204994:	ac3fb0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0204998:	86be                	mv	a3,a5
ffffffffc020499a:	00003617          	auipc	a2,0x3
ffffffffc020499e:	52e60613          	addi	a2,a2,1326 # ffffffffc0207ec8 <default_pmm_manager+0x38>
ffffffffc02049a2:	07100593          	li	a1,113
ffffffffc02049a6:	00003517          	auipc	a0,0x3
ffffffffc02049aa:	54a50513          	addi	a0,a0,1354 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc02049ae:	aa9fb0ef          	jal	ra,ffffffffc0200456 <__panic>
    current->pgdir = PADDR(mm->pgdir);
ffffffffc02049b2:	00003617          	auipc	a2,0x3
ffffffffc02049b6:	5be60613          	addi	a2,a2,1470 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc02049ba:	1d900593          	li	a1,473
ffffffffc02049be:	00004517          	auipc	a0,0x4
ffffffffc02049c2:	f4a50513          	addi	a0,a0,-182 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc02049c6:	a91fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        return do_exit(ret);
ffffffffc02049ca:	856e                	mv	a0,s11
ffffffffc02049cc:	8cdff0ef          	jal	ra,ffffffffc0204298 <do_exit>

ffffffffc02049d0 <user_main>:
{
ffffffffc02049d0:	7179                	addi	sp,sp,-48
ffffffffc02049d2:	e84a                	sd	s2,16(sp)
    int ret = KERNEL_EXECVE(priority);
ffffffffc02049d4:	000c4917          	auipc	s2,0xc4
ffffffffc02049d8:	3d490913          	addi	s2,s2,980 # ffffffffc02c8da8 <current>
ffffffffc02049dc:	00093783          	ld	a5,0(s2)
ffffffffc02049e0:	00004617          	auipc	a2,0x4
ffffffffc02049e4:	f9860613          	addi	a2,a2,-104 # ffffffffc0208978 <default_pmm_manager+0xae8>
ffffffffc02049e8:	00004517          	auipc	a0,0x4
ffffffffc02049ec:	fa050513          	addi	a0,a0,-96 # ffffffffc0208988 <default_pmm_manager+0xaf8>
ffffffffc02049f0:	43cc                	lw	a1,4(a5)
{
ffffffffc02049f2:	ec26                	sd	s1,24(sp)
ffffffffc02049f4:	e44e                	sd	s3,8(sp)
ffffffffc02049f6:	f406                	sd	ra,40(sp)
ffffffffc02049f8:	f022                	sd	s0,32(sp)
    int ret = KERNEL_EXECVE(priority);
ffffffffc02049fa:	fa2fb0ef          	jal	ra,ffffffffc020019c <cprintf>
    struct trapframe *frame = (struct trapframe *)(current->kstack + KSTACKSIZE) - 1;
ffffffffc02049fe:	00093703          	ld	a4,0(s2)
ffffffffc0204a02:	6789                	lui	a5,0x2
ffffffffc0204a04:	ee078793          	addi	a5,a5,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x8070>
ffffffffc0204a08:	6b04                	ld	s1,16(a4)
    struct trapframe *previous = current->tf;
ffffffffc0204a0a:	0a073983          	ld	s3,160(a4)
    struct trapframe *frame = (struct trapframe *)(current->kstack + KSTACKSIZE) - 1;
ffffffffc0204a0e:	94be                	add	s1,s1,a5
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204a10:	100027f3          	csrr	a5,sstatus
ffffffffc0204a14:	8b89                	andi	a5,a5,2
ffffffffc0204a16:	ebb1                	bnez	a5,ffffffffc0204a6a <user_main+0x9a>
    current->tf = frame;
ffffffffc0204a18:	f344                	sd	s1,160(a4)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204a1a:	00004517          	auipc	a0,0x4
ffffffffc0204a1e:	f5e50513          	addi	a0,a0,-162 # ffffffffc0208978 <default_pmm_manager+0xae8>
ffffffffc0204a22:	5da020ef          	jal	ra,ffffffffc0206ffc <strlen>
ffffffffc0204a26:	85aa                	mv	a1,a0
ffffffffc0204a28:	3fe07697          	auipc	a3,0x3fe07
ffffffffc0204a2c:	d2868693          	addi	a3,a3,-728 # b750 <_binary_obj___user_priority_out_size>
ffffffffc0204a30:	0007f617          	auipc	a2,0x7f
ffffffffc0204a34:	3c060613          	addi	a2,a2,960 # ffffffffc0283df0 <_binary_obj___user_priority_out_start>
ffffffffc0204a38:	00004517          	auipc	a0,0x4
ffffffffc0204a3c:	f4050513          	addi	a0,a0,-192 # ffffffffc0208978 <default_pmm_manager+0xae8>
ffffffffc0204a40:	9bdff0ef          	jal	ra,ffffffffc02043fc <do_execve>
ffffffffc0204a44:	842a                	mv	s0,a0
    if (ret == 0)
ffffffffc0204a46:	c92d                	beqz	a0,ffffffffc0204ab8 <user_main+0xe8>
    current->tf = previous;
ffffffffc0204a48:	00093783          	ld	a5,0(s2)
ffffffffc0204a4c:	0b37b023          	sd	s3,160(a5)
    panic("user_main: kernel_execve returned %d.\n", ret);
ffffffffc0204a50:	86a2                	mv	a3,s0
ffffffffc0204a52:	00004617          	auipc	a2,0x4
ffffffffc0204a56:	f5e60613          	addi	a2,a2,-162 # ffffffffc02089b0 <default_pmm_manager+0xb20>
ffffffffc0204a5a:	2ff00593          	li	a1,767
ffffffffc0204a5e:	00004517          	auipc	a0,0x4
ffffffffc0204a62:	eaa50513          	addi	a0,a0,-342 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204a66:	9f1fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        intr_disable();
ffffffffc0204a6a:	f09fb0ef          	jal	ra,ffffffffc0200972 <intr_disable>
    current->tf = frame;
ffffffffc0204a6e:	00093783          	ld	a5,0(s2)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204a72:	00004517          	auipc	a0,0x4
ffffffffc0204a76:	f0650513          	addi	a0,a0,-250 # ffffffffc0208978 <default_pmm_manager+0xae8>
    current->tf = frame;
ffffffffc0204a7a:	f3c4                	sd	s1,160(a5)
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0204a7c:	580020ef          	jal	ra,ffffffffc0206ffc <strlen>
ffffffffc0204a80:	85aa                	mv	a1,a0
ffffffffc0204a82:	3fe07697          	auipc	a3,0x3fe07
ffffffffc0204a86:	cce68693          	addi	a3,a3,-818 # b750 <_binary_obj___user_priority_out_size>
ffffffffc0204a8a:	0007f617          	auipc	a2,0x7f
ffffffffc0204a8e:	36660613          	addi	a2,a2,870 # ffffffffc0283df0 <_binary_obj___user_priority_out_start>
ffffffffc0204a92:	00004517          	auipc	a0,0x4
ffffffffc0204a96:	ee650513          	addi	a0,a0,-282 # ffffffffc0208978 <default_pmm_manager+0xae8>
ffffffffc0204a9a:	963ff0ef          	jal	ra,ffffffffc02043fc <do_execve>
ffffffffc0204a9e:	842a                	mv	s0,a0
    if (ret == 0)
ffffffffc0204aa0:	c901                	beqz	a0,ffffffffc0204ab0 <user_main+0xe0>
    current->tf = previous;
ffffffffc0204aa2:	00093783          	ld	a5,0(s2)
ffffffffc0204aa6:	0b37b023          	sd	s3,160(a5)
        intr_enable();
ffffffffc0204aaa:	ec3fb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204aae:	b74d                	j	ffffffffc0204a50 <user_main+0x80>
        forkrets(frame);
ffffffffc0204ab0:	8526                	mv	a0,s1
ffffffffc0204ab2:	b74fc0ef          	jal	ra,ffffffffc0200e26 <forkrets>
ffffffffc0204ab6:	b7f5                	j	ffffffffc0204aa2 <user_main+0xd2>
ffffffffc0204ab8:	8526                	mv	a0,s1
ffffffffc0204aba:	b6cfc0ef          	jal	ra,ffffffffc0200e26 <forkrets>
ffffffffc0204abe:	b769                	j	ffffffffc0204a48 <user_main+0x78>

ffffffffc0204ac0 <do_wait.part.0>:
do_wait(int pid, int *code_store)
ffffffffc0204ac0:	711d                	addi	sp,sp,-96
        current->wait_state = WT_CHILD;
ffffffffc0204ac2:	800007b7          	lui	a5,0x80000
do_wait(int pid, int *code_store)
ffffffffc0204ac6:	e4a6                	sd	s1,72(sp)
ffffffffc0204ac8:	e0ca                	sd	s2,64(sp)
ffffffffc0204aca:	fc4e                	sd	s3,56(sp)
ffffffffc0204acc:	f852                	sd	s4,48(sp)
ffffffffc0204ace:	f05a                	sd	s6,32(sp)
ffffffffc0204ad0:	ec5e                	sd	s7,24(sp)
ffffffffc0204ad2:	ec86                	sd	ra,88(sp)
ffffffffc0204ad4:	e8a2                	sd	s0,80(sp)
ffffffffc0204ad6:	f456                	sd	s5,40(sp)
ffffffffc0204ad8:	84aa                	mv	s1,a0
ffffffffc0204ada:	89ae                	mv	s3,a1
ffffffffc0204adc:	000c4b17          	auipc	s6,0xc4
ffffffffc0204ae0:	2ccb0b13          	addi	s6,s6,716 # ffffffffc02c8da8 <current>
        return 1;
ffffffffc0204ae4:	4b85                	li	s7,1
            if (child->state == PROC_ZOMBIE)
ffffffffc0204ae6:	490d                	li	s2,3
        current->wait_state = WT_CHILD;
ffffffffc0204ae8:	00178a13          	addi	s4,a5,1 # ffffffff80000001 <_binary_obj___user_matrix_out_size+0xffffffff7fff38e1>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204aec:	100027f3          	csrr	a5,sstatus
ffffffffc0204af0:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204af2:	4a81                	li	s5,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204af4:	0e079763          	bnez	a5,ffffffffc0204be2 <do_wait.part.0+0x122>
        if (current->flags & PF_EXITING)
ffffffffc0204af8:	000b3683          	ld	a3,0(s6)
ffffffffc0204afc:	0b06a783          	lw	a5,176(a3)
ffffffffc0204b00:	8b85                	andi	a5,a5,1
ffffffffc0204b02:	10079763          	bnez	a5,ffffffffc0204c10 <do_wait.part.0+0x150>
        for (struct proc_struct *child = current->cptr; child != NULL; child = child->optr)
ffffffffc0204b06:	7ae0                	ld	s0,240(a3)
ffffffffc0204b08:	cc11                	beqz	s0,ffffffffc0204b24 <do_wait.part.0+0x64>
        bool intr_flag, has_child = 0;
ffffffffc0204b0a:	4701                	li	a4,0
            if (pid != 0 && pid != child->pid)
ffffffffc0204b0c:	c481                	beqz	s1,ffffffffc0204b14 <do_wait.part.0+0x54>
ffffffffc0204b0e:	405c                	lw	a5,4(s0)
ffffffffc0204b10:	00979663          	bne	a5,s1,ffffffffc0204b1c <do_wait.part.0+0x5c>
            if (child->state == PROC_ZOMBIE)
ffffffffc0204b14:	401c                	lw	a5,0(s0)
ffffffffc0204b16:	03278563          	beq	a5,s2,ffffffffc0204b40 <do_wait.part.0+0x80>
            has_child = 1;
ffffffffc0204b1a:	4705                	li	a4,1
        for (struct proc_struct *child = current->cptr; child != NULL; child = child->optr)
ffffffffc0204b1c:	10043403          	ld	s0,256(s0)
ffffffffc0204b20:	f475                	bnez	s0,ffffffffc0204b0c <do_wait.part.0+0x4c>
        if (!has_child)
ffffffffc0204b22:	e74d                	bnez	a4,ffffffffc0204bcc <do_wait.part.0+0x10c>
            return -E_BAD_PROC;
ffffffffc0204b24:	5579                	li	a0,-2
    if (flag)
ffffffffc0204b26:	0e0a9063          	bnez	s5,ffffffffc0204c06 <do_wait.part.0+0x146>
}
ffffffffc0204b2a:	60e6                	ld	ra,88(sp)
ffffffffc0204b2c:	6446                	ld	s0,80(sp)
ffffffffc0204b2e:	64a6                	ld	s1,72(sp)
ffffffffc0204b30:	6906                	ld	s2,64(sp)
ffffffffc0204b32:	79e2                	ld	s3,56(sp)
ffffffffc0204b34:	7a42                	ld	s4,48(sp)
ffffffffc0204b36:	7aa2                	ld	s5,40(sp)
ffffffffc0204b38:	7b02                	ld	s6,32(sp)
ffffffffc0204b3a:	6be2                	ld	s7,24(sp)
ffffffffc0204b3c:	6125                	addi	sp,sp,96
ffffffffc0204b3e:	8082                	ret
                if (code_store != NULL)
ffffffffc0204b40:	00098863          	beqz	s3,ffffffffc0204b50 <do_wait.part.0+0x90>
                    memcpy(code_store, &child->exit_code, sizeof(*code_store));
ffffffffc0204b44:	4611                	li	a2,4
ffffffffc0204b46:	0e840593          	addi	a1,s0,232
ffffffffc0204b4a:	854e                	mv	a0,s3
ffffffffc0204b4c:	564020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    __list_del(listelm->prev, listelm->next);
ffffffffc0204b50:	6c70                	ld	a2,216(s0)
ffffffffc0204b52:	7074                	ld	a3,224(s0)
    if (proc->optr != NULL)
ffffffffc0204b54:	10043703          	ld	a4,256(s0)
        proc->optr->yptr = proc->yptr;
ffffffffc0204b58:	7c7c                	ld	a5,248(s0)
    prev->next = next;
ffffffffc0204b5a:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204b5c:	e290                	sd	a2,0(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc0204b5e:	6470                	ld	a2,200(s0)
ffffffffc0204b60:	6874                	ld	a3,208(s0)
    prev->next = next;
ffffffffc0204b62:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204b64:	e290                	sd	a2,0(a3)
    if (proc->optr != NULL)
ffffffffc0204b66:	c319                	beqz	a4,ffffffffc0204b6c <do_wait.part.0+0xac>
        proc->optr->yptr = proc->yptr;
ffffffffc0204b68:	ff7c                	sd	a5,248(a4)
    if (proc->yptr != NULL)
ffffffffc0204b6a:	7c7c                	ld	a5,248(s0)
ffffffffc0204b6c:	cfbd                	beqz	a5,ffffffffc0204bea <do_wait.part.0+0x12a>
        proc->yptr->optr = proc->optr;
ffffffffc0204b6e:	10e7b023          	sd	a4,256(a5)
    nr_process--;
ffffffffc0204b72:	000c4717          	auipc	a4,0xc4
ffffffffc0204b76:	24e70713          	addi	a4,a4,590 # ffffffffc02c8dc0 <nr_process>
ffffffffc0204b7a:	431c                	lw	a5,0(a4)
ffffffffc0204b7c:	37fd                	addiw	a5,a5,-1
ffffffffc0204b7e:	c31c                	sw	a5,0(a4)
ffffffffc0204b80:	080a9063          	bnez	s5,ffffffffc0204c00 <do_wait.part.0+0x140>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204b84:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc0204b86:	c02007b7          	lui	a5,0xc0200
ffffffffc0204b8a:	08f6e863          	bltu	a3,a5,ffffffffc0204c1a <do_wait.part.0+0x15a>
ffffffffc0204b8e:	000c4797          	auipc	a5,0xc4
ffffffffc0204b92:	2127b783          	ld	a5,530(a5) # ffffffffc02c8da0 <va_pa_offset>
ffffffffc0204b96:	8e9d                	sub	a3,a3,a5
    if (PPN(pa) >= npage)
ffffffffc0204b98:	82b1                	srli	a3,a3,0xc
ffffffffc0204b9a:	000c4797          	auipc	a5,0xc4
ffffffffc0204b9e:	1ee7b783          	ld	a5,494(a5) # ffffffffc02c8d88 <npage>
ffffffffc0204ba2:	08f6f863          	bgeu	a3,a5,ffffffffc0204c32 <do_wait.part.0+0x172>
    return &pages[PPN(pa) - nbase];
ffffffffc0204ba6:	00005517          	auipc	a0,0x5
ffffffffc0204baa:	6da53503          	ld	a0,1754(a0) # ffffffffc020a280 <nbase>
ffffffffc0204bae:	8e89                	sub	a3,a3,a0
ffffffffc0204bb0:	069a                	slli	a3,a3,0x6
ffffffffc0204bb2:	000c4517          	auipc	a0,0xc4
ffffffffc0204bb6:	1de53503          	ld	a0,478(a0) # ffffffffc02c8d90 <pages>
ffffffffc0204bba:	9536                	add	a0,a0,a3
ffffffffc0204bbc:	4589                	li	a1,2
ffffffffc0204bbe:	942fd0ef          	jal	ra,ffffffffc0201d00 <free_pages>
                kfree(child);
ffffffffc0204bc2:	8522                	mv	a0,s0
ffffffffc0204bc4:	fd1fc0ef          	jal	ra,ffffffffc0201b94 <kfree>
                return 0;
ffffffffc0204bc8:	4501                	li	a0,0
ffffffffc0204bca:	b785                	j	ffffffffc0204b2a <do_wait.part.0+0x6a>
        current->state = PROC_SLEEPING;
ffffffffc0204bcc:	0176a023          	sw	s7,0(a3)
        current->wait_state = WT_CHILD;
ffffffffc0204bd0:	0f46a623          	sw	s4,236(a3)
        schedule();
ffffffffc0204bd4:	6bf000ef          	jal	ra,ffffffffc0205a92 <schedule>
ffffffffc0204bd8:	f00a8ae3          	beqz	s5,ffffffffc0204aec <do_wait.part.0+0x2c>
        intr_enable();
ffffffffc0204bdc:	d91fb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204be0:	b731                	j	ffffffffc0204aec <do_wait.part.0+0x2c>
        intr_disable();
ffffffffc0204be2:	d91fb0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc0204be6:	4a85                	li	s5,1
ffffffffc0204be8:	bf01                	j	ffffffffc0204af8 <do_wait.part.0+0x38>
        proc->parent->cptr = proc->optr;
ffffffffc0204bea:	701c                	ld	a5,32(s0)
ffffffffc0204bec:	fbf8                	sd	a4,240(a5)
    nr_process--;
ffffffffc0204bee:	000c4717          	auipc	a4,0xc4
ffffffffc0204bf2:	1d270713          	addi	a4,a4,466 # ffffffffc02c8dc0 <nr_process>
ffffffffc0204bf6:	431c                	lw	a5,0(a4)
ffffffffc0204bf8:	37fd                	addiw	a5,a5,-1
ffffffffc0204bfa:	c31c                	sw	a5,0(a4)
    if (flag)
ffffffffc0204bfc:	f80a84e3          	beqz	s5,ffffffffc0204b84 <do_wait.part.0+0xc4>
        intr_enable();
ffffffffc0204c00:	d6dfb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204c04:	b741                	j	ffffffffc0204b84 <do_wait.part.0+0xc4>
ffffffffc0204c06:	e42a                	sd	a0,8(sp)
ffffffffc0204c08:	d65fb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204c0c:	6522                	ld	a0,8(sp)
ffffffffc0204c0e:	bf31                	j	ffffffffc0204b2a <do_wait.part.0+0x6a>
    if (flag)
ffffffffc0204c10:	020a9d63          	bnez	s5,ffffffffc0204c4a <do_wait.part.0+0x18a>
            return do_exit(-E_KILLED);
ffffffffc0204c14:	555d                	li	a0,-9
ffffffffc0204c16:	e82ff0ef          	jal	ra,ffffffffc0204298 <do_exit>
    return pa2page(PADDR(kva));
ffffffffc0204c1a:	00003617          	auipc	a2,0x3
ffffffffc0204c1e:	35660613          	addi	a2,a2,854 # ffffffffc0207f70 <default_pmm_manager+0xe0>
ffffffffc0204c22:	07700593          	li	a1,119
ffffffffc0204c26:	00003517          	auipc	a0,0x3
ffffffffc0204c2a:	2ca50513          	addi	a0,a0,714 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0204c2e:	829fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204c32:	00003617          	auipc	a2,0x3
ffffffffc0204c36:	36660613          	addi	a2,a2,870 # ffffffffc0207f98 <default_pmm_manager+0x108>
ffffffffc0204c3a:	06900593          	li	a1,105
ffffffffc0204c3e:	00003517          	auipc	a0,0x3
ffffffffc0204c42:	2b250513          	addi	a0,a0,690 # ffffffffc0207ef0 <default_pmm_manager+0x60>
ffffffffc0204c46:	811fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        intr_enable();
ffffffffc0204c4a:	d23fb0ef          	jal	ra,ffffffffc020096c <intr_enable>
ffffffffc0204c4e:	b7d9                	j	ffffffffc0204c14 <do_wait.part.0+0x154>

ffffffffc0204c50 <do_wait>:
{
ffffffffc0204c50:	1101                	addi	sp,sp,-32
ffffffffc0204c52:	e822                	sd	s0,16(sp)
ffffffffc0204c54:	e426                	sd	s1,8(sp)
ffffffffc0204c56:	ec06                	sd	ra,24(sp)
ffffffffc0204c58:	842e                	mv	s0,a1
ffffffffc0204c5a:	84aa                	mv	s1,a0
    if (code_store != NULL &&
ffffffffc0204c5c:	c18d                	beqz	a1,ffffffffc0204c7e <do_wait+0x2e>
        !proc_buffer_access(current->mm, code_store, sizeof(*code_store), 1))
ffffffffc0204c5e:	000c4797          	auipc	a5,0xc4
ffffffffc0204c62:	14a7b783          	ld	a5,330(a5) # ffffffffc02c8da8 <current>
ffffffffc0204c66:	7788                	ld	a0,40(a5)
ffffffffc0204c68:	4685                	li	a3,1
ffffffffc0204c6a:	4611                	li	a2,4
ffffffffc0204c6c:	fe7fe0ef          	jal	ra,ffffffffc0203c52 <proc_buffer_access>
    if (code_store != NULL &&
ffffffffc0204c70:	e519                	bnez	a0,ffffffffc0204c7e <do_wait+0x2e>
}
ffffffffc0204c72:	60e2                	ld	ra,24(sp)
ffffffffc0204c74:	6442                	ld	s0,16(sp)
ffffffffc0204c76:	64a2                	ld	s1,8(sp)
ffffffffc0204c78:	5575                	li	a0,-3
ffffffffc0204c7a:	6105                	addi	sp,sp,32
ffffffffc0204c7c:	8082                	ret
ffffffffc0204c7e:	85a2                	mv	a1,s0
ffffffffc0204c80:	6442                	ld	s0,16(sp)
ffffffffc0204c82:	60e2                	ld	ra,24(sp)
ffffffffc0204c84:	8526                	mv	a0,s1
ffffffffc0204c86:	64a2                	ld	s1,8(sp)
ffffffffc0204c88:	6105                	addi	sp,sp,32
ffffffffc0204c8a:	e37ff06f          	j	ffffffffc0204ac0 <do_wait.part.0>

ffffffffc0204c8e <init_main>:

static int
init_main(void *arg)
{
ffffffffc0204c8e:	1101                	addi	sp,sp,-32
ffffffffc0204c90:	e822                	sd	s0,16(sp)
ffffffffc0204c92:	ec06                	sd	ra,24(sp)
ffffffffc0204c94:	e426                	sd	s1,8(sp)
    size_t initial_refs = managed_page_refs();
ffffffffc0204c96:	f87fe0ef          	jal	ra,ffffffffc0203c1c <managed_page_refs>
ffffffffc0204c9a:	842a                	mv	s0,a0
    int pid = kernel_thread(user_main, NULL, 0);
ffffffffc0204c9c:	4601                	li	a2,0
ffffffffc0204c9e:	4581                	li	a1,0
ffffffffc0204ca0:	00000517          	auipc	a0,0x0
ffffffffc0204ca4:	d3050513          	addi	a0,a0,-720 # ffffffffc02049d0 <user_main>
ffffffffc0204ca8:	da0ff0ef          	jal	ra,ffffffffc0204248 <kernel_thread>
    if (pid < 0)
ffffffffc0204cac:	04054563          	bltz	a0,ffffffffc0204cf6 <init_main+0x68>
    if (code_store != NULL &&
ffffffffc0204cb0:	4581                	li	a1,0
ffffffffc0204cb2:	4501                	li	a0,0
ffffffffc0204cb4:	e0dff0ef          	jal	ra,ffffffffc0204ac0 <do_wait.part.0>
        panic("init_main: failed to create user thread (%d).\n", pid);
    int ret;
    while ((ret = do_wait(0, NULL)) == 0)
ffffffffc0204cb8:	dd65                	beqz	a0,ffffffffc0204cb0 <init_main+0x22>
        continue;
    assert(ret == -E_BAD_PROC && current == initproc && initproc->cptr == NULL);
ffffffffc0204cba:	57f9                	li	a5,-2
ffffffffc0204cbc:	00f51d63          	bne	a0,a5,ffffffffc0204cd6 <init_main+0x48>
ffffffffc0204cc0:	000c4497          	auipc	s1,0xc4
ffffffffc0204cc4:	0e848493          	addi	s1,s1,232 # ffffffffc02c8da8 <current>
ffffffffc0204cc8:	6098                	ld	a4,0(s1)
ffffffffc0204cca:	000c4797          	auipc	a5,0xc4
ffffffffc0204cce:	0ee7b783          	ld	a5,238(a5) # ffffffffc02c8db8 <initproc>
ffffffffc0204cd2:	02f70f63          	beq	a4,a5,ffffffffc0204d10 <init_main+0x82>
ffffffffc0204cd6:	00004697          	auipc	a3,0x4
ffffffffc0204cda:	d3268693          	addi	a3,a3,-718 # ffffffffc0208a08 <default_pmm_manager+0xb78>
ffffffffc0204cde:	00003617          	auipc	a2,0x3
ffffffffc0204ce2:	e0260613          	addi	a2,a2,-510 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0204ce6:	31700593          	li	a1,791
ffffffffc0204cea:	00004517          	auipc	a0,0x4
ffffffffc0204cee:	c1e50513          	addi	a0,a0,-994 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204cf2:	f64fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("init_main: failed to create user thread (%d).\n", pid);
ffffffffc0204cf6:	86aa                	mv	a3,a0
ffffffffc0204cf8:	00004617          	auipc	a2,0x4
ffffffffc0204cfc:	ce060613          	addi	a2,a2,-800 # ffffffffc02089d8 <default_pmm_manager+0xb48>
ffffffffc0204d00:	31300593          	li	a1,787
ffffffffc0204d04:	00004517          	auipc	a0,0x4
ffffffffc0204d08:	c0450513          	addi	a0,a0,-1020 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204d0c:	f4afb0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(ret == -E_BAD_PROC && current == initproc && initproc->cptr == NULL);
ffffffffc0204d10:	7bf8                	ld	a4,240(a5)
ffffffffc0204d12:	f371                	bnez	a4,ffffffffc0204cd6 <init_main+0x48>
    assert(idleproc->cptr == initproc && initproc->parent == idleproc);
ffffffffc0204d14:	000c4717          	auipc	a4,0xc4
ffffffffc0204d18:	09c73703          	ld	a4,156(a4) # ffffffffc02c8db0 <idleproc>
ffffffffc0204d1c:	7b74                	ld	a3,240(a4)
ffffffffc0204d1e:	02d78263          	beq	a5,a3,ffffffffc0204d42 <init_main+0xb4>
ffffffffc0204d22:	00004697          	auipc	a3,0x4
ffffffffc0204d26:	d2e68693          	addi	a3,a3,-722 # ffffffffc0208a50 <default_pmm_manager+0xbc0>
ffffffffc0204d2a:	00003617          	auipc	a2,0x3
ffffffffc0204d2e:	db660613          	addi	a2,a2,-586 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0204d32:	31800593          	li	a1,792
ffffffffc0204d36:	00004517          	auipc	a0,0x4
ffffffffc0204d3a:	bd250513          	addi	a0,a0,-1070 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204d3e:	f18fb0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0204d42:	7394                	ld	a3,32(a5)
ffffffffc0204d44:	fcd71fe3          	bne	a4,a3,ffffffffc0204d22 <init_main+0x94>
    assert(initproc->optr == NULL && initproc->yptr == NULL && nr_process == 2);
ffffffffc0204d48:	1007b703          	ld	a4,256(a5)
ffffffffc0204d4c:	c30d                	beqz	a4,ffffffffc0204d6e <init_main+0xe0>
ffffffffc0204d4e:	00004697          	auipc	a3,0x4
ffffffffc0204d52:	d4268693          	addi	a3,a3,-702 # ffffffffc0208a90 <default_pmm_manager+0xc00>
ffffffffc0204d56:	00003617          	auipc	a2,0x3
ffffffffc0204d5a:	d8a60613          	addi	a2,a2,-630 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0204d5e:	31900593          	li	a1,793
ffffffffc0204d62:	00004517          	auipc	a0,0x4
ffffffffc0204d66:	ba650513          	addi	a0,a0,-1114 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204d6a:	eecfb0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0204d6e:	7ff8                	ld	a4,248(a5)
ffffffffc0204d70:	ff79                	bnez	a4,ffffffffc0204d4e <init_main+0xc0>
ffffffffc0204d72:	000c4697          	auipc	a3,0xc4
ffffffffc0204d76:	04e6a683          	lw	a3,78(a3) # ffffffffc02c8dc0 <nr_process>
ffffffffc0204d7a:	4709                	li	a4,2
ffffffffc0204d7c:	fce699e3          	bne	a3,a4,ffffffffc0204d4e <init_main+0xc0>
    return listelm->next;
ffffffffc0204d80:	000c4717          	auipc	a4,0xc4
ffffffffc0204d84:	f9070713          	addi	a4,a4,-112 # ffffffffc02c8d10 <proc_list>
    assert(list_next(&proc_list) == &initproc->list_link &&
ffffffffc0204d88:	6710                	ld	a2,8(a4)
ffffffffc0204d8a:	0c878693          	addi	a3,a5,200
ffffffffc0204d8e:	02d60263          	beq	a2,a3,ffffffffc0204db2 <init_main+0x124>
ffffffffc0204d92:	00004697          	auipc	a3,0x4
ffffffffc0204d96:	d4668693          	addi	a3,a3,-698 # ffffffffc0208ad8 <default_pmm_manager+0xc48>
ffffffffc0204d9a:	00003617          	auipc	a2,0x3
ffffffffc0204d9e:	d4660613          	addi	a2,a2,-698 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0204da2:	31a00593          	li	a1,794
ffffffffc0204da6:	00004517          	auipc	a0,0x4
ffffffffc0204daa:	b6250513          	addi	a0,a0,-1182 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204dae:	ea8fb0ef          	jal	ra,ffffffffc0200456 <__panic>
ffffffffc0204db2:	6bfc                	ld	a5,208(a5)
ffffffffc0204db4:	fce79fe3          	bne	a5,a4,ffffffffc0204d92 <init_main+0x104>
           list_next(&initproc->list_link) == &proc_list);
    cprintf("all user-mode processes have quit.\n");
ffffffffc0204db8:	00004517          	auipc	a0,0x4
ffffffffc0204dbc:	d8050513          	addi	a0,a0,-640 # ffffffffc0208b38 <default_pmm_manager+0xca8>
ffffffffc0204dc0:	bdcfb0ef          	jal	ra,ffffffffc020019c <cprintf>
    assert(managed_page_refs() == initial_refs);
ffffffffc0204dc4:	e59fe0ef          	jal	ra,ffffffffc0203c1c <managed_page_refs>
ffffffffc0204dc8:	02850263          	beq	a0,s0,ffffffffc0204dec <init_main+0x15e>
ffffffffc0204dcc:	00004697          	auipc	a3,0x4
ffffffffc0204dd0:	d9468693          	addi	a3,a3,-620 # ffffffffc0208b60 <default_pmm_manager+0xcd0>
ffffffffc0204dd4:	00003617          	auipc	a2,0x3
ffffffffc0204dd8:	d0c60613          	addi	a2,a2,-756 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0204ddc:	31d00593          	li	a1,797
ffffffffc0204de0:	00004517          	auipc	a0,0x4
ffffffffc0204de4:	b2850513          	addi	a0,a0,-1240 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0204de8:	e6efb0ef          	jal	ra,ffffffffc0200456 <__panic>
    cprintf("init check memory pass.\n");
ffffffffc0204dec:	00004517          	auipc	a0,0x4
ffffffffc0204df0:	d9c50513          	addi	a0,a0,-612 # ffffffffc0208b88 <default_pmm_manager+0xcf8>
ffffffffc0204df4:	ba8fb0ef          	jal	ra,ffffffffc020019c <cprintf>
    for (;;)
    {
        current->state = PROC_SLEEPING;
ffffffffc0204df8:	4405                	li	s0,1
ffffffffc0204dfa:	609c                	ld	a5,0(s1)
ffffffffc0204dfc:	c380                	sw	s0,0(a5)
        schedule();
ffffffffc0204dfe:	495000ef          	jal	ra,ffffffffc0205a92 <schedule>
    for (;;)
ffffffffc0204e02:	bfe5                	j	ffffffffc0204dfa <init_main+0x16c>

ffffffffc0204e04 <do_yield>:
    current->need_resched = 1;
ffffffffc0204e04:	000c4797          	auipc	a5,0xc4
ffffffffc0204e08:	fa47b783          	ld	a5,-92(a5) # ffffffffc02c8da8 <current>
ffffffffc0204e0c:	4705                	li	a4,1
ffffffffc0204e0e:	ef98                	sd	a4,24(a5)
}
ffffffffc0204e10:	4501                	li	a0,0
ffffffffc0204e12:	8082                	ret

ffffffffc0204e14 <do_kill>:
{
ffffffffc0204e14:	7179                	addi	sp,sp,-48
ffffffffc0204e16:	f022                	sd	s0,32(sp)
ffffffffc0204e18:	f406                	sd	ra,40(sp)
ffffffffc0204e1a:	ec26                	sd	s1,24(sp)
ffffffffc0204e1c:	e84a                	sd	s2,16(sp)
ffffffffc0204e1e:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204e20:	100027f3          	csrr	a5,sstatus
ffffffffc0204e24:	8b89                	andi	a5,a5,2
    if (0 < pid && pid < MAX_PID)
ffffffffc0204e26:	2501                	sext.w	a0,a0
ffffffffc0204e28:	fff4049b          	addiw	s1,s0,-1
ffffffffc0204e2c:	ebc1                	bnez	a5,ffffffffc0204ebc <do_kill+0xa8>
ffffffffc0204e2e:	6789                	lui	a5,0x2
ffffffffc0204e30:	17f9                	addi	a5,a5,-2
    return 0;
ffffffffc0204e32:	4901                	li	s2,0
ffffffffc0204e34:	0697ec63          	bltu	a5,s1,ffffffffc0204eac <do_kill+0x98>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204e38:	45a9                	li	a1,10
ffffffffc0204e3a:	5bf010ef          	jal	ra,ffffffffc0206bf8 <hash32>
ffffffffc0204e3e:	02051793          	slli	a5,a0,0x20
ffffffffc0204e42:	01c7d513          	srli	a0,a5,0x1c
ffffffffc0204e46:	000c0797          	auipc	a5,0xc0
ffffffffc0204e4a:	eca78793          	addi	a5,a5,-310 # ffffffffc02c4d10 <hash_list>
ffffffffc0204e4e:	953e                	add	a0,a0,a5
ffffffffc0204e50:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc0204e52:	a029                	j	ffffffffc0204e5c <do_kill+0x48>
            if (proc->pid == pid)
ffffffffc0204e54:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0204e58:	02870163          	beq	a4,s0,ffffffffc0204e7a <do_kill+0x66>
ffffffffc0204e5c:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204e5e:	fef51be3          	bne	a0,a5,ffffffffc0204e54 <do_kill+0x40>
        ret = -E_INVAL;
ffffffffc0204e62:	5475                	li	s0,-3
    if (flag)
ffffffffc0204e64:	00090463          	beqz	s2,ffffffffc0204e6c <do_kill+0x58>
        intr_enable();
ffffffffc0204e68:	b05fb0ef          	jal	ra,ffffffffc020096c <intr_enable>
}
ffffffffc0204e6c:	70a2                	ld	ra,40(sp)
ffffffffc0204e6e:	8522                	mv	a0,s0
ffffffffc0204e70:	7402                	ld	s0,32(sp)
ffffffffc0204e72:	64e2                	ld	s1,24(sp)
ffffffffc0204e74:	6942                	ld	s2,16(sp)
ffffffffc0204e76:	6145                	addi	sp,sp,48
ffffffffc0204e78:	8082                	ret
    else if (proc->flags & PF_EXITING)
ffffffffc0204e7a:	fd87a703          	lw	a4,-40(a5)
ffffffffc0204e7e:	00177693          	andi	a3,a4,1
ffffffffc0204e82:	eaa9                	bnez	a3,ffffffffc0204ed4 <do_kill+0xc0>
        if (proc->state == PROC_SLEEPING && (proc->wait_state & WT_INTERRUPTED))
ffffffffc0204e84:	f287a683          	lw	a3,-216(a5)
        proc->flags |= PF_EXITING;
ffffffffc0204e88:	00176713          	ori	a4,a4,1
ffffffffc0204e8c:	fce7ac23          	sw	a4,-40(a5)
        if (proc->state == PROC_SLEEPING && (proc->wait_state & WT_INTERRUPTED))
ffffffffc0204e90:	4705                	li	a4,1
        ret = 0;
ffffffffc0204e92:	4401                	li	s0,0
        if (proc->state == PROC_SLEEPING && (proc->wait_state & WT_INTERRUPTED))
ffffffffc0204e94:	fce698e3          	bne	a3,a4,ffffffffc0204e64 <do_kill+0x50>
ffffffffc0204e98:	4bd8                	lw	a4,20(a5)
ffffffffc0204e9a:	fc0755e3          	bgez	a4,ffffffffc0204e64 <do_kill+0x50>
            wakeup_proc(proc);
ffffffffc0204e9e:	f2878513          	addi	a0,a5,-216
ffffffffc0204ea2:	33f000ef          	jal	ra,ffffffffc02059e0 <wakeup_proc>
    if (flag)
ffffffffc0204ea6:	fc0911e3          	bnez	s2,ffffffffc0204e68 <do_kill+0x54>
ffffffffc0204eaa:	b7c9                	j	ffffffffc0204e6c <do_kill+0x58>
        ret = -E_INVAL;
ffffffffc0204eac:	5475                	li	s0,-3
}
ffffffffc0204eae:	70a2                	ld	ra,40(sp)
ffffffffc0204eb0:	8522                	mv	a0,s0
ffffffffc0204eb2:	7402                	ld	s0,32(sp)
ffffffffc0204eb4:	64e2                	ld	s1,24(sp)
ffffffffc0204eb6:	6942                	ld	s2,16(sp)
ffffffffc0204eb8:	6145                	addi	sp,sp,48
ffffffffc0204eba:	8082                	ret
ffffffffc0204ebc:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0204ebe:	ab5fb0ef          	jal	ra,ffffffffc0200972 <intr_disable>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204ec2:	6789                	lui	a5,0x2
ffffffffc0204ec4:	17f9                	addi	a5,a5,-2
ffffffffc0204ec6:	0097e563          	bltu	a5,s1,ffffffffc0204ed0 <do_kill+0xbc>
        return 1;
ffffffffc0204eca:	6522                	ld	a0,8(sp)
ffffffffc0204ecc:	4905                	li	s2,1
ffffffffc0204ece:	b7ad                	j	ffffffffc0204e38 <do_kill+0x24>
        ret = -E_INVAL;
ffffffffc0204ed0:	5475                	li	s0,-3
ffffffffc0204ed2:	bf59                	j	ffffffffc0204e68 <do_kill+0x54>
        ret = -E_KILLED;
ffffffffc0204ed4:	545d                	li	s0,-9
    if (flag)
ffffffffc0204ed6:	f80919e3          	bnez	s2,ffffffffc0204e68 <do_kill+0x54>
ffffffffc0204eda:	bf49                	j	ffffffffc0204e6c <do_kill+0x58>

ffffffffc0204edc <proc_init>:
    }
}

void
proc_init(void)
{
ffffffffc0204edc:	1101                	addi	sp,sp,-32
ffffffffc0204ede:	e426                	sd	s1,8(sp)
    elm->prev = elm->next = elm;
ffffffffc0204ee0:	000c4797          	auipc	a5,0xc4
ffffffffc0204ee4:	e3078793          	addi	a5,a5,-464 # ffffffffc02c8d10 <proc_list>
ffffffffc0204ee8:	ec06                	sd	ra,24(sp)
ffffffffc0204eea:	e822                	sd	s0,16(sp)
ffffffffc0204eec:	e04a                	sd	s2,0(sp)
ffffffffc0204eee:	000c0497          	auipc	s1,0xc0
ffffffffc0204ef2:	e2248493          	addi	s1,s1,-478 # ffffffffc02c4d10 <hash_list>
ffffffffc0204ef6:	e79c                	sd	a5,8(a5)
ffffffffc0204ef8:	e39c                	sd	a5,0(a5)
    static const char idle_name[PROC_NAME_LEN + 1] = "idle";
    static const char init_name[PROC_NAME_LEN + 1] = "init";

    list_init(&proc_list);
    for (int i = 0; i < HASH_LIST_SIZE; i++)
ffffffffc0204efa:	000c4717          	auipc	a4,0xc4
ffffffffc0204efe:	e1670713          	addi	a4,a4,-490 # ffffffffc02c8d10 <proc_list>
ffffffffc0204f02:	87a6                	mv	a5,s1
ffffffffc0204f04:	e79c                	sd	a5,8(a5)
ffffffffc0204f06:	e39c                	sd	a5,0(a5)
ffffffffc0204f08:	07c1                	addi	a5,a5,16
ffffffffc0204f0a:	fee79de3          	bne	a5,a4,ffffffffc0204f04 <proc_init+0x28>
    {
        list_init(&hash_list[i]);
    }
    idleproc = alloc_proc();
ffffffffc0204f0e:	dbbfe0ef          	jal	ra,ffffffffc0203cc8 <alloc_proc>
ffffffffc0204f12:	000c4417          	auipc	s0,0xc4
ffffffffc0204f16:	e9e40413          	addi	s0,s0,-354 # ffffffffc02c8db0 <idleproc>
ffffffffc0204f1a:	e008                	sd	a0,0(s0)
    if (idleproc == NULL)
ffffffffc0204f1c:	10050463          	beqz	a0,ffffffffc0205024 <proc_init+0x148>
    {
        panic("proc_init: failed to allocate idle PCB.\n");
    }
    idleproc->pid = 0;
    idleproc->kstack = (uintptr_t)bootstack;
ffffffffc0204f20:	00006797          	auipc	a5,0x6
ffffffffc0204f24:	0e078793          	addi	a5,a5,224 # ffffffffc020b000 <bootstack>
ffffffffc0204f28:	e91c                	sd	a5,16(a0)
    idleproc->state = PROC_RUNNABLE;
ffffffffc0204f2a:	4789                	li	a5,2
ffffffffc0204f2c:	e11c                	sd	a5,0(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204f2e:	0b450913          	addi	s2,a0,180
    idleproc->need_resched = 1;
ffffffffc0204f32:	4785                	li	a5,1
ffffffffc0204f34:	ed1c                	sd	a5,24(a0)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204f36:	4641                	li	a2,16
ffffffffc0204f38:	4581                	li	a1,0
ffffffffc0204f3a:	854a                	mv	a0,s2
ffffffffc0204f3c:	162020ef          	jal	ra,ffffffffc020709e <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204f40:	463d                	li	a2,15
ffffffffc0204f42:	00004597          	auipc	a1,0x4
ffffffffc0204f46:	d2658593          	addi	a1,a1,-730 # ffffffffc0208c68 <idle_name.1>
ffffffffc0204f4a:	854a                	mv	a0,s2
ffffffffc0204f4c:	164020ef          	jal	ra,ffffffffc02070b0 <memcpy>
    set_proc_name(idleproc, idle_name);
    current = idleproc;
    nr_process++;
ffffffffc0204f50:	000c4717          	auipc	a4,0xc4
ffffffffc0204f54:	e7070713          	addi	a4,a4,-400 # ffffffffc02c8dc0 <nr_process>
ffffffffc0204f58:	431c                	lw	a5,0(a4)
    current = idleproc;
ffffffffc0204f5a:	6014                	ld	a3,0(s0)

    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc0204f5c:	4601                	li	a2,0
    nr_process++;
ffffffffc0204f5e:	2785                	addiw	a5,a5,1
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc0204f60:	00004597          	auipc	a1,0x4
ffffffffc0204f64:	c7858593          	addi	a1,a1,-904 # ffffffffc0208bd8 <default_pmm_manager+0xd48>
ffffffffc0204f68:	00000517          	auipc	a0,0x0
ffffffffc0204f6c:	d2650513          	addi	a0,a0,-730 # ffffffffc0204c8e <init_main>
    current = idleproc;
ffffffffc0204f70:	000c4417          	auipc	s0,0xc4
ffffffffc0204f74:	e2d43c23          	sd	a3,-456(s0) # ffffffffc02c8da8 <current>
    nr_process++;
ffffffffc0204f78:	c31c                	sw	a5,0(a4)
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc0204f7a:	aceff0ef          	jal	ra,ffffffffc0204248 <kernel_thread>
ffffffffc0204f7e:	842a                	mv	s0,a0
    if (pid < 0)
ffffffffc0204f80:	08054563          	bltz	a0,ffffffffc020500a <proc_init+0x12e>
    if (0 < pid && pid < MAX_PID)
ffffffffc0204f84:	6789                	lui	a5,0x2
ffffffffc0204f86:	fff5071b          	addiw	a4,a0,-1
ffffffffc0204f8a:	17f9                	addi	a5,a5,-2
ffffffffc0204f8c:	2501                	sext.w	a0,a0
ffffffffc0204f8e:	02e7e363          	bltu	a5,a4,ffffffffc0204fb4 <proc_init+0xd8>
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0204f92:	45a9                	li	a1,10
ffffffffc0204f94:	465010ef          	jal	ra,ffffffffc0206bf8 <hash32>
ffffffffc0204f98:	02051793          	slli	a5,a0,0x20
ffffffffc0204f9c:	01c7d693          	srli	a3,a5,0x1c
ffffffffc0204fa0:	96a6                	add	a3,a3,s1
ffffffffc0204fa2:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0204fa4:	a029                	j	ffffffffc0204fae <proc_init+0xd2>
            if (proc->pid == pid)
ffffffffc0204fa6:	f2c7a703          	lw	a4,-212(a5) # 1f2c <_binary_obj___user_faultread_out_size-0x8024>
ffffffffc0204faa:	02870663          	beq	a4,s0,ffffffffc0204fd6 <proc_init+0xfa>
    return listelm->next;
ffffffffc0204fae:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0204fb0:	fef69be3          	bne	a3,a5,ffffffffc0204fa6 <proc_init+0xca>
        panic("proc_init: failed to create init thread (%d).\n", pid);
    }
    initproc = find_proc(pid);
    if (initproc == NULL)
    {
        panic("proc_init: failed to find init thread (pid %d).\n", pid);
ffffffffc0204fb4:	86a2                	mv	a3,s0
ffffffffc0204fb6:	00004617          	auipc	a2,0x4
ffffffffc0204fba:	c6260613          	addi	a2,a2,-926 # ffffffffc0208c18 <default_pmm_manager+0xd88>
ffffffffc0204fbe:	34600593          	li	a1,838
ffffffffc0204fc2:	00004517          	auipc	a0,0x4
ffffffffc0204fc6:	94650513          	addi	a0,a0,-1722 # ffffffffc0208908 <default_pmm_manager+0xa78>
    initproc = find_proc(pid);
ffffffffc0204fca:	000c4797          	auipc	a5,0xc4
ffffffffc0204fce:	de07b723          	sd	zero,-530(a5) # ffffffffc02c8db8 <initproc>
        panic("proc_init: failed to find init thread (pid %d).\n", pid);
ffffffffc0204fd2:	c84fb0ef          	jal	ra,ffffffffc0200456 <__panic>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204fd6:	fdc78413          	addi	s0,a5,-36
ffffffffc0204fda:	4641                	li	a2,16
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc0204fdc:	f2878793          	addi	a5,a5,-216
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204fe0:	4581                	li	a1,0
ffffffffc0204fe2:	8522                	mv	a0,s0
    initproc = find_proc(pid);
ffffffffc0204fe4:	000c4717          	auipc	a4,0xc4
ffffffffc0204fe8:	dcf73a23          	sd	a5,-556(a4) # ffffffffc02c8db8 <initproc>
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0204fec:	0b2020ef          	jal	ra,ffffffffc020709e <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204ff0:	8522                	mv	a0,s0
    }
    set_proc_name(initproc, init_name);
}
ffffffffc0204ff2:	6442                	ld	s0,16(sp)
ffffffffc0204ff4:	60e2                	ld	ra,24(sp)
ffffffffc0204ff6:	64a2                	ld	s1,8(sp)
ffffffffc0204ff8:	6902                	ld	s2,0(sp)
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0204ffa:	463d                	li	a2,15
ffffffffc0204ffc:	00004597          	auipc	a1,0x4
ffffffffc0205000:	c7c58593          	addi	a1,a1,-900 # ffffffffc0208c78 <init_name.0>
}
ffffffffc0205004:	6105                	addi	sp,sp,32
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0205006:	0aa0206f          	j	ffffffffc02070b0 <memcpy>
        panic("proc_init: failed to create init thread (%d).\n", pid);
ffffffffc020500a:	86aa                	mv	a3,a0
ffffffffc020500c:	00004617          	auipc	a2,0x4
ffffffffc0205010:	bdc60613          	addi	a2,a2,-1060 # ffffffffc0208be8 <default_pmm_manager+0xd58>
ffffffffc0205014:	34100593          	li	a1,833
ffffffffc0205018:	00004517          	auipc	a0,0x4
ffffffffc020501c:	8f050513          	addi	a0,a0,-1808 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0205020:	c36fb0ef          	jal	ra,ffffffffc0200456 <__panic>
        panic("proc_init: failed to allocate idle PCB.\n");
ffffffffc0205024:	00004617          	auipc	a2,0x4
ffffffffc0205028:	b8460613          	addi	a2,a2,-1148 # ffffffffc0208ba8 <default_pmm_manager+0xd18>
ffffffffc020502c:	33400593          	li	a1,820
ffffffffc0205030:	00004517          	auipc	a0,0x4
ffffffffc0205034:	8d850513          	addi	a0,a0,-1832 # ffffffffc0208908 <default_pmm_manager+0xa78>
ffffffffc0205038:	c1efb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc020503c <proc_run>:

void
proc_run(struct proc_struct *proc) {
ffffffffc020503c:	7179                	addi	sp,sp,-48
ffffffffc020503e:	ec4a                	sd	s2,24(sp)
    if (proc == current) {
ffffffffc0205040:	000c4917          	auipc	s2,0xc4
ffffffffc0205044:	d6890913          	addi	s2,s2,-664 # ffffffffc02c8da8 <current>
proc_run(struct proc_struct *proc) {
ffffffffc0205048:	f026                	sd	s1,32(sp)
    if (proc == current) {
ffffffffc020504a:	00093483          	ld	s1,0(s2)
proc_run(struct proc_struct *proc) {
ffffffffc020504e:	f406                	sd	ra,40(sp)
ffffffffc0205050:	e84e                	sd	s3,16(sp)
    if (proc == current) {
ffffffffc0205052:	02a48a63          	beq	s1,a0,ffffffffc0205086 <proc_run+0x4a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205056:	100027f3          	csrr	a5,sstatus
ffffffffc020505a:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020505c:	4981                	li	s3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020505e:	e3a9                	bnez	a5,ffffffffc02050a0 <proc_run+0x64>
ffffffffc0205060:	755c                	ld	a5,168(a0)
ffffffffc0205062:	577d                	li	a4,-1
ffffffffc0205064:	177e                	slli	a4,a4,0x3f
ffffffffc0205066:	83b1                	srli	a5,a5,0xc
    struct proc_struct *prev = current;
    struct proc_struct *next = proc;
    bool intr_flag;

    local_intr_save(intr_flag);
    current = next;
ffffffffc0205068:	00a93023          	sd	a0,0(s2)
ffffffffc020506c:	8fd9                	or	a5,a5,a4
ffffffffc020506e:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc0205072:	12000073          	sfence.vma
    lsatp(next->pgdir);
    flush_tlb();
    switch_to(&prev->context, &next->context);
ffffffffc0205076:	03050593          	addi	a1,a0,48
ffffffffc020507a:	03048513          	addi	a0,s1,48
ffffffffc020507e:	082000ef          	jal	ra,ffffffffc0205100 <switch_to>
    if (flag)
ffffffffc0205082:	00099863          	bnez	s3,ffffffffc0205092 <proc_run+0x56>
    local_intr_restore(intr_flag);
}
ffffffffc0205086:	70a2                	ld	ra,40(sp)
ffffffffc0205088:	7482                	ld	s1,32(sp)
ffffffffc020508a:	6962                	ld	s2,24(sp)
ffffffffc020508c:	69c2                	ld	s3,16(sp)
ffffffffc020508e:	6145                	addi	sp,sp,48
ffffffffc0205090:	8082                	ret
ffffffffc0205092:	70a2                	ld	ra,40(sp)
ffffffffc0205094:	7482                	ld	s1,32(sp)
ffffffffc0205096:	6962                	ld	s2,24(sp)
ffffffffc0205098:	69c2                	ld	s3,16(sp)
ffffffffc020509a:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc020509c:	8d1fb06f          	j	ffffffffc020096c <intr_enable>
ffffffffc02050a0:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc02050a2:	8d1fb0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc02050a6:	6522                	ld	a0,8(sp)
ffffffffc02050a8:	4985                	li	s3,1
ffffffffc02050aa:	bf5d                	j	ffffffffc0205060 <proc_run+0x24>

ffffffffc02050ac <cpu_idle>:

void
cpu_idle(void)
{
ffffffffc02050ac:	1141                	addi	sp,sp,-16
ffffffffc02050ae:	e022                	sd	s0,0(sp)
ffffffffc02050b0:	e406                	sd	ra,8(sp)
ffffffffc02050b2:	000c4417          	auipc	s0,0xc4
ffffffffc02050b6:	cf640413          	addi	s0,s0,-778 # ffffffffc02c8da8 <current>
    while (1)
    {
        if (current->need_resched)
ffffffffc02050ba:	6018                	ld	a4,0(s0)
ffffffffc02050bc:	6f1c                	ld	a5,24(a4)
ffffffffc02050be:	dffd                	beqz	a5,ffffffffc02050bc <cpu_idle+0x10>
        {
            schedule();
ffffffffc02050c0:	1d3000ef          	jal	ra,ffffffffc0205a92 <schedule>
ffffffffc02050c4:	bfdd                	j	ffffffffc02050ba <cpu_idle+0xe>

ffffffffc02050c6 <lab6_set_priority>:
    }
}

// For lab6, set the process's priority (bigger value will get more CPU time)
void lab6_set_priority(uint32_t priority)
{
ffffffffc02050c6:	1141                	addi	sp,sp,-16
ffffffffc02050c8:	e022                	sd	s0,0(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc02050ca:	85aa                	mv	a1,a0
{
ffffffffc02050cc:	842a                	mv	s0,a0
    cprintf("set priority to %d\n", priority);
ffffffffc02050ce:	00004517          	auipc	a0,0x4
ffffffffc02050d2:	b8250513          	addi	a0,a0,-1150 # ffffffffc0208c50 <default_pmm_manager+0xdc0>
{
ffffffffc02050d6:	e406                	sd	ra,8(sp)
    cprintf("set priority to %d\n", priority);
ffffffffc02050d8:	8c4fb0ef          	jal	ra,ffffffffc020019c <cprintf>
    if (priority == 0)
        current->lab6_priority = 1;
ffffffffc02050dc:	000c4797          	auipc	a5,0xc4
ffffffffc02050e0:	ccc7b783          	ld	a5,-820(a5) # ffffffffc02c8da8 <current>
    if (priority == 0)
ffffffffc02050e4:	e801                	bnez	s0,ffffffffc02050f4 <lab6_set_priority+0x2e>
    else
        current->lab6_priority = priority;
}
ffffffffc02050e6:	60a2                	ld	ra,8(sp)
ffffffffc02050e8:	6402                	ld	s0,0(sp)
        current->lab6_priority = 1;
ffffffffc02050ea:	4705                	li	a4,1
ffffffffc02050ec:	14e7a223          	sw	a4,324(a5)
}
ffffffffc02050f0:	0141                	addi	sp,sp,16
ffffffffc02050f2:	8082                	ret
ffffffffc02050f4:	60a2                	ld	ra,8(sp)
        current->lab6_priority = priority;
ffffffffc02050f6:	1487a223          	sw	s0,324(a5)
}
ffffffffc02050fa:	6402                	ld	s0,0(sp)
ffffffffc02050fc:	0141                	addi	sp,sp,16
ffffffffc02050fe:	8082                	ret

ffffffffc0205100 <switch_to>:
//lab4 请补充你在lab4中的代码

    .text
    .globl switch_to
switch_to:
    STORE ra, 0 * REGBYTES(a0)
ffffffffc0205100:	00153023          	sd	ra,0(a0)
    STORE sp, 1 * REGBYTES(a0)
ffffffffc0205104:	00253423          	sd	sp,8(a0)
    STORE s0, 2 * REGBYTES(a0)
ffffffffc0205108:	e900                	sd	s0,16(a0)
    STORE s1, 3 * REGBYTES(a0)
ffffffffc020510a:	ed04                	sd	s1,24(a0)
    STORE s2, 4 * REGBYTES(a0)
ffffffffc020510c:	03253023          	sd	s2,32(a0)
    STORE s3, 5 * REGBYTES(a0)
ffffffffc0205110:	03353423          	sd	s3,40(a0)
    STORE s4, 6 * REGBYTES(a0)
ffffffffc0205114:	03453823          	sd	s4,48(a0)
    STORE s5, 7 * REGBYTES(a0)
ffffffffc0205118:	03553c23          	sd	s5,56(a0)
    STORE s6, 8 * REGBYTES(a0)
ffffffffc020511c:	05653023          	sd	s6,64(a0)
    STORE s7, 9 * REGBYTES(a0)
ffffffffc0205120:	05753423          	sd	s7,72(a0)
    STORE s8, 10 * REGBYTES(a0)
ffffffffc0205124:	05853823          	sd	s8,80(a0)
    STORE s9, 11 * REGBYTES(a0)
ffffffffc0205128:	05953c23          	sd	s9,88(a0)
    STORE s10, 12 * REGBYTES(a0)
ffffffffc020512c:	07a53023          	sd	s10,96(a0)
    STORE s11, 13 * REGBYTES(a0)
ffffffffc0205130:	07b53423          	sd	s11,104(a0)

    LOAD ra, 0 * REGBYTES(a1)
ffffffffc0205134:	0005b083          	ld	ra,0(a1)
    LOAD sp, 1 * REGBYTES(a1)
ffffffffc0205138:	0085b103          	ld	sp,8(a1)
    LOAD s0, 2 * REGBYTES(a1)
ffffffffc020513c:	6980                	ld	s0,16(a1)
    LOAD s1, 3 * REGBYTES(a1)
ffffffffc020513e:	6d84                	ld	s1,24(a1)
    LOAD s2, 4 * REGBYTES(a1)
ffffffffc0205140:	0205b903          	ld	s2,32(a1)
    LOAD s3, 5 * REGBYTES(a1)
ffffffffc0205144:	0285b983          	ld	s3,40(a1)
    LOAD s4, 6 * REGBYTES(a1)
ffffffffc0205148:	0305ba03          	ld	s4,48(a1)
    LOAD s5, 7 * REGBYTES(a1)
ffffffffc020514c:	0385ba83          	ld	s5,56(a1)
    LOAD s6, 8 * REGBYTES(a1)
ffffffffc0205150:	0405bb03          	ld	s6,64(a1)
    LOAD s7, 9 * REGBYTES(a1)
ffffffffc0205154:	0485bb83          	ld	s7,72(a1)
    LOAD s8, 10 * REGBYTES(a1)
ffffffffc0205158:	0505bc03          	ld	s8,80(a1)
    LOAD s9, 11 * REGBYTES(a1)
ffffffffc020515c:	0585bc83          	ld	s9,88(a1)
    LOAD s10, 12 * REGBYTES(a1)
ffffffffc0205160:	0605bd03          	ld	s10,96(a1)
    LOAD s11, 13 * REGBYTES(a1)
ffffffffc0205164:	0685bd83          	ld	s11,104(a1)
    ret
ffffffffc0205168:	8082                	ret

ffffffffc020516a <RR_init>:

//lab6 function2 2413115
static void RR_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
ffffffffc020516a:	4795                	li	a5,5
ffffffffc020516c:	1782                	slli	a5,a5,0x20
    elm->prev = elm->next = elm;
ffffffffc020516e:	e508                	sd	a0,8(a0)
ffffffffc0205170:	e108                	sd	a0,0(a0)
ffffffffc0205172:	e91c                	sd	a5,16(a0)
    rq->max_time_slice = MAX_TIME_SLICE;
}
ffffffffc0205174:	8082                	ret

ffffffffc0205176 <RR_pick_next>:
    return list->next == list;
ffffffffc0205176:	651c                	ld	a5,8(a0)
    rq->proc_num--;
}

static struct proc_struct *RR_pick_next(struct run_queue *rq)
{
    if (list_empty(&rq->run_list))
ffffffffc0205178:	00f50563          	beq	a0,a5,ffffffffc0205182 <RR_pick_next+0xc>
    {
        return NULL;
    }

    return le2proc(list_next(&rq->run_list), run_link);
ffffffffc020517c:	ef078513          	addi	a0,a5,-272
ffffffffc0205180:	8082                	ret
        return NULL;
ffffffffc0205182:	4501                	li	a0,0
}
ffffffffc0205184:	8082                	ret

ffffffffc0205186 <RR_proc_tick>:

static void RR_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
ffffffffc0205186:	1205a783          	lw	a5,288(a1)
ffffffffc020518a:	00f05563          	blez	a5,ffffffffc0205194 <RR_proc_tick+0xe>
    {
        proc->time_slice--;
ffffffffc020518e:	37fd                	addiw	a5,a5,-1
ffffffffc0205190:	12f5a023          	sw	a5,288(a1)
    }
    if (proc->time_slice == 0)
ffffffffc0205194:	e399                	bnez	a5,ffffffffc020519a <RR_proc_tick+0x14>
    {
        proc->need_resched = 1;
ffffffffc0205196:	4785                	li	a5,1
ffffffffc0205198:	ed9c                	sd	a5,24(a1)
    }
}
ffffffffc020519a:	8082                	ret

ffffffffc020519c <RR_enqueue>:
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc020519c:	1185b703          	ld	a4,280(a1)
ffffffffc02051a0:	11058793          	addi	a5,a1,272
ffffffffc02051a4:	02e79c63          	bne	a5,a4,ffffffffc02051dc <RR_enqueue+0x40>
ffffffffc02051a8:	1085b703          	ld	a4,264(a1)
ffffffffc02051ac:	eb05                	bnez	a4,ffffffffc02051dc <RR_enqueue+0x40>
    if (proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice)
ffffffffc02051ae:	1205a703          	lw	a4,288(a1)
ffffffffc02051b2:	4954                	lw	a3,20(a0)
ffffffffc02051b4:	00e05463          	blez	a4,ffffffffc02051bc <RR_enqueue+0x20>
ffffffffc02051b8:	00e6d463          	bge	a3,a4,ffffffffc02051c0 <RR_enqueue+0x24>
        proc->time_slice = rq->max_time_slice;
ffffffffc02051bc:	12d5a023          	sw	a3,288(a1)
    __list_add(elm, listelm->prev, listelm);
ffffffffc02051c0:	6114                	ld	a3,0(a0)
    rq->proc_num++;
ffffffffc02051c2:	4918                	lw	a4,16(a0)
    prev->next = next->prev = elm;
ffffffffc02051c4:	e11c                	sd	a5,0(a0)
ffffffffc02051c6:	e69c                	sd	a5,8(a3)
    elm->next = next;
ffffffffc02051c8:	10a5bc23          	sd	a0,280(a1)
    elm->prev = prev;
ffffffffc02051cc:	10d5b823          	sd	a3,272(a1)
    proc->rq = rq;
ffffffffc02051d0:	10a5b423          	sd	a0,264(a1)
    rq->proc_num++;
ffffffffc02051d4:	0017079b          	addiw	a5,a4,1
ffffffffc02051d8:	c91c                	sw	a5,16(a0)
ffffffffc02051da:	8082                	ret
{
ffffffffc02051dc:	1141                	addi	sp,sp,-16
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02051de:	00004697          	auipc	a3,0x4
ffffffffc02051e2:	aaa68693          	addi	a3,a3,-1366 # ffffffffc0208c88 <init_name.0+0x10>
ffffffffc02051e6:	00003617          	auipc	a2,0x3
ffffffffc02051ea:	8fa60613          	addi	a2,a2,-1798 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02051ee:	45c5                	li	a1,17
ffffffffc02051f0:	00004517          	auipc	a0,0x4
ffffffffc02051f4:	ac850513          	addi	a0,a0,-1336 # ffffffffc0208cb8 <init_name.0+0x40>
{
ffffffffc02051f8:	e406                	sd	ra,8(sp)
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02051fa:	a5cfb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02051fe <RR_dequeue>:
    return list->next == list;
ffffffffc02051fe:	1185b683          	ld	a3,280(a1)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc0205202:	11058713          	addi	a4,a1,272
ffffffffc0205206:	02d70563          	beq	a4,a3,ffffffffc0205230 <RR_dequeue+0x32>
ffffffffc020520a:	1085b603          	ld	a2,264(a1)
ffffffffc020520e:	02a61163          	bne	a2,a0,ffffffffc0205230 <RR_dequeue+0x32>
ffffffffc0205212:	4a1c                	lw	a5,16(a2)
ffffffffc0205214:	cf91                	beqz	a5,ffffffffc0205230 <RR_dequeue+0x32>
    __list_del(listelm->prev, listelm->next);
ffffffffc0205216:	1105b503          	ld	a0,272(a1)
    rq->proc_num--;
ffffffffc020521a:	37fd                	addiw	a5,a5,-1
    prev->next = next;
ffffffffc020521c:	e514                	sd	a3,8(a0)
    next->prev = prev;
ffffffffc020521e:	e288                	sd	a0,0(a3)
    elm->prev = elm->next = elm;
ffffffffc0205220:	10e5bc23          	sd	a4,280(a1)
ffffffffc0205224:	10e5b823          	sd	a4,272(a1)
    proc->rq = NULL;
ffffffffc0205228:	1005b423          	sd	zero,264(a1)
    rq->proc_num--;
ffffffffc020522c:	ca1c                	sw	a5,16(a2)
ffffffffc020522e:	8082                	ret
{
ffffffffc0205230:	1141                	addi	sp,sp,-16
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc0205232:	00004697          	auipc	a3,0x4
ffffffffc0205236:	aa668693          	addi	a3,a3,-1370 # ffffffffc0208cd8 <init_name.0+0x60>
ffffffffc020523a:	00003617          	auipc	a2,0x3
ffffffffc020523e:	8a660613          	addi	a2,a2,-1882 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205242:	45fd                	li	a1,31
ffffffffc0205244:	00004517          	auipc	a0,0x4
ffffffffc0205248:	a7450513          	addi	a0,a0,-1420 # ffffffffc0208cb8 <init_name.0+0x40>
{
ffffffffc020524c:	e406                	sd	ra,8(sp)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc020524e:	a08fb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205252 <FIFO_init>:
#include <default_sched.h>

static void FIFO_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
ffffffffc0205252:	4795                	li	a5,5
ffffffffc0205254:	1782                	slli	a5,a5,0x20
ffffffffc0205256:	e508                	sd	a0,8(a0)
ffffffffc0205258:	e108                	sd	a0,0(a0)
ffffffffc020525a:	e91c                	sd	a5,16(a0)
    rq->max_time_slice = MAX_TIME_SLICE;
}
ffffffffc020525c:	8082                	ret

ffffffffc020525e <FIFO_pick_next>:
    return list->next == list;
ffffffffc020525e:	651c                	ld	a5,8(a0)
    rq->proc_num--;
}

static struct proc_struct *FIFO_pick_next(struct run_queue *rq)
{
    if (list_empty(&rq->run_list))
ffffffffc0205260:	00f50563          	beq	a0,a5,ffffffffc020526a <FIFO_pick_next+0xc>
    {
        return NULL;
    }

    return le2proc(list_next(&rq->run_list), run_link);
ffffffffc0205264:	ef078513          	addi	a0,a5,-272
ffffffffc0205268:	8082                	ret
        return NULL;
ffffffffc020526a:	4501                	li	a0,0
}
ffffffffc020526c:	8082                	ret

ffffffffc020526e <FIFO_proc_tick>:
static void FIFO_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    // FIFO relies on the framework to reschedule on exit, block, or yield.
    (void)rq;
    (void)proc;
}
ffffffffc020526e:	8082                	ret

ffffffffc0205270 <FIFO_dequeue>:
ffffffffc0205270:	1185b683          	ld	a3,280(a1)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc0205274:	11058713          	addi	a4,a1,272
ffffffffc0205278:	02d70563          	beq	a4,a3,ffffffffc02052a2 <FIFO_dequeue+0x32>
ffffffffc020527c:	1085b603          	ld	a2,264(a1)
ffffffffc0205280:	02a61163          	bne	a2,a0,ffffffffc02052a2 <FIFO_dequeue+0x32>
ffffffffc0205284:	4a1c                	lw	a5,16(a2)
ffffffffc0205286:	cf91                	beqz	a5,ffffffffc02052a2 <FIFO_dequeue+0x32>
    __list_del(listelm->prev, listelm->next);
ffffffffc0205288:	1105b503          	ld	a0,272(a1)
    rq->proc_num--;
ffffffffc020528c:	37fd                	addiw	a5,a5,-1
    prev->next = next;
ffffffffc020528e:	e514                	sd	a3,8(a0)
    next->prev = prev;
ffffffffc0205290:	e288                	sd	a0,0(a3)
    elm->prev = elm->next = elm;
ffffffffc0205292:	10e5bc23          	sd	a4,280(a1)
ffffffffc0205296:	10e5b823          	sd	a4,272(a1)
    proc->rq = NULL;
ffffffffc020529a:	1005b423          	sd	zero,264(a1)
    rq->proc_num--;
ffffffffc020529e:	ca1c                	sw	a5,16(a2)
ffffffffc02052a0:	8082                	ret
{
ffffffffc02052a2:	1141                	addi	sp,sp,-16
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc02052a4:	00004697          	auipc	a3,0x4
ffffffffc02052a8:	a3468693          	addi	a3,a3,-1484 # ffffffffc0208cd8 <init_name.0+0x60>
ffffffffc02052ac:	00003617          	auipc	a2,0x3
ffffffffc02052b0:	83460613          	addi	a2,a2,-1996 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02052b4:	45e1                	li	a1,24
ffffffffc02052b6:	00004517          	auipc	a0,0x4
ffffffffc02052ba:	a7a50513          	addi	a0,a0,-1414 # ffffffffc0208d30 <init_name.0+0xb8>
{
ffffffffc02052be:	e406                	sd	ra,8(sp)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc02052c0:	996fb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02052c4 <FIFO_enqueue>:
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02052c4:	1185b703          	ld	a4,280(a1)
ffffffffc02052c8:	11058793          	addi	a5,a1,272
ffffffffc02052cc:	02e79363          	bne	a5,a4,ffffffffc02052f2 <FIFO_enqueue+0x2e>
ffffffffc02052d0:	1085b703          	ld	a4,264(a1)
ffffffffc02052d4:	ef19                	bnez	a4,ffffffffc02052f2 <FIFO_enqueue+0x2e>
    __list_add(elm, listelm->prev, listelm);
ffffffffc02052d6:	6114                	ld	a3,0(a0)
    rq->proc_num++;
ffffffffc02052d8:	4918                	lw	a4,16(a0)
    prev->next = next->prev = elm;
ffffffffc02052da:	e11c                	sd	a5,0(a0)
ffffffffc02052dc:	e69c                	sd	a5,8(a3)
    elm->next = next;
ffffffffc02052de:	10a5bc23          	sd	a0,280(a1)
    elm->prev = prev;
ffffffffc02052e2:	10d5b823          	sd	a3,272(a1)
    proc->rq = rq;
ffffffffc02052e6:	10a5b423          	sd	a0,264(a1)
    rq->proc_num++;
ffffffffc02052ea:	0017079b          	addiw	a5,a4,1
ffffffffc02052ee:	c91c                	sw	a5,16(a0)
ffffffffc02052f0:	8082                	ret
{
ffffffffc02052f2:	1141                	addi	sp,sp,-16
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02052f4:	00004697          	auipc	a3,0x4
ffffffffc02052f8:	99468693          	addi	a3,a3,-1644 # ffffffffc0208c88 <init_name.0+0x10>
ffffffffc02052fc:	00002617          	auipc	a2,0x2
ffffffffc0205300:	7e460613          	addi	a2,a2,2020 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205304:	45bd                	li	a1,15
ffffffffc0205306:	00004517          	auipc	a0,0x4
ffffffffc020530a:	a2a50513          	addi	a0,a0,-1494 # ffffffffc0208d30 <init_name.0+0xb8>
{
ffffffffc020530e:	e406                	sd	ra,8(sp)
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc0205310:	946fb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205314 <SJF_init>:
    elm->prev = elm->next = elm;
ffffffffc0205314:	e508                	sd	a0,8(a0)
ffffffffc0205316:	e108                	sd	a0,0(a0)
#define SJF_DEFAULT_BURST_TICKS 5U

static void SJF_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->proc_num = 0;
ffffffffc0205318:	00052823          	sw	zero,16(a0)
}
ffffffffc020531c:	8082                	ret

ffffffffc020531e <SJF_pick_next>:
    return list->next == list;
ffffffffc020531e:	651c                	ld	a5,8(a0)
{
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
}

static struct proc_struct *SJF_pick_next(struct run_queue *rq)
{
ffffffffc0205320:	86aa                	mv	a3,a0
    list_entry_t *head = &rq->run_list;
    if (list_empty(head))
ffffffffc0205322:	02f50763          	beq	a0,a5,ffffffffc0205350 <SJF_pick_next+0x32>
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
ffffffffc0205326:	5f90                	lw	a2,56(a5)
    {
        return NULL;
    }

    list_entry_t *entry = list_next(head);
    struct proc_struct *best = le2proc(entry, run_link);
ffffffffc0205328:	ef078513          	addi	a0,a5,-272
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
ffffffffc020532c:	e211                	bnez	a2,ffffffffc0205330 <SJF_pick_next+0x12>
ffffffffc020532e:	4615                	li	a2,5
    return listelm->next;
ffffffffc0205330:	679c                	ld	a5,8(a5)
    uint32_t best_ticks = sjf_estimated_ticks(best);

    for (entry = list_next(entry); entry != head; entry = list_next(entry))
ffffffffc0205332:	02f68063          	beq	a3,a5,ffffffffc0205352 <SJF_pick_next+0x34>
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
ffffffffc0205336:	5f98                	lw	a4,56(a5)
ffffffffc0205338:	cb11                	beqz	a4,ffffffffc020534c <SJF_pick_next+0x2e>
    {
        struct proc_struct *proc = le2proc(entry, run_link);
        uint32_t ticks = sjf_estimated_ticks(proc);
        if (ticks < best_ticks)
ffffffffc020533a:	00c77563          	bgeu	a4,a2,ffffffffc0205344 <SJF_pick_next+0x26>
        struct proc_struct *proc = le2proc(entry, run_link);
ffffffffc020533e:	ef078513          	addi	a0,a5,-272
ffffffffc0205342:	863a                	mv	a2,a4
ffffffffc0205344:	679c                	ld	a5,8(a5)
    for (entry = list_next(entry); entry != head; entry = list_next(entry))
ffffffffc0205346:	fef698e3          	bne	a3,a5,ffffffffc0205336 <SJF_pick_next+0x18>
ffffffffc020534a:	8082                	ret
    return proc->sjf_burst_ticks != 0 ? proc->sjf_burst_ticks : SJF_DEFAULT_BURST_TICKS;
ffffffffc020534c:	4715                	li	a4,5
ffffffffc020534e:	b7f5                	j	ffffffffc020533a <SJF_pick_next+0x1c>
        return NULL;
ffffffffc0205350:	4501                	li	a0,0
            best = proc;
            best_ticks = ticks;
        }
    }
    return best;
}
ffffffffc0205352:	8082                	ret

ffffffffc0205354 <SJF_proc_tick>:
static void SJF_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    // A shorter ready job takes effect at the next scheduling point.
    (void)rq;
    (void)proc;
}
ffffffffc0205354:	8082                	ret

ffffffffc0205356 <SJF_dequeue>:
    return list->next == list;
ffffffffc0205356:	1185b683          	ld	a3,280(a1)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc020535a:	11058713          	addi	a4,a1,272
ffffffffc020535e:	02d70563          	beq	a4,a3,ffffffffc0205388 <SJF_dequeue+0x32>
ffffffffc0205362:	1085b603          	ld	a2,264(a1)
ffffffffc0205366:	02a61163          	bne	a2,a0,ffffffffc0205388 <SJF_dequeue+0x32>
ffffffffc020536a:	4a1c                	lw	a5,16(a2)
ffffffffc020536c:	cf91                	beqz	a5,ffffffffc0205388 <SJF_dequeue+0x32>
    __list_del(listelm->prev, listelm->next);
ffffffffc020536e:	1105b503          	ld	a0,272(a1)
    rq->proc_num--;
ffffffffc0205372:	37fd                	addiw	a5,a5,-1
    prev->next = next;
ffffffffc0205374:	e514                	sd	a3,8(a0)
    next->prev = prev;
ffffffffc0205376:	e288                	sd	a0,0(a3)
    elm->prev = elm->next = elm;
ffffffffc0205378:	10e5bc23          	sd	a4,280(a1)
ffffffffc020537c:	10e5b823          	sd	a4,272(a1)
    proc->rq = NULL;
ffffffffc0205380:	1005b423          	sd	zero,264(a1)
    rq->proc_num--;
ffffffffc0205384:	ca1c                	sw	a5,16(a2)
ffffffffc0205386:	8082                	ret
{
ffffffffc0205388:	1141                	addi	sp,sp,-16
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc020538a:	00004697          	auipc	a3,0x4
ffffffffc020538e:	94e68693          	addi	a3,a3,-1714 # ffffffffc0208cd8 <init_name.0+0x60>
ffffffffc0205392:	00002617          	auipc	a2,0x2
ffffffffc0205396:	74e60613          	addi	a2,a2,1870 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc020539a:	45e5                	li	a1,25
ffffffffc020539c:	00004517          	auipc	a0,0x4
ffffffffc02053a0:	9cc50513          	addi	a0,a0,-1588 # ffffffffc0208d68 <init_name.0+0xf0>
{
ffffffffc02053a4:	e406                	sd	ra,8(sp)
    assert(!list_empty(&proc->run_link) && proc->rq == rq && rq->proc_num > 0);
ffffffffc02053a6:	8b0fb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02053aa <SJF_enqueue>:
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02053aa:	1185b703          	ld	a4,280(a1)
ffffffffc02053ae:	11058793          	addi	a5,a1,272
ffffffffc02053b2:	02e79363          	bne	a5,a4,ffffffffc02053d8 <SJF_enqueue+0x2e>
ffffffffc02053b6:	1085b703          	ld	a4,264(a1)
ffffffffc02053ba:	ef19                	bnez	a4,ffffffffc02053d8 <SJF_enqueue+0x2e>
    __list_add(elm, listelm->prev, listelm);
ffffffffc02053bc:	6114                	ld	a3,0(a0)
    rq->proc_num++;
ffffffffc02053be:	4918                	lw	a4,16(a0)
    prev->next = next->prev = elm;
ffffffffc02053c0:	e11c                	sd	a5,0(a0)
ffffffffc02053c2:	e69c                	sd	a5,8(a3)
    elm->next = next;
ffffffffc02053c4:	10a5bc23          	sd	a0,280(a1)
    elm->prev = prev;
ffffffffc02053c8:	10d5b823          	sd	a3,272(a1)
    proc->rq = rq;
ffffffffc02053cc:	10a5b423          	sd	a0,264(a1)
    rq->proc_num++;
ffffffffc02053d0:	0017079b          	addiw	a5,a4,1
ffffffffc02053d4:	c91c                	sw	a5,16(a0)
ffffffffc02053d6:	8082                	ret
{
ffffffffc02053d8:	1141                	addi	sp,sp,-16
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02053da:	00004697          	auipc	a3,0x4
ffffffffc02053de:	8ae68693          	addi	a3,a3,-1874 # ffffffffc0208c88 <init_name.0+0x10>
ffffffffc02053e2:	00002617          	auipc	a2,0x2
ffffffffc02053e6:	6fe60613          	addi	a2,a2,1790 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02053ea:	45c1                	li	a1,16
ffffffffc02053ec:	00004517          	auipc	a0,0x4
ffffffffc02053f0:	97c50513          	addi	a0,a0,-1668 # ffffffffc0208d68 <init_name.0+0xf0>
{
ffffffffc02053f4:	e406                	sd	ra,8(sp)
    assert(list_empty(&proc->run_link) && proc->rq == NULL);
ffffffffc02053f6:	860fb0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02053fa <stride_init>:
    elm->prev = elm->next = elm;
ffffffffc02053fa:	e508                	sd	a0,8(a0)
ffffffffc02053fc:	e108                	sd	a0,0(a0)

static void
stride_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->lab6_run_pool = NULL;
ffffffffc02053fe:	00053c23          	sd	zero,24(a0)
    rq->proc_num = 0;
ffffffffc0205402:	00052823          	sw	zero,16(a0)
}
ffffffffc0205406:	8082                	ret

ffffffffc0205408 <stride_pick_next>:
}

static struct proc_struct *
stride_pick_next(struct run_queue *rq)
{
    if (rq->lab6_run_pool == NULL)
ffffffffc0205408:	6d1c                	ld	a5,24(a0)
ffffffffc020540a:	cb8d                	beqz	a5,ffffffffc020543c <stride_pick_next+0x34>
        return NULL;
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
    if (p->lab6_priority == 0)
ffffffffc020540c:	4fd4                	lw	a3,28(a5)
    struct proc_struct *p = le2proc(rq->lab6_run_pool, lab6_run_pool);
ffffffffc020540e:	ed878513          	addi	a0,a5,-296
    if (p->lab6_priority == 0)
ffffffffc0205412:	ca99                	beqz	a3,ffffffffc0205428 <stride_pick_next+0x20>
        p->lab6_priority = 1;
    p->lab6_stride += BIG_STRIDE / p->lab6_priority;
ffffffffc0205414:	80000737          	lui	a4,0x80000
ffffffffc0205418:	fff74713          	not	a4,a4
ffffffffc020541c:	02d7573b          	divuw	a4,a4,a3
ffffffffc0205420:	4f94                	lw	a3,24(a5)
ffffffffc0205422:	9f35                	addw	a4,a4,a3
ffffffffc0205424:	cf98                	sw	a4,24(a5)
    return p;
ffffffffc0205426:	8082                	ret
    p->lab6_stride += BIG_STRIDE / p->lab6_priority;
ffffffffc0205428:	4f94                	lw	a3,24(a5)
        p->lab6_priority = 1;
ffffffffc020542a:	4705                	li	a4,1
ffffffffc020542c:	cfd8                	sw	a4,28(a5)
ffffffffc020542e:	80000737          	lui	a4,0x80000
ffffffffc0205432:	fff74713          	not	a4,a4
    p->lab6_stride += BIG_STRIDE / p->lab6_priority;
ffffffffc0205436:	9f35                	addw	a4,a4,a3
ffffffffc0205438:	cf98                	sw	a4,24(a5)
    return p;
ffffffffc020543a:	8082                	ret
        return NULL;
ffffffffc020543c:	4501                	li	a0,0
}
ffffffffc020543e:	8082                	ret

ffffffffc0205440 <stride_proc_tick>:

static void
stride_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
ffffffffc0205440:	1205a783          	lw	a5,288(a1)
ffffffffc0205444:	00f05563          	blez	a5,ffffffffc020544e <stride_proc_tick+0xe>
        proc->time_slice--;
ffffffffc0205448:	37fd                	addiw	a5,a5,-1
ffffffffc020544a:	12f5a023          	sw	a5,288(a1)
    if (proc->time_slice == 0)
ffffffffc020544e:	e399                	bnez	a5,ffffffffc0205454 <stride_proc_tick+0x14>
        proc->need_resched = 1;
ffffffffc0205450:	4785                	li	a5,1
ffffffffc0205452:	ed9c                	sd	a5,24(a1)
}
ffffffffc0205454:	8082                	ret

ffffffffc0205456 <skew_heap_merge.constprop.0>:
}

static inline skew_heap_entry_t *
skew_heap_merge(skew_heap_entry_t *a, skew_heap_entry_t *b,
ffffffffc0205456:	7139                	addi	sp,sp,-64
ffffffffc0205458:	f822                	sd	s0,48(sp)
ffffffffc020545a:	fc06                	sd	ra,56(sp)
ffffffffc020545c:	f426                	sd	s1,40(sp)
ffffffffc020545e:	f04a                	sd	s2,32(sp)
ffffffffc0205460:	ec4e                	sd	s3,24(sp)
ffffffffc0205462:	e852                	sd	s4,16(sp)
ffffffffc0205464:	e456                	sd	s5,8(sp)
ffffffffc0205466:	e05a                	sd	s6,0(sp)
ffffffffc0205468:	842e                	mv	s0,a1
                compare_f comp)
{
     if (a == NULL) return b;
ffffffffc020546a:	c925                	beqz	a0,ffffffffc02054da <skew_heap_merge.constprop.0+0x84>
ffffffffc020546c:	84aa                	mv	s1,a0
     else if (b == NULL) return a;
ffffffffc020546e:	c1ed                	beqz	a1,ffffffffc0205550 <skew_heap_merge.constprop.0+0xfa>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205470:	4d1c                	lw	a5,24(a0)
ffffffffc0205472:	4d98                	lw	a4,24(a1)
    else if (c == 0)
ffffffffc0205474:	40e786bb          	subw	a3,a5,a4
ffffffffc0205478:	0606cc63          	bltz	a3,ffffffffc02054f0 <skew_heap_merge.constprop.0+0x9a>
          return a;
     }
     else
     {
          r = b->left;
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020547c:	0105b903          	ld	s2,16(a1)
          r = b->left;
ffffffffc0205480:	0085ba03          	ld	s4,8(a1)
     else if (b == NULL) return a;
ffffffffc0205484:	04090763          	beqz	s2,ffffffffc02054d2 <skew_heap_merge.constprop.0+0x7c>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205488:	01892703          	lw	a4,24(s2)
    else if (c == 0)
ffffffffc020548c:	40e786bb          	subw	a3,a5,a4
ffffffffc0205490:	0c06c263          	bltz	a3,ffffffffc0205554 <skew_heap_merge.constprop.0+0xfe>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205494:	01093983          	ld	s3,16(s2)
          r = b->left;
ffffffffc0205498:	00893a83          	ld	s5,8(s2)
     else if (b == NULL) return a;
ffffffffc020549c:	10098c63          	beqz	s3,ffffffffc02055b4 <skew_heap_merge.constprop.0+0x15e>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02054a0:	0189a703          	lw	a4,24(s3) # 7fffc018 <_binary_obj___user_matrix_out_size+0x7ffef8f8>
    else if (c == 0)
ffffffffc02054a4:	9f99                	subw	a5,a5,a4
ffffffffc02054a6:	1407c863          	bltz	a5,ffffffffc02055f6 <skew_heap_merge.constprop.0+0x1a0>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02054aa:	0109b583          	ld	a1,16(s3)
          r = b->left;
ffffffffc02054ae:	0089b483          	ld	s1,8(s3)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc02054b2:	fa5ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          
          b->left = l;
ffffffffc02054b6:	00a9b423          	sd	a0,8(s3)
          b->right = r;
ffffffffc02054ba:	0099b823          	sd	s1,16(s3)
          if (l) l->parent = b;
ffffffffc02054be:	c119                	beqz	a0,ffffffffc02054c4 <skew_heap_merge.constprop.0+0x6e>
ffffffffc02054c0:	01353023          	sd	s3,0(a0)
          b->left = l;
ffffffffc02054c4:	01393423          	sd	s3,8(s2)
          b->right = r;
ffffffffc02054c8:	01593823          	sd	s5,16(s2)
          if (l) l->parent = b;
ffffffffc02054cc:	0129b023          	sd	s2,0(s3)
ffffffffc02054d0:	84ca                	mv	s1,s2
          b->left = l;
ffffffffc02054d2:	e404                	sd	s1,8(s0)
          b->right = r;
ffffffffc02054d4:	01443823          	sd	s4,16(s0)
          if (l) l->parent = b;
ffffffffc02054d8:	e080                	sd	s0,0(s1)
ffffffffc02054da:	8522                	mv	a0,s0

          return b;
     }
}
ffffffffc02054dc:	70e2                	ld	ra,56(sp)
ffffffffc02054de:	7442                	ld	s0,48(sp)
ffffffffc02054e0:	74a2                	ld	s1,40(sp)
ffffffffc02054e2:	7902                	ld	s2,32(sp)
ffffffffc02054e4:	69e2                	ld	s3,24(sp)
ffffffffc02054e6:	6a42                	ld	s4,16(sp)
ffffffffc02054e8:	6aa2                	ld	s5,8(sp)
ffffffffc02054ea:	6b02                	ld	s6,0(sp)
ffffffffc02054ec:	6121                	addi	sp,sp,64
ffffffffc02054ee:	8082                	ret
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02054f0:	01053903          	ld	s2,16(a0)
          r = a->left;
ffffffffc02054f4:	00853a03          	ld	s4,8(a0)
     if (a == NULL) return b;
ffffffffc02054f8:	04090863          	beqz	s2,ffffffffc0205548 <skew_heap_merge.constprop.0+0xf2>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc02054fc:	01892783          	lw	a5,24(s2)
    else if (c == 0)
ffffffffc0205500:	40e7873b          	subw	a4,a5,a4
ffffffffc0205504:	08074963          	bltz	a4,ffffffffc0205596 <skew_heap_merge.constprop.0+0x140>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205508:	0105b983          	ld	s3,16(a1)
          r = b->left;
ffffffffc020550c:	0085ba83          	ld	s5,8(a1)
     else if (b == NULL) return a;
ffffffffc0205510:	02098663          	beqz	s3,ffffffffc020553c <skew_heap_merge.constprop.0+0xe6>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205514:	0189a703          	lw	a4,24(s3)
    else if (c == 0)
ffffffffc0205518:	9f99                	subw	a5,a5,a4
ffffffffc020551a:	0a07cf63          	bltz	a5,ffffffffc02055d8 <skew_heap_merge.constprop.0+0x182>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020551e:	0109b583          	ld	a1,16(s3)
          r = b->left;
ffffffffc0205522:	0089bb03          	ld	s6,8(s3)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205526:	854a                	mv	a0,s2
ffffffffc0205528:	f2fff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc020552c:	00a9b423          	sd	a0,8(s3)
          b->right = r;
ffffffffc0205530:	0169b823          	sd	s6,16(s3)
          if (l) l->parent = b;
ffffffffc0205534:	894e                	mv	s2,s3
ffffffffc0205536:	c119                	beqz	a0,ffffffffc020553c <skew_heap_merge.constprop.0+0xe6>
ffffffffc0205538:	01253023          	sd	s2,0(a0)
          b->left = l;
ffffffffc020553c:	01243423          	sd	s2,8(s0)
          b->right = r;
ffffffffc0205540:	01543823          	sd	s5,16(s0)
          if (l) l->parent = b;
ffffffffc0205544:	00893023          	sd	s0,0(s2)
          a->left = l;
ffffffffc0205548:	e480                	sd	s0,8(s1)
          a->right = r;
ffffffffc020554a:	0144b823          	sd	s4,16(s1)
          if (l) l->parent = a;
ffffffffc020554e:	e004                	sd	s1,0(s0)
ffffffffc0205550:	8526                	mv	a0,s1
ffffffffc0205552:	b769                	j	ffffffffc02054dc <skew_heap_merge.constprop.0+0x86>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205554:	01053983          	ld	s3,16(a0)
          r = a->left;
ffffffffc0205558:	00853a83          	ld	s5,8(a0)
     if (a == NULL) return b;
ffffffffc020555c:	02098663          	beqz	s3,ffffffffc0205588 <skew_heap_merge.constprop.0+0x132>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205560:	0189a783          	lw	a5,24(s3)
    else if (c == 0)
ffffffffc0205564:	40e7873b          	subw	a4,a5,a4
ffffffffc0205568:	04074863          	bltz	a4,ffffffffc02055b8 <skew_heap_merge.constprop.0+0x162>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020556c:	01093583          	ld	a1,16(s2)
          r = b->left;
ffffffffc0205570:	00893b03          	ld	s6,8(s2)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205574:	854e                	mv	a0,s3
ffffffffc0205576:	ee1ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc020557a:	00a93423          	sd	a0,8(s2)
          b->right = r;
ffffffffc020557e:	01693823          	sd	s6,16(s2)
          if (l) l->parent = b;
ffffffffc0205582:	c119                	beqz	a0,ffffffffc0205588 <skew_heap_merge.constprop.0+0x132>
ffffffffc0205584:	01253023          	sd	s2,0(a0)
          a->left = l;
ffffffffc0205588:	0124b423          	sd	s2,8(s1)
          a->right = r;
ffffffffc020558c:	0154b823          	sd	s5,16(s1)
          if (l) l->parent = a;
ffffffffc0205590:	00993023          	sd	s1,0(s2)
ffffffffc0205594:	bf3d                	j	ffffffffc02054d2 <skew_heap_merge.constprop.0+0x7c>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205596:	01093503          	ld	a0,16(s2)
          r = a->left;
ffffffffc020559a:	00893983          	ld	s3,8(s2)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020559e:	844a                	mv	s0,s2
ffffffffc02055a0:	eb7ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02055a4:	00a93423          	sd	a0,8(s2)
          a->right = r;
ffffffffc02055a8:	01393823          	sd	s3,16(s2)
          if (l) l->parent = a;
ffffffffc02055ac:	dd51                	beqz	a0,ffffffffc0205548 <skew_heap_merge.constprop.0+0xf2>
ffffffffc02055ae:	01253023          	sd	s2,0(a0)
ffffffffc02055b2:	bf59                	j	ffffffffc0205548 <skew_heap_merge.constprop.0+0xf2>
          if (l) l->parent = b;
ffffffffc02055b4:	89a6                	mv	s3,s1
ffffffffc02055b6:	b739                	j	ffffffffc02054c4 <skew_heap_merge.constprop.0+0x6e>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055b8:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc02055bc:	0089bb03          	ld	s6,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055c0:	85ca                	mv	a1,s2
ffffffffc02055c2:	e95ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02055c6:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc02055ca:	0169b823          	sd	s6,16(s3)
          if (l) l->parent = a;
ffffffffc02055ce:	894e                	mv	s2,s3
ffffffffc02055d0:	dd45                	beqz	a0,ffffffffc0205588 <skew_heap_merge.constprop.0+0x132>
          if (l) l->parent = b;
ffffffffc02055d2:	01253023          	sd	s2,0(a0)
ffffffffc02055d6:	bf4d                	j	ffffffffc0205588 <skew_heap_merge.constprop.0+0x132>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055d8:	01093503          	ld	a0,16(s2)
          r = a->left;
ffffffffc02055dc:	00893b03          	ld	s6,8(s2)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055e0:	85ce                	mv	a1,s3
ffffffffc02055e2:	e75ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02055e6:	00a93423          	sd	a0,8(s2)
          a->right = r;
ffffffffc02055ea:	01693823          	sd	s6,16(s2)
          if (l) l->parent = a;
ffffffffc02055ee:	d539                	beqz	a0,ffffffffc020553c <skew_heap_merge.constprop.0+0xe6>
          if (l) l->parent = b;
ffffffffc02055f0:	01253023          	sd	s2,0(a0)
ffffffffc02055f4:	b7a1                	j	ffffffffc020553c <skew_heap_merge.constprop.0+0xe6>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055f6:	6908                	ld	a0,16(a0)
          r = a->left;
ffffffffc02055f8:	0084bb03          	ld	s6,8(s1)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02055fc:	85ce                	mv	a1,s3
ffffffffc02055fe:	e59ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205602:	e488                	sd	a0,8(s1)
          a->right = r;
ffffffffc0205604:	0164b823          	sd	s6,16(s1)
          if (l) l->parent = a;
ffffffffc0205608:	d555                	beqz	a0,ffffffffc02055b4 <skew_heap_merge.constprop.0+0x15e>
ffffffffc020560a:	e104                	sd	s1,0(a0)
ffffffffc020560c:	89a6                	mv	s3,s1
ffffffffc020560e:	bd5d                	j	ffffffffc02054c4 <skew_heap_merge.constprop.0+0x6e>

ffffffffc0205610 <stride_enqueue>:
    assert(proc->rq == NULL);
ffffffffc0205610:	1085b783          	ld	a5,264(a1)
{
ffffffffc0205614:	7139                	addi	sp,sp,-64
ffffffffc0205616:	fc06                	sd	ra,56(sp)
ffffffffc0205618:	f822                	sd	s0,48(sp)
ffffffffc020561a:	f426                	sd	s1,40(sp)
ffffffffc020561c:	f04a                	sd	s2,32(sp)
ffffffffc020561e:	ec4e                	sd	s3,24(sp)
ffffffffc0205620:	e852                	sd	s4,16(sp)
ffffffffc0205622:	e456                	sd	s5,8(sp)
    assert(proc->rq == NULL);
ffffffffc0205624:	ebd5                	bnez	a5,ffffffffc02056d8 <stride_enqueue+0xc8>
    if (proc->lab6_priority == 0)
ffffffffc0205626:	1445a783          	lw	a5,324(a1)
ffffffffc020562a:	842e                	mv	s0,a1
ffffffffc020562c:	84aa                	mv	s1,a0
ffffffffc020562e:	cbb1                	beqz	a5,ffffffffc0205682 <stride_enqueue+0x72>
    proc->time_slice = rq->max_time_slice;
ffffffffc0205630:	48dc                	lw	a5,20(s1)
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc0205632:	0184b903          	ld	s2,24(s1)
     a->left = a->right = a->parent = NULL;
ffffffffc0205636:	12043423          	sd	zero,296(s0)
    proc->time_slice = rq->max_time_slice;
ffffffffc020563a:	12f42023          	sw	a5,288(s0)
ffffffffc020563e:	12043c23          	sd	zero,312(s0)
ffffffffc0205642:	12043823          	sd	zero,304(s0)
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc0205646:	12840593          	addi	a1,s0,296
     if (a == NULL) return b;
ffffffffc020564a:	00090d63          	beqz	s2,ffffffffc0205664 <stride_enqueue+0x54>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020564e:	14042703          	lw	a4,320(s0)
ffffffffc0205652:	01892783          	lw	a5,24(s2)
    else if (c == 0)
ffffffffc0205656:	9f99                	subw	a5,a5,a4
ffffffffc0205658:	0207c963          	bltz	a5,ffffffffc020568a <stride_enqueue+0x7a>
          b->left = l;
ffffffffc020565c:	13243823          	sd	s2,304(s0)
          if (l) l->parent = b;
ffffffffc0205660:	00b93023          	sd	a1,0(s2)
    rq->proc_num++;
ffffffffc0205664:	489c                	lw	a5,16(s1)
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool,
ffffffffc0205666:	ec8c                	sd	a1,24(s1)
    proc->rq = rq;
ffffffffc0205668:	10943423          	sd	s1,264(s0)
}
ffffffffc020566c:	70e2                	ld	ra,56(sp)
ffffffffc020566e:	7442                	ld	s0,48(sp)
    rq->proc_num++;
ffffffffc0205670:	2785                	addiw	a5,a5,1
ffffffffc0205672:	c89c                	sw	a5,16(s1)
}
ffffffffc0205674:	7902                	ld	s2,32(sp)
ffffffffc0205676:	74a2                	ld	s1,40(sp)
ffffffffc0205678:	69e2                	ld	s3,24(sp)
ffffffffc020567a:	6a42                	ld	s4,16(sp)
ffffffffc020567c:	6aa2                	ld	s5,8(sp)
ffffffffc020567e:	6121                	addi	sp,sp,64
ffffffffc0205680:	8082                	ret
        proc->lab6_priority = 1;
ffffffffc0205682:	4785                	li	a5,1
ffffffffc0205684:	14f5a223          	sw	a5,324(a1)
ffffffffc0205688:	b765                	j	ffffffffc0205630 <stride_enqueue+0x20>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020568a:	01093983          	ld	s3,16(s2)
          r = a->left;
ffffffffc020568e:	00893a03          	ld	s4,8(s2)
     if (a == NULL) return b;
ffffffffc0205692:	00098c63          	beqz	s3,ffffffffc02056aa <stride_enqueue+0x9a>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205696:	0189a783          	lw	a5,24(s3)
    else if (c == 0)
ffffffffc020569a:	40e7873b          	subw	a4,a5,a4
ffffffffc020569e:	00074e63          	bltz	a4,ffffffffc02056ba <stride_enqueue+0xaa>
          b->left = l;
ffffffffc02056a2:	13343823          	sd	s3,304(s0)
          if (l) l->parent = b;
ffffffffc02056a6:	00b9b023          	sd	a1,0(s3)
          a->left = l;
ffffffffc02056aa:	00b93423          	sd	a1,8(s2)
          a->right = r;
ffffffffc02056ae:	01493823          	sd	s4,16(s2)
          if (l) l->parent = a;
ffffffffc02056b2:	0125b023          	sd	s2,0(a1)
ffffffffc02056b6:	85ca                	mv	a1,s2
ffffffffc02056b8:	b775                	j	ffffffffc0205664 <stride_enqueue+0x54>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02056ba:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc02056be:	0089ba83          	ld	s5,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02056c2:	d95ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02056c6:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc02056ca:	0159b823          	sd	s5,16(s3)
          if (l) l->parent = a;
ffffffffc02056ce:	85ce                	mv	a1,s3
ffffffffc02056d0:	dd69                	beqz	a0,ffffffffc02056aa <stride_enqueue+0x9a>
ffffffffc02056d2:	01353023          	sd	s3,0(a0)
ffffffffc02056d6:	bfd1                	j	ffffffffc02056aa <stride_enqueue+0x9a>
    assert(proc->rq == NULL);
ffffffffc02056d8:	00003697          	auipc	a3,0x3
ffffffffc02056dc:	6c868693          	addi	a3,a3,1736 # ffffffffc0208da0 <init_name.0+0x128>
ffffffffc02056e0:	00002617          	auipc	a2,0x2
ffffffffc02056e4:	40060613          	addi	a2,a2,1024 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02056e8:	02500593          	li	a1,37
ffffffffc02056ec:	00003517          	auipc	a0,0x3
ffffffffc02056f0:	6cc50513          	addi	a0,a0,1740 # ffffffffc0208db8 <init_name.0+0x140>
ffffffffc02056f4:	d63fa0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc02056f8 <stride_dequeue>:
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc02056f8:	1085b783          	ld	a5,264(a1)
{
ffffffffc02056fc:	711d                	addi	sp,sp,-96
ffffffffc02056fe:	ec86                	sd	ra,88(sp)
ffffffffc0205700:	e8a2                	sd	s0,80(sp)
ffffffffc0205702:	e4a6                	sd	s1,72(sp)
ffffffffc0205704:	e0ca                	sd	s2,64(sp)
ffffffffc0205706:	fc4e                	sd	s3,56(sp)
ffffffffc0205708:	f852                	sd	s4,48(sp)
ffffffffc020570a:	f456                	sd	s5,40(sp)
ffffffffc020570c:	f05a                	sd	s6,32(sp)
ffffffffc020570e:	ec5e                	sd	s7,24(sp)
ffffffffc0205710:	e862                	sd	s8,16(sp)
ffffffffc0205712:	e466                	sd	s9,8(sp)
ffffffffc0205714:	e06a                	sd	s10,0(sp)
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc0205716:	22a79863          	bne	a5,a0,ffffffffc0205946 <stride_dequeue+0x24e>
ffffffffc020571a:	491c                	lw	a5,16(a0)
ffffffffc020571c:	84aa                	mv	s1,a0
ffffffffc020571e:	22078463          	beqz	a5,ffffffffc0205946 <stride_dequeue+0x24e>
static inline skew_heap_entry_t *
skew_heap_remove(skew_heap_entry_t *a, skew_heap_entry_t *b,
                 compare_f comp)
{
     skew_heap_entry_t *p   = b->parent;
     skew_heap_entry_t *rep = skew_heap_merge(b->left, b->right, comp);
ffffffffc0205722:	1305b983          	ld	s3,304(a1)
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
ffffffffc0205726:	01853b03          	ld	s6,24(a0)
     skew_heap_entry_t *p   = b->parent;
ffffffffc020572a:	1285ba83          	ld	s5,296(a1)
     skew_heap_entry_t *rep = skew_heap_merge(b->left, b->right, comp);
ffffffffc020572e:	1385b903          	ld	s2,312(a1)
ffffffffc0205732:	842e                	mv	s0,a1
     if (a == NULL) return b;
ffffffffc0205734:	12098763          	beqz	s3,ffffffffc0205862 <stride_dequeue+0x16a>
     else if (b == NULL) return a;
ffffffffc0205738:	12090e63          	beqz	s2,ffffffffc0205874 <stride_dequeue+0x17c>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc020573c:	0189a703          	lw	a4,24(s3)
ffffffffc0205740:	01892683          	lw	a3,24(s2)
    else if (c == 0)
ffffffffc0205744:	40d7063b          	subw	a2,a4,a3
ffffffffc0205748:	0a064663          	bltz	a2,ffffffffc02057f4 <stride_dequeue+0xfc>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020574c:	01093a03          	ld	s4,16(s2)
          r = b->left;
ffffffffc0205750:	00893c03          	ld	s8,8(s2)
     else if (b == NULL) return a;
ffffffffc0205754:	040a0a63          	beqz	s4,ffffffffc02057a8 <stride_dequeue+0xb0>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205758:	018a2683          	lw	a3,24(s4)
    else if (c == 0)
ffffffffc020575c:	40d7063b          	subw	a2,a4,a3
ffffffffc0205760:	10064e63          	bltz	a2,ffffffffc020587c <stride_dequeue+0x184>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205764:	010a3b83          	ld	s7,16(s4)
          r = b->left;
ffffffffc0205768:	008a3c83          	ld	s9,8(s4)
     else if (b == NULL) return a;
ffffffffc020576c:	020b8763          	beqz	s7,ffffffffc020579a <stride_dequeue+0xa2>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205770:	018ba783          	lw	a5,24(s7)
    else if (c == 0)
ffffffffc0205774:	9f1d                	subw	a4,a4,a5
ffffffffc0205776:	1a074763          	bltz	a4,ffffffffc0205924 <stride_dequeue+0x22c>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020577a:	010bb583          	ld	a1,16(s7)
          r = b->left;
ffffffffc020577e:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205782:	854e                	mv	a0,s3
ffffffffc0205784:	cd3ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc0205788:	00abb423          	sd	a0,8(s7)
          b->right = r;
ffffffffc020578c:	01abb823          	sd	s10,16(s7)
    rq->proc_num--;
ffffffffc0205790:	489c                	lw	a5,16(s1)
          if (l) l->parent = b;
ffffffffc0205792:	c119                	beqz	a0,ffffffffc0205798 <stride_dequeue+0xa0>
ffffffffc0205794:	01753023          	sd	s7,0(a0)
ffffffffc0205798:	89de                	mv	s3,s7
          b->left = l;
ffffffffc020579a:	013a3423          	sd	s3,8(s4)
          b->right = r;
ffffffffc020579e:	019a3823          	sd	s9,16(s4)
          if (l) l->parent = b;
ffffffffc02057a2:	0149b023          	sd	s4,0(s3)
ffffffffc02057a6:	89d2                	mv	s3,s4
          b->left = l;
ffffffffc02057a8:	01393423          	sd	s3,8(s2)
          b->right = r;
ffffffffc02057ac:	01893823          	sd	s8,16(s2)
          if (l) l->parent = b;
ffffffffc02057b0:	0129b023          	sd	s2,0(s3)
     if (rep) rep->parent = p;
ffffffffc02057b4:	01593023          	sd	s5,0(s2)
     
     if (p)
ffffffffc02057b8:	0a0a8963          	beqz	s5,ffffffffc020586a <stride_dequeue+0x172>
     {
          if (p->left == b)
ffffffffc02057bc:	008ab683          	ld	a3,8(s5)
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool,
ffffffffc02057c0:	12840713          	addi	a4,s0,296
ffffffffc02057c4:	0ae68563          	beq	a3,a4,ffffffffc020586e <stride_dequeue+0x176>
               p->left = rep;
          else p->right = rep;
ffffffffc02057c8:	012ab823          	sd	s2,16(s5)
ffffffffc02057cc:	0164bc23          	sd	s6,24(s1)
    proc->rq = NULL;
ffffffffc02057d0:	10043423          	sd	zero,264(s0)
}
ffffffffc02057d4:	60e6                	ld	ra,88(sp)
ffffffffc02057d6:	6446                	ld	s0,80(sp)
    rq->proc_num--;
ffffffffc02057d8:	37fd                	addiw	a5,a5,-1
ffffffffc02057da:	c89c                	sw	a5,16(s1)
}
ffffffffc02057dc:	6906                	ld	s2,64(sp)
ffffffffc02057de:	64a6                	ld	s1,72(sp)
ffffffffc02057e0:	79e2                	ld	s3,56(sp)
ffffffffc02057e2:	7a42                	ld	s4,48(sp)
ffffffffc02057e4:	7aa2                	ld	s5,40(sp)
ffffffffc02057e6:	7b02                	ld	s6,32(sp)
ffffffffc02057e8:	6be2                	ld	s7,24(sp)
ffffffffc02057ea:	6c42                	ld	s8,16(sp)
ffffffffc02057ec:	6ca2                	ld	s9,8(sp)
ffffffffc02057ee:	6d02                	ld	s10,0(sp)
ffffffffc02057f0:	6125                	addi	sp,sp,96
ffffffffc02057f2:	8082                	ret
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02057f4:	0109ba03          	ld	s4,16(s3)
          r = a->left;
ffffffffc02057f8:	0089bc03          	ld	s8,8(s3)
     if (a == NULL) return b;
ffffffffc02057fc:	040a0963          	beqz	s4,ffffffffc020584e <stride_dequeue+0x156>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205800:	018a2703          	lw	a4,24(s4)
    else if (c == 0)
ffffffffc0205804:	40d706bb          	subw	a3,a4,a3
ffffffffc0205808:	0a06cc63          	bltz	a3,ffffffffc02058c0 <stride_dequeue+0x1c8>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020580c:	01093b83          	ld	s7,16(s2)
          r = b->left;
ffffffffc0205810:	00893c83          	ld	s9,8(s2)
     else if (b == NULL) return a;
ffffffffc0205814:	020b8763          	beqz	s7,ffffffffc0205842 <stride_dequeue+0x14a>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205818:	018ba783          	lw	a5,24(s7)
    else if (c == 0)
ffffffffc020581c:	9f1d                	subw	a4,a4,a5
ffffffffc020581e:	0e074363          	bltz	a4,ffffffffc0205904 <stride_dequeue+0x20c>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205822:	010bb583          	ld	a1,16(s7)
          r = b->left;
ffffffffc0205826:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020582a:	8552                	mv	a0,s4
ffffffffc020582c:	c2bff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc0205830:	00abb423          	sd	a0,8(s7)
          b->right = r;
ffffffffc0205834:	01abb823          	sd	s10,16(s7)
    rq->proc_num--;
ffffffffc0205838:	489c                	lw	a5,16(s1)
          if (l) l->parent = b;
ffffffffc020583a:	c119                	beqz	a0,ffffffffc0205840 <stride_dequeue+0x148>
ffffffffc020583c:	01753023          	sd	s7,0(a0)
ffffffffc0205840:	8a5e                	mv	s4,s7
          b->left = l;
ffffffffc0205842:	01493423          	sd	s4,8(s2)
          b->right = r;
ffffffffc0205846:	01993823          	sd	s9,16(s2)
          if (l) l->parent = b;
ffffffffc020584a:	012a3023          	sd	s2,0(s4)
          a->left = l;
ffffffffc020584e:	0129b423          	sd	s2,8(s3)
          a->right = r;
ffffffffc0205852:	0189b823          	sd	s8,16(s3)
          if (l) l->parent = a;
ffffffffc0205856:	01393023          	sd	s3,0(s2)
ffffffffc020585a:	894e                	mv	s2,s3
     if (rep) rep->parent = p;
ffffffffc020585c:	01593023          	sd	s5,0(s2)
ffffffffc0205860:	bfa1                	j	ffffffffc02057b8 <stride_dequeue+0xc0>
ffffffffc0205862:	f40919e3          	bnez	s2,ffffffffc02057b4 <stride_dequeue+0xbc>
     if (p)
ffffffffc0205866:	f40a9be3          	bnez	s5,ffffffffc02057bc <stride_dequeue+0xc4>
ffffffffc020586a:	8b4a                	mv	s6,s2
ffffffffc020586c:	b785                	j	ffffffffc02057cc <stride_dequeue+0xd4>
               p->left = rep;
ffffffffc020586e:	012ab423          	sd	s2,8(s5)
ffffffffc0205872:	bfa9                	j	ffffffffc02057cc <stride_dequeue+0xd4>
ffffffffc0205874:	894e                	mv	s2,s3
     if (rep) rep->parent = p;
ffffffffc0205876:	01593023          	sd	s5,0(s2)
ffffffffc020587a:	bf3d                	j	ffffffffc02057b8 <stride_dequeue+0xc0>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020587c:	0109bb83          	ld	s7,16(s3)
          r = a->left;
ffffffffc0205880:	0089bc83          	ld	s9,8(s3)
     if (a == NULL) return b;
ffffffffc0205884:	020b8763          	beqz	s7,ffffffffc02058b2 <stride_dequeue+0x1ba>
    int32_t c = p->lab6_stride - q->lab6_stride;
ffffffffc0205888:	018ba783          	lw	a5,24(s7)
    else if (c == 0)
ffffffffc020588c:	40d786bb          	subw	a3,a5,a3
ffffffffc0205890:	0406c963          	bltz	a3,ffffffffc02058e2 <stride_dequeue+0x1ea>
          l = skew_heap_merge(a, b->right, comp);
ffffffffc0205894:	010a3583          	ld	a1,16(s4)
          r = b->left;
ffffffffc0205898:	008a3d03          	ld	s10,8(s4)
          l = skew_heap_merge(a, b->right, comp);
ffffffffc020589c:	855e                	mv	a0,s7
ffffffffc020589e:	bb9ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          b->left = l;
ffffffffc02058a2:	00aa3423          	sd	a0,8(s4)
          b->right = r;
ffffffffc02058a6:	01aa3823          	sd	s10,16(s4)
    rq->proc_num--;
ffffffffc02058aa:	489c                	lw	a5,16(s1)
          if (l) l->parent = b;
ffffffffc02058ac:	c119                	beqz	a0,ffffffffc02058b2 <stride_dequeue+0x1ba>
ffffffffc02058ae:	01453023          	sd	s4,0(a0)
          a->left = l;
ffffffffc02058b2:	0149b423          	sd	s4,8(s3)
          a->right = r;
ffffffffc02058b6:	0199b823          	sd	s9,16(s3)
          if (l) l->parent = a;
ffffffffc02058ba:	013a3023          	sd	s3,0(s4)
ffffffffc02058be:	b5ed                	j	ffffffffc02057a8 <stride_dequeue+0xb0>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02058c0:	010a3503          	ld	a0,16(s4)
          r = a->left;
ffffffffc02058c4:	008a3b83          	ld	s7,8(s4)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02058c8:	85ca                	mv	a1,s2
ffffffffc02058ca:	b8dff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02058ce:	00aa3423          	sd	a0,8(s4)
          a->right = r;
ffffffffc02058d2:	017a3823          	sd	s7,16(s4)
ffffffffc02058d6:	489c                	lw	a5,16(s1)
          if (l) l->parent = a;
ffffffffc02058d8:	c119                	beqz	a0,ffffffffc02058de <stride_dequeue+0x1e6>
ffffffffc02058da:	01453023          	sd	s4,0(a0)
ffffffffc02058de:	8952                	mv	s2,s4
ffffffffc02058e0:	b7bd                	j	ffffffffc020584e <stride_dequeue+0x156>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02058e2:	010bb503          	ld	a0,16(s7)
          r = a->left;
ffffffffc02058e6:	008bbd03          	ld	s10,8(s7)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc02058ea:	85d2                	mv	a1,s4
ffffffffc02058ec:	b6bff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc02058f0:	00abb423          	sd	a0,8(s7)
          a->right = r;
ffffffffc02058f4:	01abb823          	sd	s10,16(s7)
ffffffffc02058f8:	489c                	lw	a5,16(s1)
          if (l) l->parent = a;
ffffffffc02058fa:	c119                	beqz	a0,ffffffffc0205900 <stride_dequeue+0x208>
ffffffffc02058fc:	01753023          	sd	s7,0(a0)
ffffffffc0205900:	8a5e                	mv	s4,s7
ffffffffc0205902:	bf45                	j	ffffffffc02058b2 <stride_dequeue+0x1ba>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205904:	010a3503          	ld	a0,16(s4)
          r = a->left;
ffffffffc0205908:	008a3d03          	ld	s10,8(s4)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020590c:	85de                	mv	a1,s7
ffffffffc020590e:	b49ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205912:	00aa3423          	sd	a0,8(s4)
          a->right = r;
ffffffffc0205916:	01aa3823          	sd	s10,16(s4)
ffffffffc020591a:	489c                	lw	a5,16(s1)
          if (l) l->parent = a;
ffffffffc020591c:	d11d                	beqz	a0,ffffffffc0205842 <stride_dequeue+0x14a>
ffffffffc020591e:	01453023          	sd	s4,0(a0)
ffffffffc0205922:	b705                	j	ffffffffc0205842 <stride_dequeue+0x14a>
          l = skew_heap_merge(a->right, b, comp);
ffffffffc0205924:	0109b503          	ld	a0,16(s3)
          r = a->left;
ffffffffc0205928:	0089bd03          	ld	s10,8(s3)
          l = skew_heap_merge(a->right, b, comp);
ffffffffc020592c:	85de                	mv	a1,s7
ffffffffc020592e:	b29ff0ef          	jal	ra,ffffffffc0205456 <skew_heap_merge.constprop.0>
          a->left = l;
ffffffffc0205932:	00a9b423          	sd	a0,8(s3)
          a->right = r;
ffffffffc0205936:	01a9b823          	sd	s10,16(s3)
ffffffffc020593a:	489c                	lw	a5,16(s1)
          if (l) l->parent = a;
ffffffffc020593c:	e4050fe3          	beqz	a0,ffffffffc020579a <stride_dequeue+0xa2>
ffffffffc0205940:	01353023          	sd	s3,0(a0)
ffffffffc0205944:	bd99                	j	ffffffffc020579a <stride_dequeue+0xa2>
    assert(proc->rq == rq && rq->proc_num > 0);
ffffffffc0205946:	00003697          	auipc	a3,0x3
ffffffffc020594a:	3b268693          	addi	a3,a3,946 # ffffffffc0208cf8 <init_name.0+0x80>
ffffffffc020594e:	00002617          	auipc	a2,0x2
ffffffffc0205952:	19260613          	addi	a2,a2,402 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205956:	03300593          	li	a1,51
ffffffffc020595a:	00003517          	auipc	a0,0x3
ffffffffc020595e:	45e50513          	addi	a0,a0,1118 # ffffffffc0208db8 <init_name.0+0x140>
ffffffffc0205962:	af5fa0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205966 <sched_class_proc_tick>:
    return sched_class->pick_next(rq);
}

void sched_class_proc_tick(struct proc_struct *proc)
{
    if (proc != idleproc)
ffffffffc0205966:	000c3797          	auipc	a5,0xc3
ffffffffc020596a:	44a7b783          	ld	a5,1098(a5) # ffffffffc02c8db0 <idleproc>
{
ffffffffc020596e:	85aa                	mv	a1,a0
    if (proc != idleproc)
ffffffffc0205970:	00a78c63          	beq	a5,a0,ffffffffc0205988 <sched_class_proc_tick+0x22>
    {
        sched_class->proc_tick(rq, proc);
ffffffffc0205974:	000c3797          	auipc	a5,0xc3
ffffffffc0205978:	45c7b783          	ld	a5,1116(a5) # ffffffffc02c8dd0 <sched_class>
ffffffffc020597c:	779c                	ld	a5,40(a5)
ffffffffc020597e:	000c3517          	auipc	a0,0xc3
ffffffffc0205982:	44a53503          	ld	a0,1098(a0) # ffffffffc02c8dc8 <rq>
ffffffffc0205986:	8782                	jr	a5
    }
    else
    {
        proc->need_resched = 1;
ffffffffc0205988:	4705                	li	a4,1
ffffffffc020598a:	ef98                	sd	a4,24(a5)
    }
}
ffffffffc020598c:	8082                	ret

ffffffffc020598e <sched_init>:

static struct run_queue __rq;

void sched_init(void)
{
ffffffffc020598e:	1141                	addi	sp,sp,-16
#if defined(LAB6_SCHED_SJF)
    sched_class = &sjf_sched_class;
#elif defined(LAB6_SCHED_FIFO)
    sched_class = &fifo_sched_class;
#elif defined(LAB6_USE_RR)
    sched_class = &default_sched_class;
ffffffffc0205990:	000bf717          	auipc	a4,0xbf
ffffffffc0205994:	e9870713          	addi	a4,a4,-360 # ffffffffc02c4828 <default_sched_class>
{
ffffffffc0205998:	e022                	sd	s0,0(sp)
ffffffffc020599a:	e406                	sd	ra,8(sp)
ffffffffc020599c:	000c3797          	auipc	a5,0xc3
ffffffffc02059a0:	3a478793          	addi	a5,a5,932 # ffffffffc02c8d40 <timer_list>
    sched_class = &stride_sched_class;
#endif

    rq = &__rq;
    rq->max_time_slice = MAX_TIME_SLICE;
    sched_class->init(rq);
ffffffffc02059a4:	6714                	ld	a3,8(a4)
    rq = &__rq;
ffffffffc02059a6:	000c3517          	auipc	a0,0xc3
ffffffffc02059aa:	37a50513          	addi	a0,a0,890 # ffffffffc02c8d20 <__rq>
ffffffffc02059ae:	e79c                	sd	a5,8(a5)
ffffffffc02059b0:	e39c                	sd	a5,0(a5)
    rq->max_time_slice = MAX_TIME_SLICE;
ffffffffc02059b2:	4795                	li	a5,5
ffffffffc02059b4:	c95c                	sw	a5,20(a0)
    sched_class = &default_sched_class;
ffffffffc02059b6:	000c3417          	auipc	s0,0xc3
ffffffffc02059ba:	41a40413          	addi	s0,s0,1050 # ffffffffc02c8dd0 <sched_class>
    rq = &__rq;
ffffffffc02059be:	000c3797          	auipc	a5,0xc3
ffffffffc02059c2:	40a7b523          	sd	a0,1034(a5) # ffffffffc02c8dc8 <rq>
    sched_class = &default_sched_class;
ffffffffc02059c6:	e018                	sd	a4,0(s0)
    sched_class->init(rq);
ffffffffc02059c8:	9682                	jalr	a3

    cprintf("sched class: %s\n", sched_class->name);
ffffffffc02059ca:	601c                	ld	a5,0(s0)
}
ffffffffc02059cc:	6402                	ld	s0,0(sp)
ffffffffc02059ce:	60a2                	ld	ra,8(sp)
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc02059d0:	638c                	ld	a1,0(a5)
ffffffffc02059d2:	00003517          	auipc	a0,0x3
ffffffffc02059d6:	42650513          	addi	a0,a0,1062 # ffffffffc0208df8 <init_name.0+0x180>
}
ffffffffc02059da:	0141                	addi	sp,sp,16
    cprintf("sched class: %s\n", sched_class->name);
ffffffffc02059dc:	fc0fa06f          	j	ffffffffc020019c <cprintf>

ffffffffc02059e0 <wakeup_proc>:

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
ffffffffc02059e0:	4118                	lw	a4,0(a0)
{
ffffffffc02059e2:	1101                	addi	sp,sp,-32
ffffffffc02059e4:	ec06                	sd	ra,24(sp)
ffffffffc02059e6:	e822                	sd	s0,16(sp)
ffffffffc02059e8:	e426                	sd	s1,8(sp)
    assert(proc->state != PROC_ZOMBIE);
ffffffffc02059ea:	478d                	li	a5,3
ffffffffc02059ec:	08f70363          	beq	a4,a5,ffffffffc0205a72 <wakeup_proc+0x92>
ffffffffc02059f0:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02059f2:	100027f3          	csrr	a5,sstatus
ffffffffc02059f6:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02059f8:	4481                	li	s1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02059fa:	e7bd                	bnez	a5,ffffffffc0205a68 <wakeup_proc+0x88>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
ffffffffc02059fc:	4789                	li	a5,2
ffffffffc02059fe:	04f70863          	beq	a4,a5,ffffffffc0205a4e <wakeup_proc+0x6e>
        {
            proc->state = PROC_RUNNABLE;
ffffffffc0205a02:	c01c                	sw	a5,0(s0)
            proc->wait_state = 0;
ffffffffc0205a04:	0e042623          	sw	zero,236(s0)
            if (proc != current)
ffffffffc0205a08:	000c3797          	auipc	a5,0xc3
ffffffffc0205a0c:	3a07b783          	ld	a5,928(a5) # ffffffffc02c8da8 <current>
ffffffffc0205a10:	02878363          	beq	a5,s0,ffffffffc0205a36 <wakeup_proc+0x56>
    if (proc != idleproc)
ffffffffc0205a14:	000c3797          	auipc	a5,0xc3
ffffffffc0205a18:	39c7b783          	ld	a5,924(a5) # ffffffffc02c8db0 <idleproc>
ffffffffc0205a1c:	00f40d63          	beq	s0,a5,ffffffffc0205a36 <wakeup_proc+0x56>
        sched_class->enqueue(rq, proc);
ffffffffc0205a20:	000c3797          	auipc	a5,0xc3
ffffffffc0205a24:	3b07b783          	ld	a5,944(a5) # ffffffffc02c8dd0 <sched_class>
ffffffffc0205a28:	6b9c                	ld	a5,16(a5)
ffffffffc0205a2a:	85a2                	mv	a1,s0
ffffffffc0205a2c:	000c3517          	auipc	a0,0xc3
ffffffffc0205a30:	39c53503          	ld	a0,924(a0) # ffffffffc02c8dc8 <rq>
ffffffffc0205a34:	9782                	jalr	a5
    if (flag)
ffffffffc0205a36:	e491                	bnez	s1,ffffffffc0205a42 <wakeup_proc+0x62>
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc0205a38:	60e2                	ld	ra,24(sp)
ffffffffc0205a3a:	6442                	ld	s0,16(sp)
ffffffffc0205a3c:	64a2                	ld	s1,8(sp)
ffffffffc0205a3e:	6105                	addi	sp,sp,32
ffffffffc0205a40:	8082                	ret
ffffffffc0205a42:	6442                	ld	s0,16(sp)
ffffffffc0205a44:	60e2                	ld	ra,24(sp)
ffffffffc0205a46:	64a2                	ld	s1,8(sp)
ffffffffc0205a48:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0205a4a:	f23fa06f          	j	ffffffffc020096c <intr_enable>
            warn("wakeup runnable process.\n");
ffffffffc0205a4e:	00003617          	auipc	a2,0x3
ffffffffc0205a52:	3fa60613          	addi	a2,a2,1018 # ffffffffc0208e48 <init_name.0+0x1d0>
ffffffffc0205a56:	05c00593          	li	a1,92
ffffffffc0205a5a:	00003517          	auipc	a0,0x3
ffffffffc0205a5e:	3d650513          	addi	a0,a0,982 # ffffffffc0208e30 <init_name.0+0x1b8>
ffffffffc0205a62:	a5dfa0ef          	jal	ra,ffffffffc02004be <__warn>
ffffffffc0205a66:	bfc1                	j	ffffffffc0205a36 <wakeup_proc+0x56>
        intr_disable();
ffffffffc0205a68:	f0bfa0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        if (proc->state != PROC_RUNNABLE)
ffffffffc0205a6c:	4018                	lw	a4,0(s0)
        return 1;
ffffffffc0205a6e:	4485                	li	s1,1
ffffffffc0205a70:	b771                	j	ffffffffc02059fc <wakeup_proc+0x1c>
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0205a72:	00003697          	auipc	a3,0x3
ffffffffc0205a76:	39e68693          	addi	a3,a3,926 # ffffffffc0208e10 <init_name.0+0x198>
ffffffffc0205a7a:	00002617          	auipc	a2,0x2
ffffffffc0205a7e:	06660613          	addi	a2,a2,102 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205a82:	04d00593          	li	a1,77
ffffffffc0205a86:	00003517          	auipc	a0,0x3
ffffffffc0205a8a:	3aa50513          	addi	a0,a0,938 # ffffffffc0208e30 <init_name.0+0x1b8>
ffffffffc0205a8e:	9c9fa0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205a92 <schedule>:

//lab4 请补充你在lab4中的代码

void schedule(void)
{
ffffffffc0205a92:	7179                	addi	sp,sp,-48
ffffffffc0205a94:	f406                	sd	ra,40(sp)
ffffffffc0205a96:	f022                	sd	s0,32(sp)
ffffffffc0205a98:	ec26                	sd	s1,24(sp)
ffffffffc0205a9a:	e84a                	sd	s2,16(sp)
ffffffffc0205a9c:	e44e                	sd	s3,8(sp)
ffffffffc0205a9e:	e052                	sd	s4,0(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0205aa0:	100027f3          	csrr	a5,sstatus
ffffffffc0205aa4:	8b89                	andi	a5,a5,2
ffffffffc0205aa6:	4a01                	li	s4,0
ffffffffc0205aa8:	e3cd                	bnez	a5,ffffffffc0205b4a <schedule+0xb8>
    bool intr_flag;
    local_intr_save(intr_flag);

    current->need_resched = 0;
ffffffffc0205aaa:	000c3497          	auipc	s1,0xc3
ffffffffc0205aae:	2fe48493          	addi	s1,s1,766 # ffffffffc02c8da8 <current>
ffffffffc0205ab2:	608c                	ld	a1,0(s1)
        sched_class->enqueue(rq, proc);
ffffffffc0205ab4:	000c3997          	auipc	s3,0xc3
ffffffffc0205ab8:	31c98993          	addi	s3,s3,796 # ffffffffc02c8dd0 <sched_class>
ffffffffc0205abc:	000c3917          	auipc	s2,0xc3
ffffffffc0205ac0:	30c90913          	addi	s2,s2,780 # ffffffffc02c8dc8 <rq>
    if (current->state == PROC_RUNNABLE)
ffffffffc0205ac4:	4194                	lw	a3,0(a1)
    current->need_resched = 0;
ffffffffc0205ac6:	0005bc23          	sd	zero,24(a1)
    if (current->state == PROC_RUNNABLE)
ffffffffc0205aca:	4709                	li	a4,2
        sched_class->enqueue(rq, proc);
ffffffffc0205acc:	0009b783          	ld	a5,0(s3)
ffffffffc0205ad0:	00093503          	ld	a0,0(s2)
    if (current->state == PROC_RUNNABLE)
ffffffffc0205ad4:	04e68e63          	beq	a3,a4,ffffffffc0205b30 <schedule+0x9e>
    return sched_class->pick_next(rq);
ffffffffc0205ad8:	739c                	ld	a5,32(a5)
ffffffffc0205ada:	9782                	jalr	a5
ffffffffc0205adc:	842a                	mv	s0,a0
        // 如果当前进程是可运行的，那么将其重新加入到运行队列中
        sched_class_enqueue(current);
    }

    struct proc_struct *next = sched_class_pick_next();
    if (next != NULL)
ffffffffc0205ade:	c521                	beqz	a0,ffffffffc0205b26 <schedule+0x94>
    sched_class->dequeue(rq, proc);
ffffffffc0205ae0:	0009b783          	ld	a5,0(s3)
ffffffffc0205ae4:	00093503          	ld	a0,0(s2)
ffffffffc0205ae8:	85a2                	mv	a1,s0
ffffffffc0205aea:	6f9c                	ld	a5,24(a5)
ffffffffc0205aec:	9782                	jalr	a5
    else
    {
        next = idleproc;
    }

    next->runs++;
ffffffffc0205aee:	441c                	lw	a5,8(s0)
    if (next != current)
ffffffffc0205af0:	6098                	ld	a4,0(s1)
    next->runs++;
ffffffffc0205af2:	2785                	addiw	a5,a5,1
ffffffffc0205af4:	c41c                	sw	a5,8(s0)
    if (next != current)
ffffffffc0205af6:	00870563          	beq	a4,s0,ffffffffc0205b00 <schedule+0x6e>
    {
        proc_run(next);
ffffffffc0205afa:	8522                	mv	a0,s0
ffffffffc0205afc:	d40ff0ef          	jal	ra,ffffffffc020503c <proc_run>
    if (flag)
ffffffffc0205b00:	000a1a63          	bnez	s4,ffffffffc0205b14 <schedule+0x82>
    }

    local_intr_restore(intr_flag);
}
ffffffffc0205b04:	70a2                	ld	ra,40(sp)
ffffffffc0205b06:	7402                	ld	s0,32(sp)
ffffffffc0205b08:	64e2                	ld	s1,24(sp)
ffffffffc0205b0a:	6942                	ld	s2,16(sp)
ffffffffc0205b0c:	69a2                	ld	s3,8(sp)
ffffffffc0205b0e:	6a02                	ld	s4,0(sp)
ffffffffc0205b10:	6145                	addi	sp,sp,48
ffffffffc0205b12:	8082                	ret
ffffffffc0205b14:	7402                	ld	s0,32(sp)
ffffffffc0205b16:	70a2                	ld	ra,40(sp)
ffffffffc0205b18:	64e2                	ld	s1,24(sp)
ffffffffc0205b1a:	6942                	ld	s2,16(sp)
ffffffffc0205b1c:	69a2                	ld	s3,8(sp)
ffffffffc0205b1e:	6a02                	ld	s4,0(sp)
ffffffffc0205b20:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc0205b22:	e4bfa06f          	j	ffffffffc020096c <intr_enable>
        next = idleproc;
ffffffffc0205b26:	000c3417          	auipc	s0,0xc3
ffffffffc0205b2a:	28a43403          	ld	s0,650(s0) # ffffffffc02c8db0 <idleproc>
ffffffffc0205b2e:	b7c1                	j	ffffffffc0205aee <schedule+0x5c>
    if (proc != idleproc)
ffffffffc0205b30:	000c3717          	auipc	a4,0xc3
ffffffffc0205b34:	28073703          	ld	a4,640(a4) # ffffffffc02c8db0 <idleproc>
ffffffffc0205b38:	fae580e3          	beq	a1,a4,ffffffffc0205ad8 <schedule+0x46>
        sched_class->enqueue(rq, proc);
ffffffffc0205b3c:	6b9c                	ld	a5,16(a5)
ffffffffc0205b3e:	9782                	jalr	a5
    return sched_class->pick_next(rq);
ffffffffc0205b40:	0009b783          	ld	a5,0(s3)
ffffffffc0205b44:	00093503          	ld	a0,0(s2)
ffffffffc0205b48:	bf41                	j	ffffffffc0205ad8 <schedule+0x46>
        intr_disable();
ffffffffc0205b4a:	e29fa0ef          	jal	ra,ffffffffc0200972 <intr_disable>
        return 1;
ffffffffc0205b4e:	4a05                	li	s4,1
ffffffffc0205b50:	bfa9                	j	ffffffffc0205aaa <schedule+0x18>

ffffffffc0205b52 <expect_dispatch>:

static void expect_dispatch(const struct sched_class *scheduler,
                            struct run_queue *rq, struct proc_struct *expected)
{
    unsigned int queued = rq->proc_num;
    struct proc_struct *next = scheduler->pick_next(rq);
ffffffffc0205b52:	711c                	ld	a5,32(a0)
{
ffffffffc0205b54:	7179                	addi	sp,sp,-48
ffffffffc0205b56:	ec26                	sd	s1,24(sp)
ffffffffc0205b58:	e84a                	sd	s2,16(sp)
ffffffffc0205b5a:	e44e                	sd	s3,8(sp)
ffffffffc0205b5c:	e052                	sd	s4,0(sp)
ffffffffc0205b5e:	f406                	sd	ra,40(sp)
ffffffffc0205b60:	f022                	sd	s0,32(sp)
ffffffffc0205b62:	892a                	mv	s2,a0
    struct proc_struct *next = scheduler->pick_next(rq);
ffffffffc0205b64:	852e                	mv	a0,a1
{
ffffffffc0205b66:	89b2                	mv	s3,a2
    unsigned int queued = rq->proc_num;
ffffffffc0205b68:	0105aa03          	lw	s4,16(a1)
{
ffffffffc0205b6c:	84ae                	mv	s1,a1
    struct proc_struct *next = scheduler->pick_next(rq);
ffffffffc0205b6e:	9782                	jalr	a5
    assert(next == expected && next->rq == rq && rq->proc_num == queued);
ffffffffc0205b70:	05351063          	bne	a0,s3,ffffffffc0205bb0 <expect_dispatch+0x5e>
ffffffffc0205b74:	10853983          	ld	s3,264(a0)
ffffffffc0205b78:	842a                	mv	s0,a0
ffffffffc0205b7a:	02999b63          	bne	s3,s1,ffffffffc0205bb0 <expect_dispatch+0x5e>
ffffffffc0205b7e:	0109a483          	lw	s1,16(s3)
ffffffffc0205b82:	03449763          	bne	s1,s4,ffffffffc0205bb0 <expect_dispatch+0x5e>
    scheduler->dequeue(rq, next);
ffffffffc0205b86:	01893783          	ld	a5,24(s2)
ffffffffc0205b8a:	85aa                	mv	a1,a0
ffffffffc0205b8c:	854e                	mv	a0,s3
ffffffffc0205b8e:	9782                	jalr	a5
    assert(next->rq == NULL && rq->proc_num == queued - 1);
ffffffffc0205b90:	10843783          	ld	a5,264(s0)
ffffffffc0205b94:	ef95                	bnez	a5,ffffffffc0205bd0 <expect_dispatch+0x7e>
ffffffffc0205b96:	0109a783          	lw	a5,16(s3)
ffffffffc0205b9a:	34fd                	addiw	s1,s1,-1
ffffffffc0205b9c:	02979a63          	bne	a5,s1,ffffffffc0205bd0 <expect_dispatch+0x7e>
}
ffffffffc0205ba0:	70a2                	ld	ra,40(sp)
ffffffffc0205ba2:	7402                	ld	s0,32(sp)
ffffffffc0205ba4:	64e2                	ld	s1,24(sp)
ffffffffc0205ba6:	6942                	ld	s2,16(sp)
ffffffffc0205ba8:	69a2                	ld	s3,8(sp)
ffffffffc0205baa:	6a02                	ld	s4,0(sp)
ffffffffc0205bac:	6145                	addi	sp,sp,48
ffffffffc0205bae:	8082                	ret
    assert(next == expected && next->rq == rq && rq->proc_num == queued);
ffffffffc0205bb0:	00003697          	auipc	a3,0x3
ffffffffc0205bb4:	2b868693          	addi	a3,a3,696 # ffffffffc0208e68 <init_name.0+0x1f0>
ffffffffc0205bb8:	00002617          	auipc	a2,0x2
ffffffffc0205bbc:	f2860613          	addi	a2,a2,-216 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205bc0:	04700593          	li	a1,71
ffffffffc0205bc4:	00003517          	auipc	a0,0x3
ffffffffc0205bc8:	2e450513          	addi	a0,a0,740 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0205bcc:	88bfa0ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(next->rq == NULL && rq->proc_num == queued - 1);
ffffffffc0205bd0:	00003697          	auipc	a3,0x3
ffffffffc0205bd4:	30068693          	addi	a3,a3,768 # ffffffffc0208ed0 <init_name.0+0x258>
ffffffffc0205bd8:	00002617          	auipc	a2,0x2
ffffffffc0205bdc:	f0860613          	addi	a2,a2,-248 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205be0:	04900593          	li	a1,73
ffffffffc0205be4:	00003517          	auipc	a0,0x3
ffffffffc0205be8:	2c450513          	addi	a0,a0,708 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0205bec:	86bfa0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205bf0 <run_scheduler_workload>:
}

static void run_scheduler_workload(const struct sched_class *scheduler,
                                   const struct workload *workload,
                                   struct workload_result *result)
{
ffffffffc0205bf0:	b6010113          	addi	sp,sp,-1184
ffffffffc0205bf4:	48913423          	sd	s1,1160(sp)
ffffffffc0205bf8:	49213023          	sd	s2,1152(sp)
ffffffffc0205bfc:	84b2                	mv	s1,a2
ffffffffc0205bfe:	47313c23          	sd	s3,1144(sp)
    memset(rq, 0, sizeof(*rq));
ffffffffc0205c02:	02000613          	li	a2,32
{
ffffffffc0205c06:	89ae                	mv	s3,a1
ffffffffc0205c08:	e42e                	sd	a1,8(sp)
ffffffffc0205c0a:	892a                	mv	s2,a0
    memset(rq, 0, sizeof(*rq));
ffffffffc0205c0c:	4581                	li	a1,0
ffffffffc0205c0e:	1008                	addi	a0,sp,32
{
ffffffffc0205c10:	48113c23          	sd	ra,1176(sp)
ffffffffc0205c14:	48813823          	sd	s0,1168(sp)
ffffffffc0205c18:	47413823          	sd	s4,1136(sp)
    struct run_queue rq;
    struct proc_struct procs[WORKLOAD_TASKS];
    int last_arrival = 0;
    int total_burst = 0;

    init_test_queue(scheduler, &rq, workload->time_slice);
ffffffffc0205c1c:	0389a403          	lw	s0,56(s3)
{
ffffffffc0205c20:	47513423          	sd	s5,1128(sp)
ffffffffc0205c24:	47613023          	sd	s6,1120(sp)
ffffffffc0205c28:	45713c23          	sd	s7,1112(sp)
ffffffffc0205c2c:	45813823          	sd	s8,1104(sp)
ffffffffc0205c30:	45913423          	sd	s9,1096(sp)
ffffffffc0205c34:	45a13023          	sd	s10,1088(sp)
ffffffffc0205c38:	43b13c23          	sd	s11,1080(sp)
    memset(rq, 0, sizeof(*rq));
ffffffffc0205c3c:	462010ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc0205c40:	00893783          	ld	a5,8(s2)
ffffffffc0205c44:	1008                	addi	a0,sp,32
ffffffffc0205c46:	00898c13          	addi	s8,s3,8
ffffffffc0205c4a:	9782                	jalr	a5
    rq->max_time_slice = time_slice;
ffffffffc0205c4c:	04010b93          	addi	s7,sp,64
    memset(result, 0, sizeof(*result));
ffffffffc0205c50:	4ec00613          	li	a2,1260
ffffffffc0205c54:	4581                	li	a1,0
ffffffffc0205c56:	8526                	mv	a0,s1
    rq->max_time_slice = time_slice;
ffffffffc0205c58:	da22                	sw	s0,52(sp)
    memset(result, 0, sizeof(*result));
ffffffffc0205c5a:	ec26                	sd	s1,24(sp)
ffffffffc0205c5c:	8ca6                	mv	s9,s1
ffffffffc0205c5e:	440010ef          	jal	ra,ffffffffc020709e <memset>
ffffffffc0205c62:	8a62                	mv	s4,s8
ffffffffc0205c64:	845e                	mv	s0,s7
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205c66:	4981                	li	s3,0
    int total_burst = 0;
ffffffffc0205c68:	4d01                	li	s10,0
    int last_arrival = 0;
ffffffffc0205c6a:	4b01                	li	s6,0
        const struct workload_task *task = &workload->tasks[i];
        init_test_proc(&procs[i], i + 1);
        procs[i].sjf_burst_ticks = task->estimated_ticks;
        procs[i].lab6_priority = task->priority;
        result->tasks[i].first_tick = -1;
ffffffffc0205c6c:	5afd                	li	s5,-1
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205c6e:	4d8d                	li	s11,3
    memset(proc, 0, sizeof(*proc));
ffffffffc0205c70:	15000613          	li	a2,336
ffffffffc0205c74:	4581                	li	a1,0
ffffffffc0205c76:	8522                	mv	a0,s0
ffffffffc0205c78:	426010ef          	jal	ra,ffffffffc020709e <memset>
        procs[i].sjf_burst_ticks = task->estimated_ticks;
ffffffffc0205c7c:	008a2583          	lw	a1,8(s4)
        procs[i].lab6_priority = task->priority;
ffffffffc0205c80:	00ca2603          	lw	a2,12(s4)
        result->tasks[i].first_tick = -1;
ffffffffc0205c84:	015ca023          	sw	s5,0(s9)
        result->tasks[i].completion_tick = -1;
ffffffffc0205c88:	015ca223          	sw	s5,4(s9)
ffffffffc0205c8c:	000a2783          	lw	a5,0(s4)
ffffffffc0205c90:	11040713          	addi	a4,s0,272
        init_test_proc(&procs[i], i + 1);
ffffffffc0205c94:	2985                	addiw	s3,s3,1
    proc->state = PROC_RUNNABLE;
ffffffffc0205c96:	4689                	li	a3,2
    proc->pid = pid;
ffffffffc0205c98:	01342223          	sw	s3,4(s0)
    proc->state = PROC_RUNNABLE;
ffffffffc0205c9c:	c014                	sw	a3,0(s0)
ffffffffc0205c9e:	10e43c23          	sd	a4,280(s0)
ffffffffc0205ca2:	10e43823          	sd	a4,272(s0)
     a->left = a->right = a->parent = NULL;
ffffffffc0205ca6:	12043423          	sd	zero,296(s0)
ffffffffc0205caa:	12043c23          	sd	zero,312(s0)
ffffffffc0205cae:	12043823          	sd	zero,304(s0)
        procs[i].sjf_burst_ticks = task->estimated_ticks;
ffffffffc0205cb2:	14b42423          	sw	a1,328(s0)
        procs[i].lab6_priority = task->priority;
ffffffffc0205cb6:	14c42223          	sw	a2,324(s0)
        if (task->arrival_tick > last_arrival) {
ffffffffc0205cba:	0167d363          	bge	a5,s6,ffffffffc0205cc0 <run_scheduler_workload+0xd0>
ffffffffc0205cbe:	87da                	mv	a5,s6
            last_arrival = task->arrival_tick;
        }
        total_burst += task->burst_ticks;
ffffffffc0205cc0:	004a2703          	lw	a4,4(s4)
ffffffffc0205cc4:	8b3e                	mv	s6,a5
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205cc6:	15040413          	addi	s0,s0,336
        total_burst += task->burst_ticks;
ffffffffc0205cca:	01a70d3b          	addw	s10,a4,s10
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205cce:	0a41                	addi	s4,s4,16
ffffffffc0205cd0:	0cb1                	addi	s9,s9,12
ffffffffc0205cd2:	f9b99fe3          	bne	s3,s11,ffffffffc0205c70 <run_scheduler_workload+0x80>
    }

    // Even if the CPU idles before an arrival, all work fits by this bound.
    int end_tick = workload->window_ticks > 0 ? workload->window_ticks : last_arrival + total_burst;
ffffffffc0205cd6:	6722                	ld	a4,8(sp)
ffffffffc0205cd8:	5f58                	lw	a4,60(a4)
ffffffffc0205cda:	e83a                	sd	a4,16(sp)
ffffffffc0205cdc:	1ee05063          	blez	a4,ffffffffc0205ebc <run_scheduler_workload+0x2cc>
ffffffffc0205ce0:	67a2                	ld	a5,8(sp)
    int completed = 0;
    struct proc_struct *running = NULL;
    struct proc_struct *previous = NULL;

    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
ffffffffc0205ce2:	4a85                	li	s5,1
ffffffffc0205ce4:	4a01                	li	s4,0
ffffffffc0205ce6:	4b01                	li	s6,0
ffffffffc0205ce8:	4d01                	li	s10,0
ffffffffc0205cea:	e002                	sd	zero,0(sp)
ffffffffc0205cec:	03878993          	addi	s3,a5,56
ffffffffc0205cf0:	000a041b          	sext.w	s0,s4
ffffffffc0205cf4:	8cde                	mv	s9,s7
ffffffffc0205cf6:	8de2                	mv	s11,s8
        for (int i = 0; i < WORKLOAD_TASKS; i++) {
            if (workload->tasks[i].arrival_tick == tick) {
ffffffffc0205cf8:	000da703          	lw	a4,0(s11)
ffffffffc0205cfc:	00871763          	bne	a4,s0,ffffffffc0205d0a <run_scheduler_workload+0x11a>
                scheduler->enqueue(&rq, &procs[i]);
ffffffffc0205d00:	01093703          	ld	a4,16(s2)
ffffffffc0205d04:	85e6                	mv	a1,s9
ffffffffc0205d06:	1008                	addi	a0,sp,32
ffffffffc0205d08:	9702                	jalr	a4
        for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205d0a:	0dc1                	addi	s11,s11,16
ffffffffc0205d0c:	150c8c93          	addi	s9,s9,336
ffffffffc0205d10:	ffb994e3          	bne	s3,s11,ffffffffc0205cf8 <run_scheduler_workload+0x108>
            }
        }
        if (running != NULL && running->need_resched) {
ffffffffc0205d14:	000d0d63          	beqz	s10,ffffffffc0205d2e <run_scheduler_workload+0x13e>
ffffffffc0205d18:	018d3783          	ld	a5,24(s10)
ffffffffc0205d1c:	16078463          	beqz	a5,ffffffffc0205e84 <run_scheduler_workload+0x294>
            // Arrivals on this tick are already queued ahead of the expired task.
            running->need_resched = 0;
            scheduler->enqueue(&rq, running);
ffffffffc0205d20:	01093783          	ld	a5,16(s2)
ffffffffc0205d24:	85ea                	mv	a1,s10
            running->need_resched = 0;
ffffffffc0205d26:	000d3c23          	sd	zero,24(s10)
            scheduler->enqueue(&rq, running);
ffffffffc0205d2a:	1008                	addi	a0,sp,32
ffffffffc0205d2c:	9782                	jalr	a5
            running = NULL;
        }
        if (running == NULL) {
            running = scheduler->pick_next(&rq);
ffffffffc0205d2e:	02093783          	ld	a5,32(s2)
ffffffffc0205d32:	1008                	addi	a0,sp,32
ffffffffc0205d34:	9782                	jalr	a5
ffffffffc0205d36:	8d2a                	mv	s10,a0
            if (running != NULL) {
ffffffffc0205d38:	16050463          	beqz	a0,ffffffffc0205ea0 <run_scheduler_workload+0x2b0>
                scheduler->dequeue(&rq, running);
ffffffffc0205d3c:	01893783          	ld	a5,24(s2)
ffffffffc0205d40:	85aa                	mv	a1,a0
ffffffffc0205d42:	1008                	addi	a0,sp,32
ffffffffc0205d44:	9782                	jalr	a5
                int task = running - procs;
ffffffffc0205d46:	00004797          	auipc	a5,0x4
ffffffffc0205d4a:	53278793          	addi	a5,a5,1330 # ffffffffc020a278 <error_string+0xd0>
ffffffffc0205d4e:	639c                	ld	a5,0(a5)
ffffffffc0205d50:	417d0633          	sub	a2,s10,s7
ffffffffc0205d54:	8611                	srai	a2,a2,0x4
ffffffffc0205d56:	02f60633          	mul	a2,a2,a5
                assert(result->dispatch_count < WINDOW_TICKS);
ffffffffc0205d5a:	4d84a503          	lw	a0,1240(s1)
ffffffffc0205d5e:	4af00793          	li	a5,1199
                int task = running - procs;
ffffffffc0205d62:	00060d9b          	sext.w	s11,a2
                assert(result->dispatch_count < WINDOW_TICKS);
ffffffffc0205d66:	18a7c363          	blt	a5,a0,ffffffffc0205eec <run_scheduler_workload+0x2fc>
                result->dispatch_order[result->dispatch_count++] = 'A' + task;
ffffffffc0205d6a:	001d9793          	slli	a5,s11,0x1
ffffffffc0205d6e:	0015081b          	addiw	a6,a0,1
ffffffffc0205d72:	01b785b3          	add	a1,a5,s11
ffffffffc0205d76:	4d04ac23          	sw	a6,1240(s1)
ffffffffc0205d7a:	0416061b          	addiw	a2,a2,65
ffffffffc0205d7e:	058a                	slli	a1,a1,0x2
ffffffffc0205d80:	9526                	add	a0,a0,s1
ffffffffc0205d82:	02c50223          	sb	a2,36(a0)
                if (result->tasks[task].first_tick < 0) {
ffffffffc0205d86:	00b48633          	add	a2,s1,a1
ffffffffc0205d8a:	420c                	lw	a1,0(a2)
ffffffffc0205d8c:	0e05c763          	bltz	a1,ffffffffc0205e7a <run_scheduler_workload+0x28a>
                    result->tasks[task].first_tick = tick;
                }
                if (previous != NULL && previous != running) {
ffffffffc0205d90:	0e0b0863          	beqz	s6,ffffffffc0205e80 <run_scheduler_workload+0x290>
ffffffffc0205d94:	01ab0963          	beq	s6,s10,ffffffffc0205da6 <run_scheduler_workload+0x1b6>
                    result->switches++;
ffffffffc0205d98:	4dc4a603          	lw	a2,1244(s1)
ffffffffc0205d9c:	8b6a                	mv	s6,s10
ffffffffc0205d9e:	0016069b          	addiw	a3,a2,1
ffffffffc0205da2:	4cd4ae23          	sw	a3,1244(s1)
            continue;
        }

        int task = running - procs;
        struct task_result *stats = &result->tasks[task];
        stats->cpu_ticks++;
ffffffffc0205da6:	01b78433          	add	s0,a5,s11
ffffffffc0205daa:	040a                	slli	s0,s0,0x2
ffffffffc0205dac:	9426                	add	s0,s0,s1
ffffffffc0205dae:	441c                	lw	a5,8(s0)
        scheduler->proc_tick(&rq, running);
ffffffffc0205db0:	02893683          	ld	a3,40(s2)
ffffffffc0205db4:	85da                	mv	a1,s6
        stats->cpu_ticks++;
ffffffffc0205db6:	2785                	addiw	a5,a5,1
ffffffffc0205db8:	c41c                	sw	a5,8(s0)
        scheduler->proc_tick(&rq, running);
ffffffffc0205dba:	1008                	addi	a0,sp,32
ffffffffc0205dbc:	9682                	jalr	a3
        if (stats->cpu_ticks == workload->tasks[task].burst_ticks) {
ffffffffc0205dbe:	67a2                	ld	a5,8(sp)
ffffffffc0205dc0:	004d9713          	slli	a4,s11,0x4
ffffffffc0205dc4:	4414                	lw	a3,8(s0)
ffffffffc0205dc6:	973e                	add	a4,a4,a5
ffffffffc0205dc8:	4758                	lw	a4,12(a4)
    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
ffffffffc0205dca:	000a879b          	sext.w	a5,s5
ffffffffc0205dce:	8d5a                	mv	s10,s6
        if (stats->cpu_ticks == workload->tasks[task].burst_ticks) {
ffffffffc0205dd0:	00e69763          	bne	a3,a4,ffffffffc0205dde <run_scheduler_workload+0x1ee>
            stats->completion_tick = tick + 1;
            completed++;
ffffffffc0205dd4:	6702                	ld	a4,0(sp)
            stats->completion_tick = tick + 1;
ffffffffc0205dd6:	c05c                	sw	a5,4(s0)
            running = NULL;
ffffffffc0205dd8:	4d01                	li	s10,0
            completed++;
ffffffffc0205dda:	2705                	addiw	a4,a4,1
ffffffffc0205ddc:	e03a                	sd	a4,0(sp)
    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
ffffffffc0205dde:	6742                	ld	a4,16(sp)
ffffffffc0205de0:	0ce7d663          	bge	a5,a4,ffffffffc0205eac <run_scheduler_workload+0x2bc>
ffffffffc0205de4:	6782                	ld	a5,0(sp)
ffffffffc0205de6:	470d                	li	a4,3
ffffffffc0205de8:	2a05                	addiw	s4,s4,1
ffffffffc0205dea:	2a85                	addiw	s5,s5,1
ffffffffc0205dec:	f0e792e3          	bne	a5,a4,ffffffffc0205cf0 <run_scheduler_workload+0x100>
        }
    }

    if (workload->window_ticks == 0) {
ffffffffc0205df0:	67a2                	ld	a5,8(sp)
ffffffffc0205df2:	5fdc                	lw	a5,60(a5)
ffffffffc0205df4:	e399                	bnez	a5,ffffffffc0205dfa <run_scheduler_workload+0x20a>
        assert(completed == WORKLOAD_TASKS && rq.proc_num == 0);
ffffffffc0205df6:	57c2                	lw	a5,48(sp)
ffffffffc0205df8:	ebf1                	bnez	a5,ffffffffc0205ecc <run_scheduler_workload+0x2dc>
ffffffffc0205dfa:	02448513          	addi	a0,s1,36
    }
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
        const struct task_result *stats = &result->tasks[i];
        if (stats->completion_tick >= 0) {
ffffffffc0205dfe:	6462                	ld	s0,24(sp)
ffffffffc0205e00:	405c                	lw	a5,4(s0)
ffffffffc0205e02:	0207c963          	bltz	a5,ffffffffc0205e34 <run_scheduler_workload+0x244>
            int turnaround = stats->completion_tick - workload->tasks[i].arrival_tick;
ffffffffc0205e06:	000c2583          	lw	a1,0(s8)
            result->total_response += stats->first_tick - workload->tasks[i].arrival_tick;
ffffffffc0205e0a:	4010                	lw	a2,0(s0)
ffffffffc0205e0c:	4e04a703          	lw	a4,1248(s1)
            result->total_wait += turnaround - stats->cpu_ticks;
ffffffffc0205e10:	4e44a683          	lw	a3,1252(s1)
            result->total_response += stats->first_tick - workload->tasks[i].arrival_tick;
ffffffffc0205e14:	9e0d                	subw	a2,a2,a1
ffffffffc0205e16:	9f31                	addw	a4,a4,a2
ffffffffc0205e18:	4ee4a023          	sw	a4,1248(s1)
            result->total_wait += turnaround - stats->cpu_ticks;
ffffffffc0205e1c:	4410                	lw	a2,8(s0)
            result->total_turnaround += turnaround;
ffffffffc0205e1e:	4e84a703          	lw	a4,1256(s1)
            int turnaround = stats->completion_tick - workload->tasks[i].arrival_tick;
ffffffffc0205e22:	9f8d                	subw	a5,a5,a1
            result->total_wait += turnaround - stats->cpu_ticks;
ffffffffc0205e24:	40c7863b          	subw	a2,a5,a2
ffffffffc0205e28:	9eb1                	addw	a3,a3,a2
            result->total_turnaround += turnaround;
ffffffffc0205e2a:	9fb9                	addw	a5,a5,a4
            result->total_wait += turnaround - stats->cpu_ticks;
ffffffffc0205e2c:	4ed4a223          	sw	a3,1252(s1)
            result->total_turnaround += turnaround;
ffffffffc0205e30:	4ef4a423          	sw	a5,1256(s1)
    for (int i = 0; i < WORKLOAD_TASKS; i++) {
ffffffffc0205e34:	67e2                	ld	a5,24(sp)
ffffffffc0205e36:	0c41                	addi	s8,s8,16
ffffffffc0205e38:	07b1                	addi	a5,a5,12
ffffffffc0205e3a:	ec3e                	sd	a5,24(sp)
ffffffffc0205e3c:	fcf511e3          	bne	a0,a5,ffffffffc0205dfe <run_scheduler_workload+0x20e>
        }
    }
}
ffffffffc0205e40:	49813083          	ld	ra,1176(sp)
ffffffffc0205e44:	49013403          	ld	s0,1168(sp)
ffffffffc0205e48:	48813483          	ld	s1,1160(sp)
ffffffffc0205e4c:	48013903          	ld	s2,1152(sp)
ffffffffc0205e50:	47813983          	ld	s3,1144(sp)
ffffffffc0205e54:	47013a03          	ld	s4,1136(sp)
ffffffffc0205e58:	46813a83          	ld	s5,1128(sp)
ffffffffc0205e5c:	46013b03          	ld	s6,1120(sp)
ffffffffc0205e60:	45813b83          	ld	s7,1112(sp)
ffffffffc0205e64:	45013c03          	ld	s8,1104(sp)
ffffffffc0205e68:	44813c83          	ld	s9,1096(sp)
ffffffffc0205e6c:	44013d03          	ld	s10,1088(sp)
ffffffffc0205e70:	43813d83          	ld	s11,1080(sp)
ffffffffc0205e74:	4a010113          	addi	sp,sp,1184
ffffffffc0205e78:	8082                	ret
                    result->tasks[task].first_tick = tick;
ffffffffc0205e7a:	c200                	sw	s0,0(a2)
                if (previous != NULL && previous != running) {
ffffffffc0205e7c:	f00b1ce3          	bnez	s6,ffffffffc0205d94 <run_scheduler_workload+0x1a4>
ffffffffc0205e80:	8b6a                	mv	s6,s10
ffffffffc0205e82:	b715                	j	ffffffffc0205da6 <run_scheduler_workload+0x1b6>
        int task = running - procs;
ffffffffc0205e84:	00004797          	auipc	a5,0x4
ffffffffc0205e88:	3f478793          	addi	a5,a5,1012 # ffffffffc020a278 <error_string+0xd0>
ffffffffc0205e8c:	639c                	ld	a5,0(a5)
ffffffffc0205e8e:	417d0733          	sub	a4,s10,s7
ffffffffc0205e92:	8711                	srai	a4,a4,0x4
ffffffffc0205e94:	02f70dbb          	mulw	s11,a4,a5
ffffffffc0205e98:	8b6a                	mv	s6,s10
ffffffffc0205e9a:	001d9793          	slli	a5,s11,0x1
ffffffffc0205e9e:	b721                	j	ffffffffc0205da6 <run_scheduler_workload+0x1b6>
    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
ffffffffc0205ea0:	6742                	ld	a4,16(sp)
ffffffffc0205ea2:	000a879b          	sext.w	a5,s5
ffffffffc0205ea6:	4b01                	li	s6,0
ffffffffc0205ea8:	f2e7cee3          	blt	a5,a4,ffffffffc0205de4 <run_scheduler_workload+0x1f4>
    if (workload->window_ticks == 0) {
ffffffffc0205eac:	67a2                	ld	a5,8(sp)
ffffffffc0205eae:	5fdc                	lw	a5,60(a5)
ffffffffc0205eb0:	f7a9                	bnez	a5,ffffffffc0205dfa <run_scheduler_workload+0x20a>
        assert(completed == WORKLOAD_TASKS && rq.proc_num == 0);
ffffffffc0205eb2:	6702                	ld	a4,0(sp)
ffffffffc0205eb4:	478d                	li	a5,3
ffffffffc0205eb6:	f4f700e3          	beq	a4,a5,ffffffffc0205df6 <run_scheduler_workload+0x206>
ffffffffc0205eba:	a809                	j	ffffffffc0205ecc <run_scheduler_workload+0x2dc>
    int end_tick = workload->window_ticks > 0 ? workload->window_ticks : last_arrival + total_burst;
ffffffffc0205ebc:	01a787bb          	addw	a5,a5,s10
    for (int tick = 0; tick < end_tick && completed < WORKLOAD_TASKS; tick++) {
ffffffffc0205ec0:	00f05463          	blez	a5,ffffffffc0205ec8 <run_scheduler_workload+0x2d8>
ffffffffc0205ec4:	e83e                	sd	a5,16(sp)
ffffffffc0205ec6:	bd29                	j	ffffffffc0205ce0 <run_scheduler_workload+0xf0>
    if (workload->window_ticks == 0) {
ffffffffc0205ec8:	67c2                	ld	a5,16(sp)
ffffffffc0205eca:	fb85                	bnez	a5,ffffffffc0205dfa <run_scheduler_workload+0x20a>
        assert(completed == WORKLOAD_TASKS && rq.proc_num == 0);
ffffffffc0205ecc:	00003697          	auipc	a3,0x3
ffffffffc0205ed0:	05c68693          	addi	a3,a3,92 # ffffffffc0208f28 <init_name.0+0x2b0>
ffffffffc0205ed4:	00002617          	auipc	a2,0x2
ffffffffc0205ed8:	c0c60613          	addi	a2,a2,-1012 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205edc:	0e600593          	li	a1,230
ffffffffc0205ee0:	00003517          	auipc	a0,0x3
ffffffffc0205ee4:	fc850513          	addi	a0,a0,-56 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0205ee8:	d6efa0ef          	jal	ra,ffffffffc0200456 <__panic>
                assert(result->dispatch_count < WINDOW_TICKS);
ffffffffc0205eec:	00003697          	auipc	a3,0x3
ffffffffc0205ef0:	01468693          	addi	a3,a3,20 # ffffffffc0208f00 <init_name.0+0x288>
ffffffffc0205ef4:	00002617          	auipc	a2,0x2
ffffffffc0205ef8:	bec60613          	addi	a2,a2,-1044 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0205efc:	0cb00593          	li	a1,203
ffffffffc0205f00:	00003517          	auipc	a0,0x3
ffffffffc0205f04:	fa850513          	addi	a0,a0,-88 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0205f08:	d4efa0ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0205f0c <test_lab6_challenge_schedulers>:
    print_ratio(result->total_turnaround, WORKLOAD_TASKS);
    cprintf(" switches=%d\n", result->switches);
}

void test_lab6_challenge_schedulers(void)
{
ffffffffc0205f0c:	9a010113          	addi	sp,sp,-1632
ffffffffc0205f10:	63513423          	sd	s5,1576(sp)
    proc->state = PROC_RUNNABLE;
ffffffffc0205f14:	4a85                	li	s5,1
ffffffffc0205f16:	00003797          	auipc	a5,0x3
ffffffffc0205f1a:	79278793          	addi	a5,a5,1938 # ffffffffc02096a8 <schedulers>
{
ffffffffc0205f1e:	61913423          	sd	s9,1544(sp)
    proc->state = PROC_RUNNABLE;
ffffffffc0205f22:	020a9c93          	slli	s9,s5,0x20
{
ffffffffc0205f26:	64813823          	sd	s0,1616(sp)
ffffffffc0205f2a:	64913423          	sd	s1,1608(sp)
ffffffffc0205f2e:	63313c23          	sd	s3,1592(sp)
ffffffffc0205f32:	63413823          	sd	s4,1584(sp)
ffffffffc0205f36:	63613023          	sd	s6,1568(sp)
ffffffffc0205f3a:	61713c23          	sd	s7,1560(sp)
ffffffffc0205f3e:	61813823          	sd	s8,1552(sp)
ffffffffc0205f42:	61a13023          	sd	s10,1536(sp)
ffffffffc0205f46:	64113c23          	sd	ra,1624(sp)
ffffffffc0205f4a:	65213023          	sd	s2,1600(sp)
ffffffffc0205f4e:	5fb13c23          	sd	s11,1528(sp)
ffffffffc0205f52:	ec3e                	sd	a5,24(sp)
ffffffffc0205f54:	8bbe                	mv	s7,a5
ffffffffc0205f56:	000bf997          	auipc	s3,0xbf
ffffffffc0205f5a:	8d298993          	addi	s3,s3,-1838 # ffffffffc02c4828 <default_sched_class>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0205f5e:	4b01                	li	s6,0
ffffffffc0205f60:	1880                	addi	s0,sp,112
ffffffffc0205f62:	1904                	addi	s1,sp,176
ffffffffc0205f64:	1c010a13          	addi	s4,sp,448
    rq->max_time_slice = time_slice;
ffffffffc0205f68:	4c15                	li	s8,5
    proc->state = PROC_RUNNABLE;
ffffffffc0205f6a:	0c89                	addi	s9,s9,2
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0205f6c:	4d11                	li	s10,4
    memset(rq, 0, sizeof(*rq));
ffffffffc0205f6e:	02000613          	li	a2,32
ffffffffc0205f72:	4581                	li	a1,0
ffffffffc0205f74:	8522                	mv	a0,s0
ffffffffc0205f76:	128010ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc0205f7a:	0089b783          	ld	a5,8(s3)
ffffffffc0205f7e:	8522                	mv	a0,s0
ffffffffc0205f80:	9782                	jalr	a5
    memset(proc, 0, sizeof(*proc));
ffffffffc0205f82:	15000613          	li	a2,336
ffffffffc0205f86:	4581                	li	a1,0
ffffffffc0205f88:	8526                	mv	a0,s1
    rq->max_time_slice = time_slice;
ffffffffc0205f8a:	c362                	sw	s8,132(sp)
    memset(proc, 0, sizeof(*proc));
ffffffffc0205f8c:	112010ef          	jal	ra,ffffffffc020709e <memset>
        assert(rq.proc_num == 0 && scheduler->pick_next(&rq) == NULL);
ffffffffc0205f90:	478a                	lw	a5,128(sp)
    proc->state = PROC_RUNNABLE;
ffffffffc0205f92:	f966                	sd	s9,176(sp)
ffffffffc0205f94:	e7d2                	sd	s4,456(sp)
ffffffffc0205f96:	e3d2                	sd	s4,448(sp)
ffffffffc0205f98:	ef82                	sd	zero,472(sp)
ffffffffc0205f9a:	f782                	sd	zero,488(sp)
ffffffffc0205f9c:	f382                	sd	zero,480(sp)
        assert(rq.proc_num == 0 && scheduler->pick_next(&rq) == NULL);
ffffffffc0205f9e:	040794e3          	bnez	a5,ffffffffc02067e6 <test_lab6_challenge_schedulers+0x8da>
ffffffffc0205fa2:	0209b783          	ld	a5,32(s3)
ffffffffc0205fa6:	8522                	mv	a0,s0
ffffffffc0205fa8:	9782                	jalr	a5
ffffffffc0205faa:	02051ee3          	bnez	a0,ffffffffc02067e6 <test_lab6_challenge_schedulers+0x8da>
        assert(rq.proc_num == 0);
ffffffffc0205fae:	478a                	lw	a5,128(sp)
ffffffffc0205fb0:	0c079be3          	bnez	a5,ffffffffc0206886 <test_lab6_challenge_schedulers+0x97a>
ffffffffc0205fb4:	4909                	li	s2,2
            scheduler->enqueue(&rq, &procs[0]);
ffffffffc0205fb6:	0109b783          	ld	a5,16(s3)
ffffffffc0205fba:	85a6                	mv	a1,s1
ffffffffc0205fbc:	8522                	mv	a0,s0
ffffffffc0205fbe:	9782                	jalr	a5
            assert(procs[0].rq == &rq && rq.proc_num == 1);
ffffffffc0205fc0:	77fa                	ld	a5,440(sp)
ffffffffc0205fc2:	7e879263          	bne	a5,s0,ffffffffc02067a6 <test_lab6_challenge_schedulers+0x89a>
ffffffffc0205fc6:	478a                	lw	a5,128(sp)
ffffffffc0205fc8:	7d579f63          	bne	a5,s5,ffffffffc02067a6 <test_lab6_challenge_schedulers+0x89a>
            expect_dispatch(scheduler, &rq, &procs[0]);
ffffffffc0205fcc:	854e                	mv	a0,s3
ffffffffc0205fce:	8626                	mv	a2,s1
ffffffffc0205fd0:	85a2                	mv	a1,s0
ffffffffc0205fd2:	b81ff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
            assert(scheduler->pick_next(&rq) == NULL);
ffffffffc0205fd6:	0209b783          	ld	a5,32(s3)
ffffffffc0205fda:	8522                	mv	a0,s0
ffffffffc0205fdc:	9782                	jalr	a5
ffffffffc0205fde:	020514e3          	bnez	a0,ffffffffc0206806 <test_lab6_challenge_schedulers+0x8fa>
        for (int dispatch = 0; dispatch < 2; dispatch++) {
ffffffffc0205fe2:	07591963          	bne	s2,s5,ffffffffc0206054 <test_lab6_challenge_schedulers+0x148>
    memset(rq, 0, sizeof(*rq));
ffffffffc0205fe6:	02000613          	li	a2,32
ffffffffc0205fea:	4581                	li	a1,0
ffffffffc0205fec:	8522                	mv	a0,s0
ffffffffc0205fee:	0b0010ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc0205ff2:	0089b783          	ld	a5,8(s3)
ffffffffc0205ff6:	8522                	mv	a0,s0
ffffffffc0205ff8:	9782                	jalr	a5
    memset(proc, 0, sizeof(*proc));
ffffffffc0205ffa:	15000613          	li	a2,336
ffffffffc0205ffe:	4581                	li	a1,0
ffffffffc0206000:	8526                	mv	a0,s1
    rq->max_time_slice = time_slice;
ffffffffc0206002:	c362                	sw	s8,132(sp)
    memset(proc, 0, sizeof(*proc));
ffffffffc0206004:	09a010ef          	jal	ra,ffffffffc020709e <memset>
    proc->state = PROC_RUNNABLE;
ffffffffc0206008:	02091793          	slli	a5,s2,0x20
ffffffffc020600c:	0789                	addi	a5,a5,2
ffffffffc020600e:	f93e                	sd	a5,176(sp)
        scheduler->proc_tick(&rq, &procs[0]);
ffffffffc0206010:	0289b783          	ld	a5,40(s3)
ffffffffc0206014:	85a6                	mv	a1,s1
        procs[0].time_slice = 1;
ffffffffc0206016:	1d212823          	sw	s2,464(sp)
ffffffffc020601a:	e7d2                	sd	s4,456(sp)
ffffffffc020601c:	e3d2                	sd	s4,448(sp)
ffffffffc020601e:	ef82                	sd	zero,472(sp)
ffffffffc0206020:	f782                	sd	zero,488(sp)
ffffffffc0206022:	f382                	sd	zero,480(sp)
        procs[0].need_resched = 0;
ffffffffc0206024:	e582                	sd	zero,200(sp)
        scheduler->proc_tick(&rq, &procs[0]);
ffffffffc0206026:	8522                	mv	a0,s0
ffffffffc0206028:	9782                	jalr	a5
        bool preemptive = i == RR || i == STRIDE;
ffffffffc020602a:	01693933          	sltu	s2,s2,s6
        assert(procs[0].time_slice == (preemptive ? 0 : 1));
ffffffffc020602e:	1d012703          	lw	a4,464(sp)
        bool preemptive = i == RR || i == STRIDE;
ffffffffc0206032:	00194793          	xori	a5,s2,1
ffffffffc0206036:	1782                	slli	a5,a5,0x20
        assert(procs[0].time_slice == (preemptive ? 0 : 1));
ffffffffc0206038:	2901                	sext.w	s2,s2
        bool preemptive = i == RR || i == STRIDE;
ffffffffc020603a:	9381                	srli	a5,a5,0x20
        assert(procs[0].time_slice == (preemptive ? 0 : 1));
ffffffffc020603c:	032715e3          	bne	a4,s2,ffffffffc0206866 <test_lab6_challenge_schedulers+0x95a>
        assert(procs[0].need_resched == preemptive);
ffffffffc0206040:	672e                	ld	a4,200(sp)
ffffffffc0206042:	00e792e3          	bne	a5,a4,ffffffffc0206846 <test_lab6_challenge_schedulers+0x93a>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0206046:	2b05                	addiw	s6,s6,1
ffffffffc0206048:	0ba1                	addi	s7,s7,8
ffffffffc020604a:	01ab0763          	beq	s6,s10,ffffffffc0206058 <test_lab6_challenge_schedulers+0x14c>
        const struct sched_class *scheduler = schedulers[i];
ffffffffc020604e:	000bb983          	ld	s3,0(s7)
ffffffffc0206052:	bf31                	j	ffffffffc0205f6e <test_lab6_challenge_schedulers+0x62>
ffffffffc0206054:	4905                	li	s2,1
ffffffffc0206056:	b785                	j	ffffffffc0205fb6 <test_lab6_challenge_schedulers+0xaa>
    const struct sched_class *const queue_schedulers[] = {schedulers[RR], schedulers[FIFO]};
ffffffffc0206058:	000bf797          	auipc	a5,0xbf
ffffffffc020605c:	80078793          	addi	a5,a5,-2048 # ffffffffc02c4858 <fifo_sched_class>
ffffffffc0206060:	f43e                	sd	a5,40(sp)
    for (int i = 0; i < 2; i++) {
ffffffffc0206062:	02010a93          	addi	s5,sp,32
    const struct sched_class *const queue_schedulers[] = {schedulers[RR], schedulers[FIFO]};
ffffffffc0206066:	000be917          	auipc	s2,0xbe
ffffffffc020606a:	7c290913          	addi	s2,s2,1986 # ffffffffc02c4828 <default_sched_class>
    rq->max_time_slice = time_slice;
ffffffffc020606e:	4c15                	li	s8,5
    proc->state = PROC_RUNNABLE;
ffffffffc0206070:	4989                	li	s3,2
        for (int task = 0; task < 3; task++) {
ffffffffc0206072:	4b8d                	li	s7,3
ffffffffc0206074:	4a010b13          	addi	s6,sp,1184
    memset(rq, 0, sizeof(*rq));
ffffffffc0206078:	02000613          	li	a2,32
ffffffffc020607c:	4581                	li	a1,0
ffffffffc020607e:	8522                	mv	a0,s0
ffffffffc0206080:	01e010ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc0206084:	00893783          	ld	a5,8(s2)
ffffffffc0206088:	8522                	mv	a0,s0
ffffffffc020608a:	8d26                	mv	s10,s1
ffffffffc020608c:	9782                	jalr	a5
    rq->max_time_slice = time_slice;
ffffffffc020608e:	8ca6                	mv	s9,s1
ffffffffc0206090:	c362                	sw	s8,132(sp)
        for (int task = 0; task < 3; task++) {
ffffffffc0206092:	4d81                	li	s11,0
    memset(proc, 0, sizeof(*proc));
ffffffffc0206094:	8566                	mv	a0,s9
ffffffffc0206096:	15000613          	li	a2,336
ffffffffc020609a:	4581                	li	a1,0
ffffffffc020609c:	002010ef          	jal	ra,ffffffffc020709e <memset>
ffffffffc02060a0:	110c8793          	addi	a5,s9,272
            init_test_proc(&procs[task], task + 1);
ffffffffc02060a4:	2d85                	addiw	s11,s11,1
    proc->pid = pid;
ffffffffc02060a6:	01bca223          	sw	s11,4(s9)
    proc->state = PROC_RUNNABLE;
ffffffffc02060aa:	013ca023          	sw	s3,0(s9)
ffffffffc02060ae:	10fcbc23          	sd	a5,280(s9)
ffffffffc02060b2:	10fcb823          	sd	a5,272(s9)
ffffffffc02060b6:	120cb423          	sd	zero,296(s9)
ffffffffc02060ba:	120cbc23          	sd	zero,312(s9)
ffffffffc02060be:	120cb823          	sd	zero,304(s9)
        for (int task = 0; task < 3; task++) {
ffffffffc02060c2:	150c8c93          	addi	s9,s9,336
ffffffffc02060c6:	fd7d97e3          	bne	s11,s7,ffffffffc0206094 <test_lab6_challenge_schedulers+0x188>
        procs[1].time_slice = 2;
ffffffffc02060ca:	33312023          	sw	s3,800(sp)
ffffffffc02060ce:	8ca6                	mv	s9,s1
            scheduler->enqueue(&rq, &procs[task]);
ffffffffc02060d0:	01093783          	ld	a5,16(s2)
ffffffffc02060d4:	85e6                	mv	a1,s9
ffffffffc02060d6:	8522                	mv	a0,s0
        for (int task = 0; task < 3; task++) {
ffffffffc02060d8:	150c8c93          	addi	s9,s9,336
            scheduler->enqueue(&rq, &procs[task]);
ffffffffc02060dc:	9782                	jalr	a5
        for (int task = 0; task < 3; task++) {
ffffffffc02060de:	ff6c99e3          	bne	s9,s6,ffffffffc02060d0 <test_lab6_challenge_schedulers+0x1c4>
        expect_dispatch(scheduler, &rq, &procs[0]);
ffffffffc02060e2:	85a2                	mv	a1,s0
ffffffffc02060e4:	854a                	mv	a0,s2
ffffffffc02060e6:	8626                	mv	a2,s1
ffffffffc02060e8:	a6bff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
        scheduler->enqueue(&rq, &procs[0]);
ffffffffc02060ec:	01093783          	ld	a5,16(s2)
        procs[0].time_slice = 0;
ffffffffc02060f0:	1c012823          	sw	zero,464(sp)
        scheduler->enqueue(&rq, &procs[0]);
ffffffffc02060f4:	85a6                	mv	a1,s1
ffffffffc02060f6:	8522                	mv	a0,s0
ffffffffc02060f8:	9782                	jalr	a5
        if (scheduler == schedulers[RR]) {
ffffffffc02060fa:	000be797          	auipc	a5,0xbe
ffffffffc02060fe:	72e78793          	addi	a5,a5,1838 # ffffffffc02c4828 <default_sched_class>
ffffffffc0206102:	66f90a63          	beq	s2,a5,ffffffffc0206776 <test_lab6_challenge_schedulers+0x86a>
        expect_dispatch(scheduler, &rq, &procs[1]);
ffffffffc0206106:	0410                	addi	a2,sp,512
ffffffffc0206108:	85a2                	mv	a1,s0
ffffffffc020610a:	854a                	mv	a0,s2
ffffffffc020610c:	a47ff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
        expect_dispatch(scheduler, &rq, &procs[2]);
ffffffffc0206110:	0e90                	addi	a2,sp,848
ffffffffc0206112:	85a2                	mv	a1,s0
ffffffffc0206114:	854a                	mv	a0,s2
ffffffffc0206116:	a3dff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
        expect_dispatch(scheduler, &rq, &procs[0]);
ffffffffc020611a:	8626                	mv	a2,s1
ffffffffc020611c:	85a2                	mv	a1,s0
ffffffffc020611e:	854a                	mv	a0,s2
ffffffffc0206120:	a33ff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    for (int i = 0; i < 2; i++) {
ffffffffc0206124:	0aa1                	addi	s5,s5,8
ffffffffc0206126:	181c                	addi	a5,sp,48
ffffffffc0206128:	01578563          	beq	a5,s5,ffffffffc0206132 <test_lab6_challenge_schedulers+0x226>
        const struct sched_class *scheduler = queue_schedulers[i];
ffffffffc020612c:	000ab903          	ld	s2,0(s5)
ffffffffc0206130:	b7a1                	j	ffffffffc0206078 <test_lab6_challenge_schedulers+0x16c>
    const uint32_t estimates[] = {8, 3, 3, 0};
ffffffffc0206132:	470d                	li	a4,3
ffffffffc0206134:	02071793          	slli	a5,a4,0x20
ffffffffc0206138:	07a1                	addi	a5,a5,8
    memset(rq, 0, sizeof(*rq));
ffffffffc020613a:	02000613          	li	a2,32
ffffffffc020613e:	4581                	li	a1,0
ffffffffc0206140:	8522                	mv	a0,s0
    const uint32_t estimates[] = {8, 3, 3, 0};
ffffffffc0206142:	f83e                	sd	a5,48(sp)
ffffffffc0206144:	fc3a                	sd	a4,56(sp)
    memset(rq, 0, sizeof(*rq));
ffffffffc0206146:	759000ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc020614a:	000be797          	auipc	a5,0xbe
ffffffffc020614e:	73e78793          	addi	a5,a5,1854 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc0206152:	679c                	ld	a5,8(a5)
ffffffffc0206154:	8522                	mv	a0,s0
ffffffffc0206156:	03010993          	addi	s3,sp,48
ffffffffc020615a:	9782                	jalr	a5
    rq->max_time_slice = time_slice;
ffffffffc020615c:	4795                	li	a5,5
ffffffffc020615e:	c33e                	sw	a5,132(sp)
    for (int task = 0; task < 4; task++) {
ffffffffc0206160:	4901                	li	s2,0
    proc->state = PROC_RUNNABLE;
ffffffffc0206162:	4a89                	li	s5,2
    for (int task = 0; task < 4; task++) {
ffffffffc0206164:	4b11                	li	s6,4
    memset(proc, 0, sizeof(*proc));
ffffffffc0206166:	15000613          	li	a2,336
ffffffffc020616a:	4581                	li	a1,0
ffffffffc020616c:	856a                	mv	a0,s10
ffffffffc020616e:	731000ef          	jal	ra,ffffffffc020709e <memset>
        procs[task].sjf_burst_ticks = estimates[task];
ffffffffc0206172:	0009a683          	lw	a3,0(s3)
        sjf->enqueue(&rq, &procs[task]);
ffffffffc0206176:	000be797          	auipc	a5,0xbe
ffffffffc020617a:	71278793          	addi	a5,a5,1810 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc020617e:	6b98                	ld	a4,16(a5)
        init_test_proc(&procs[task], task + 1);
ffffffffc0206180:	2905                	addiw	s2,s2,1
ffffffffc0206182:	110d0793          	addi	a5,s10,272
    proc->pid = pid;
ffffffffc0206186:	012d2223          	sw	s2,4(s10)
    proc->state = PROC_RUNNABLE;
ffffffffc020618a:	015d2023          	sw	s5,0(s10)
ffffffffc020618e:	10fd3c23          	sd	a5,280(s10)
ffffffffc0206192:	10fd3823          	sd	a5,272(s10)
ffffffffc0206196:	120d3423          	sd	zero,296(s10)
ffffffffc020619a:	120d3c23          	sd	zero,312(s10)
ffffffffc020619e:	120d3823          	sd	zero,304(s10)
        procs[task].sjf_burst_ticks = estimates[task];
ffffffffc02061a2:	14dd2423          	sw	a3,328(s10)
        sjf->enqueue(&rq, &procs[task]);
ffffffffc02061a6:	85ea                	mv	a1,s10
ffffffffc02061a8:	8522                	mv	a0,s0
ffffffffc02061aa:	9702                	jalr	a4
    for (int task = 0; task < 4; task++) {
ffffffffc02061ac:	150d0d13          	addi	s10,s10,336
ffffffffc02061b0:	0991                	addi	s3,s3,4
ffffffffc02061b2:	fb691ae3          	bne	s2,s6,ffffffffc0206166 <test_lab6_challenge_schedulers+0x25a>
    expect_dispatch(sjf, &rq, &procs[1]);
ffffffffc02061b6:	000be517          	auipc	a0,0xbe
ffffffffc02061ba:	6d250513          	addi	a0,a0,1746 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc02061be:	0410                	addi	a2,sp,512
ffffffffc02061c0:	85a2                	mv	a1,s0
ffffffffc02061c2:	991ff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    expect_dispatch(sjf, &rq, &procs[2]);
ffffffffc02061c6:	0e90                	addi	a2,sp,848
ffffffffc02061c8:	85a2                	mv	a1,s0
ffffffffc02061ca:	000be517          	auipc	a0,0xbe
ffffffffc02061ce:	6be50513          	addi	a0,a0,1726 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc02061d2:	981ff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    expect_dispatch(sjf, &rq, &procs[3]);
ffffffffc02061d6:	000be517          	auipc	a0,0xbe
ffffffffc02061da:	6b250513          	addi	a0,a0,1714 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc02061de:	4a010613          	addi	a2,sp,1184
ffffffffc02061e2:	85a2                	mv	a1,s0
ffffffffc02061e4:	96fff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    expect_dispatch(sjf, &rq, &procs[0]);
ffffffffc02061e8:	8626                	mv	a2,s1
ffffffffc02061ea:	85a2                	mv	a1,s0
ffffffffc02061ec:	000be517          	auipc	a0,0xbe
ffffffffc02061f0:	69c50513          	addi	a0,a0,1692 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc02061f4:	95fff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    memset(rq, 0, sizeof(*rq));
ffffffffc02061f8:	02000613          	li	a2,32
ffffffffc02061fc:	4581                	li	a1,0
ffffffffc02061fe:	8522                	mv	a0,s0
ffffffffc0206200:	69f000ef          	jal	ra,ffffffffc020709e <memset>
    scheduler->init(rq);
ffffffffc0206204:	000be917          	auipc	s2,0xbe
ffffffffc0206208:	6b490913          	addi	s2,s2,1716 # ffffffffc02c48b8 <stride_sched_class>
ffffffffc020620c:	00893783          	ld	a5,8(s2)
ffffffffc0206210:	8522                	mv	a0,s0
    proc->state = PROC_RUNNABLE;
ffffffffc0206212:	4b05                	li	s6,1
    scheduler->init(rq);
ffffffffc0206214:	9782                	jalr	a5
    rq->max_time_slice = time_slice;
ffffffffc0206216:	4795                	li	a5,5
    memset(proc, 0, sizeof(*proc));
ffffffffc0206218:	15000613          	li	a2,336
ffffffffc020621c:	4581                	li	a1,0
ffffffffc020621e:	8526                	mv	a0,s1
    proc->state = PROC_RUNNABLE;
ffffffffc0206220:	020b1993          	slli	s3,s6,0x20
    rq->max_time_slice = time_slice;
ffffffffc0206224:	c33e                	sw	a5,132(sp)
    memset(proc, 0, sizeof(*proc));
ffffffffc0206226:	679000ef          	jal	ra,ffffffffc020709e <memset>
    proc->state = PROC_RUNNABLE;
ffffffffc020622a:	00298793          	addi	a5,s3,2
    memset(proc, 0, sizeof(*proc));
ffffffffc020622e:	15000613          	li	a2,336
ffffffffc0206232:	4581                	li	a1,0
ffffffffc0206234:	0408                	addi	a0,sp,512
    proc->state = PROC_RUNNABLE;
ffffffffc0206236:	f93e                	sd	a5,176(sp)
ffffffffc0206238:	e7d2                	sd	s4,456(sp)
ffffffffc020623a:	e3d2                	sd	s4,448(sp)
ffffffffc020623c:	ef82                	sd	zero,472(sp)
ffffffffc020623e:	f782                	sd	zero,488(sp)
ffffffffc0206240:	f382                	sd	zero,480(sp)
    memset(proc, 0, sizeof(*proc));
ffffffffc0206242:	65d000ef          	jal	ra,ffffffffc020709e <memset>
    proc->state = PROC_RUNNABLE;
ffffffffc0206246:	020a9793          	slli	a5,s5,0x20
    stride->enqueue(&rq, &procs[0]);
ffffffffc020624a:	01093703          	ld	a4,16(s2)
    proc->state = PROC_RUNNABLE;
ffffffffc020624e:	0789                	addi	a5,a5,2
ffffffffc0206250:	20f13023          	sd	a5,512(sp)
    procs[1].lab6_stride = 100;
ffffffffc0206254:	06498993          	addi	s3,s3,100
ffffffffc0206258:	0e1c                	addi	a5,sp,784
    stride->enqueue(&rq, &procs[0]);
ffffffffc020625a:	85a6                	mv	a1,s1
ffffffffc020625c:	8522                	mv	a0,s0
ffffffffc020625e:	30f13c23          	sd	a5,792(sp)
ffffffffc0206262:	30f13823          	sd	a5,784(sp)
    procs[0].lab6_priority = 2;
ffffffffc0206266:	1f512a23          	sw	s5,500(sp)
ffffffffc020626a:	32013423          	sd	zero,808(sp)
ffffffffc020626e:	32013823          	sd	zero,816(sp)
ffffffffc0206272:	32013c23          	sd	zero,824(sp)
    procs[1].lab6_stride = 100;
ffffffffc0206276:	35313023          	sd	s3,832(sp)
    stride->enqueue(&rq, &procs[0]);
ffffffffc020627a:	9702                	jalr	a4
    stride->enqueue(&rq, &procs[1]);
ffffffffc020627c:	01093783          	ld	a5,16(s2)
ffffffffc0206280:	8522                	mv	a0,s0
ffffffffc0206282:	040c                	addi	a1,sp,512
ffffffffc0206284:	9782                	jalr	a5
    struct proc_struct *next = stride->pick_next(&rq);
ffffffffc0206286:	02093783          	ld	a5,32(s2)
ffffffffc020628a:	8522                	mv	a0,s0
ffffffffc020628c:	9782                	jalr	a5
    assert(next == &procs[0] && next->rq == &rq && rq.proc_num == 2);
ffffffffc020628e:	58a49c63          	bne	s1,a0,ffffffffc0206826 <test_lab6_challenge_schedulers+0x91a>
ffffffffc0206292:	77fa                	ld	a5,440(sp)
ffffffffc0206294:	58879963          	bne	a5,s0,ffffffffc0206826 <test_lab6_challenge_schedulers+0x91a>
ffffffffc0206298:	478a                	lw	a5,128(sp)
ffffffffc020629a:	59579663          	bne	a5,s5,ffffffffc0206826 <test_lab6_challenge_schedulers+0x91a>
    assert(next->lab6_stride == 0x7fffffffU / 2);
ffffffffc020629e:	1f012703          	lw	a4,496(sp)
ffffffffc02062a2:	400007b7          	lui	a5,0x40000
ffffffffc02062a6:	17fd                	addi	a5,a5,-1
ffffffffc02062a8:	74f71f63          	bne	a4,a5,ffffffffc0206a06 <test_lab6_challenge_schedulers+0xafa>
    stride->dequeue(&rq, next);
ffffffffc02062ac:	01893783          	ld	a5,24(s2)
ffffffffc02062b0:	85a6                	mv	a1,s1
ffffffffc02062b2:	8522                	mv	a0,s0
ffffffffc02062b4:	9782                	jalr	a5
    assert(next->rq == NULL && rq.proc_num == 1);
ffffffffc02062b6:	77fa                	ld	a5,440(sp)
ffffffffc02062b8:	72079763          	bnez	a5,ffffffffc02069e6 <test_lab6_challenge_schedulers+0xada>
ffffffffc02062bc:	478a                	lw	a5,128(sp)
ffffffffc02062be:	73679463          	bne	a5,s6,ffffffffc02069e6 <test_lab6_challenge_schedulers+0xada>
    expect_dispatch(stride, &rq, &procs[1]);
ffffffffc02062c2:	854a                	mv	a0,s2
ffffffffc02062c4:	0410                	addi	a2,sp,512
ffffffffc02062c6:	85a2                	mv	a1,s0
ffffffffc02062c8:	88bff0ef          	jal	ra,ffffffffc0205b52 <expect_dispatch>
    };
    struct workload_result result;

    test_scheduler_callbacks();

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc02062cc:	00003c17          	auipc	s8,0x3
ffffffffc02062d0:	37cc0c13          	addi	s8,s8,892 # ffffffffc0209648 <expected_simultaneous.5>
ffffffffc02062d4:	00003b17          	auipc	s6,0x3
ffffffffc02062d8:	3d4b0b13          	addi	s6,s6,980 # ffffffffc02096a8 <schedulers>
ffffffffc02062dc:	000beb97          	auipc	s7,0xbe
ffffffffc02062e0:	54cb8b93          	addi	s7,s7,1356 # ffffffffc02c4828 <default_sched_class>
ffffffffc02062e4:	0d410a13          	addi	s4,sp,212
        run_scheduler_workload(schedulers[i], &simultaneous, &result);
ffffffffc02062e8:	00003c97          	auipc	s9,0x3
ffffffffc02062ec:	3e0c8c93          	addi	s9,s9,992 # ffffffffc02096c8 <simultaneous.6>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc02062f0:	06400913          	li	s2,100
ffffffffc02062f4:	4a8d                	li	s5,3
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc02062f6:	00003997          	auipc	s3,0x3
ffffffffc02062fa:	f9a98993          	addi	s3,s3,-102 # ffffffffc0209290 <init_name.0+0x618>
    cprintf(" avg_wait=");
ffffffffc02062fe:	00003d17          	auipc	s10,0x3
ffffffffc0206302:	f9ad0d13          	addi	s10,s10,-102 # ffffffffc0209298 <init_name.0+0x620>
    cprintf(" avg_turnaround=");
ffffffffc0206306:	00003d97          	auipc	s11,0x3
ffffffffc020630a:	fa2d8d93          	addi	s11,s11,-94 # ffffffffc02092a8 <init_name.0+0x630>
        run_scheduler_workload(schedulers[i], &simultaneous, &result);
ffffffffc020630e:	85e6                	mv	a1,s9
ffffffffc0206310:	855e                	mv	a0,s7
ffffffffc0206312:	8626                	mv	a2,s1
ffffffffc0206314:	8ddff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
        assert(strcmp(result.dispatch_order, expected_simultaneous[i].order) == 0);
ffffffffc0206318:	000c3583          	ld	a1,0(s8)
ffffffffc020631c:	8552                	mv	a0,s4
ffffffffc020631e:	527000ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc0206322:	6a051263          	bnez	a0,ffffffffc02069c6 <test_lab6_challenge_schedulers+0xaba>
        assert(result.total_response == expected_simultaneous[i].response);
ffffffffc0206326:	59012603          	lw	a2,1424(sp)
ffffffffc020632a:	008c2683          	lw	a3,8(s8)
ffffffffc020632e:	66d61c63          	bne	a2,a3,ffffffffc02069a6 <test_lab6_challenge_schedulers+0xa9a>
        assert(result.total_wait == expected_simultaneous[i].wait);
ffffffffc0206332:	59412603          	lw	a2,1428(sp)
ffffffffc0206336:	00cc2683          	lw	a3,12(s8)
ffffffffc020633a:	64d61663          	bne	a2,a3,ffffffffc0206986 <test_lab6_challenge_schedulers+0xa7a>
        assert(result.total_turnaround == expected_simultaneous[i].turnaround);
ffffffffc020633e:	59812603          	lw	a2,1432(sp)
ffffffffc0206342:	010c2683          	lw	a3,16(s8)
ffffffffc0206346:	62d61063          	bne	a2,a3,ffffffffc0206966 <test_lab6_challenge_schedulers+0xa5a>
        assert(result.switches == expected_simultaneous[i].switches);
ffffffffc020634a:	58c12603          	lw	a2,1420(sp)
ffffffffc020634e:	014c2683          	lw	a3,20(s8)
ffffffffc0206352:	5ed61a63          	bne	a2,a3,ffffffffc0206946 <test_lab6_challenge_schedulers+0xa3a>
    cprintf("[%s] %s avg_response=", workload->name, scheduler->name);
ffffffffc0206356:	000bb603          	ld	a2,0(s7)
ffffffffc020635a:	00003597          	auipc	a1,0x3
ffffffffc020635e:	f0658593          	addi	a1,a1,-250 # ffffffffc0209260 <init_name.0+0x5e8>
ffffffffc0206362:	00003517          	auipc	a0,0x3
ffffffffc0206366:	f1650513          	addi	a0,a0,-234 # ffffffffc0209278 <init_name.0+0x600>
ffffffffc020636a:	e33f90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc020636e:	59012583          	lw	a1,1424(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206372:	854e                	mv	a0,s3
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0206374:	0c61                	addi	s8,s8,24
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206376:	02b905bb          	mulw	a1,s2,a1
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc020637a:	0b21                	addi	s6,s6,8
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc020637c:	2585                	addiw	a1,a1,1
ffffffffc020637e:	0355c5bb          	divw	a1,a1,s5
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206382:	0325e63b          	remw	a2,a1,s2
ffffffffc0206386:	0325c5bb          	divw	a1,a1,s2
ffffffffc020638a:	e13f90ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf(" avg_wait=");
ffffffffc020638e:	856a                	mv	a0,s10
ffffffffc0206390:	e0df90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206394:	59412583          	lw	a1,1428(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206398:	854e                	mv	a0,s3
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc020639a:	02b905bb          	mulw	a1,s2,a1
ffffffffc020639e:	2585                	addiw	a1,a1,1
ffffffffc02063a0:	0355c5bb          	divw	a1,a1,s5
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc02063a4:	0325e63b          	remw	a2,a1,s2
ffffffffc02063a8:	0325c5bb          	divw	a1,a1,s2
ffffffffc02063ac:	df1f90ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf(" avg_turnaround=");
ffffffffc02063b0:	856e                	mv	a0,s11
ffffffffc02063b2:	debf90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc02063b6:	59812583          	lw	a1,1432(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc02063ba:	854e                	mv	a0,s3
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc02063bc:	02b905bb          	mulw	a1,s2,a1
ffffffffc02063c0:	2585                	addiw	a1,a1,1
ffffffffc02063c2:	0355c5bb          	divw	a1,a1,s5
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc02063c6:	0325e63b          	remw	a2,a1,s2
ffffffffc02063ca:	0325c5bb          	divw	a1,a1,s2
ffffffffc02063ce:	dcff90ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf(" switches=%d\n", result->switches);
ffffffffc02063d2:	58c12583          	lw	a1,1420(sp)
ffffffffc02063d6:	00003517          	auipc	a0,0x3
ffffffffc02063da:	eea50513          	addi	a0,a0,-278 # ffffffffc02092c0 <init_name.0+0x648>
ffffffffc02063de:	dbff90ef          	jal	ra,ffffffffc020019c <cprintf>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc02063e2:	00003797          	auipc	a5,0x3
ffffffffc02063e6:	2c678793          	addi	a5,a5,710 # ffffffffc02096a8 <schedulers>
ffffffffc02063ea:	00fc0563          	beq	s8,a5,ffffffffc02063f4 <test_lab6_challenge_schedulers+0x4e8>
        run_scheduler_workload(schedulers[i], &simultaneous, &result);
ffffffffc02063ee:	000b3b83          	ld	s7,0(s6)
ffffffffc02063f2:	bf31                	j	ffffffffc020630e <test_lab6_challenge_schedulers+0x402>
ffffffffc02063f4:	00003c17          	auipc	s8,0x3
ffffffffc02063f8:	234c0c13          	addi	s8,s8,564 # ffffffffc0209628 <expected_short_response.3>
ffffffffc02063fc:	00003b97          	auipc	s7,0x3
ffffffffc0206400:	24cb8b93          	addi	s7,s7,588 # ffffffffc0209648 <expected_simultaneous.5>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0206404:	00003917          	auipc	s2,0x3
ffffffffc0206408:	2a490913          	addi	s2,s2,676 # ffffffffc02096a8 <schedulers>
ffffffffc020640c:	000bec97          	auipc	s9,0xbe
ffffffffc0206410:	41cc8c93          	addi	s9,s9,1052 # ffffffffc02c4828 <default_sched_class>
        print_average_result(schedulers[i], &simultaneous, &result);
    }

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        run_scheduler_workload(schedulers[i], &delayed, &result);
ffffffffc0206414:	00003b17          	auipc	s6,0x3
ffffffffc0206418:	17cb0b13          	addi	s6,s6,380 # ffffffffc0209590 <delayed.4>
        int response_b = result.tasks[1].first_tick - delayed.tasks[1].arrival_tick;
        int response_c = result.tasks[2].first_tick - delayed.tasks[2].arrival_tick;
        assert(response_b == expected_short_response[i][0]);
        assert(response_c == expected_short_response[i][1]);
        cprintf("[%s] %s response_B=%d response_C=%d\n",
ffffffffc020641c:	00003a97          	auipc	s5,0x3
ffffffffc0206420:	f14a8a93          	addi	s5,s5,-236 # ffffffffc0209330 <init_name.0+0x6b8>
ffffffffc0206424:	00003997          	auipc	s3,0x3
ffffffffc0206428:	f2498993          	addi	s3,s3,-220 # ffffffffc0209348 <init_name.0+0x6d0>
        run_scheduler_workload(schedulers[i], &delayed, &result);
ffffffffc020642c:	8626                	mv	a2,s1
ffffffffc020642e:	85da                	mv	a1,s6
ffffffffc0206430:	8566                	mv	a0,s9
ffffffffc0206432:	fbeff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
        int response_b = result.tasks[1].first_tick - delayed.tasks[1].arrival_tick;
ffffffffc0206436:	577a                	lw	a4,188(sp)
        int response_c = result.tasks[2].first_tick - delayed.tasks[2].arrival_tick;
ffffffffc0206438:	47ae                	lw	a5,200(sp)
        assert(response_b == expected_short_response[i][0]);
ffffffffc020643a:	000c2683          	lw	a3,0(s8)
        int response_b = result.tasks[1].first_tick - delayed.tasks[1].arrival_tick;
ffffffffc020643e:	3779                	addiw	a4,a4,-2
        int response_c = result.tasks[2].first_tick - delayed.tasks[2].arrival_tick;
ffffffffc0206440:	37f5                	addiw	a5,a5,-3
        assert(response_b == expected_short_response[i][0]);
ffffffffc0206442:	4ee69263          	bne	a3,a4,ffffffffc0206926 <test_lab6_challenge_schedulers+0xa1a>
        assert(response_c == expected_short_response[i][1]);
ffffffffc0206446:	004c2703          	lw	a4,4(s8)
ffffffffc020644a:	4af71e63          	bne	a4,a5,ffffffffc0206906 <test_lab6_challenge_schedulers+0x9fa>
        cprintf("[%s] %s response_B=%d response_C=%d\n",
ffffffffc020644e:	000cb603          	ld	a2,0(s9)
ffffffffc0206452:	85d6                	mv	a1,s5
ffffffffc0206454:	854e                	mv	a0,s3
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0206456:	0c21                	addi	s8,s8,8
        cprintf("[%s] %s response_B=%d response_C=%d\n",
ffffffffc0206458:	d45f90ef          	jal	ra,ffffffffc020019c <cprintf>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc020645c:	0921                	addi	s2,s2,8
ffffffffc020645e:	017c0563          	beq	s8,s7,ffffffffc0206468 <test_lab6_challenge_schedulers+0x55c>
        run_scheduler_workload(schedulers[i], &delayed, &result);
ffffffffc0206462:	00093c83          	ld	s9,0(s2)
ffffffffc0206466:	b7d9                	j	ffffffffc020642c <test_lab6_challenge_schedulers+0x520>
                delayed.name, schedulers[i]->name, response_b, response_c);
    }

    for (int i = 0; i < SCHEDULER_COUNT; i++) {
        run_scheduler_workload(schedulers[i], &weighted, &result);
ffffffffc0206468:	8626                	mv	a2,s1
ffffffffc020646a:	00003597          	auipc	a1,0x3
ffffffffc020646e:	29e58593          	addi	a1,a1,670 # ffffffffc0209708 <weighted.2>
ffffffffc0206472:	000be517          	auipc	a0,0xbe
ffffffffc0206476:	3b650513          	addi	a0,a0,950 # ffffffffc02c4828 <default_sched_class>
ffffffffc020647a:	f76ff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
        int total_ticks = 0;
        int tolerance = i == STRIDE ? 15 : 0;
ffffffffc020647e:	00003797          	auipc	a5,0x3
ffffffffc0206482:	15278793          	addi	a5,a5,338 # ffffffffc02095d0 <expected_cpu_ticks.1>
ffffffffc0206486:	e83e                	sd	a5,16(sp)
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206488:	6789                	lui	a5,0x2
ffffffffc020648a:	7107879b          	addiw	a5,a5,1808
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc020648e:	4b81                	li	s7,0
        int tolerance = i == STRIDE ? 15 : 0;
ffffffffc0206490:	4801                	li	a6,0
        run_scheduler_workload(schedulers[i], &weighted, &result);
ffffffffc0206492:	19000713          	li	a4,400
ffffffffc0206496:	000be997          	auipc	s3,0xbe
ffffffffc020649a:	39298993          	addi	s3,s3,914 # ffffffffc02c4828 <default_sched_class>
            total_ticks += ticks;
        }
        assert(total_ticks == weighted.window_ticks);
        cprintf("[%s] %s", weighted.name, schedulers[i]->name);
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
            cprintf(" cpu_share_%c=", 'A' + task);
ffffffffc020649e:	00003d97          	auipc	s11,0x3
ffffffffc02064a2:	f7ad8d93          	addi	s11,s11,-134 # ffffffffc0209418 <init_name.0+0x7a0>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc02064a6:	c43e                	sw	a5,8(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc02064a8:	00003d17          	auipc	s10,0x3
ffffffffc02064ac:	de8d0d13          	addi	s10,s10,-536 # ffffffffc0209290 <init_name.0+0x618>
            print_ratio(100 * result.tasks[task].cpu_ticks, weighted.window_ticks);
            cprintf("%%");
ffffffffc02064b0:	00003c97          	auipc	s9,0x3
ffffffffc02064b4:	f78c8c93          	addi	s9,s9,-136 # ffffffffc0209428 <init_name.0+0x7b0>
            assert(error >= -tolerance && error <= tolerance);
ffffffffc02064b8:	87a6                	mv	a5,s1
            int ticks = result.tasks[task].cpu_ticks;
ffffffffc02064ba:	4794                	lw	a3,8(a5)
            assert(error >= -tolerance && error <= tolerance);
ffffffffc02064bc:	410008bb          	negw	a7,a6
ffffffffc02064c0:	6642                	ld	a2,16(sp)
            int error = ticks - expected_cpu_ticks[i][task];
ffffffffc02064c2:	40e6873b          	subw	a4,a3,a4
ffffffffc02064c6:	8926                	mv	s2,s1
        int total_ticks = 0;
ffffffffc02064c8:	4581                	li	a1,0
            assert(error >= -tolerance && error <= tolerance);
ffffffffc02064ca:	03174363          	blt	a4,a7,ffffffffc02064f0 <test_lab6_challenge_schedulers+0x5e4>
ffffffffc02064ce:	02e84163          	blt	a6,a4,ffffffffc02064f0 <test_lab6_challenge_schedulers+0x5e4>
            assert(result.tasks[task].completion_tick == -1);
ffffffffc02064d2:	43d8                	lw	a4,4(a5)
ffffffffc02064d4:	557d                	li	a0,-1
ffffffffc02064d6:	2ea71863          	bne	a4,a0,ffffffffc02067c6 <test_lab6_challenge_schedulers+0x8ba>
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc02064da:	07b1                	addi	a5,a5,12
            total_ticks += ticks;
ffffffffc02064dc:	9db5                	addw	a1,a1,a3
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc02064de:	0611                	addi	a2,a2,4
ffffffffc02064e0:	02fa0863          	beq	s4,a5,ffffffffc0206510 <test_lab6_challenge_schedulers+0x604>
            int error = ticks - expected_cpu_ticks[i][task];
ffffffffc02064e4:	4218                	lw	a4,0(a2)
            int ticks = result.tasks[task].cpu_ticks;
ffffffffc02064e6:	4794                	lw	a3,8(a5)
            int error = ticks - expected_cpu_ticks[i][task];
ffffffffc02064e8:	40e6873b          	subw	a4,a3,a4
            assert(error >= -tolerance && error <= tolerance);
ffffffffc02064ec:	ff1751e3          	bge	a4,a7,ffffffffc02064ce <test_lab6_challenge_schedulers+0x5c2>
ffffffffc02064f0:	00003697          	auipc	a3,0x3
ffffffffc02064f4:	e8068693          	addi	a3,a3,-384 # ffffffffc0209370 <init_name.0+0x6f8>
ffffffffc02064f8:	00001617          	auipc	a2,0x1
ffffffffc02064fc:	5e860613          	addi	a2,a2,1512 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206500:	14700593          	li	a1,327
ffffffffc0206504:	00003517          	auipc	a0,0x3
ffffffffc0206508:	9a450513          	addi	a0,a0,-1628 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc020650c:	f4bf90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(total_ticks == weighted.window_ticks);
ffffffffc0206510:	4b000793          	li	a5,1200
ffffffffc0206514:	38f59963          	bne	a1,a5,ffffffffc02068a6 <test_lab6_challenge_schedulers+0x99a>
        cprintf("[%s] %s", weighted.name, schedulers[i]->name);
ffffffffc0206518:	0009b603          	ld	a2,0(s3)
ffffffffc020651c:	00003597          	auipc	a1,0x3
ffffffffc0206520:	edc58593          	addi	a1,a1,-292 # ffffffffc02093f8 <init_name.0+0x780>
ffffffffc0206524:	00003517          	auipc	a0,0x3
ffffffffc0206528:	eec50513          	addi	a0,a0,-276 # ffffffffc0209410 <init_name.0+0x798>
ffffffffc020652c:	c71f90ef          	jal	ra,ffffffffc020019c <cprintf>
ffffffffc0206530:	04100c13          	li	s8,65
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206534:	4b000b13          	li	s6,1200
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206538:	06400993          	li	s3,100
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc020653c:	04400a93          	li	s5,68
            cprintf(" cpu_share_%c=", 'A' + task);
ffffffffc0206540:	85e2                	mv	a1,s8
ffffffffc0206542:	856e                	mv	a0,s11
ffffffffc0206544:	c59f90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206548:	00892583          	lw	a1,8(s2)
ffffffffc020654c:	47a2                	lw	a5,8(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc020654e:	856a                	mv	a0,s10
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc0206550:	2c05                	addiw	s8,s8,1
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206552:	02f585bb          	mulw	a1,a1,a5
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc0206556:	0931                	addi	s2,s2,12
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206558:	2585859b          	addiw	a1,a1,600
ffffffffc020655c:	0365c5bb          	divw	a1,a1,s6
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206560:	0335e63b          	remw	a2,a1,s3
ffffffffc0206564:	0335c5bb          	divw	a1,a1,s3
ffffffffc0206568:	c35f90ef          	jal	ra,ffffffffc020019c <cprintf>
            cprintf("%%");
ffffffffc020656c:	8566                	mv	a0,s9
ffffffffc020656e:	c2ff90ef          	jal	ra,ffffffffc020019c <cprintf>
        for (int task = 0; task < WORKLOAD_TASKS; task++) {
ffffffffc0206572:	fd5c17e3          	bne	s8,s5,ffffffffc0206540 <test_lab6_challenge_schedulers+0x634>
        }
        cprintf("\n");
ffffffffc0206576:	00002517          	auipc	a0,0x2
ffffffffc020657a:	eea50513          	addi	a0,a0,-278 # ffffffffc0208460 <default_pmm_manager+0x5d0>
ffffffffc020657e:	c1ff90ef          	jal	ra,ffffffffc020019c <cprintf>
    for (int i = 0; i < SCHEDULER_COUNT; i++) {
ffffffffc0206582:	2b85                	addiw	s7,s7,1
ffffffffc0206584:	4791                	li	a5,4
ffffffffc0206586:	02fb8a63          	beq	s7,a5,ffffffffc02065ba <test_lab6_challenge_schedulers+0x6ae>
        run_scheduler_workload(schedulers[i], &weighted, &result);
ffffffffc020658a:	67e2                	ld	a5,24(sp)
ffffffffc020658c:	8626                	mv	a2,s1
ffffffffc020658e:	00003597          	auipc	a1,0x3
ffffffffc0206592:	17a58593          	addi	a1,a1,378 # ffffffffc0209708 <weighted.2>
ffffffffc0206596:	0087b983          	ld	s3,8(a5) # 2008 <_binary_obj___user_faultread_out_size-0x7f48>
ffffffffc020659a:	854e                	mv	a0,s3
ffffffffc020659c:	e54ff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
        int tolerance = i == STRIDE ? 15 : 0;
ffffffffc02065a0:	4785                	li	a5,1
ffffffffc02065a2:	483d                	li	a6,15
ffffffffc02065a4:	00fb8363          	beq	s7,a5,ffffffffc02065aa <test_lab6_challenge_schedulers+0x69e>
ffffffffc02065a8:	4801                	li	a6,0
            int error = ticks - expected_cpu_ticks[i][task];
ffffffffc02065aa:	67c2                	ld	a5,16(sp)
ffffffffc02065ac:	66e2                	ld	a3,24(sp)
ffffffffc02065ae:	47d8                	lw	a4,12(a5)
ffffffffc02065b0:	06a1                	addi	a3,a3,8
ffffffffc02065b2:	07b1                	addi	a5,a5,12
ffffffffc02065b4:	ec36                	sd	a3,24(sp)
ffffffffc02065b6:	e83e                	sd	a5,16(sp)
ffffffffc02065b8:	b701                	j	ffffffffc02064b8 <test_lab6_challenge_schedulers+0x5ac>
    }

    struct workload estimate_error = simultaneous;
ffffffffc02065ba:	4785                	li	a5,1
ffffffffc02065bc:	02079b93          	slli	s7,a5,0x20
ffffffffc02065c0:	02279693          	slli	a3,a5,0x22
ffffffffc02065c4:	4705                	li	a4,1
    estimate_error.name = "SJF estimate error";
ffffffffc02065c6:	00003797          	auipc	a5,0x3
ffffffffc02065ca:	e6a78793          	addi	a5,a5,-406 # ffffffffc0209430 <init_name.0+0x7b8>
ffffffffc02065ce:	f83e                	sd	a5,48(sp)
    struct workload estimate_error = simultaneous;
ffffffffc02065d0:	02371793          	slli	a5,a4,0x23
ffffffffc02065d4:	fc3e                	sd	a5,56(sp)
ffffffffc02065d6:	975e                	add	a4,a4,s7
ffffffffc02065d8:	008b8793          	addi	a5,s7,8
    estimate_error.tasks[0].estimated_ticks = 1;
    estimate_error.tasks[1].estimated_ticks = 4;
    estimate_error.tasks[2].estimated_ticks = 8;
    run_scheduler_workload(schedulers[SJF], &estimate_error, &result);
ffffffffc02065dc:	180c                	addi	a1,sp,48
ffffffffc02065de:	000be517          	auipc	a0,0xbe
ffffffffc02065e2:	2aa50513          	addi	a0,a0,682 # ffffffffc02c4888 <sjf_sched_class>
    struct workload estimate_error = simultaneous;
ffffffffc02065e6:	e0ba                	sd	a4,64(sp)
ffffffffc02065e8:	f0be                	sd	a5,96(sp)
ffffffffc02065ea:	004b8713          	addi	a4,s7,4
ffffffffc02065ee:	4795                	li	a5,5
    run_scheduler_workload(schedulers[SJF], &estimate_error, &result);
ffffffffc02065f0:	8626                	mv	a2,s1
    struct workload estimate_error = simultaneous;
ffffffffc02065f2:	e436                	sd	a3,8(sp)
ffffffffc02065f4:	e4de                	sd	s7,72(sp)
ffffffffc02065f6:	e8ba                	sd	a4,80(sp)
ffffffffc02065f8:	ecb6                	sd	a3,88(sp)
ffffffffc02065fa:	f4be                	sd	a5,104(sp)
    run_scheduler_workload(schedulers[SJF], &estimate_error, &result);
ffffffffc02065fc:	df4ff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
    assert(strcmp(result.dispatch_order, "ABC") == 0);
ffffffffc0206600:	00003597          	auipc	a1,0x3
ffffffffc0206604:	e4858593          	addi	a1,a1,-440 # ffffffffc0209448 <init_name.0+0x7d0>
ffffffffc0206608:	8552                	mv	a0,s4
ffffffffc020660a:	23b000ef          	jal	ra,ffffffffc0207044 <strcmp>
ffffffffc020660e:	42051c63          	bnez	a0,ffffffffc0206a46 <test_lab6_challenge_schedulers+0xb3a>
    assert(result.total_wait == 17);
ffffffffc0206612:	59412683          	lw	a3,1428(sp)
ffffffffc0206616:	47c5                	li	a5,17
ffffffffc0206618:	40f69763          	bne	a3,a5,ffffffffc0206a26 <test_lab6_challenge_schedulers+0xb1a>
    cprintf("[%s] %s avg_wait=", estimate_error.name, schedulers[SJF]->name);
ffffffffc020661c:	000be797          	auipc	a5,0xbe
ffffffffc0206620:	26c78793          	addi	a5,a5,620 # ffffffffc02c4888 <sjf_sched_class>
ffffffffc0206624:	6390                	ld	a2,0(a5)
ffffffffc0206626:	75c2                	ld	a1,48(sp)
ffffffffc0206628:	00003517          	auipc	a0,0x3
ffffffffc020662c:	e7050513          	addi	a0,a0,-400 # ffffffffc0209498 <init_name.0+0x820>
ffffffffc0206630:	00003d97          	auipc	s11,0x3
ffffffffc0206634:	fd0d8d93          	addi	s11,s11,-48 # ffffffffc0209600 <expected_rr_slices.0>
ffffffffc0206638:	b65f90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc020663c:	59412583          	lw	a1,1428(sp)
ffffffffc0206640:	468d                	li	a3,3
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206642:	00003517          	auipc	a0,0x3
ffffffffc0206646:	c4e50513          	addi	a0,a0,-946 # ffffffffc0209290 <init_name.0+0x618>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc020664a:	02b985bb          	mulw	a1,s3,a1
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc020664e:	8aaa                	mv	s5,a0
ffffffffc0206650:	00003d17          	auipc	s10,0x3
ffffffffc0206654:	fd4d0d13          	addi	s10,s10,-44 # ffffffffc0209624 <expected_rr_slices.0+0x24>
    } expected_rr_slices[] = {{1, 3, 9}, {5, 11, 3}, {10, 17, 2}};
    struct workload rr_slice = simultaneous;
    rr_slice.name = "RR time slice";
    for (int i = 0; i < sizeof(expected_rr_slices) / sizeof(expected_rr_slices[0]); i++) {
        rr_slice.time_slice = expected_rr_slices[i].slice;
        run_scheduler_workload(schedulers[RR], &rr_slice, &result);
ffffffffc0206658:	000bec97          	auipc	s9,0xbe
ffffffffc020665c:	1d0c8c93          	addi	s9,s9,464 # ffffffffc02c4828 <default_sched_class>
        assert(result.total_response == expected_rr_slices[i].response);
        assert(result.switches == expected_rr_slices[i].switches);
        cprintf("[%s=%d] %s avg_response=", rr_slice.name, rr_slice.time_slice,
ffffffffc0206660:	00003c17          	auipc	s8,0x3
ffffffffc0206664:	ed0c0c13          	addi	s8,s8,-304 # ffffffffc0209530 <init_name.0+0x8b8>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206668:	06400913          	li	s2,100
ffffffffc020666c:	4b0d                	li	s6,3
                schedulers[RR]->name);
        print_ratio(result.total_response, WORKLOAD_TASKS);
        cprintf(" switches=%d\n", result.switches);
ffffffffc020666e:	00003a17          	auipc	s4,0x3
ffffffffc0206672:	c52a0a13          	addi	s4,s4,-942 # ffffffffc02092c0 <init_name.0+0x648>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206676:	2585                	addiw	a1,a1,1
ffffffffc0206678:	02d5c5bb          	divw	a1,a1,a3
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc020667c:	0335e63b          	remw	a2,a1,s3
ffffffffc0206680:	0335c5bb          	divw	a1,a1,s3
ffffffffc0206684:	b19f90ef          	jal	ra,ffffffffc020019c <cprintf>
    cprintf("\n");
ffffffffc0206688:	00002517          	auipc	a0,0x2
ffffffffc020668c:	dd850513          	addi	a0,a0,-552 # ffffffffc0208460 <default_pmm_manager+0x5d0>
ffffffffc0206690:	b0df90ef          	jal	ra,ffffffffc020019c <cprintf>
    struct workload rr_slice = simultaneous;
ffffffffc0206694:	4785                	li	a5,1
ffffffffc0206696:	02379713          	slli	a4,a5,0x23
ffffffffc020669a:	fcba                	sd	a4,120(sp)
ffffffffc020669c:	02079713          	slli	a4,a5,0x20
ffffffffc02066a0:	0721                	addi	a4,a4,8
ffffffffc02066a2:	e13a                	sd	a4,128(sp)
ffffffffc02066a4:	02079713          	slli	a4,a5,0x20
ffffffffc02066a8:	973e                	add	a4,a4,a5
ffffffffc02066aa:	e93a                	sd	a4,144(sp)
ffffffffc02066ac:	6722                	ld	a4,8(sp)
ffffffffc02066ae:	1782                	slli	a5,a5,0x20
ffffffffc02066b0:	0791                	addi	a5,a5,4
ffffffffc02066b2:	ed3a                	sd	a4,152(sp)
    rr_slice.name = "RR time slice";
ffffffffc02066b4:	00003717          	auipc	a4,0x3
ffffffffc02066b8:	dfc70713          	addi	a4,a4,-516 # ffffffffc02094b0 <init_name.0+0x838>
ffffffffc02066bc:	f8ba                	sd	a4,112(sp)
    struct workload rr_slice = simultaneous;
ffffffffc02066be:	e55e                	sd	s7,136(sp)
ffffffffc02066c0:	f13e                	sd	a5,160(sp)
ffffffffc02066c2:	f502                	sd	zero,168(sp)
    rr_slice.name = "RR time slice";
ffffffffc02066c4:	4705                	li	a4,1
        run_scheduler_workload(schedulers[RR], &rr_slice, &result);
ffffffffc02066c6:	8626                	mv	a2,s1
ffffffffc02066c8:	85a2                	mv	a1,s0
ffffffffc02066ca:	8566                	mv	a0,s9
        rr_slice.time_slice = expected_rr_slices[i].slice;
ffffffffc02066cc:	d53a                	sw	a4,168(sp)
        run_scheduler_workload(schedulers[RR], &rr_slice, &result);
ffffffffc02066ce:	d22ff0ef          	jal	ra,ffffffffc0205bf0 <run_scheduler_workload>
        assert(result.total_response == expected_rr_slices[i].response);
ffffffffc02066d2:	59012683          	lw	a3,1424(sp)
ffffffffc02066d6:	004da703          	lw	a4,4(s11)
ffffffffc02066da:	20e69663          	bne	a3,a4,ffffffffc02068e6 <test_lab6_challenge_schedulers+0x9da>
        assert(result.switches == expected_rr_slices[i].switches);
ffffffffc02066de:	58c12683          	lw	a3,1420(sp)
ffffffffc02066e2:	008da703          	lw	a4,8(s11)
ffffffffc02066e6:	1ee69063          	bne	a3,a4,ffffffffc02068c6 <test_lab6_challenge_schedulers+0x9ba>
        cprintf("[%s=%d] %s avg_response=", rr_slice.name, rr_slice.time_slice,
ffffffffc02066ea:	000be797          	auipc	a5,0xbe
ffffffffc02066ee:	13e78793          	addi	a5,a5,318 # ffffffffc02c4828 <default_sched_class>
ffffffffc02066f2:	6394                	ld	a3,0(a5)
ffffffffc02066f4:	562a                	lw	a2,168(sp)
ffffffffc02066f6:	75c6                	ld	a1,112(sp)
ffffffffc02066f8:	8562                	mv	a0,s8
    for (int i = 0; i < sizeof(expected_rr_slices) / sizeof(expected_rr_slices[0]); i++) {
ffffffffc02066fa:	0db1                	addi	s11,s11,12
        cprintf("[%s=%d] %s avg_response=", rr_slice.name, rr_slice.time_slice,
ffffffffc02066fc:	aa1f90ef          	jal	ra,ffffffffc020019c <cprintf>
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206700:	59012583          	lw	a1,1424(sp)
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206704:	8556                	mv	a0,s5
    int hundredths = (100 * numerator + denominator / 2) / denominator;
ffffffffc0206706:	02b905bb          	mulw	a1,s2,a1
ffffffffc020670a:	2585                	addiw	a1,a1,1
ffffffffc020670c:	0365c5bb          	divw	a1,a1,s6
    cprintf("%d.%02d", hundredths / 100, hundredths % 100);
ffffffffc0206710:	0325e63b          	remw	a2,a1,s2
ffffffffc0206714:	0325c5bb          	divw	a1,a1,s2
ffffffffc0206718:	a85f90ef          	jal	ra,ffffffffc020019c <cprintf>
        cprintf(" switches=%d\n", result.switches);
ffffffffc020671c:	58c12583          	lw	a1,1420(sp)
ffffffffc0206720:	8552                	mv	a0,s4
ffffffffc0206722:	a7bf90ef          	jal	ra,ffffffffc020019c <cprintf>
    for (int i = 0; i < sizeof(expected_rr_slices) / sizeof(expected_rr_slices[0]); i++) {
ffffffffc0206726:	01bd0563          	beq	s10,s11,ffffffffc0206730 <test_lab6_challenge_schedulers+0x824>
        rr_slice.time_slice = expected_rr_slices[i].slice;
ffffffffc020672a:	000da703          	lw	a4,0(s11)
ffffffffc020672e:	bf61                	j	ffffffffc02066c6 <test_lab6_challenge_schedulers+0x7ba>
    }

    cprintf("[Test Lab6 Challenge Schedulers] PASS\n");
ffffffffc0206730:	00003517          	auipc	a0,0x3
ffffffffc0206734:	e2050513          	addi	a0,a0,-480 # ffffffffc0209550 <init_name.0+0x8d8>
ffffffffc0206738:	a65f90ef          	jal	ra,ffffffffc020019c <cprintf>
}
ffffffffc020673c:	65813083          	ld	ra,1624(sp)
ffffffffc0206740:	65013403          	ld	s0,1616(sp)
ffffffffc0206744:	64813483          	ld	s1,1608(sp)
ffffffffc0206748:	64013903          	ld	s2,1600(sp)
ffffffffc020674c:	63813983          	ld	s3,1592(sp)
ffffffffc0206750:	63013a03          	ld	s4,1584(sp)
ffffffffc0206754:	62813a83          	ld	s5,1576(sp)
ffffffffc0206758:	62013b03          	ld	s6,1568(sp)
ffffffffc020675c:	61813b83          	ld	s7,1560(sp)
ffffffffc0206760:	61013c03          	ld	s8,1552(sp)
ffffffffc0206764:	60813c83          	ld	s9,1544(sp)
ffffffffc0206768:	60013d03          	ld	s10,1536(sp)
ffffffffc020676c:	5f813d83          	ld	s11,1528(sp)
ffffffffc0206770:	66010113          	addi	sp,sp,1632
ffffffffc0206774:	8082                	ret
            assert(procs[0].time_slice == MAX_TIME_SLICE);
ffffffffc0206776:	1d012783          	lw	a5,464(sp)
ffffffffc020677a:	2f879663          	bne	a5,s8,ffffffffc0206a66 <test_lab6_challenge_schedulers+0xb5a>
            assert(procs[1].time_slice == 2);
ffffffffc020677e:	32012783          	lw	a5,800(sp)
ffffffffc0206782:	993782e3          	beq	a5,s3,ffffffffc0206106 <test_lab6_challenge_schedulers+0x1fa>
ffffffffc0206786:	00003697          	auipc	a3,0x3
ffffffffc020678a:	8f268693          	addi	a3,a3,-1806 # ffffffffc0209078 <init_name.0+0x400>
ffffffffc020678e:	00001617          	auipc	a2,0x1
ffffffffc0206792:	35260613          	addi	a2,a2,850 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206796:	07700593          	li	a1,119
ffffffffc020679a:	00002517          	auipc	a0,0x2
ffffffffc020679e:	70e50513          	addi	a0,a0,1806 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02067a2:	cb5f90ef          	jal	ra,ffffffffc0200456 <__panic>
            assert(procs[0].rq == &rq && rq.proc_num == 1);
ffffffffc02067a6:	00003697          	auipc	a3,0x3
ffffffffc02067aa:	80268693          	addi	a3,a3,-2046 # ffffffffc0208fa8 <init_name.0+0x330>
ffffffffc02067ae:	00001617          	auipc	a2,0x1
ffffffffc02067b2:	33260613          	addi	a2,a2,818 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02067b6:	05900593          	li	a1,89
ffffffffc02067ba:	00002517          	auipc	a0,0x2
ffffffffc02067be:	6ee50513          	addi	a0,a0,1774 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02067c2:	c95f90ef          	jal	ra,ffffffffc0200456 <__panic>
            assert(result.tasks[task].completion_tick == -1);
ffffffffc02067c6:	00003697          	auipc	a3,0x3
ffffffffc02067ca:	bda68693          	addi	a3,a3,-1062 # ffffffffc02093a0 <init_name.0+0x728>
ffffffffc02067ce:	00001617          	auipc	a2,0x1
ffffffffc02067d2:	31260613          	addi	a2,a2,786 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02067d6:	14800593          	li	a1,328
ffffffffc02067da:	00002517          	auipc	a0,0x2
ffffffffc02067de:	6ce50513          	addi	a0,a0,1742 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02067e2:	c75f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(rq.proc_num == 0 && scheduler->pick_next(&rq) == NULL);
ffffffffc02067e6:	00002697          	auipc	a3,0x2
ffffffffc02067ea:	77268693          	addi	a3,a3,1906 # ffffffffc0208f58 <init_name.0+0x2e0>
ffffffffc02067ee:	00001617          	auipc	a2,0x1
ffffffffc02067f2:	2f260613          	addi	a2,a2,754 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02067f6:	05500593          	li	a1,85
ffffffffc02067fa:	00002517          	auipc	a0,0x2
ffffffffc02067fe:	6ae50513          	addi	a0,a0,1710 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206802:	c55f90ef          	jal	ra,ffffffffc0200456 <__panic>
            assert(scheduler->pick_next(&rq) == NULL);
ffffffffc0206806:	00002697          	auipc	a3,0x2
ffffffffc020680a:	7ca68693          	addi	a3,a3,1994 # ffffffffc0208fd0 <init_name.0+0x358>
ffffffffc020680e:	00001617          	auipc	a2,0x1
ffffffffc0206812:	2d260613          	addi	a2,a2,722 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206816:	05b00593          	li	a1,91
ffffffffc020681a:	00002517          	auipc	a0,0x2
ffffffffc020681e:	68e50513          	addi	a0,a0,1678 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206822:	c35f90ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(next == &procs[0] && next->rq == &rq && rq.proc_num == 2);
ffffffffc0206826:	00003697          	auipc	a3,0x3
ffffffffc020682a:	87268693          	addi	a3,a3,-1934 # ffffffffc0209098 <init_name.0+0x420>
ffffffffc020682e:	00001617          	auipc	a2,0x1
ffffffffc0206832:	2b260613          	addi	a2,a2,690 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206836:	09500593          	li	a1,149
ffffffffc020683a:	00002517          	auipc	a0,0x2
ffffffffc020683e:	66e50513          	addi	a0,a0,1646 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206842:	c15f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(procs[0].need_resched == preemptive);
ffffffffc0206846:	00002697          	auipc	a3,0x2
ffffffffc020684a:	7e268693          	addi	a3,a3,2018 # ffffffffc0209028 <init_name.0+0x3b0>
ffffffffc020684e:	00001617          	auipc	a2,0x1
ffffffffc0206852:	29260613          	addi	a2,a2,658 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206856:	06400593          	li	a1,100
ffffffffc020685a:	00002517          	auipc	a0,0x2
ffffffffc020685e:	64e50513          	addi	a0,a0,1614 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206862:	bf5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(procs[0].time_slice == (preemptive ? 0 : 1));
ffffffffc0206866:	00002697          	auipc	a3,0x2
ffffffffc020686a:	79268693          	addi	a3,a3,1938 # ffffffffc0208ff8 <init_name.0+0x380>
ffffffffc020686e:	00001617          	auipc	a2,0x1
ffffffffc0206872:	27260613          	addi	a2,a2,626 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206876:	06300593          	li	a1,99
ffffffffc020687a:	00002517          	auipc	a0,0x2
ffffffffc020687e:	62e50513          	addi	a0,a0,1582 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206882:	bd5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(rq.proc_num == 0);
ffffffffc0206886:	00002697          	auipc	a3,0x2
ffffffffc020688a:	70a68693          	addi	a3,a3,1802 # ffffffffc0208f90 <init_name.0+0x318>
ffffffffc020688e:	00001617          	auipc	a2,0x1
ffffffffc0206892:	25260613          	addi	a2,a2,594 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206896:	05600593          	li	a1,86
ffffffffc020689a:	00002517          	auipc	a0,0x2
ffffffffc020689e:	60e50513          	addi	a0,a0,1550 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02068a2:	bb5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(total_ticks == weighted.window_ticks);
ffffffffc02068a6:	00003697          	auipc	a3,0x3
ffffffffc02068aa:	b2a68693          	addi	a3,a3,-1238 # ffffffffc02093d0 <init_name.0+0x758>
ffffffffc02068ae:	00001617          	auipc	a2,0x1
ffffffffc02068b2:	23260613          	addi	a2,a2,562 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02068b6:	14b00593          	li	a1,331
ffffffffc02068ba:	00002517          	auipc	a0,0x2
ffffffffc02068be:	5ee50513          	addi	a0,a0,1518 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02068c2:	b95f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.switches == expected_rr_slices[i].switches);
ffffffffc02068c6:	00003697          	auipc	a3,0x3
ffffffffc02068ca:	c3268693          	addi	a3,a3,-974 # ffffffffc02094f8 <init_name.0+0x880>
ffffffffc02068ce:	00001617          	auipc	a2,0x1
ffffffffc02068d2:	21260613          	addi	a2,a2,530 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02068d6:	16a00593          	li	a1,362
ffffffffc02068da:	00002517          	auipc	a0,0x2
ffffffffc02068de:	5ce50513          	addi	a0,a0,1486 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02068e2:	b75f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.total_response == expected_rr_slices[i].response);
ffffffffc02068e6:	00003697          	auipc	a3,0x3
ffffffffc02068ea:	bda68693          	addi	a3,a3,-1062 # ffffffffc02094c0 <init_name.0+0x848>
ffffffffc02068ee:	00001617          	auipc	a2,0x1
ffffffffc02068f2:	1f260613          	addi	a2,a2,498 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02068f6:	16900593          	li	a1,361
ffffffffc02068fa:	00002517          	auipc	a0,0x2
ffffffffc02068fe:	5ae50513          	addi	a0,a0,1454 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206902:	b55f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(response_c == expected_short_response[i][1]);
ffffffffc0206906:	00003697          	auipc	a3,0x3
ffffffffc020690a:	9fa68693          	addi	a3,a3,-1542 # ffffffffc0209300 <init_name.0+0x688>
ffffffffc020690e:	00001617          	auipc	a2,0x1
ffffffffc0206912:	1d260613          	addi	a2,a2,466 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206916:	13b00593          	li	a1,315
ffffffffc020691a:	00002517          	auipc	a0,0x2
ffffffffc020691e:	58e50513          	addi	a0,a0,1422 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206922:	b35f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(response_b == expected_short_response[i][0]);
ffffffffc0206926:	00003697          	auipc	a3,0x3
ffffffffc020692a:	9aa68693          	addi	a3,a3,-1622 # ffffffffc02092d0 <init_name.0+0x658>
ffffffffc020692e:	00001617          	auipc	a2,0x1
ffffffffc0206932:	1b260613          	addi	a2,a2,434 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206936:	13a00593          	li	a1,314
ffffffffc020693a:	00002517          	auipc	a0,0x2
ffffffffc020693e:	56e50513          	addi	a0,a0,1390 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206942:	b15f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.switches == expected_simultaneous[i].switches);
ffffffffc0206946:	00003697          	auipc	a3,0x3
ffffffffc020694a:	8e268693          	addi	a3,a3,-1822 # ffffffffc0209228 <init_name.0+0x5b0>
ffffffffc020694e:	00001617          	auipc	a2,0x1
ffffffffc0206952:	19260613          	addi	a2,a2,402 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206956:	13200593          	li	a1,306
ffffffffc020695a:	00002517          	auipc	a0,0x2
ffffffffc020695e:	54e50513          	addi	a0,a0,1358 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206962:	af5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.total_turnaround == expected_simultaneous[i].turnaround);
ffffffffc0206966:	00003697          	auipc	a3,0x3
ffffffffc020696a:	88268693          	addi	a3,a3,-1918 # ffffffffc02091e8 <init_name.0+0x570>
ffffffffc020696e:	00001617          	auipc	a2,0x1
ffffffffc0206972:	17260613          	addi	a2,a2,370 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206976:	13100593          	li	a1,305
ffffffffc020697a:	00002517          	auipc	a0,0x2
ffffffffc020697e:	52e50513          	addi	a0,a0,1326 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206982:	ad5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.total_wait == expected_simultaneous[i].wait);
ffffffffc0206986:	00003697          	auipc	a3,0x3
ffffffffc020698a:	82a68693          	addi	a3,a3,-2006 # ffffffffc02091b0 <init_name.0+0x538>
ffffffffc020698e:	00001617          	auipc	a2,0x1
ffffffffc0206992:	15260613          	addi	a2,a2,338 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206996:	13000593          	li	a1,304
ffffffffc020699a:	00002517          	auipc	a0,0x2
ffffffffc020699e:	50e50513          	addi	a0,a0,1294 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02069a2:	ab5f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(result.total_response == expected_simultaneous[i].response);
ffffffffc02069a6:	00002697          	auipc	a3,0x2
ffffffffc02069aa:	7ca68693          	addi	a3,a3,1994 # ffffffffc0209170 <init_name.0+0x4f8>
ffffffffc02069ae:	00001617          	auipc	a2,0x1
ffffffffc02069b2:	13260613          	addi	a2,a2,306 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02069b6:	12f00593          	li	a1,303
ffffffffc02069ba:	00002517          	auipc	a0,0x2
ffffffffc02069be:	4ee50513          	addi	a0,a0,1262 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02069c2:	a95f90ef          	jal	ra,ffffffffc0200456 <__panic>
        assert(strcmp(result.dispatch_order, expected_simultaneous[i].order) == 0);
ffffffffc02069c6:	00002697          	auipc	a3,0x2
ffffffffc02069ca:	76268693          	addi	a3,a3,1890 # ffffffffc0209128 <init_name.0+0x4b0>
ffffffffc02069ce:	00001617          	auipc	a2,0x1
ffffffffc02069d2:	11260613          	addi	a2,a2,274 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02069d6:	12e00593          	li	a1,302
ffffffffc02069da:	00002517          	auipc	a0,0x2
ffffffffc02069de:	4ce50513          	addi	a0,a0,1230 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc02069e2:	a75f90ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(next->rq == NULL && rq.proc_num == 1);
ffffffffc02069e6:	00002697          	auipc	a3,0x2
ffffffffc02069ea:	71a68693          	addi	a3,a3,1818 # ffffffffc0209100 <init_name.0+0x488>
ffffffffc02069ee:	00001617          	auipc	a2,0x1
ffffffffc02069f2:	0f260613          	addi	a2,a2,242 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc02069f6:	09800593          	li	a1,152
ffffffffc02069fa:	00002517          	auipc	a0,0x2
ffffffffc02069fe:	4ae50513          	addi	a0,a0,1198 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206a02:	a55f90ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(next->lab6_stride == 0x7fffffffU / 2);
ffffffffc0206a06:	00002697          	auipc	a3,0x2
ffffffffc0206a0a:	6d268693          	addi	a3,a3,1746 # ffffffffc02090d8 <init_name.0+0x460>
ffffffffc0206a0e:	00001617          	auipc	a2,0x1
ffffffffc0206a12:	0d260613          	addi	a2,a2,210 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206a16:	09600593          	li	a1,150
ffffffffc0206a1a:	00002517          	auipc	a0,0x2
ffffffffc0206a1e:	48e50513          	addi	a0,a0,1166 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206a22:	a35f90ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(result.total_wait == 17);
ffffffffc0206a26:	00003697          	auipc	a3,0x3
ffffffffc0206a2a:	a5a68693          	addi	a3,a3,-1446 # ffffffffc0209480 <init_name.0+0x808>
ffffffffc0206a2e:	00001617          	auipc	a2,0x1
ffffffffc0206a32:	0b260613          	addi	a2,a2,178 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206a36:	15c00593          	li	a1,348
ffffffffc0206a3a:	00002517          	auipc	a0,0x2
ffffffffc0206a3e:	46e50513          	addi	a0,a0,1134 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206a42:	a15f90ef          	jal	ra,ffffffffc0200456 <__panic>
    assert(strcmp(result.dispatch_order, "ABC") == 0);
ffffffffc0206a46:	00003697          	auipc	a3,0x3
ffffffffc0206a4a:	a0a68693          	addi	a3,a3,-1526 # ffffffffc0209450 <init_name.0+0x7d8>
ffffffffc0206a4e:	00001617          	auipc	a2,0x1
ffffffffc0206a52:	09260613          	addi	a2,a2,146 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206a56:	15b00593          	li	a1,347
ffffffffc0206a5a:	00002517          	auipc	a0,0x2
ffffffffc0206a5e:	44e50513          	addi	a0,a0,1102 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206a62:	9f5f90ef          	jal	ra,ffffffffc0200456 <__panic>
            assert(procs[0].time_slice == MAX_TIME_SLICE);
ffffffffc0206a66:	00002697          	auipc	a3,0x2
ffffffffc0206a6a:	5ea68693          	addi	a3,a3,1514 # ffffffffc0209050 <init_name.0+0x3d8>
ffffffffc0206a6e:	00001617          	auipc	a2,0x1
ffffffffc0206a72:	07260613          	addi	a2,a2,114 # ffffffffc0207ae0 <messages.0+0x80>
ffffffffc0206a76:	07600593          	li	a1,118
ffffffffc0206a7a:	00002517          	auipc	a0,0x2
ffffffffc0206a7e:	42e50513          	addi	a0,a0,1070 # ffffffffc0208ea8 <init_name.0+0x230>
ffffffffc0206a82:	9d5f90ef          	jal	ra,ffffffffc0200456 <__panic>

ffffffffc0206a86 <sys_gettime>:
static int sys_putc(uint64_t arg[]);
static int sys_pgdir(uint64_t arg[]);


static int sys_gettime(uint64_t arg[]){
    return (int)ticks*10;
ffffffffc0206a86:	000c2797          	auipc	a5,0xc2
ffffffffc0206a8a:	2d27b783          	ld	a5,722(a5) # ffffffffc02c8d58 <ticks>
ffffffffc0206a8e:	0027951b          	slliw	a0,a5,0x2
ffffffffc0206a92:	9d3d                	addw	a0,a0,a5
}
ffffffffc0206a94:	0015151b          	slliw	a0,a0,0x1
ffffffffc0206a98:	8082                	ret

ffffffffc0206a9a <sys_getpid>:
    return do_kill((int)arg[0]);
}

static int sys_getpid(uint64_t arg[])
{
    return current->pid;
ffffffffc0206a9a:	000c2797          	auipc	a5,0xc2
ffffffffc0206a9e:	30e7b783          	ld	a5,782(a5) # ffffffffc02c8da8 <current>
}
ffffffffc0206aa2:	43c8                	lw	a0,4(a5)
ffffffffc0206aa4:	8082                	ret

ffffffffc0206aa6 <sys_pgdir>:

static int sys_pgdir(uint64_t arg[])
{
    /* This module does not perform a page-table dump; just report success. */
    return 0;
}
ffffffffc0206aa6:	4501                	li	a0,0
ffffffffc0206aa8:	8082                	ret

ffffffffc0206aaa <sys_lab6_set_priority>:
    lab6_set_priority(priority);
ffffffffc0206aaa:	4108                	lw	a0,0(a0)
static int sys_lab6_set_priority(uint64_t arg[]){
ffffffffc0206aac:	1141                	addi	sp,sp,-16
ffffffffc0206aae:	e406                	sd	ra,8(sp)
    lab6_set_priority(priority);
ffffffffc0206ab0:	e16fe0ef          	jal	ra,ffffffffc02050c6 <lab6_set_priority>
}
ffffffffc0206ab4:	60a2                	ld	ra,8(sp)
ffffffffc0206ab6:	4501                	li	a0,0
ffffffffc0206ab8:	0141                	addi	sp,sp,16
ffffffffc0206aba:	8082                	ret

ffffffffc0206abc <sys_putc>:
    cputchar((int)arg[0]);
ffffffffc0206abc:	4108                	lw	a0,0(a0)
{
ffffffffc0206abe:	1141                	addi	sp,sp,-16
ffffffffc0206ac0:	e406                	sd	ra,8(sp)
    cputchar((int)arg[0]);
ffffffffc0206ac2:	f10f90ef          	jal	ra,ffffffffc02001d2 <cputchar>
}
ffffffffc0206ac6:	60a2                	ld	ra,8(sp)
ffffffffc0206ac8:	4501                	li	a0,0
ffffffffc0206aca:	0141                	addi	sp,sp,16
ffffffffc0206acc:	8082                	ret

ffffffffc0206ace <sys_kill>:
    return do_kill((int)arg[0]);
ffffffffc0206ace:	4108                	lw	a0,0(a0)
ffffffffc0206ad0:	b44fe06f          	j	ffffffffc0204e14 <do_kill>

ffffffffc0206ad4 <sys_yield>:
    return do_yield();
ffffffffc0206ad4:	b30fe06f          	j	ffffffffc0204e04 <do_yield>

ffffffffc0206ad8 <sys_exec>:
{
ffffffffc0206ad8:	1101                	addi	sp,sp,-32
ffffffffc0206ada:	e426                	sd	s1,8(sp)
    if (current->mm != NULL &&
ffffffffc0206adc:	000c2497          	auipc	s1,0xc2
ffffffffc0206ae0:	2cc48493          	addi	s1,s1,716 # ffffffffc02c8da8 <current>
ffffffffc0206ae4:	609c                	ld	a5,0(s1)
{
ffffffffc0206ae6:	e822                	sd	s0,16(sp)
ffffffffc0206ae8:	ec06                	sd	ra,24(sp)
    if (current->mm != NULL &&
ffffffffc0206aea:	779c                	ld	a5,40(a5)
{
ffffffffc0206aec:	842a                	mv	s0,a0
        (!user_mem_check(current->mm, arg[0], (size_t)arg[1], 0) ||
ffffffffc0206aee:	640c                	ld	a1,8(s0)
ffffffffc0206af0:	6108                	ld	a0,0(a0)
    if (current->mm != NULL &&
ffffffffc0206af2:	c395                	beqz	a5,ffffffffc0206b16 <sys_exec+0x3e>
        (!user_mem_check(current->mm, arg[0], (size_t)arg[1], 0) ||
ffffffffc0206af4:	862e                	mv	a2,a1
ffffffffc0206af6:	4681                	li	a3,0
ffffffffc0206af8:	85aa                	mv	a1,a0
ffffffffc0206afa:	853e                	mv	a0,a5
ffffffffc0206afc:	884fd0ef          	jal	ra,ffffffffc0203b80 <user_mem_check>
    if (current->mm != NULL &&
ffffffffc0206b00:	c11d                	beqz	a0,ffffffffc0206b26 <sys_exec+0x4e>
         !user_mem_check(current->mm, arg[2], (size_t)arg[3], 0)))
ffffffffc0206b02:	609c                	ld	a5,0(s1)
ffffffffc0206b04:	6c10                	ld	a2,24(s0)
ffffffffc0206b06:	680c                	ld	a1,16(s0)
ffffffffc0206b08:	7788                	ld	a0,40(a5)
ffffffffc0206b0a:	4681                	li	a3,0
ffffffffc0206b0c:	874fd0ef          	jal	ra,ffffffffc0203b80 <user_mem_check>
        (!user_mem_check(current->mm, arg[0], (size_t)arg[1], 0) ||
ffffffffc0206b10:	c919                	beqz	a0,ffffffffc0206b26 <sys_exec+0x4e>
    return do_execve((const char *)arg[0], (size_t)arg[1],
ffffffffc0206b12:	6008                	ld	a0,0(s0)
ffffffffc0206b14:	640c                	ld	a1,8(s0)
ffffffffc0206b16:	6c14                	ld	a3,24(s0)
ffffffffc0206b18:	6810                	ld	a2,16(s0)
}
ffffffffc0206b1a:	6442                	ld	s0,16(sp)
ffffffffc0206b1c:	60e2                	ld	ra,24(sp)
ffffffffc0206b1e:	64a2                	ld	s1,8(sp)
ffffffffc0206b20:	6105                	addi	sp,sp,32
    return do_execve((const char *)arg[0], (size_t)arg[1],
ffffffffc0206b22:	8dbfd06f          	j	ffffffffc02043fc <do_execve>
}
ffffffffc0206b26:	60e2                	ld	ra,24(sp)
ffffffffc0206b28:	6442                	ld	s0,16(sp)
ffffffffc0206b2a:	64a2                	ld	s1,8(sp)
ffffffffc0206b2c:	5575                	li	a0,-3
ffffffffc0206b2e:	6105                	addi	sp,sp,32
ffffffffc0206b30:	8082                	ret

ffffffffc0206b32 <sys_wait>:
    if (arg[1] != 0 && current->mm != NULL &&
ffffffffc0206b32:	650c                	ld	a1,8(a0)
{
ffffffffc0206b34:	1141                	addi	sp,sp,-16
ffffffffc0206b36:	e022                	sd	s0,0(sp)
ffffffffc0206b38:	e406                	sd	ra,8(sp)
ffffffffc0206b3a:	842a                	mv	s0,a0
    if (arg[1] != 0 && current->mm != NULL &&
ffffffffc0206b3c:	cd89                	beqz	a1,ffffffffc0206b56 <sys_wait+0x24>
ffffffffc0206b3e:	000c2797          	auipc	a5,0xc2
ffffffffc0206b42:	26a7b783          	ld	a5,618(a5) # ffffffffc02c8da8 <current>
ffffffffc0206b46:	7788                	ld	a0,40(a5)
ffffffffc0206b48:	c519                	beqz	a0,ffffffffc0206b56 <sys_wait+0x24>
        !user_mem_check(current->mm, arg[1], sizeof(int), 1))
ffffffffc0206b4a:	4685                	li	a3,1
ffffffffc0206b4c:	4611                	li	a2,4
ffffffffc0206b4e:	832fd0ef          	jal	ra,ffffffffc0203b80 <user_mem_check>
    if (arg[1] != 0 && current->mm != NULL &&
ffffffffc0206b52:	c901                	beqz	a0,ffffffffc0206b62 <sys_wait+0x30>
    return do_wait((int)arg[0], (int *)arg[1]);
ffffffffc0206b54:	640c                	ld	a1,8(s0)
ffffffffc0206b56:	4008                	lw	a0,0(s0)
}
ffffffffc0206b58:	6402                	ld	s0,0(sp)
ffffffffc0206b5a:	60a2                	ld	ra,8(sp)
ffffffffc0206b5c:	0141                	addi	sp,sp,16
    return do_wait((int)arg[0], (int *)arg[1]);
ffffffffc0206b5e:	8f2fe06f          	j	ffffffffc0204c50 <do_wait>
}
ffffffffc0206b62:	60a2                	ld	ra,8(sp)
ffffffffc0206b64:	6402                	ld	s0,0(sp)
ffffffffc0206b66:	5575                	li	a0,-3
ffffffffc0206b68:	0141                	addi	sp,sp,16
ffffffffc0206b6a:	8082                	ret

ffffffffc0206b6c <sys_fork>:
    return do_fork(0, 0, current->tf);
ffffffffc0206b6c:	000c2797          	auipc	a5,0xc2
ffffffffc0206b70:	23c7b783          	ld	a5,572(a5) # ffffffffc02c8da8 <current>
ffffffffc0206b74:	73d0                	ld	a2,160(a5)
ffffffffc0206b76:	4581                	li	a1,0
ffffffffc0206b78:	4501                	li	a0,0
ffffffffc0206b7a:	a34fd06f          	j	ffffffffc0203dae <do_fork>

ffffffffc0206b7e <sys_exit>:
    do_exit((int)arg[0]);
ffffffffc0206b7e:	4108                	lw	a0,0(a0)
{
ffffffffc0206b80:	1141                	addi	sp,sp,-16
ffffffffc0206b82:	e406                	sd	ra,8(sp)
    do_exit((int)arg[0]);
ffffffffc0206b84:	f14fd0ef          	jal	ra,ffffffffc0204298 <do_exit>
}
ffffffffc0206b88:	60a2                	ld	ra,8(sp)
ffffffffc0206b8a:	4501                	li	a0,0
ffffffffc0206b8c:	0141                	addi	sp,sp,16
ffffffffc0206b8e:	8082                	ret

ffffffffc0206b90 <syscall>:
{
ffffffffc0206b90:	7139                	addi	sp,sp,-64
    struct trapframe *tf = current->tf;
ffffffffc0206b92:	000c2797          	auipc	a5,0xc2
ffffffffc0206b96:	2167b783          	ld	a5,534(a5) # ffffffffc02c8da8 <current>
{
ffffffffc0206b9a:	f822                	sd	s0,48(sp)
    struct trapframe *tf = current->tf;
ffffffffc0206b9c:	73c0                	ld	s0,160(a5)
{
ffffffffc0206b9e:	fc06                	sd	ra,56(sp)
    if (num >= NUM_SYSCALLS || syscalls[num] == NULL)
ffffffffc0206ba0:	0ff00793          	li	a5,255
    args[0] = tf->gpr.a1;
ffffffffc0206ba4:	05843803          	ld	a6,88(s0)
    args[1] = tf->gpr.a2;
ffffffffc0206ba8:	7028                	ld	a0,96(s0)
    args[2] = tf->gpr.a3;
ffffffffc0206baa:	7430                	ld	a2,104(s0)
    args[3] = tf->gpr.a4;
ffffffffc0206bac:	7834                	ld	a3,112(s0)
    args[4] = tf->gpr.a5;
ffffffffc0206bae:	7c38                	ld	a4,120(s0)
    uint64_t num = tf->gpr.a0;
ffffffffc0206bb0:	682c                	ld	a1,80(s0)
    args[0] = tf->gpr.a1;
ffffffffc0206bb2:	e442                	sd	a6,8(sp)
    args[1] = tf->gpr.a2;
ffffffffc0206bb4:	e82a                	sd	a0,16(sp)
    args[2] = tf->gpr.a3;
ffffffffc0206bb6:	ec32                	sd	a2,24(sp)
    args[3] = tf->gpr.a4;
ffffffffc0206bb8:	f036                	sd	a3,32(sp)
    args[4] = tf->gpr.a5;
ffffffffc0206bba:	f43a                	sd	a4,40(sp)
    if (num >= NUM_SYSCALLS || syscalls[num] == NULL)
ffffffffc0206bbc:	02b7e263          	bltu	a5,a1,ffffffffc0206be0 <syscall+0x50>
ffffffffc0206bc0:	00359713          	slli	a4,a1,0x3
ffffffffc0206bc4:	00003797          	auipc	a5,0x3
ffffffffc0206bc8:	b9c78793          	addi	a5,a5,-1124 # ffffffffc0209760 <syscalls>
ffffffffc0206bcc:	97ba                	add	a5,a5,a4
ffffffffc0206bce:	639c                	ld	a5,0(a5)
ffffffffc0206bd0:	cb81                	beqz	a5,ffffffffc0206be0 <syscall+0x50>
    tf->gpr.a0 = (uintptr_t)syscalls[num](args);
ffffffffc0206bd2:	0028                	addi	a0,sp,8
ffffffffc0206bd4:	9782                	jalr	a5
}
ffffffffc0206bd6:	70e2                	ld	ra,56(sp)
    tf->gpr.a0 = (uintptr_t)syscalls[num](args);
ffffffffc0206bd8:	e828                	sd	a0,80(s0)
}
ffffffffc0206bda:	7442                	ld	s0,48(sp)
ffffffffc0206bdc:	6121                	addi	sp,sp,64
ffffffffc0206bde:	8082                	ret
        cprintf("unknown syscall %lu\n", (unsigned long)num);
ffffffffc0206be0:	00003517          	auipc	a0,0x3
ffffffffc0206be4:	b6850513          	addi	a0,a0,-1176 # ffffffffc0209748 <weighted.2+0x40>
ffffffffc0206be8:	db4f90ef          	jal	ra,ffffffffc020019c <cprintf>
        tf->gpr.a0 = (uintptr_t)(-E_INVAL);
ffffffffc0206bec:	57f5                	li	a5,-3
}
ffffffffc0206bee:	70e2                	ld	ra,56(sp)
        tf->gpr.a0 = (uintptr_t)(-E_INVAL);
ffffffffc0206bf0:	e83c                	sd	a5,80(s0)
}
ffffffffc0206bf2:	7442                	ld	s0,48(sp)
ffffffffc0206bf4:	6121                	addi	sp,sp,64
ffffffffc0206bf6:	8082                	ret

ffffffffc0206bf8 <hash32>:
 *
 * High bits are more random, so we use them.
 * */
uint32_t
hash32(uint32_t val, unsigned int bits) {
    uint32_t hash = val * GOLDEN_RATIO_PRIME_32;
ffffffffc0206bf8:	9e3707b7          	lui	a5,0x9e370
ffffffffc0206bfc:	2785                	addiw	a5,a5,1
ffffffffc0206bfe:	02a7853b          	mulw	a0,a5,a0
    return (hash >> (32 - bits));
ffffffffc0206c02:	02000793          	li	a5,32
ffffffffc0206c06:	9f8d                	subw	a5,a5,a1
}
ffffffffc0206c08:	00f5553b          	srlw	a0,a0,a5
ffffffffc0206c0c:	8082                	ret

ffffffffc0206c0e <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc0206c0e:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0206c12:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc0206c14:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0206c18:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc0206c1a:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0206c1e:	f022                	sd	s0,32(sp)
ffffffffc0206c20:	ec26                	sd	s1,24(sp)
ffffffffc0206c22:	e84a                	sd	s2,16(sp)
ffffffffc0206c24:	f406                	sd	ra,40(sp)
ffffffffc0206c26:	e44e                	sd	s3,8(sp)
ffffffffc0206c28:	84aa                	mv	s1,a0
ffffffffc0206c2a:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc0206c2c:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc0206c30:	2a01                	sext.w	s4,s4
    if (num >= base) {
ffffffffc0206c32:	03067e63          	bgeu	a2,a6,ffffffffc0206c6e <printnum+0x60>
ffffffffc0206c36:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc0206c38:	00805763          	blez	s0,ffffffffc0206c46 <printnum+0x38>
ffffffffc0206c3c:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc0206c3e:	85ca                	mv	a1,s2
ffffffffc0206c40:	854e                	mv	a0,s3
ffffffffc0206c42:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0206c44:	fc65                	bnez	s0,ffffffffc0206c3c <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0206c46:	1a02                	slli	s4,s4,0x20
ffffffffc0206c48:	00003797          	auipc	a5,0x3
ffffffffc0206c4c:	31878793          	addi	a5,a5,792 # ffffffffc0209f60 <syscalls+0x800>
ffffffffc0206c50:	020a5a13          	srli	s4,s4,0x20
ffffffffc0206c54:	9a3e                	add	s4,s4,a5
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
ffffffffc0206c56:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0206c58:	000a4503          	lbu	a0,0(s4)
}
ffffffffc0206c5c:	70a2                	ld	ra,40(sp)
ffffffffc0206c5e:	69a2                	ld	s3,8(sp)
ffffffffc0206c60:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0206c62:	85ca                	mv	a1,s2
ffffffffc0206c64:	87a6                	mv	a5,s1
}
ffffffffc0206c66:	6942                	ld	s2,16(sp)
ffffffffc0206c68:	64e2                	ld	s1,24(sp)
ffffffffc0206c6a:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0206c6c:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0206c6e:	03065633          	divu	a2,a2,a6
ffffffffc0206c72:	8722                	mv	a4,s0
ffffffffc0206c74:	f9bff0ef          	jal	ra,ffffffffc0206c0e <printnum>
ffffffffc0206c78:	b7f9                	j	ffffffffc0206c46 <printnum+0x38>

ffffffffc0206c7a <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc0206c7a:	7119                	addi	sp,sp,-128
ffffffffc0206c7c:	f4a6                	sd	s1,104(sp)
ffffffffc0206c7e:	f0ca                	sd	s2,96(sp)
ffffffffc0206c80:	ecce                	sd	s3,88(sp)
ffffffffc0206c82:	e8d2                	sd	s4,80(sp)
ffffffffc0206c84:	e4d6                	sd	s5,72(sp)
ffffffffc0206c86:	e0da                	sd	s6,64(sp)
ffffffffc0206c88:	fc5e                	sd	s7,56(sp)
ffffffffc0206c8a:	f06a                	sd	s10,32(sp)
ffffffffc0206c8c:	fc86                	sd	ra,120(sp)
ffffffffc0206c8e:	f8a2                	sd	s0,112(sp)
ffffffffc0206c90:	f862                	sd	s8,48(sp)
ffffffffc0206c92:	f466                	sd	s9,40(sp)
ffffffffc0206c94:	ec6e                	sd	s11,24(sp)
ffffffffc0206c96:	892a                	mv	s2,a0
ffffffffc0206c98:	84ae                	mv	s1,a1
ffffffffc0206c9a:	8d32                	mv	s10,a2
ffffffffc0206c9c:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0206c9e:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
ffffffffc0206ca2:	5b7d                	li	s6,-1
ffffffffc0206ca4:	00003a97          	auipc	s5,0x3
ffffffffc0206ca8:	2e8a8a93          	addi	s5,s5,744 # ffffffffc0209f8c <syscalls+0x82c>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0206cac:	00003b97          	auipc	s7,0x3
ffffffffc0206cb0:	4fcb8b93          	addi	s7,s7,1276 # ffffffffc020a1a8 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0206cb4:	000d4503          	lbu	a0,0(s10)
ffffffffc0206cb8:	001d0413          	addi	s0,s10,1
ffffffffc0206cbc:	01350a63          	beq	a0,s3,ffffffffc0206cd0 <vprintfmt+0x56>
            if (ch == '\0') {
ffffffffc0206cc0:	c121                	beqz	a0,ffffffffc0206d00 <vprintfmt+0x86>
            putch(ch, putdat);
ffffffffc0206cc2:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0206cc4:	0405                	addi	s0,s0,1
            putch(ch, putdat);
ffffffffc0206cc6:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0206cc8:	fff44503          	lbu	a0,-1(s0)
ffffffffc0206ccc:	ff351ae3          	bne	a0,s3,ffffffffc0206cc0 <vprintfmt+0x46>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206cd0:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
ffffffffc0206cd4:	02000793          	li	a5,32
        lflag = altflag = 0;
ffffffffc0206cd8:	4c81                	li	s9,0
ffffffffc0206cda:	4881                	li	a7,0
        width = precision = -1;
ffffffffc0206cdc:	5c7d                	li	s8,-1
ffffffffc0206cde:	5dfd                	li	s11,-1
ffffffffc0206ce0:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
ffffffffc0206ce4:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206ce6:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0206cea:	0ff5f593          	zext.b	a1,a1
ffffffffc0206cee:	00140d13          	addi	s10,s0,1
ffffffffc0206cf2:	04b56263          	bltu	a0,a1,ffffffffc0206d36 <vprintfmt+0xbc>
ffffffffc0206cf6:	058a                	slli	a1,a1,0x2
ffffffffc0206cf8:	95d6                	add	a1,a1,s5
ffffffffc0206cfa:	4194                	lw	a3,0(a1)
ffffffffc0206cfc:	96d6                	add	a3,a3,s5
ffffffffc0206cfe:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0206d00:	70e6                	ld	ra,120(sp)
ffffffffc0206d02:	7446                	ld	s0,112(sp)
ffffffffc0206d04:	74a6                	ld	s1,104(sp)
ffffffffc0206d06:	7906                	ld	s2,96(sp)
ffffffffc0206d08:	69e6                	ld	s3,88(sp)
ffffffffc0206d0a:	6a46                	ld	s4,80(sp)
ffffffffc0206d0c:	6aa6                	ld	s5,72(sp)
ffffffffc0206d0e:	6b06                	ld	s6,64(sp)
ffffffffc0206d10:	7be2                	ld	s7,56(sp)
ffffffffc0206d12:	7c42                	ld	s8,48(sp)
ffffffffc0206d14:	7ca2                	ld	s9,40(sp)
ffffffffc0206d16:	7d02                	ld	s10,32(sp)
ffffffffc0206d18:	6de2                	ld	s11,24(sp)
ffffffffc0206d1a:	6109                	addi	sp,sp,128
ffffffffc0206d1c:	8082                	ret
            padc = '0';
ffffffffc0206d1e:	87b2                	mv	a5,a2
            goto reswitch;
ffffffffc0206d20:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206d24:	846a                	mv	s0,s10
ffffffffc0206d26:	00140d13          	addi	s10,s0,1
ffffffffc0206d2a:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0206d2e:	0ff5f593          	zext.b	a1,a1
ffffffffc0206d32:	fcb572e3          	bgeu	a0,a1,ffffffffc0206cf6 <vprintfmt+0x7c>
            putch('%', putdat);
ffffffffc0206d36:	85a6                	mv	a1,s1
ffffffffc0206d38:	02500513          	li	a0,37
ffffffffc0206d3c:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc0206d3e:	fff44783          	lbu	a5,-1(s0)
ffffffffc0206d42:	8d22                	mv	s10,s0
ffffffffc0206d44:	f73788e3          	beq	a5,s3,ffffffffc0206cb4 <vprintfmt+0x3a>
ffffffffc0206d48:	ffed4783          	lbu	a5,-2(s10)
ffffffffc0206d4c:	1d7d                	addi	s10,s10,-1
ffffffffc0206d4e:	ff379de3          	bne	a5,s3,ffffffffc0206d48 <vprintfmt+0xce>
ffffffffc0206d52:	b78d                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
ffffffffc0206d54:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
ffffffffc0206d58:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206d5c:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
ffffffffc0206d5e:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
ffffffffc0206d62:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0206d66:	02d86463          	bltu	a6,a3,ffffffffc0206d8e <vprintfmt+0x114>
                ch = *fmt;
ffffffffc0206d6a:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0206d6e:	002c169b          	slliw	a3,s8,0x2
ffffffffc0206d72:	0186873b          	addw	a4,a3,s8
ffffffffc0206d76:	0017171b          	slliw	a4,a4,0x1
ffffffffc0206d7a:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
ffffffffc0206d7c:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc0206d80:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc0206d82:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
ffffffffc0206d86:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0206d8a:	fed870e3          	bgeu	a6,a3,ffffffffc0206d6a <vprintfmt+0xf0>
            if (width < 0)
ffffffffc0206d8e:	f40ddce3          	bgez	s11,ffffffffc0206ce6 <vprintfmt+0x6c>
                width = precision, precision = -1;
ffffffffc0206d92:	8de2                	mv	s11,s8
ffffffffc0206d94:	5c7d                	li	s8,-1
ffffffffc0206d96:	bf81                	j	ffffffffc0206ce6 <vprintfmt+0x6c>
            if (width < 0)
ffffffffc0206d98:	fffdc693          	not	a3,s11
ffffffffc0206d9c:	96fd                	srai	a3,a3,0x3f
ffffffffc0206d9e:	00ddfdb3          	and	s11,s11,a3
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206da2:	00144603          	lbu	a2,1(s0)
ffffffffc0206da6:	2d81                	sext.w	s11,s11
ffffffffc0206da8:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0206daa:	bf35                	j	ffffffffc0206ce6 <vprintfmt+0x6c>
            precision = va_arg(ap, int);
ffffffffc0206dac:	000a2c03          	lw	s8,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206db0:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
ffffffffc0206db4:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206db6:	846a                	mv	s0,s10
            goto process_precision;
ffffffffc0206db8:	bfd9                	j	ffffffffc0206d8e <vprintfmt+0x114>
    if (lflag >= 2) {
ffffffffc0206dba:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0206dbc:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0206dc0:	01174463          	blt	a4,a7,ffffffffc0206dc8 <vprintfmt+0x14e>
    else if (lflag) {
ffffffffc0206dc4:	1a088e63          	beqz	a7,ffffffffc0206f80 <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
ffffffffc0206dc8:	000a3603          	ld	a2,0(s4)
ffffffffc0206dcc:	46c1                	li	a3,16
ffffffffc0206dce:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0206dd0:	2781                	sext.w	a5,a5
ffffffffc0206dd2:	876e                	mv	a4,s11
ffffffffc0206dd4:	85a6                	mv	a1,s1
ffffffffc0206dd6:	854a                	mv	a0,s2
ffffffffc0206dd8:	e37ff0ef          	jal	ra,ffffffffc0206c0e <printnum>
            break;
ffffffffc0206ddc:	bde1                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
ffffffffc0206dde:	000a2503          	lw	a0,0(s4)
ffffffffc0206de2:	85a6                	mv	a1,s1
ffffffffc0206de4:	0a21                	addi	s4,s4,8
ffffffffc0206de6:	9902                	jalr	s2
            break;
ffffffffc0206de8:	b5f1                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0206dea:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0206dec:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0206df0:	01174463          	blt	a4,a7,ffffffffc0206df8 <vprintfmt+0x17e>
    else if (lflag) {
ffffffffc0206df4:	18088163          	beqz	a7,ffffffffc0206f76 <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
ffffffffc0206df8:	000a3603          	ld	a2,0(s4)
ffffffffc0206dfc:	46a9                	li	a3,10
ffffffffc0206dfe:	8a2e                	mv	s4,a1
ffffffffc0206e00:	bfc1                	j	ffffffffc0206dd0 <vprintfmt+0x156>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206e02:	00144603          	lbu	a2,1(s0)
            altflag = 1;
ffffffffc0206e06:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206e08:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0206e0a:	bdf1                	j	ffffffffc0206ce6 <vprintfmt+0x6c>
            putch(ch, putdat);
ffffffffc0206e0c:	85a6                	mv	a1,s1
ffffffffc0206e0e:	02500513          	li	a0,37
ffffffffc0206e12:	9902                	jalr	s2
            break;
ffffffffc0206e14:	b545                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206e16:	00144603          	lbu	a2,1(s0)
            lflag ++;
ffffffffc0206e1a:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0206e1c:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0206e1e:	b5e1                	j	ffffffffc0206ce6 <vprintfmt+0x6c>
    if (lflag >= 2) {
ffffffffc0206e20:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0206e22:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0206e26:	01174463          	blt	a4,a7,ffffffffc0206e2e <vprintfmt+0x1b4>
    else if (lflag) {
ffffffffc0206e2a:	14088163          	beqz	a7,ffffffffc0206f6c <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
ffffffffc0206e2e:	000a3603          	ld	a2,0(s4)
ffffffffc0206e32:	46a1                	li	a3,8
ffffffffc0206e34:	8a2e                	mv	s4,a1
ffffffffc0206e36:	bf69                	j	ffffffffc0206dd0 <vprintfmt+0x156>
            putch('0', putdat);
ffffffffc0206e38:	03000513          	li	a0,48
ffffffffc0206e3c:	85a6                	mv	a1,s1
ffffffffc0206e3e:	e03e                	sd	a5,0(sp)
ffffffffc0206e40:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc0206e42:	85a6                	mv	a1,s1
ffffffffc0206e44:	07800513          	li	a0,120
ffffffffc0206e48:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0206e4a:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc0206e4c:	6782                	ld	a5,0(sp)
ffffffffc0206e4e:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0206e50:	ff8a3603          	ld	a2,-8(s4)
            goto number;
ffffffffc0206e54:	bfb5                	j	ffffffffc0206dd0 <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0206e56:	000a3403          	ld	s0,0(s4)
ffffffffc0206e5a:	008a0713          	addi	a4,s4,8
ffffffffc0206e5e:	e03a                	sd	a4,0(sp)
ffffffffc0206e60:	14040263          	beqz	s0,ffffffffc0206fa4 <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
ffffffffc0206e64:	0fb05763          	blez	s11,ffffffffc0206f52 <vprintfmt+0x2d8>
ffffffffc0206e68:	02d00693          	li	a3,45
ffffffffc0206e6c:	0cd79163          	bne	a5,a3,ffffffffc0206f2e <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206e70:	00044783          	lbu	a5,0(s0)
ffffffffc0206e74:	0007851b          	sext.w	a0,a5
ffffffffc0206e78:	cf85                	beqz	a5,ffffffffc0206eb0 <vprintfmt+0x236>
ffffffffc0206e7a:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0206e7e:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206e82:	000c4563          	bltz	s8,ffffffffc0206e8c <vprintfmt+0x212>
ffffffffc0206e86:	3c7d                	addiw	s8,s8,-1
ffffffffc0206e88:	036c0263          	beq	s8,s6,ffffffffc0206eac <vprintfmt+0x232>
                    putch('?', putdat);
ffffffffc0206e8c:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0206e8e:	0e0c8e63          	beqz	s9,ffffffffc0206f8a <vprintfmt+0x310>
ffffffffc0206e92:	3781                	addiw	a5,a5,-32
ffffffffc0206e94:	0ef47b63          	bgeu	s0,a5,ffffffffc0206f8a <vprintfmt+0x310>
                    putch('?', putdat);
ffffffffc0206e98:	03f00513          	li	a0,63
ffffffffc0206e9c:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206e9e:	000a4783          	lbu	a5,0(s4)
ffffffffc0206ea2:	3dfd                	addiw	s11,s11,-1
ffffffffc0206ea4:	0a05                	addi	s4,s4,1
ffffffffc0206ea6:	0007851b          	sext.w	a0,a5
ffffffffc0206eaa:	ffe1                	bnez	a5,ffffffffc0206e82 <vprintfmt+0x208>
            for (; width > 0; width --) {
ffffffffc0206eac:	01b05963          	blez	s11,ffffffffc0206ebe <vprintfmt+0x244>
ffffffffc0206eb0:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
ffffffffc0206eb2:	85a6                	mv	a1,s1
ffffffffc0206eb4:	02000513          	li	a0,32
ffffffffc0206eb8:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc0206eba:	fe0d9be3          	bnez	s11,ffffffffc0206eb0 <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0206ebe:	6a02                	ld	s4,0(sp)
ffffffffc0206ec0:	bbd5                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0206ec2:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0206ec4:	008a0c93          	addi	s9,s4,8
    if (lflag >= 2) {
ffffffffc0206ec8:	01174463          	blt	a4,a7,ffffffffc0206ed0 <vprintfmt+0x256>
    else if (lflag) {
ffffffffc0206ecc:	08088d63          	beqz	a7,ffffffffc0206f66 <vprintfmt+0x2ec>
        return va_arg(*ap, long);
ffffffffc0206ed0:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc0206ed4:	0a044d63          	bltz	s0,ffffffffc0206f8e <vprintfmt+0x314>
            num = getint(&ap, lflag);
ffffffffc0206ed8:	8622                	mv	a2,s0
ffffffffc0206eda:	8a66                	mv	s4,s9
ffffffffc0206edc:	46a9                	li	a3,10
ffffffffc0206ede:	bdcd                	j	ffffffffc0206dd0 <vprintfmt+0x156>
            err = va_arg(ap, int);
ffffffffc0206ee0:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0206ee4:	4761                	li	a4,24
            err = va_arg(ap, int);
ffffffffc0206ee6:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc0206ee8:	41f7d69b          	sraiw	a3,a5,0x1f
ffffffffc0206eec:	8fb5                	xor	a5,a5,a3
ffffffffc0206eee:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0206ef2:	02d74163          	blt	a4,a3,ffffffffc0206f14 <vprintfmt+0x29a>
ffffffffc0206ef6:	00369793          	slli	a5,a3,0x3
ffffffffc0206efa:	97de                	add	a5,a5,s7
ffffffffc0206efc:	639c                	ld	a5,0(a5)
ffffffffc0206efe:	cb99                	beqz	a5,ffffffffc0206f14 <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
ffffffffc0206f00:	86be                	mv	a3,a5
ffffffffc0206f02:	00000617          	auipc	a2,0x0
ffffffffc0206f06:	1ee60613          	addi	a2,a2,494 # ffffffffc02070f0 <etext+0x28>
ffffffffc0206f0a:	85a6                	mv	a1,s1
ffffffffc0206f0c:	854a                	mv	a0,s2
ffffffffc0206f0e:	0ce000ef          	jal	ra,ffffffffc0206fdc <printfmt>
ffffffffc0206f12:	b34d                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
ffffffffc0206f14:	00003617          	auipc	a2,0x3
ffffffffc0206f18:	06c60613          	addi	a2,a2,108 # ffffffffc0209f80 <syscalls+0x820>
ffffffffc0206f1c:	85a6                	mv	a1,s1
ffffffffc0206f1e:	854a                	mv	a0,s2
ffffffffc0206f20:	0bc000ef          	jal	ra,ffffffffc0206fdc <printfmt>
ffffffffc0206f24:	bb41                	j	ffffffffc0206cb4 <vprintfmt+0x3a>
                p = "(null)";
ffffffffc0206f26:	00003417          	auipc	s0,0x3
ffffffffc0206f2a:	05240413          	addi	s0,s0,82 # ffffffffc0209f78 <syscalls+0x818>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206f2e:	85e2                	mv	a1,s8
ffffffffc0206f30:	8522                	mv	a0,s0
ffffffffc0206f32:	e43e                	sd	a5,8(sp)
ffffffffc0206f34:	0e2000ef          	jal	ra,ffffffffc0207016 <strnlen>
ffffffffc0206f38:	40ad8dbb          	subw	s11,s11,a0
ffffffffc0206f3c:	01b05b63          	blez	s11,ffffffffc0206f52 <vprintfmt+0x2d8>
                    putch(padc, putdat);
ffffffffc0206f40:	67a2                	ld	a5,8(sp)
ffffffffc0206f42:	00078a1b          	sext.w	s4,a5
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206f46:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
ffffffffc0206f48:	85a6                	mv	a1,s1
ffffffffc0206f4a:	8552                	mv	a0,s4
ffffffffc0206f4c:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0206f4e:	fe0d9ce3          	bnez	s11,ffffffffc0206f46 <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206f52:	00044783          	lbu	a5,0(s0)
ffffffffc0206f56:	00140a13          	addi	s4,s0,1
ffffffffc0206f5a:	0007851b          	sext.w	a0,a5
ffffffffc0206f5e:	d3a5                	beqz	a5,ffffffffc0206ebe <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0206f60:	05e00413          	li	s0,94
ffffffffc0206f64:	bf39                	j	ffffffffc0206e82 <vprintfmt+0x208>
        return va_arg(*ap, int);
ffffffffc0206f66:	000a2403          	lw	s0,0(s4)
ffffffffc0206f6a:	b7ad                	j	ffffffffc0206ed4 <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
ffffffffc0206f6c:	000a6603          	lwu	a2,0(s4)
ffffffffc0206f70:	46a1                	li	a3,8
ffffffffc0206f72:	8a2e                	mv	s4,a1
ffffffffc0206f74:	bdb1                	j	ffffffffc0206dd0 <vprintfmt+0x156>
ffffffffc0206f76:	000a6603          	lwu	a2,0(s4)
ffffffffc0206f7a:	46a9                	li	a3,10
ffffffffc0206f7c:	8a2e                	mv	s4,a1
ffffffffc0206f7e:	bd89                	j	ffffffffc0206dd0 <vprintfmt+0x156>
ffffffffc0206f80:	000a6603          	lwu	a2,0(s4)
ffffffffc0206f84:	46c1                	li	a3,16
ffffffffc0206f86:	8a2e                	mv	s4,a1
ffffffffc0206f88:	b5a1                	j	ffffffffc0206dd0 <vprintfmt+0x156>
                    putch(ch, putdat);
ffffffffc0206f8a:	9902                	jalr	s2
ffffffffc0206f8c:	bf09                	j	ffffffffc0206e9e <vprintfmt+0x224>
                putch('-', putdat);
ffffffffc0206f8e:	85a6                	mv	a1,s1
ffffffffc0206f90:	02d00513          	li	a0,45
ffffffffc0206f94:	e03e                	sd	a5,0(sp)
ffffffffc0206f96:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc0206f98:	6782                	ld	a5,0(sp)
ffffffffc0206f9a:	8a66                	mv	s4,s9
ffffffffc0206f9c:	40800633          	neg	a2,s0
ffffffffc0206fa0:	46a9                	li	a3,10
ffffffffc0206fa2:	b53d                	j	ffffffffc0206dd0 <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
ffffffffc0206fa4:	03b05163          	blez	s11,ffffffffc0206fc6 <vprintfmt+0x34c>
ffffffffc0206fa8:	02d00693          	li	a3,45
ffffffffc0206fac:	f6d79de3          	bne	a5,a3,ffffffffc0206f26 <vprintfmt+0x2ac>
                p = "(null)";
ffffffffc0206fb0:	00003417          	auipc	s0,0x3
ffffffffc0206fb4:	fc840413          	addi	s0,s0,-56 # ffffffffc0209f78 <syscalls+0x818>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0206fb8:	02800793          	li	a5,40
ffffffffc0206fbc:	02800513          	li	a0,40
ffffffffc0206fc0:	00140a13          	addi	s4,s0,1
ffffffffc0206fc4:	bd6d                	j	ffffffffc0206e7e <vprintfmt+0x204>
ffffffffc0206fc6:	00003a17          	auipc	s4,0x3
ffffffffc0206fca:	fb3a0a13          	addi	s4,s4,-77 # ffffffffc0209f79 <syscalls+0x819>
ffffffffc0206fce:	02800513          	li	a0,40
ffffffffc0206fd2:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0206fd6:	05e00413          	li	s0,94
ffffffffc0206fda:	b565                	j	ffffffffc0206e82 <vprintfmt+0x208>

ffffffffc0206fdc <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0206fdc:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc0206fde:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0206fe2:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0206fe4:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0206fe6:	ec06                	sd	ra,24(sp)
ffffffffc0206fe8:	f83a                	sd	a4,48(sp)
ffffffffc0206fea:	fc3e                	sd	a5,56(sp)
ffffffffc0206fec:	e0c2                	sd	a6,64(sp)
ffffffffc0206fee:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0206ff0:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0206ff2:	c89ff0ef          	jal	ra,ffffffffc0206c7a <vprintfmt>
}
ffffffffc0206ff6:	60e2                	ld	ra,24(sp)
ffffffffc0206ff8:	6161                	addi	sp,sp,80
ffffffffc0206ffa:	8082                	ret

ffffffffc0206ffc <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc0206ffc:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc0207000:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0207002:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc0207004:	cb81                	beqz	a5,ffffffffc0207014 <strlen+0x18>
        cnt ++;
ffffffffc0207006:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc0207008:	00a707b3          	add	a5,a4,a0
ffffffffc020700c:	0007c783          	lbu	a5,0(a5)
ffffffffc0207010:	fbfd                	bnez	a5,ffffffffc0207006 <strlen+0xa>
ffffffffc0207012:	8082                	ret
    }
    return cnt;
}
ffffffffc0207014:	8082                	ret

ffffffffc0207016 <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc0207016:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc0207018:	e589                	bnez	a1,ffffffffc0207022 <strnlen+0xc>
ffffffffc020701a:	a811                	j	ffffffffc020702e <strnlen+0x18>
        cnt ++;
ffffffffc020701c:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc020701e:	00f58863          	beq	a1,a5,ffffffffc020702e <strnlen+0x18>
ffffffffc0207022:	00f50733          	add	a4,a0,a5
ffffffffc0207026:	00074703          	lbu	a4,0(a4)
ffffffffc020702a:	fb6d                	bnez	a4,ffffffffc020701c <strnlen+0x6>
ffffffffc020702c:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc020702e:	852e                	mv	a0,a1
ffffffffc0207030:	8082                	ret

ffffffffc0207032 <strcpy>:
char *
strcpy(char *dst, const char *src) {
#ifdef __HAVE_ARCH_STRCPY
    return __strcpy(dst, src);
#else
    char *p = dst;
ffffffffc0207032:	87aa                	mv	a5,a0
    while ((*p ++ = *src ++) != '\0')
ffffffffc0207034:	0005c703          	lbu	a4,0(a1)
ffffffffc0207038:	0785                	addi	a5,a5,1
ffffffffc020703a:	0585                	addi	a1,a1,1
ffffffffc020703c:	fee78fa3          	sb	a4,-1(a5)
ffffffffc0207040:	fb75                	bnez	a4,ffffffffc0207034 <strcpy+0x2>
        /* nothing */;
    return dst;
#endif /* __HAVE_ARCH_STRCPY */
}
ffffffffc0207042:	8082                	ret

ffffffffc0207044 <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0207044:	00054783          	lbu	a5,0(a0)
        s1 ++, s2 ++;
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0207048:	0005c703          	lbu	a4,0(a1)
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc020704c:	cb89                	beqz	a5,ffffffffc020705e <strcmp+0x1a>
        s1 ++, s2 ++;
ffffffffc020704e:	0505                	addi	a0,a0,1
ffffffffc0207050:	0585                	addi	a1,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0207052:	fee789e3          	beq	a5,a4,ffffffffc0207044 <strcmp>
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0207056:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc020705a:	9d19                	subw	a0,a0,a4
ffffffffc020705c:	8082                	ret
ffffffffc020705e:	4501                	li	a0,0
ffffffffc0207060:	bfed                	j	ffffffffc020705a <strcmp+0x16>

ffffffffc0207062 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0207062:	c20d                	beqz	a2,ffffffffc0207084 <strncmp+0x22>
ffffffffc0207064:	962e                	add	a2,a2,a1
ffffffffc0207066:	a031                	j	ffffffffc0207072 <strncmp+0x10>
        n --, s1 ++, s2 ++;
ffffffffc0207068:	0505                	addi	a0,a0,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc020706a:	00e79a63          	bne	a5,a4,ffffffffc020707e <strncmp+0x1c>
ffffffffc020706e:	00b60b63          	beq	a2,a1,ffffffffc0207084 <strncmp+0x22>
ffffffffc0207072:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc0207076:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0207078:	fff5c703          	lbu	a4,-1(a1)
ffffffffc020707c:	f7f5                	bnez	a5,ffffffffc0207068 <strncmp+0x6>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc020707e:	40e7853b          	subw	a0,a5,a4
}
ffffffffc0207082:	8082                	ret
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0207084:	4501                	li	a0,0
ffffffffc0207086:	8082                	ret

ffffffffc0207088 <strchr>:
 * The strchr() function returns a pointer to the first occurrence of
 * character in @s. If the value is not found, the function returns 'NULL'.
 * */
char *
strchr(const char *s, char c) {
    while (*s != '\0') {
ffffffffc0207088:	00054783          	lbu	a5,0(a0)
ffffffffc020708c:	c799                	beqz	a5,ffffffffc020709a <strchr+0x12>
        if (*s == c) {
ffffffffc020708e:	00f58763          	beq	a1,a5,ffffffffc020709c <strchr+0x14>
    while (*s != '\0') {
ffffffffc0207092:	00154783          	lbu	a5,1(a0)
            return (char *)s;
        }
        s ++;
ffffffffc0207096:	0505                	addi	a0,a0,1
    while (*s != '\0') {
ffffffffc0207098:	fbfd                	bnez	a5,ffffffffc020708e <strchr+0x6>
    }
    return NULL;
ffffffffc020709a:	4501                	li	a0,0
}
ffffffffc020709c:	8082                	ret

ffffffffc020709e <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc020709e:	ca01                	beqz	a2,ffffffffc02070ae <memset+0x10>
ffffffffc02070a0:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc02070a2:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc02070a4:	0785                	addi	a5,a5,1
ffffffffc02070a6:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc02070aa:	fec79de3          	bne	a5,a2,ffffffffc02070a4 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc02070ae:	8082                	ret

ffffffffc02070b0 <memcpy>:
#ifdef __HAVE_ARCH_MEMCPY
    return __memcpy(dst, src, n);
#else
    const char *s = src;
    char *d = dst;
    while (n -- > 0) {
ffffffffc02070b0:	ca19                	beqz	a2,ffffffffc02070c6 <memcpy+0x16>
ffffffffc02070b2:	962e                	add	a2,a2,a1
    char *d = dst;
ffffffffc02070b4:	87aa                	mv	a5,a0
        *d ++ = *s ++;
ffffffffc02070b6:	0005c703          	lbu	a4,0(a1)
ffffffffc02070ba:	0585                	addi	a1,a1,1
ffffffffc02070bc:	0785                	addi	a5,a5,1
ffffffffc02070be:	fee78fa3          	sb	a4,-1(a5)
    while (n -- > 0) {
ffffffffc02070c2:	fec59ae3          	bne	a1,a2,ffffffffc02070b6 <memcpy+0x6>
    }
    return dst;
#endif /* __HAVE_ARCH_MEMCPY */
}
ffffffffc02070c6:	8082                	ret
