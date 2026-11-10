#!/usr/bin/env python3
"""Draw the result figures for one campaign (after analyze.py has written runs.csv).

Usage: plots.py <results-dir>
       plots.py --compare <default-campaign> <fixed-campaign> <output-dir>
Writes <results-dir>/figures/*.png (viewing) and *.pdf (print).
Palette: reference data-viz palette, light mode, first three categorical slots
(validated all-pairs for colour-vision deficiency) - one per configuration.
"""
import csv
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

sys.path.insert(0, str(Path(__file__).parent))
import analyze  # noqa: E402

SURFACE, INK, INK2, GRID = "#fcfcfb", "#0b0b0b", "#52514e", "#e4e3df"
CONFIGS = [  # (dir, legend label, colour)
    ("plain", "Spatial isolation only", "#2a78d6"),
    ("col", "Guest coloured only (8/32)", "#eb6834"),
    ("colhog", "Guest + root partitioned", "#1baf7a"),
    ("colkern", "Guest + root (kernel) partitioned", "#8a3ffc"),
    ("colkern-nocompact", "Root (kernel) partitioned, compaction off", "#4a1d96"),
    ("colkern-mg1000", "Root (kernel), compaction off + MemGuard 1000", "#d6336c"),
]
LOADS = ["idle", "cache", "stream", "memcpy", "vm", "pwalk"]
# loads get their own hues (validated light-mode set, below 3:1 contrast, so
# lines/bars carry direct labels); idle is neutral ink
LOAD_COLOURS = {"idle": INK2, "cache": "#4a3aa7", "stream": "#eda100", "vm": "#e87ba4"}
DEADLINE_US = 100

plt.rcParams.update({
    "figure.facecolor": SURFACE, "axes.facecolor": SURFACE, "savefig.facecolor": SURFACE,
    "axes.edgecolor": GRID, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
    "text.color": INK, "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.6,
    "axes.axisbelow": True, "axes.spines.top": False, "axes.spines.right": False,
    "font.size": 9, "axes.titlesize": 10, "axes.titleweight": "bold", "legend.frameon": False,
})


def read_runs(d):
    p = d / "runs.csv"
    if not p.exists():
        return []
    rows = []
    for r in csv.DictReader(p.open()):
        for k, v in r.items():
            try:
                r[k] = float(v)
            except (TypeError, ValueError):
                pass
        rows.append(r)
    return rows


def combined(rows, **match):
    sel = [r for r in rows if all(r.get(k) == v for k, v in match.items())]
    return analyze.combine(sel) if sel else None


def save(fig, out, name):
    out.mkdir(exist_ok=True)
    fig.savefig(out / f"{name}.png", dpi=180, bbox_inches="tight")
    fig.savefig(out / f"{name}.pdf", bbox_inches="tight")
    plt.close(fig)
    print("wrote", out / f"{name}.png")


def grouped_bars(ax, groups, series, value_of, width=None):
    """series: [(label, colour, rows)]; bars with a 2 px surface gap."""
    n = len(series)
    width = width or 0.8 / n
    for i, (label, colour, rows) in enumerate(series):
        xs, ys = [], []
        for g, grp in enumerate(groups):
            c = value_of(rows, grp)
            if c is not None:
                xs.append(g + (i - (n - 1) / 2) * width)
                ys.append(c)
        ax.bar(xs, ys, width=width, color=colour, label=label,
               edgecolor=SURFACE, linewidth=1.0)
    ax.set_xticks(range(len(groups)), groups)


def is_cyclictest(runs):
    """Linux guest: no control task, so every task time is 0."""
    rows = [r for rs in runs.values() for r in rs]
    return bool(rows) and all(r.get("exe_avg_ns", 0) == 0 for r in rows)


