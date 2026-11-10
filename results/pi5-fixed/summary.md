# Pi 5 results: thesis scenarios S1-S4

## S1: baseline, root cell idle

| Config | Runs | Lat min/avg/max (us) | Lat >100 us | Task avg/max (us) | Resp max (us) | Resp >100 us |
|---|---|---|---|---|---|---|
| Spatial isolation only (no colouring) | 3 | 0.28 / 0.30 / 2.13 | 0.000% | 13.91 / 156.89 | 157.80 | 0.009% |
| Guest coloured 8/32, root unrestricted | 1 | 0.30 / 0.30 / 1.07 | 0.000% | 20.69 / 144.74 | 145.09 | 0.343% |
| Guest coloured 8/32, root kept out of guest colours | 1 | 0.30 / 0.30 / 1.28 | 0.000% | 20.54 / 174.87 | 175.26 | 0.312% |
| Guest coloured 8/32, root coloured by the kernel | 1 | 0.30 / 0.30 / 6.04 | 0.000% | 20.70 / 449.72 | 453.67 | 0.310% |
| Guest coloured 8/32, root coloured by the kernel, compaction off | 3 | 0.30 / 0.30 / 7.74 | 0.000% | 22.52 / 170.50 | 171.06 | 0.562% |

## S3: targeted memory interference (3 root cores), per load

Per period: task = pointer-chase control task; L3 refills and bus accesses are PMU counts on the guest CPU.

| Load | Config | Task avg/max (us) | Resp max (us) | Resp >100 us | Lat max (us) | L3 refills/period | Bus accesses/period |
|---|---|---|---|---|---|---|---|
| idle | Spatial isolation only (no colouring) | 13.93 / 143.39 | 143.81 | 0.01% | 1.20 | 7.5 | 6379 |
| idle | Guest coloured 8/32, root unrestricted | 20.74 / 140.13 | 140.50 | 0.38% | 1.67 | 53.6 | 8259 |
| idle | Guest coloured 8/32, root kept out of guest colours | 20.45 / 146.02 | 146.37 | 0.30% | 6.80 | 50.1 | 8249 |
| idle | Guest coloured 8/32, root coloured by the kernel | 20.34 / 365.93 | 369.59 | 0.22% | 4.20 | 49.5 | 8246 |
| idle | Guest coloured 8/32, root coloured by the kernel, compaction off | 22.51 / 148.61 | 149.19 | 0.61% | 1.94 | 74.3 | 8248 |
| cache | Spatial isolation only (no colouring) | 379.01 / 588.05 | 594.48 | 99.29% | 16.72 | 874.5 | 7557 |
| cache | Guest coloured 8/32, root unrestricted | 439.03 / 586.72 | 591.87 | 99.88% | 22.26 | 1025.8 | 8295 |
| cache | Guest coloured 8/32, root kept out of guest colours | 232.44 / 554.92 | 558.96 | 89.36% | 10.96 | 469.0 | 8277 |
| cache | Guest coloured 8/32, root coloured by the kernel | 180.32 / 554.91 | 561.46 | 74.52% | 12.44 | 300.6 | 8296 |
| cache | Guest coloured 8/32, root coloured by the kernel, compaction off | 188.66 / 526.55 | 531.15 | 71.90% | 19.39 | 347.6 | 8295 |
| stream | Spatial isolation only (no colouring) | 386.93 / 477.57 | 482.61 | 100.00% | 8.44 | 1025.8 | 8468 |
| stream | Guest coloured 8/32, root unrestricted | 387.72 / 503.39 | 509.37 | 99.96% | 12.39 | 1027.3 | 8456 |
| stream | Guest coloured 8/32, root kept out of guest colours | 306.99 / 415.35 | 420.43 | 100.00% | 9.46 | 790.3 | 8293 |
| stream | Guest coloured 8/32, root coloured by the kernel | 212.02 / 630.52 | 635.80 | 100.00% | 18.72 | 461.3 | 8302 |
| stream | Guest coloured 8/32, root coloured by the kernel, compaction off | 214.21 / 412.33 | 416.69 | 99.98% | 16.30 | 489.6 | 8290 |
| memcpy | Spatial isolation only (no colouring) | 13.91 / 110.56 | 111.20 | 0.00% | 1.89 | 7.3 | 6365 |
| memcpy | Guest coloured 8/32, root unrestricted | 21.27 / 145.07 | 145.59 | 0.43% | 1.69 | 59.4 | 8251 |
| memcpy | Guest coloured 8/32, root kept out of guest colours | 20.91 / 151.91 | 152.37 | 0.29% | 0.89 | 55.2 | 8246 |
| memcpy | Guest coloured 8/32, root coloured by the kernel | 20.66 / 640.67 | 647.87 | 0.09% | 7.20 | 53.0 | 8238 |
| memcpy | Guest coloured 8/32, root coloured by the kernel, compaction off | 23.40 / 162.09 | 162.41 | 0.42% | 2.42 | 84.4 | 8240 |
| vm | Spatial isolation only (no colouring) | 482.69 / 741.87 | 747.59 | 96.34% | 15.93 | 994.7 | 8216 |
| vm | Guest coloured 8/32, root unrestricted | 496.60 / 753.44 | 758.85 | 99.91% | 14.41 | 1026.8 | 8356 |
| vm | Guest coloured 8/32, root kept out of guest colours | 374.80 / 682.87 | 687.91 | 91.69% | 17.55 | 725.6 | 8230 |
| vm | Guest coloured 8/32, root coloured by the kernel | 334.04 / 671.57 | 677.17 | 89.82% | 17.46 | 561.5 | 8259 |
| vm | Guest coloured 8/32, root coloured by the kernel, compaction off | 321.01 / 637.81 | 642.48 | 90.04% | 16.87 | 587.6 | 8255 |
| pwalk | Spatial isolation only (no colouring) | 15.24 / 113.13 | 113.74 | 0.02% | 2.89 | 21.8 | 6375 |
| pwalk | Guest coloured 8/32, root unrestricted | 24.32 / 157.26 | 157.78 | 0.76% | 1.61 | 94.7 | 8253 |
| pwalk | Guest coloured 8/32, root kept out of guest colours | 23.80 / 135.44 | 135.78 | 0.64% | 6.83 | 88.8 | 8247 |
| pwalk | Guest coloured 8/32, root coloured by the kernel | 22.12 / 584.07 | 587.44 | 0.30% | 7.20 | 69.0 | 8238 |
| pwalk | Guest coloured 8/32, root coloured by the kernel, compaction off | 25.18 / 168.65 | 169.56 | 0.79% | 3.15 | 103.8 | 8239 |

