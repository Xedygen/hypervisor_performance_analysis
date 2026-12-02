/*
 * Jailhouse AArch64 support
 *
 * Copyright (C) 2015 Huawei Technologies Duesseldorf GmbH
 *
 * Authors:
 *  Antonios Motakis <antonios.motakis@huawei.com>
 *
 * This work is licensed under the terms of the GNU GPL, version 2.  See
 * the COPYING file in the top-level directory.
 */

#include <jailhouse/control.h>
#include <jailhouse/printk.h>
#include <jailhouse/string.h>
#include <asm/control.h>
#include <asm/irqchip.h>
#include <asm/psci.h>
#include <asm/traps.h>

#define MDCR_EL2_HPMN_MASK	0x1f
#define PMU_CYCLE_COUNTER	(1UL << 31)

/*
 * FP/SIMD: Jailhouse does not switch this state (one vCPU per CPU), so the
 * previous owner's V0-V31 survive a reset. EL2 runs with CPTR_EL2.TFP clear
 * (the guests use FP without trapping), so it can clear them directly.
 */
static void wipe_fpsimd(void)
{
	asm volatile(
		".arch_extension fp\n"
		".arch_extension simd\n"
		"movi v0.16b, #0\n	movi v1.16b, #0\n	movi v2.16b, #0\n	movi v3.16b, #0\n"
		"movi v4.16b, #0\n	movi v5.16b, #0\n	movi v6.16b, #0\n	movi v7.16b, #0\n"
		"movi v8.16b, #0\n	movi v9.16b, #0\n	movi v10.16b, #0\n	movi v11.16b, #0\n"
		"movi v12.16b, #0\n	movi v13.16b, #0\n	movi v14.16b, #0\n	movi v15.16b, #0\n"
		"movi v16.16b, #0\n	movi v17.16b, #0\n	movi v18.16b, #0\n	movi v19.16b, #0\n"
		"movi v20.16b, #0\n	movi v21.16b, #0\n	movi v22.16b, #0\n	movi v23.16b, #0\n"
		"movi v24.16b, #0\n	movi v25.16b, #0\n	movi v26.16b, #0\n	movi v27.16b, #0\n"
		"movi v28.16b, #0\n	movi v29.16b, #0\n	movi v30.16b, #0\n	movi v31.16b, #0\n"
		"msr fpcr, xzr\n	msr fpsr, xzr\n"
		: : : "memory");
}

/*
 * PMU: only the counters EL1 owns (0..MDCR_EL2.HPMN-1) and the cycle
 * counter. Counters from HPMN up belong to MemGuard and keep running.
 * PMCR_EL0.P is not used: written at EL2 it would reset MemGuard's too.
 */
static void wipe_pmu(void)
{
	unsigned long mdcr, mask, n;

	arm_read_sysreg(MDCR_EL2, mdcr);
	n = mdcr & MDCR_EL2_HPMN_MASK;
	mask = ((1UL << n) - 1) | PMU_CYCLE_COUNTER;

	arm_write_sysreg(PMCNTENCLR_EL0, mask);
	arm_write_sysreg(PMINTENCLR_EL1, mask);
	arm_write_sysreg(PMOVSCLR_EL0, mask);
	while (n--) {
		arm_write_sysreg(PMSELR_EL0, n);
		asm volatile("isb");
		arm_write_sysreg(PMXEVTYPER_EL0, 0);
		arm_write_sysreg(PMXEVCNTR_EL0, 0);
	}
	arm_write_sysreg(PMSELR_EL0, 0);
	arm_write_sysreg(PMCCNTR_EL0, 0);
	arm_write_sysreg(PMCCFILTR_EL0, 0);
	arm_write_sysreg(PMUSERENR_EL0, 0);
}