def fig_s3_cyclictest(series, out):
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.8), sharey=False)
    specs = [
        ("Max wake-up latency (us)", lambda r, g: (c := combined(r, scenario="s3", load=g)) and c["lat_max_ns"] / 1000),
        ("Avg wake-up latency (us)", lambda r, g: (c := combined(r, scenario="s3", load=g)) and c["lat_avg_ns"] / 1000),
    ]
    for ax, (title, fn) in zip(axes, specs):
        grouped_bars(ax, LOADS, series, fn)
        ax.set_title(title, loc="left")
        ax.set_xlabel("Root-cell load (3 cores)")
        ax.tick_params(axis="x", labelsize=8)
    deadline(axes[0])
    axes[0].set_ylim(0, 110)
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=len(handles), fontsize=9,
               bbox_to_anchor=(0.5, -0.1))
    fig.suptitle("S3: cyclictest in the PREEMPT_RT Linux guest (1 kHz)", x=0.01, y=1.03,
                 ha="left", fontweight="bold")
    save(fig, out, "s3_interference")


def fig_s3(res, runs, out):
    series = [(lab, col, runs[d]) for d, lab, col in CONFIGS
              if any(r["scenario"] == "s3" for r in runs.get(d, []))]
    if is_cyclictest(runs):
        return fig_s3_cyclictest(series, out)
    fig, axes = plt.subplots(1, 3, figsize=(13, 3.8))
    specs = [
        ("Control task time (avg, us)", lambda r, g: (c := combined(r, scenario="s3", load=g)) and c["exe_avg_ns"] / 1000),
        ("Periods missing the 100 us deadline (%)", lambda r, g: (c := combined(r, scenario="s3", load=g)) and c["resp_over_pct"]),
        ("L3 refills per period (guest CPU)", lambda r, g: (c := combined(r, scenario="s3", load=g)) and c["l3_refill_per_period"]),
    ]
    for ax, (title, fn) in zip(axes, specs):
        grouped_bars(ax, LOADS, series, fn)
        ax.set_title(title, loc="left")
        ax.set_xlabel("Root-cell load (3 cores)")
        ax.tick_params(axis="x", labelsize=8)
    deadline(axes[0])
    axes[1].set_ylim(0, 105)
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=len(handles), fontsize=9,
               bbox_to_anchor=(0.5, -0.1))
    fig.suptitle("S3: targeted memory interference on the guest cell", x=0.01, y=1.03,
                 ha="left", fontweight="bold")
    save(fig, out, "s3_interference")


def fig_s2(res, runs, out):
    def per_stressor(cfg):  # all repetitions of each stressor combined
        rows = [r for r in runs.get(cfg, []) if r["scenario"] == "s2"]
        return {s: combined(rows, load=s) for s in {r["load"] for r in rows}}

    # plain, colhog and colkern where they have S2 runs (the compaction-off
    # variant is within 0.4 points of colkern: summary.md has it)
    plain = per_stressor("plain")
    series = [(lab, col, per) for d, lab, col in (CONFIGS[0], CONFIGS[2], CONFIGS[3], CONFIGS[5])
              if (per := per_stressor(d))]
    if not plain or len(series) < 2:
        return
    # cyclictest (Linux guest) rarely misses the deadline: rank by max latency
    if is_cyclictest(runs):
        metric, xlabel, title = (lambda c: c["lat_max_ns"] / 1000, "Max wake-up latency (us)",
                                 "S2: 20 stressors with the highest cyclictest latency")
    else:
        metric, xlabel, title = (lambda c: c["resp_over_pct"], "Periods missing the 100 us deadline (%)",
                                 "S2: 20 stressors with the most deadline misses")
    # top 20 stressors in the uncoloured config (like thesis Fig. 4.7)
    top = sorted(plain, key=lambda s: metric(plain[s]), reverse=True)[:20][::-1]
    fig, ax = plt.subplots(figsize=(6.4, 6))
    y = range(len(top))
    h = 0.8 / len(series)
    for k, (lab, col, per) in enumerate(series):  # first series on top of each group
        off = (len(series) - 1) / 2 * h - k * h
        ax.barh([i + off for i in y], [metric(per[s]) if s in per else 0 for s in top],
                height=h * 0.95, color=col, label=lab, edgecolor=SURFACE, linewidth=1)
    ax.set_yticks(list(y), top)
    if not is_cyclictest(runs):
        ax.set_xlim(0, 105)
    ax.grid(axis="y", visible=False)
    ax.set_xlabel(xlabel)
    ax.set_title(title, loc="left")
    ax.legend(loc="upper center", bbox_to_anchor=(0.4, -0.08), ncol=len(series), fontsize=8)
    save(fig, out, "s2_top_stressors")
    if is_cyclictest(runs):  # no PMU counts in the Linux guest
        return

    # thesis Fig. 4.9/4.10 analogue: miss rate against the mechanism, per stressor
    fig, ax = plt.subplots(figsize=(6.4, 4))
    for lab, col, per in series:
        ax.scatter([c["l3_refill_per_period"] for c in per.values()],
                   [c["resp_over_pct"] for c in per.values()],
                   s=22, color=col, label=lab, edgecolor=SURFACE, linewidth=0.8, alpha=0.9)
    ax.set_xlabel("Guest L3 refills per period (one dot per stressor)")
    ax.set_ylabel("Periods missing the deadline (%)")
    ax.set_title("S2: deadline misses follow L3 misses", loc="left")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.16), ncol=len(series), fontsize=8)
    save(fig, out, "s2_misses_vs_l3")