## S2: 100 stress-ng stressors x 30 s on the root cell

### Spatial isolation only (no colouring)

300 stressor windows in 3 cycle(s) (297 exited 0). Over all periods: latency >100 us 0.000%, response >100 us 29.645%, worst latency 35.92 us, worst task time 949.54 us, worst response 957.41 us.

Top 20 stressors by response-time deadline misses:

| Stressor | Resp >100 us | Task avg/max (us) | Lat max (us) | L3 refills/period |
|---|---|---|---|---|
| stream | 100.00% | 379.43 / 466.56 | 18.18 | 1022.0 |
| far-branch | 100.00% | 111.82 / 150.59 | 1.78 | 1043.3 |
| prefetch | 99.99% | 127.69 / 349.04 | 18.05 | 1041.5 |
| tree | 99.99% | 130.37 / 655.44 | 8.00 | 1033.0 |
| llc-affinity | 99.96% | 333.09 / 636.87 | 18.61 | 1040.4 |
| radixsort | 99.95% | 134.38 / 635.00 | 15.04 | 1033.5 |
| vm-rw | 99.95% | 506.78 / 568.46 | 10.74 | 1023.1 |
| stack | 99.95% | 195.48 / 478.41 | 10.72 | 1030.6 |
| mergesort | 99.94% | 272.82 / 646.28 | 13.02 | 1028.2 |
| bad-altstack | 99.91% | 117.66 / 210.28 | 15.13 | 960.0 |
| cachehammer | 99.88% | 141.19 / 221.61 | 8.35 | 1030.5 |
| randlist | 99.87% | 227.05 / 374.30 | 8.96 | 1034.0 |
| tsearch | 99.85% | 114.16 / 226.33 | 4.70 | 1027.2 |
| judy | 99.85% | 122.80 / 495.87 | 11.39 | 1025.9 |
| matrix-3d | 99.83% | 506.93 / 889.28 | 35.92 | 919.6 |
| ptr-chase | 99.83% | 126.97 / 605.81 | 12.46 | 1009.2 |
| malloc | 99.74% | 143.00 / 388.41 | 5.63 | 1026.2 |
| memfd | 99.63% | 369.53 / 534.91 | 8.81 | 1028.1 |
| jpeg | 99.63% | 108.67 / 172.56 | 7.18 | 996.9 |
| lockbus | 99.37% | 104.78 / 217.44 | 3.54 | 889.9 |

### Guest coloured 8/32, root kept out of guest colours

300 stressor windows in 3 cycle(s) (299 exited 0). Over all periods: latency >100 us 0.000%, response >100 us 29.162%, worst latency 43.85 us, worst task time 997.52 us, worst response 1004.28 us.

Top 20 stressors by response-time deadline misses:

