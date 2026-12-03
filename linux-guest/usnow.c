/* Prints CLOCK_MONOTONIC in microseconds: the guest's busybox date has no %N
 * and /proc/uptime only has 10 ms steps. No libc (raw arm64 syscalls), so
 * nothing to start up.
 * Not "ts": busybox has a ts applet (timestamps stdin) earlier in PATH.
 * Build: aarch64-linux-gnu-gcc -O2 -static -nostdlib -ffreestanding */
#define NR_WRITE 64
#define NR_EXIT 93
#define NR_CLOCK_GETTIME 113
#define CLOCK_MONOTONIC 1

static long sys3(long nr, long a, long b, long c)
{
	register long x8 asm("x8") = nr;
	register long x0 asm("x0") = a;
	register long x1 asm("x1") = b;
	register long x2 asm("x2") = c;

	asm volatile("svc #0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2) : "memory");
	return x0;
}

void _start(void)
{
	long t[2] = { 0, 0 };
	char buf[24];
	int i = sizeof(buf);
	unsigned long us;

	sys3(NR_CLOCK_GETTIME, CLOCK_MONOTONIC, (long)t, 0);
	us = t[0] * 1000000UL + t[1] / 1000;
	buf[--i] = '\n';
	do {
		buf[--i] = '0' + us % 10;
		us /= 10;
	} while (us);
	sys3(NR_WRITE, 1, (long)(buf + i), sizeof(buf) - i);
	sys3(NR_EXIT, 0, 0, 0);
	__builtin_unreachable();
}