def end_label(ax, x, y, text, colour):
    ax.annotate(text, (x, y), xytext=(6, 0), textcoords="offset points", va="center",
                color=INK2, fontsize=8)


def deadline(ax, left=False):
    ax.axhline(DEADLINE_US, color=INK2, linewidth=1, linestyle="--")
    ax.annotate("100 us deadline", (0 if left else 1, DEADLINE_US), xycoords=("axes fraction", "data"),
                xytext=(2 if left else -2, 4), textcoords="offset points",
                ha="left" if left else "right", color=INK2, fontsize=8)


def main_s3(res, cfg):
    return [r for r in read_runs(res / cfg) if r["scenario"] == "s3"]


def fig_extras(res, out):
    ex = {d.name[len("extra-"):]: read_runs(d) for d in sorted(res.glob("extra-*"))}
    ex = {k: v for k, v in ex.items() if v}
    if not ex:
        return
    loads = ["idle", "cache", "stream"]

    # E2 working set: one panel per configuration, colour = load
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.6), sharey=True)
    for ax, (suffix, cfg, title) in zip(axes, (("plain", "plain", CONFIGS[0][1]),
                                               ("colhog", "colhog", CONFIGS[2][1] + " (8/32)"))):
        for load in loads:
            pts = []
            for ws in (256, 512, 768, 1024):
                rows = main_s3(res, cfg) if ws == 768 else ex.get(f"e2-ws{ws}-{suffix}", [])
                if (c := combined(rows, load=load)):
                    pts.append((ws, c["exe_avg_ns"] / 1000))
            if pts:
                ax.plot(*zip(*pts), "-o", color=LOAD_COLOURS[load], linewidth=2, markersize=5)
                end_label(ax, *pts[-1], f"root: {load}", LOAD_COLOURS[load])
        ax.axvspan(200, 512, color=GRID, alpha=0.35, linewidth=0)
        ax.annotate("fits the private L2", (220, 470), color=INK2, fontsize=8)
        deadline(ax)
        ax.set_xticks([256, 512, 768, 1024])
        ax.set_xlim(200, 1250)
        ax.set_xlabel("Guest working set (KB)")
        ax.set_title(title, loc="left")
    axes[0].set_ylabel("Control task time (avg, us)")
    fig.suptitle("E2: working-set size (768 KB = main campaign)", x=0.01, y=1.02, ha="left",
                 fontweight="bold")
    save(fig, out, "e2_working_set")

    # E1 colour share, colour = load
    fig, ax = plt.subplots(figsize=(6, 3.6))
    shares = [8, 12, 16]
    for load in loads:
        pts = [(n, c["exe_avg_ns"] / 1000) for n in shares
               if (c := combined(ex.get(f"e1-col{n}", []), load=load))]
        if pts:
            ax.plot(*zip(*pts), "-o", color=LOAD_COLOURS[load], linewidth=2, markersize=5)
            end_label(ax, *pts[-1], f"root: {load}", LOAD_COLOURS[load])
    deadline(ax)
    ax.set_xlim(7, 18.5)
    ax.set_xticks(shares, [f"{n}/32\n({n * 64} KB)" for n in shares])
    ax.set_xlabel("Guest share of the L3 (colours), root partitioned, 768 KB working set")
    ax.set_ylabel("Control task time (avg, us)")
    ax.set_title("E1: giving the guest more of the L3", loc="left")
    save(fig, out, "e1_colour_share")

    # E3 core split, colour = load
    fig, ax = plt.subplots(figsize=(7, 3.8))
    groups = [("3+1\nspatial only", main_s3(res, "plain")),
              ("2+2\nspatial only", ex.get("e3-2c-plain", [])),
              ("3+1\npartitioned", main_s3(res, "colhog")),
              ("2+2\npartitioned", ex.get("e3-2c-colhog", []))]
    for i, load in enumerate(["cache", "stream", "vm"]):
        xs, ys = [], []
        for g, (_, rows) in enumerate(groups):
            if (c := combined(rows, load=load)):
                xs.append(g + (i - 1) * 0.26)
                ys.append(c["exe_avg_ns"] / 1000)
        ax.bar(xs, ys, width=0.26, color=LOAD_COLOURS[load], label=f"root: {load}",
               edgecolor=SURFACE, linewidth=1)
    deadline(ax)
    ax.set_xticks(range(len(groups)), [g for g, _ in groups])
    ax.set_xlabel("Root cores + guest cores")
    ax.set_ylabel("Control task time (avg, us)")
    ax.set_title("E3: fewer noisy cores on the root side", loc="left")
    ax.legend(fontsize=8, loc="upper right", ncol=3)
    ax.set_ylim(0, 600)
    save(fig, out, "e3_core_split")

    # E4 MemGuard budget: one panel per configuration, colour = load
    budgets = [None, 20000, 5000, 1000]
    if not any(f"e4-mg{b}-plain" in ex for b in budgets[1:]):
        return
    # (suffix of the extra-e4 dirs, config of the "off" point, title)
    panels = [("plain", "plain", CONFIGS[0][1]), ("colhog", "colhog", CONFIGS[2][1] + " (8/32)")]
    if any(f"e4-mg{b}-colkern" in ex for b in budgets[1:]):
        panels.append(("colkern", "colkern-nocompact", CONFIGS[3][1] + " (8/32)"))
    fig, axes = plt.subplots(1, len(panels), figsize=(5 * len(panels), 3.6), sharey=True)
    for ax, (suffix, off, title) in zip(axes, panels):
        for load in ["cache", "stream", "vm"]:
            pts = []
            for x, b in enumerate(budgets):
                rows = main_s3(res, off) if b is None else ex.get(f"e4-mg{b}-{suffix}", [])
                if (c := combined(rows, load=load)):
                    pts.append((x, c["resp_over_pct"]))
            if pts:  # legend, not end labels: the lines meet near 0 %
                ax.plot(*zip(*pts), "-o", color=LOAD_COLOURS[load], linewidth=2, markersize=5,
                        label=f"root: {load}")
        ax.set_xticks(range(len(budgets)), ["off"] + [f"{b}" for b in budgets[1:]])
        ax.set_xlim(-0.3, len(budgets) - 0.7)
        ax.set_ylim(0, 105)
        ax.set_xlabel("MemGuard budget (L2 refills per root core per ms)")
        ax.set_title(title, loc="left")
    axes[0].set_ylabel("Periods over the 100 us deadline (%)")
    axes[0].legend(fontsize=8, loc="lower left")
    fig.suptitle("E4: memory-bandwidth regulation of the root cell", x=0.01, y=1.02,
                 ha="left", fontweight="bold")
    save(fig, out, "e4_memguard")