| Stressor | Resp >100 us | Task avg/max (us) | Lat max (us) | L3 refills/period |
|---|---|---|---|---|
| matrix-3d | 100.00% | 464.23 / 880.05 | 43.85 | 796.3 |
| vm-rw | 100.00% | 513.11 / 586.67 | 10.30 | 1018.3 |
| memfd | 100.00% | 371.46 / 574.89 | 13.02 | 1001.2 |
| stream | 100.00% | 353.58 / 459.96 | 8.57 | 928.4 |
| stack | 100.00% | 194.45 / 278.04 | 5.85 | 1028.7 |
| opcode | 100.00% | 137.52 / 201.89 | 4.94 | 1025.1 |
| llc-affinity | 99.97% | 265.57 / 594.89 | 19.85 | 816.0 |
| remap | 99.84% | 114.10 / 313.65 | 4.55 | 996.1 |
| ptr-chase | 99.82% | 120.20 / 406.81 | 12.33 | 953.8 |
| tree | 99.79% | 127.46 / 663.24 | 15.59 | 1003.5 |
| bad-altstack | 99.77% | 128.45 / 208.94 | 3.87 | 1026.9 |
| randlist | 99.72% | 229.41 / 380.28 | 7.92 | 1027.8 |
| mergesort | 99.26% | 245.36 / 599.15 | 17.94 | 894.7 |
| vm-addr | 98.11% | 495.22 / 997.52 | 30.70 | 856.0 |
| tlb-shootdown | 97.59% | 308.17 / 642.00 | 12.39 | 920.8 |
| vm | 97.37% | 478.75 / 706.41 | 15.80 | 995.1 |
| numa | 97.34% | 292.47 / 750.92 | 12.41 | 1005.2 |
| radixsort | 96.54% | 121.93 / 635.17 | 14.22 | 990.9 |
| vm-segv | 95.84% | 133.21 / 266.39 | 7.91 | 979.7 |
| malloc | 95.11% | 132.77 / 466.26 | 5.17 | 968.6 |

### Guest coloured 8/32, root coloured by the kernel

300 stressor windows in 3 cycle(s) (300 exited 0). Over all periods: latency >100 us 0.000%, response >100 us 19.189%, worst latency 32.85 us, worst task time 795.61 us, worst response 804.81 us.

Top 20 stressors by response-time deadline misses:

| Stressor | Resp >100 us | Task avg/max (us) | Lat max (us) | L3 refills/period |
|---|---|---|---|---|
| stream | 100.00% | 237.62 / 611.28 | 10.31 | 549.6 |
| bad-altstack | 100.00% | 124.86 / 520.76 | 11.78 | 1008.4 |
| matrix-3d | 99.96% | 251.06 / 694.41 | 32.85 | 404.9 |
| vm-segv | 99.94% | 129.73 / 428.96 | 15.43 | 979.1 |
| memfd | 99.91% | 300.20 / 474.28 | 10.98 | 822.7 |
| vm-rw | 99.89% | 443.19 / 547.26 | 21.74 | 830.2 |
| llc-affinity | 99.85% | 204.30 / 522.74 | 19.63 | 562.5 |
| opcode | 99.48% | 133.84 / 352.28 | 15.05 | 1007.8 |
| stack | 99.44% | 145.28 / 616.02 | 7.70 | 740.4 |
| memthrash | 98.44% | 189.41 / 728.20 | 14.07 | 926.3 |
| tlb-shootdown | 98.02% | 288.82 / 674.46 | 11.65 | 596.1 |
| malloc | 92.21% | 123.90 / 447.72 | 14.61 | 882.7 |
| vm | 87.68% | 330.08 / 644.17 | 16.35 | 571.4 |
| numa | 86.52% | 233.56 / 609.46 | 13.00 | 763.9 |
| mergesort | 83.29% | 189.49 / 581.63 | 13.72 | 514.3 |
| vm-addr | 77.49% | 247.71 / 744.31 | 17.44 | 306.6 |
| cache | 69.78% | 179.25 / 555.55 | 13.54 | 304.5 |
| remap | 64.56% | 106.39 / 410.00 | 11.81 | 920.4 |
| randlist | 64.33% | 124.21 / 362.19 | 16.20 | 511.0 |
| memrate | 63.72% | 140.52 / 795.61 | 9.61 | 733.0 |

### Guest coloured 8/32, root coloured by the kernel, compaction off

300 stressor windows in 3 cycle(s) (300 exited 0). Over all periods: latency >100 us 0.000%, response >100 us 18.804%, worst latency 46.19 us, worst task time 755.98 us, worst response 765.28 us.

Top 20 stressors by response-time deadline misses:

| Stressor | Resp >100 us | Task avg/max (us) | Lat max (us) | L3 refills/period |
|---|---|---|---|---|
| bad-altstack | 100.00% | 126.93 / 209.72 | 4.24 | 1009.6 |
| stream | 99.99% | 274.80 / 403.69 | 21.13 | 691.5 |
| matrix-3d | 99.98% | 285.13 / 648.52 | 46.19 | 493.1 |
| memfd | 99.97% | 300.77 / 452.48 | 15.24 | 838.8 |
| vm-segv | 99.86% | 127.35 / 238.54 | 7.33 | 972.9 |
| vm-rw | 99.80% | 421.06 / 505.50 | 12.85 | 856.8 |
| llc-affinity | 99.64% | 220.83 / 524.50 | 22.55 | 660.3 |
| opcode | 99.39% | 133.39 / 231.96 | 6.68 | 1010.6 |
| memthrash | 97.70% | 186.00 / 755.98 | 11.46 | 921.8 |
| tlb-shootdown | 95.57% | 244.41 / 548.94 | 12.74 | 575.1 |
| malloc | 92.91% | 124.95 / 332.78 | 15.31 | 894.6 |
| vm | 88.10% | 343.30 / 627.76 | 16.81 | 636.7 |
| numa | 83.35% | 219.22 / 548.30 | 10.55 | 752.7 |
| cache | 82.28% | 207.17 / 548.74 | 11.17 | 383.7 |
| vm-addr | 76.19% | 248.83 / 716.89 | 13.81 | 334.0 |
| memrate | 70.42% | 152.08 / 683.57 | 10.00 | 771.4 |
| stack | 66.66% | 109.96 / 262.57 | 5.68 | 579.2 |
| mergesort | 58.43% | 148.59 / 519.70 | 12.17 | 405.8 |
| randlist | 56.06% | 117.02 / 359.30 | 8.39 | 480.9 |
| remap | 53.14% | 103.64 / 302.78 | 4.70 | 908.4 |