/* Debug: breakpoints and watchpoints set by the previous owner. */
#define WIPE_BP(n)							\
	do {								\
		if (n < brps) {						\
			arm_write_sysreg(DBGBCR##n##_EL1, 0);		\
			arm_write_sysreg(DBGBVR##n##_EL1, 0);		\
		}							\
		if (n < wrps) {						\
			arm_write_sysreg(DBGWCR##n##_EL1, 0);		\
			arm_write_sysreg(DBGWVR##n##_EL1, 0);		\
		}							\
	} while (0)

static void wipe_debug(void)
{
	unsigned long dfr0, brps, wrps;

	arm_read_sysreg(ID_AA64DFR0_EL1, dfr0);
	brps = ((dfr0 >> 12) & 0xf) + 1;
	wrps = ((dfr0 >> 20) & 0xf) + 1;

	arm_write_sysreg(MDSCR_EL1, 0);
	arm_write_sysreg(MDCCINT_EL1, 0);
	WIPE_BP(0); WIPE_BP(1); WIPE_BP(2); WIPE_BP(3);
	WIPE_BP(4); WIPE_BP(5); WIPE_BP(6); WIPE_BP(7);
	WIPE_BP(8); WIPE_BP(9); WIPE_BP(10); WIPE_BP(11);
	WIPE_BP(12); WIPE_BP(13); WIPE_BP(14); WIPE_BP(15);
}

void arm_cpu_reset(unsigned long pc)
{
	/* put the cpu in a reset state */
	/* AARCH64_TODO: handle big endian support */
	arm_write_sysreg(SPSR_EL2, RESET_PSR);
	arm_write_sysreg(SCTLR_EL1, SCTLR_EL1_RES1);
	arm_write_sysreg(CNTKCTL_EL1, 0);
	arm_write_sysreg(PMCR_EL0, 0);

	/* wipe any other state to avoid leaking information accross cells */
	memset(&this_cpu_data()->guest_regs, 0, sizeof(union registers));

	wipe_fpsimd();

	/* wipe special registers */
	arm_write_sysreg(SP_EL0, 0);
	arm_write_sysreg(SP_EL1, 0);
	arm_write_sysreg(SPSR_EL1, 0);

	/* wipe the system registers */
	arm_write_sysreg(AFSR0_EL1, 0);
	arm_write_sysreg(AFSR1_EL1, 0);
	arm_write_sysreg(AMAIR_EL1, 0);
	arm_write_sysreg(CONTEXTIDR_EL1, 0);
	arm_write_sysreg(CPACR_EL1, 0);
	arm_write_sysreg(CSSELR_EL1, 0);
	arm_write_sysreg(ESR_EL1, 0);
	arm_write_sysreg(FAR_EL1, 0);
	arm_write_sysreg(MAIR_EL1, 0);
	arm_write_sysreg(PAR_EL1, 0);
	arm_write_sysreg(TCR_EL1, 0);
	arm_write_sysreg(TPIDRRO_EL0, 0);
	arm_write_sysreg(TPIDR_EL0, 0);
	arm_write_sysreg(TPIDR_EL1, 0);
	arm_write_sysreg(TTBR0_EL1, 0);
	arm_write_sysreg(TTBR1_EL1, 0);
	arm_write_sysreg(VBAR_EL1, 0);

	/* wipe timer registers */
	arm_write_sysreg(CNTP_CTL_EL0, 0);
	arm_write_sysreg(CNTP_CVAL_EL0, 0);
	arm_write_sysreg(CNTP_TVAL_EL0, 0);
	arm_write_sysreg(CNTV_CTL_EL0, 0);
	arm_write_sysreg(CNTV_CVAL_EL0, 0);
	arm_write_sysreg(CNTV_TVAL_EL0, 0);

	wipe_pmu();
	wipe_debug();
	/* AARCH64_TODO: handle system registers for AArch32 state */

	arm_write_sysreg(ELR_EL2, pc);

	/* transfer the context that may have been passed to PSCI_CPU_ON */
	this_cpu_data()->guest_regs.usr[1] = this_cpu_public()->cpu_on_context;

	arm_paging_vcpu_init(&this_cell()->arch.mm);

	irqchip_cpu_reset(this_cpu_data());
}

#ifdef CONFIG_CRASH_CELL_ON_PANIC
void arch_panic_park(void)
{
	arm_write_sysreg(ELR_EL2, 0);
}
#endif