def fig_s4(res, out):
    bare = analyze.unixbench_scores(res / "bare" / "unixbench-bare.txt")
    jh = analyze.unixbench_scores(res / "plain" / "unixbench-jailhouse.txt")
    if 3 not in bare or 3 not in jh:
        return
    tests = [t for t in bare[3][1] if t in jh[3][1]]
    ov = [100 * (bare[3][1][t] - jh[3][1][t]) / bare[3][1][t] for t in tests]
    order = sorted(range(len(tests)), key=lambda i: ov[i])
    fig, ax = plt.subplots(figsize=(6.4, 4.2))
    ax.barh(range(len(order)), [ov[i] for i in order], color=CONFIGS[0][2], height=0.6,
            edgecolor=SURFACE, linewidth=1)
    ax.set_yticks(range(len(order)), [tests[i] for i in order])
    ax.axvline(0, color=INK2, linewidth=0.8)
    ax.grid(axis="y", visible=False)
    lim = max(abs(v) for v in ov) + 4
    ax.set_xlim(-lim, lim)
    for yi, i in enumerate(order):
        ax.annotate(f"{ov[i]:+.1f}%", (ov[i], yi), xytext=(3 if ov[i] >= 0 else -3, 0),
                    textcoords="offset points", va="center", ha="left" if ov[i] >= 0 else "right",
                    color=INK2, fontsize=7.5)
    b, j = bare[3][0], jh[3][0]
    ax.set_xlabel("Throughput loss under Jailhouse (%), 3 copies")
    ax.set_title(f"S4: UnixBench overhead (index {b:.0f} -> {j:.0f}, {100 * (b - j) / b:.1f}%)", loc="left")
    save(fig, out, "s4_unixbench")