### Root coloured by the kernel, compaction off, MemGuard 1000 on the root

300 stressor windows in 3 cycle(s) (300 exited 0). Over all periods: latency >100 us 0.000%, response >100 us 0.073%, worst latency 9.72 us, worst task time 556.92 us, worst response 561.42 us.

Top 20 stressors by response-time deadline misses:

| Stressor | Resp >100 us | Task avg/max (us) | Lat max (us) | L3 refills/period |
|---|---|---|---|---|
| vm | 3.52% | 54.82 / 556.92 | 8.00 | 363.6 |
| cache | 1.60% | 34.81 / 316.28 | 6.02 | 190.5 |
| memfd | 0.96% | 63.73 / 159.52 | 7.57 | 547.1 |
| stack | 0.31% | 49.79 / 124.37 | 1.93 | 390.2 |
| mergesort | 0.24% | 40.75 / 219.33 | 7.92 | 271.1 |
| memthrash | 0.20% | 58.84 / 237.17 | 5.33 | 500.6 |
| bitonicsort | 0.11% | 40.22 / 168.65 | 8.91 | 274.2 |
| memrate | 0.11% | 62.94 / 125.69 | 5.17 | 548.8 |
| vm-addr | 0.08% | 33.49 / 527.98 | 9.72 | 203.0 |
| llc-affinity | 0.07% | 30.89 / 138.31 | 2.54 | 168.8 |
| stream | 0.03% | 42.45 / 141.76 | 3.02 | 313.9 |
| tlb-shootdown | 0.01% | 49.05 / 335.33 | 4.17 | 391.3 |
| matrix-3d | 0.01% | 33.18 / 110.61 | 3.04 | 200.6 |
| shellsort | 0.00% | 38.64 / 112.61 | 4.50 | 262.9 |
| malloc | 0.00% | 59.20 / 97.98 | 1.00 | 502.6 |
| qsort | 0.00% | 37.48 / 94.78 | 5.11 | 249.2 |
| lockbus | 0.00% | 40.97 / 86.35 | 0.96 | 280.8 |
| bsearch | 0.00% | 26.75 / 83.00 | 0.91 | 124.4 |
| opcode | 0.00% | 70.94 / 82.65 | 0.87 | 651.7 |
| randlist | 0.00% | 42.48 / 81.74 | 1.11 | 313.9 |

## S4: UnixBench on the root cell

| Copies | Plain Linux (3 CPUs, no hypervisor) | Jailhouse root cell | Overhead | Root-colour kernel root cell | Overhead |
|---|---|---|---|---|---|
| 1 | 1523.0 | 1473.5 | 3.3% | 1459.0 | 4.2% |
| 3 | 3389.8 | 3263.1 | 3.7% | 3275.2 | 3.4% |

Per test (index, 3 copies):

| Test | Plain | Jailhouse | Overhead | Root-colour kernel | Overhead |
|---|---|---|---|---|---|
| Dhrystone 2 using register variables | 9057.2 | 9055.7 | 0.0% | 9038.9 | 0.2% |
| Double-Precision Whetstone | 3818.4 | 3815.3 | 0.1% | 3815.2 | 0.1% |
| Execl Throughput | 2588.5 | 2539.1 | 1.9% | 2536.4 | 2.0% |
| File Copy 1024 bufsize 2000 maxblocks | 4206.7 | 3971.0 | 5.6% | 4234.9 | -0.7% |
| File Copy 256 bufsize 500 maxblocks | 5156.2 | 5133.2 | 0.4% | 4993.0 | 3.2% |
| File Copy 4096 bufsize 8000 maxblocks | 2962.9 | 3188.7 | -7.6% | 3288.8 | -11.0% |
| Pipe Throughput | 3515.6 | 3517.7 | -0.1% | 3547.8 | -0.9% |
| Pipe-based Context Switching | 1462.5 | 1101.0 | 24.7% | 1297.2 | 11.3% |
| Process Creation | 1752.7 | 1639.8 | 6.4% | 1290.8 | 26.4% |
| Shell Scripts (1 concurrent) | 4820.8 | 4510.1 | 6.4% | 4677.3 | 3.0% |
| Shell Scripts (8 concurrent) | 4396.3 | 4254.9 | 3.2% | 4321.9 | 1.7% |
| System Call Overhead | 2094.7 | 2096.8 | -0.1% | 2086.2 | 0.4% |

## Follow-up experiments

e1 = colour-share sweep, e2 = working-set sweep, e3 = 2+2 core split, e4 = MemGuard on the root cores (budget = L2 refills per core per 1 ms).