def fig_idle_mg(res, out):
    """MemGuard on an idle root (pi_mg_idle.sh): guest task time vs budget per guest/harness."""
    series = [  # (dir suffix, label, colour)
        ("attr", "coloured, 768 KB", "#1baf7a"),
        ("tmpfs-newguard-irqmon", "coloured, 768 KB, quiet harness", "#4a1d96"),
        ("ws512", "coloured, 512 KB", "#d6336c"),
        ("ws256", "coloured, 256 KB", "#eb6834"),
        ("plain", "uncoloured, 768 KB", "#2a78d6"),
    ]
    series = [s for s in series if (res / f"extra-e4-idle-colhog-{s[0]}" / "runs.csv").exists()]
    if not series:
        return
    budgets = [0, 20000, 5000, 1000, 500]
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.6))
    for suffix, label, colour in series:
        rows = read_runs(res / f"extra-e4-idle-colhog-{suffix}")
        for ax, key in zip(axes, ("exe_avg_ns", "exe_max_ns")):
            pts = [(x, c[key] / 1000) for x, b in enumerate(budgets)
                   if (c := combined(rows, load=f"idle-{b}"))]
            ax.plot(*zip(*pts), "-o", color=colour, linewidth=2, markersize=4, label=label)
    for ax, title in zip(axes, ("Control task time, average (us)", "Control task time, worst period (us)")):
        ax.set_xticks(range(len(budgets)), ["off"] + [f"{b}" for b in budgets[1:]])
        ax.set_xlabel("MemGuard budget on the idle root (L2 refills per core per ms)")
        ax.set_title(title, loc="left")
        ax.set_ylim(bottom=0)
    deadline(axes[1])
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=3, bbox_to_anchor=(0.5, -0.12), fontsize=8)
    fig.suptitle("MemGuard on an idle root: guest cost depends on its cache share", x=0.01, y=1.02,
                 ha="left", fontweight="bold")
    save(fig, out, "e4_idle_root")


def fig_root_tput(res, out):
    """Root-cell throughput under MemGuard (pi_root_tput.sh), one panel per root colouring."""
    dirs = [(d, t) for d, t in (("root-tput-colhog", CONFIGS[2][1]), ("root-tput-colkern", CONFIGS[3][1]))
            if (res / d / "tput.txt").exists()]
    if not dirs:
        return
    budgets = [0, 20000, 5000, 1000]
    fig, axes = plt.subplots(1, len(dirs), figsize=(5 * len(dirs), 3.6), sharey=True, squeeze=False)
    for ax, (d, title) in zip(axes[0], dirs):
        per = analyze.root_tput(res / d / "tput.txt")
        for load in ["cache", "stream", "vm"]:
            off = analyze.mean(per.get((load, 0), []))
            pts = [(x, 100 * v / off) for x, b in enumerate(budgets)
                   if off and (v := analyze.mean(per.get((load, b), [])))]
            if pts:
                ax.plot(*zip(*pts), "-o", color=LOAD_COLOURS[load], linewidth=2, markersize=5,
                        label=f"root: {load}")
        ax.set_xticks(range(len(budgets)), ["off"] + [f"{b}" for b in budgets[1:]])
        ax.set_ylim(0, 110)
        ax.set_xlabel("MemGuard budget (L2 refills per root core per ms)")
        ax.set_title(title, loc="left")
    axes[0][0].set_ylabel("Root stressor throughput (% of off)")
    axes[0][0].legend(fontsize=8, loc="lower left")
    fig.suptitle("E4: cost of MemGuard for the root cell", x=0.01, y=1.02, ha="left",
                 fontweight="bold")
    save(fig, out, "e4_root_throughput")


def fig_compare(res_a, res_b, out):
    """Default (ondemand) vs fixed-frequency campaign, S3 per load."""
    loads = ["idle", "cache", "stream", "vm"]
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.6), sharey=True)
    for ax, (cfg, title) in zip(axes, (("plain", CONFIGS[0][1]), ("colhog", CONFIGS[2][1]))):
        for i, (res, label, colour) in enumerate(((res_a, "default frequency (ondemand)", INK2),
                                                  (res_b, "fixed 2.4 GHz", CONFIGS[0][2]))):
            rows = main_s3(res, cfg)
            xs, ys = [], []
            for g, load in enumerate(loads):
                if (c := combined(rows, load=load)):
                    xs.append(g + (i - 0.5) * 0.36)
                    ys.append(c["exe_avg_ns"] / 1000)
            ax.bar(xs, ys, width=0.36, color=colour, label=label, edgecolor=SURFACE, linewidth=1)
            for x, y in zip(xs, ys):
                ax.annotate(f"{y:.0f}", (x, y), xytext=(0, 2), textcoords="offset points",
                            ha="center", color=INK2, fontsize=7)
        deadline(ax, left=True)
        ax.set_xticks(range(len(loads)), loads)
        ax.set_xlabel("Root-cell load (3 cores)")
        ax.set_title(title, loc="left")
    axes[0].set_ylabel("Control task time (avg, us)")
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=2, bbox_to_anchor=(0.5, -0.08))
    fig.suptitle("S3 at default vs fixed CPU frequency", x=0.01, y=1.02, ha="left",
                 fontweight="bold")
    save(fig, out, "compare_frequency")


def main(res):
    runs = {d: read_runs(res / d) for d, _, _ in CONFIGS}
    out = res / "figures"
    fig_s3(res, runs, out)
    fig_s2(res, runs, out)
    fig_extras(res, out)
    fig_root_tput(res, out)
    fig_idle_mg(res, out)
    fig_s4(res, out)


if __name__ == "__main__":
    if len(sys.argv) == 5 and sys.argv[1] == "--compare":
        # plots.py --compare <default-campaign> <fixed-campaign> <output-dir>
        fig_compare(Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]))
    else:
        main(Path(sys.argv[1]))