| Config | Load | Runs | Task avg/max (us) | Resp >100 us | Lat max (us) | L3 refills/period | Bus accesses/period |
|---|---|---|---|---|---|---|---|
| e1-col12 | idle | 2 | 16.61 / 245.20 | 0.16% | 3.06 | 13.6 | 7877 |
| e1-col12 | cache | 2 | 224.07 / 543.50 | 69.83% | 17.48 | 461.2 | 7609 |
| e1-col12 | stream | 2 | 283.58 / 424.91 | 100.00% | 8.17 | 728.7 | 7651 |
| e1-col12 | vm | 2 | 382.51 / 633.22 | 91.98% | 19.70 | 729.6 | 7596 |
| e1-col16 | idle | 2 | 14.08 / 101.30 | 0.00% | 1.28 | 5.8 | 6357 |
| e1-col16 | cache | 2 | 290.08 / 562.92 | 86.78% | 11.63 | 638.4 | 6701 |
| e1-col16 | stream | 2 | 234.06 / 411.67 | 100.00% | 16.91 | 591.6 | 6397 |
| e1-col16 | vm | 2 | 306.95 / 597.61 | 79.22% | 13.91 | 604.6 | 6854 |
| e1-col8 | idle | 2 | 20.59 / 138.37 | 0.31% | 1.61 | 51.8 | 8257 |
| e1-col8 | cache | 2 | 237.37 / 565.30 | 96.52% | 13.41 | 496.7 | 8271 |
| e1-col8 | stream | 2 | 264.42 / 416.69 | 100.00% | 20.33 | 660.4 | 8213 |
| e1-col8 | vm | 2 | 383.41 / 645.39 | 94.50% | 15.59 | 751.0 | 8206 |
| e2-ws1024-colhog | idle | 1 | 56.55 / 136.26 | 0.53% | 0.93 | 478.4 | 8335 |
| e2-ws1024-colhog | cache | 1 | 337.77 / 552.61 | 98.94% | 16.57 | 743.9 | 8373 |
| e2-ws1024-colhog | stream | 1 | 288.86 / 417.57 | 100.00% | 7.98 | 743.3 | 8394 |
| e2-ws1024-plain | idle | 1 | 16.19 / 130.09 | 0.13% | 1.07 | 12.5 | 7894 |
| e2-ws1024-plain | cache | 1 | 428.03 / 603.80 | 99.72% | 10.31 | 985.1 | 8157 |
| e2-ws1024-plain | stream | 1 | 380.46 / 456.61 | 100.00% | 13.15 | 1041.9 | 8538 |
| e2-ws256-colhog | idle | 1 | 6.09 / 74.63 | 0.00% | 0.80 | 1.8 | 317 |
| e2-ws256-colhog | cache | 1 | 100.74 / 481.11 | 57.02% | 11.02 | 218.4 | 1980 |
| e2-ws256-colhog | stream | 1 | 104.31 / 352.19 | 48.22% | 8.13 | 269.1 | 2726 |
| e2-ws256-plain | idle | 1 | 5.68 / 37.52 | 0.00% | 0.87 | 0.7 | 13 |
| e2-ws256-plain | cache | 1 | 201.92 / 581.39 | 63.07% | 19.59 | 422.5 | 3422 |
| e2-ws256-plain | stream | 1 | 347.61 / 454.81 | 100.00% | 8.43 | 936.3 | 8393 |
| e2-ws512-colhog | idle | 1 | 17.31 / 117.70 | 0.07% | 1.15 | 10.8 | 8193 |
| e2-ws512-colhog | cache | 1 | 176.23 / 557.61 | 73.93% | 11.65 | 285.8 | 7906 |
| e2-ws512-colhog | stream | 1 | 216.25 / 387.44 | 100.00% | 18.46 | 518.0 | 7574 |
| e2-ws512-plain | idle | 1 | 6.35 / 76.07 | 0.00% | 0.91 | 3.0 | 454 |
| e2-ws512-plain | cache | 1 | 338.86 / 606.17 | 75.99% | 13.85 | 748.1 | 6075 |
| e2-ws512-plain | stream | 1 | 371.36 / 457.87 | 100.00% | 21.24 | 999.1 | 8522 |
| e3-2c-colhog | idle | 2 | 20.29 / 126.91 | 0.33% | 1.24 | 47.5 | 8251 |
| e3-2c-colhog | cache | 2 | 227.22 / 536.59 | 94.29% | 10.13 | 467.6 | 8271 |
| e3-2c-colhog | stream | 2 | 192.76 / 443.15 | 99.93% | 7.87 | 487.9 | 8271 |
| e3-2c-colhog | vm | 2 | 234.82 / 597.02 | 71.87% | 12.22 | 535.2 | 8265 |
| e3-2c-colhog | pwalk | 2 | 23.17 / 121.69 | 0.50% | 0.81 | 82.4 | 8249 |
| e3-2c-plain | idle | 2 | 13.79 / 156.61 | 0.01% | 1.35 | 6.0 | 6379 |
| e3-2c-plain | cache | 2 | 339.23 / 609.80 | 98.68% | 10.46 | 822.6 | 7306 |
| e3-2c-plain | stream | 2 | 337.20 / 414.06 | 100.00% | 15.67 | 992.5 | 8090 |
| e3-2c-plain | vm | 2 | 275.38 / 653.61 | 62.38% | 11.54 | 708.6 | 7265 |
| e3-2c-plain | pwalk | 2 | 14.92 / 76.92 | 0.00% | 11.52 | 18.6 | 6369 |
| e4-idle-colhog | idle-0 | 2 | 20.59 / 142.13 | 0.39% | 1.50 | 53.4 | 8247 |
| e4-idle-colhog | idle-20000 | 2 | 20.78 / 125.56 | 0.46% | 3.33 | 55.6 | 8247 |
| e4-idle-colhog | idle-5000 | 2 | 21.51 / 113.78 | 0.01% | 0.76 | 64.7 | 8245 |
| e4-idle-colhog | idle-1000 | 2 | 24.84 / 86.02 | 0.00% | 0.83 | 104.5 | 8245 |
| e4-idle-colhog | idle-500 | 2 | 26.37 / 74.61 | 0.00% | 0.83 | 122.7 | 8246 |
| e4-idle-colhog-attr | idle-0 | 2 | 20.82 / 147.22 | 0.38% | 1.65 | 54.5 | 8242 |
| e4-idle-colhog-attr | idle-20000 | 2 | 20.76 / 185.31 | 0.42% | 1.94 | 53.8 | 8242 |
| e4-idle-colhog-attr | idle-5000 | 2 | 21.83 / 112.31 | 0.00% | 0.83 | 67.0 | 8242 |
| e4-idle-colhog-attr | idle-1000 | 2 | 24.80 / 84.48 | 0.00% | 0.80 | 102.4 | 8242 |
| e4-idle-colhog-attr | idle-500 | 2 | 26.31 / 71.35 | 0.00% | 0.80 | 120.2 | 8242 |
| e4-idle-colhog-count | idle-0 | 2 | 20.90 / 147.33 | 0.40% | 1.67 | 56.2 | 8249 |
| e4-idle-colhog-count | idle-20000 | 2 | 20.95 / 134.59 | 0.45% | 1.28 | 56.7 | 8249 |
| e4-idle-colhog-count | idle-5000 | 2 | 21.98 / 129.89 | 0.42% | 12.39 | 68.2 | 8248 |
| e4-idle-colhog-count | idle-1000 | 2 | 24.87 / 85.19 | 0.00% | 0.74 | 103.9 | 8249 |
| e4-idle-colhog-count | idle-500 | 2 | 26.41 / 74.61 | 0.00% | 0.80 | 122.2 | 8249 |
| e4-idle-colhog-plain | idle-0 | 2 | 13.97 / 100.56 | 0.00% | 1.09 | 8.1 | 6372 |
| e4-idle-colhog-plain | idle-20000 | 2 | 13.97 / 99.22 | 0.00% | 1.78 | 8.2 | 6371 |
| e4-idle-colhog-plain | idle-5000 | 2 | 14.10 / 72.57 | 0.00% | 3.11 | 9.5 | 6367 |
| e4-idle-colhog-plain | idle-1000 | 2 | 13.99 / 36.39 | 0.00% | 3.06 | 8.3 | 6353 |
| e4-idle-colhog-plain | idle-500 | 2 | 13.85 / 24.30 | 0.00% | 0.87 | 6.5 | 6351 |
| e4-idle-colhog-tmpfs | idle-0 | 1 | 20.77 / 133.59 | 0.40% | 1.20 | 54.8 | 8246 |
| e4-idle-colhog-tmpfs | idle-20000 | 1 | 20.82 / 137.57 | 0.37% | 0.67 | 55.7 | 8247 |
| e4-idle-colhog-tmpfs | idle-5000 | 1 | 21.82 / 99.17 | 0.00% | 0.70 | 67.6 | 8244 |
| e4-idle-colhog-tmpfs | idle-1000 | 1 | 24.99 / 84.78 | 0.00% | 0.61 | 105.3 | 8245 |
| e4-idle-colhog-tmpfs | idle-500 | 1 | 26.29 / 71.19 | 0.00% | 0.63 | 120.8 | 8245 |
| e4-idle-colhog-tmpfs-newguard | idle-0 | 1 | 19.43 / 120.81 | 0.10% | 1.00 | 40.4 | 8242 |
| e4-idle-colhog-tmpfs-newguard | idle-20000 | 1 | 19.51 / 113.50 | 0.09% | 0.85 | 41.3 | 8244 |
| e4-idle-colhog-tmpfs-newguard | idle-5000 | 1 | 19.64 / 100.37 | 0.00% | 0.59 | 43.1 | 8243 |
| e4-idle-colhog-tmpfs-newguard | idle-1000 | 1 | 20.43 / 82.87 | 0.00% | 0.50 | 52.3 | 8242 |
| e4-idle-colhog-tmpfs-newguard | idle-500 | 1 | 20.70 / 63.94 | 0.00% | 0.72 | 55.5 | 8240 |
| e4-idle-colhog-tmpfs-newguard-irqmon | idle-0 | 1 | 19.19 / 105.54 | 0.01% | 0.50 | 37.5 | 8239 |
| e4-idle-colhog-tmpfs-newguard-irqmon | idle-20000 | 1 | 19.38 / 103.89 | 0.01% | 0.59 | 39.6 | 8239 |
| e4-idle-colhog-tmpfs-newguard-irqmon | idle-5000 | 1 | 19.43 / 99.80 | 0.00% | 0.50 | 40.3 | 8240 |
| e4-idle-colhog-tmpfs-newguard-irqmon | idle-1000 | 1 | 19.64 / 71.91 | 0.00% | 0.81 | 42.8 | 8240 |
| e4-idle-colhog-tmpfs-newguard-irqmon | idle-500 | 1 | 19.60 / 56.83 | 0.00% | 0.50 | 42.3 | 8237 |
| e4-idle-colhog-tmpfs-nocompact | idle-0 | 1 | 20.61 / 127.22 | 0.39% | 1.11 | 52.7 | 8242 |
| e4-idle-colhog-tmpfs-nocompact | idle-20000 | 1 | 20.75 / 141.70 | 0.45% | 1.50 | 54.2 | 8242 |
| e4-idle-colhog-tmpfs-nocompact | idle-5000 | 1 | 21.88 / 138.87 | 0.68% | 9.39 | 66.3 | 8241 |
| e4-idle-colhog-tmpfs-nocompact | idle-1000 | 1 | 25.21 / 93.42 | 0.00% | 1.54 | 105.0 | 8241 |
| e4-idle-colhog-tmpfs-nocompact | idle-500 | 1 | 26.68 / 76.11 | 0.00% | 0.57 | 122.6 | 8240 |
| e4-idle-colhog-tmpfs-noguard | idle-0 | 1 | 19.49 / 127.28 | 0.15% | 0.72 | 40.5 | 8245 |
| e4-idle-colhog-tmpfs-noguard | idle-20000 | 1 | 19.25 / 122.98 | 0.12% | 0.67 | 37.7 | 8245 |
| e4-idle-colhog-tmpfs-noguard | idle-5000 | 1 | 19.38 / 117.98 | 0.11% | 0.54 | 39.1 | 8246 |
| e4-idle-colhog-tmpfs-noguard | idle-1000 | 1 | 20.09 / 78.26 | 0.00% | 0.74 | 47.6 | 8244 |
| e4-idle-colhog-tmpfs-noguard | idle-500 | 1 | 20.34 / 63.92 | 0.00% | 0.74 | 50.7 | 8244 |
| e4-idle-colhog-ws256 | idle-0 | 2 | 6.26 / 120.13 | 0.00% | 5.31 | 2.3 | 421 |
| e4-idle-colhog-ws256 | idle-20000 | 2 | 6.21 / 52.81 | 0.00% | 1.04 | 1.8 | 416 |
| e4-idle-colhog-ws256 | idle-5000 | 2 | 6.29 / 43.35 | 0.00% | 13.55 | 2.3 | 444 |
| e4-idle-colhog-ws256 | idle-1000 | 2 | 6.39 / 20.91 | 0.00% | 0.80 | 3.0 | 478 |
| e4-idle-colhog-ws256 | idle-500 | 2 | 6.41 / 15.63 | 0.00% | 0.70 | 3.1 | 485 |
| e4-idle-colhog-ws512 | idle-0 | 2 | 16.09 / 114.76 | 0.03% | 1.65 | 7.2 | 8192 |
| e4-idle-colhog-ws512 | idle-20000 | 2 | 16.11 / 107.81 | 0.00% | 1.20 | 7.5 | 8190 |
| e4-idle-colhog-ws512 | idle-5000 | 2 | 16.34 / 72.41 | 0.00% | 0.96 | 10.6 | 8184 |
| e4-idle-colhog-ws512 | idle-1000 | 2 | 16.01 / 40.83 | 0.00% | 0.81 | 6.3 | 8169 |
| e4-idle-colhog-ws512 | idle-500 | 2 | 15.91 / 29.24 | 0.00% | 0.65 | 4.9 | 8163 |
| e4-mg1000-colhog | idle | 5 | 25.45 / 89.37 | 0.00% | 1.00 | 111.5 | 8248 |
| e4-mg1000-colhog | cache | 5 | 57.97 / 561.39 | 4.58% | 6.59 | 414.4 | 8258 |
| e4-mg1000-colhog | stream | 5 | 40.18 / 112.07 | 0.00% | 1.76 | 288.4 | 8265 |
| e4-mg1000-colhog | vm | 5 | 52.52 / 550.83 | 4.49% | 10.46 | 345.0 | 8268 |
| e4-mg1000-colkern | idle | 5 | 23.85 / 76.00 | 0.00% | 1.15 | 92.9 | 8244 |
| e4-mg1000-colkern | cache | 5 | 30.79 / 282.43 | 1.09% | 7.04 | 149.5 | 8257 |
| e4-mg1000-colkern | stream | 5 | 42.92 / 343.15 | 3.04% | 7.11 | 241.0 | 8279 |
| e4-mg1000-colkern | vm | 5 | 44.67 / 422.54 | 4.96% | 11.63 | 244.7 | 8274 |
| e4-mg1000-plain | idle | 1 | 13.90 / 37.11 | 0.00% | 0.78 | 7.3 | 6363 |
| e4-mg1000-plain | cache | 1 | 45.83 / 488.63 | 5.40% | 7.42 | 280.1 | 6421 |
| e4-mg1000-plain | stream | 1 | 130.86 / 264.35 | 84.06% | 8.22 | 862.1 | 8014 |
| e4-mg1000-plain | vm | 1 | 114.65 / 666.46 | 36.03% | 11.52 | 650.5 | 7349 |
| e4-mg20000-colhog | idle | 1 | 21.10 / 142.28 | 0.39% | 0.98 | 56.9 | 8249 |
| e4-mg20000-colhog | cache | 1 | 195.82 / 542.72 | 68.01% | 10.31 | 454.0 | 8283 |
| e4-mg20000-colhog | stream | 1 | 267.96 / 423.74 | 100.00% | 7.80 | 643.2 | 8233 |
| e4-mg20000-colhog | vm | 1 | 389.85 / 675.30 | 90.46% | 16.31 | 736.3 | 8222 |
| e4-mg20000-colkern | idle | 1 | 20.30 / 154.15 | 0.27% | 2.52 | 49.8 | 8246 |
| e4-mg20000-colkern | cache | 1 | 270.85 / 546.59 | 96.55% | 11.50 | 443.3 | 8275 |
| e4-mg20000-colkern | stream | 1 | 221.87 / 416.61 | 100.00% | 15.09 | 495.8 | 8296 |
| e4-mg20000-colkern | vm | 1 | 316.78 / 609.22 | 88.81% | 13.54 | 574.2 | 8252 |
| e4-mg20000-plain | idle | 1 | 13.88 / 108.91 | 0.01% | 1.11 | 6.9 | 6376 |
| e4-mg20000-plain | cache | 1 | 281.02 / 577.96 | 83.10% | 10.09 | 800.0 | 7176 |
| e4-mg20000-plain | stream | 1 | 395.78 / 491.89 | 100.00% | 11.83 | 1030.6 | 8458 |
| e4-mg20000-plain | vm | 1 | 504.88 / 745.39 | 97.08% | 21.65 | 1007.7 | 8221 |
| e4-mg5000-colhog | idle | 1 | 21.94 / 103.39 | 0.01% | 0.93 | 68.2 | 8262 |
| e4-mg5000-colhog | cache | 1 | 104.74 / 482.94 | 15.95% | 7.15 | 611.5 | 8281 |
| e4-mg5000-colhog | stream | 1 | 238.76 / 364.57 | 97.80% | 7.26 | 603.7 | 8236 |
| e4-mg5000-colhog | vm | 1 | 186.03 / 651.89 | 62.23% | 15.35 | 586.2 | 8249 |
| e4-mg5000-colkern | idle | 1 | 22.15 / 146.69 | 0.07% | 1.85 | 70.7 | 8243 |
| e4-mg5000-colkern | cache | 1 | 71.19 / 475.31 | 22.58% | 16.54 | 184.0 | 8269 |
| e4-mg5000-colkern | stream | 1 | 227.93 / 391.85 | 99.97% | 19.09 | 507.8 | 8291 |
| e4-mg5000-colkern | vm | 1 | 267.48 / 588.87 | 80.45% | 21.44 | 503.9 | 8261 |
| e4-mg5000-plain | idle | 1 | 14.13 / 76.11 | 0.00% | 0.78 | 10.2 | 6372 |
| e4-mg5000-plain | cache | 1 | 87.51 / 569.44 | 13.93% | 8.93 | 563.2 | 6681 |
| e4-mg5000-plain | stream | 1 | 186.39 / 450.56 | 99.10% | 7.96 | 1028.5 | 8432 |
| e4-mg5000-plain | vm | 1 | 281.07 / 730.83 | 89.17% | 13.89 | 993.7 | 8240 |

## Root-cell throughput under MemGuard

stress-ng bogo ops/s (real time, 3 instances on the root CPUs, coloured guest running), mean over repetitions; % = share of the throughput with MemGuard off.

| Root colouring | Load | Off | 20000 | 5000 | 1000 |
|---|---|---|---|---|---|
| colhog | cache | 124770 | 96053 (77%) | 37690 (30%) | 9463 (8%) |
| colhog | stream | 55.3 | 55.2 (100%) | 48.3 (87%) | 8.6 (16%) |
| colhog | vm | 73473 | 71781 (98%) | 57019 (78%) | 12865 (18%) |
| colkern | cache | 127322 | 101156 (79%) | 34729 (27%) | 9699 (8%) |
| colkern | stream | 54.0 | 54.4 (101%) | 48.6 (90%) | 8.4 (16%) |
| colkern | vm | 74761 | 74715 (100%) | 56950 (76%) | 12813 (17%) |

## Board temperature during the runs

Max 57.9 C, mean 44.3 C over 33516 samples; firmware throttle flags seen: 0x0.
