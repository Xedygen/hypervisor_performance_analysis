# Pi 5 results: thesis scenarios S1-S4

## S1: baseline, root cell idle

| Config | Runs | Lat min/avg/max (us) | Lat >100 us | Task avg/max (us) | Resp max (us) | Resp >100 us |
|---|---|---|---|---|---|---|
| Spatial isolation only (no colouring) | 1 | 0.28 / 0.30 / 0.59 | 0.000% | 13.31 / 69.33 | 69.67 | 0.000% |
| Guest coloured 8/32, root unrestricted | 1 | 0.28 / 0.30 / 0.70 | 0.000% | 19.44 / 108.22 | 108.54 | 0.013% |
| Guest coloured 8/32, root kept out of guest colours | 1 | 0.28 / 0.30 / 0.78 | 0.000% | 19.51 / 114.80 | 115.24 | 0.012% |
| Guest coloured 8/32, root coloured by the kernel, compaction off | 1 | 0.28 / 0.30 / 1.43 | 0.000% | 18.96 / 170.48 | 171.04 | 0.001% |

## S3: targeted memory interference (3 root cores), per load

Per period: task = pointer-chase control task; L3 refills and bus accesses are PMU counts on the guest CPU.

| Load | Config | Task avg/max (us) | Resp max (us) | Resp >100 us | Lat max (us) | L3 refills/period | Bus accesses/period |
|---|---|---|---|---|---|---|---|
| idle | Spatial isolation only (no colouring) | 13.31 / 81.54 | 81.85 | 0.00% | 0.69 | 0.8 | 6360 |
| idle | Guest coloured 8/32, root unrestricted | 19.41 / 105.80 | 106.13 | 0.02% | 0.63 | 39.6 | 8250 |
| idle | Guest coloured 8/32, root kept out of guest colours | 19.51 / 105.22 | 105.74 | 0.01% | 0.70 | 40.9 | 8247 |
| idle | Guest coloured 8/32, root coloured by the kernel, compaction off | 18.90 / 92.30 | 93.20 | 0.00% | 0.91 | 33.3 | 8246 |
| cache | Spatial isolation only (no colouring) | 359.32 / 591.37 | 594.55 | 99.59% | 10.91 | 865.0 | 7517 |
| cache | Guest coloured 8/32, root unrestricted | 419.84 / 571.46 | 576.54 | 99.89% | 10.76 | 1026.9 | 8300 |
| cache | Guest coloured 8/32, root kept out of guest colours | 274.77 / 517.94 | 521.17 | 95.84% | 10.61 | 591.6 | 8244 |
| cache | Guest coloured 8/32, root coloured by the kernel, compaction off | 184.54 / 491.61 | 495.17 | 75.83% | 10.78 | 322.0 | 8286 |
| stream | Spatial isolation only (no colouring) | 371.84 / 467.00 | 471.15 | 100.00% | 8.20 | 1016.5 | 8473 |
| stream | Guest coloured 8/32, root unrestricted | 375.06 / 448.15 | 453.20 | 99.90% | 10.15 | 1023.9 | 8470 |
| stream | Guest coloured 8/32, root kept out of guest colours | 254.42 / 373.39 | 377.70 | 99.89% | 9.24 | 621.2 | 8231 |
| stream | Guest coloured 8/32, root coloured by the kernel, compaction off | 209.62 / 363.33 | 366.31 | 99.92% | 8.74 | 460.8 | 8290 |
| memcpy | Spatial isolation only (no colouring) | 13.32 / 56.35 | 56.67 | 0.00% | 0.57 | 0.7 | 6351 |
| memcpy | Guest coloured 8/32, root unrestricted | 19.84 / 108.52 | 108.91 | 0.01% | 0.61 | 44.3 | 8245 |
| memcpy | Guest coloured 8/32, root kept out of guest colours | 19.80 / 107.50 | 107.81 | 0.01% | 0.50 | 44.0 | 8237 |
| memcpy | Guest coloured 8/32, root coloured by the kernel, compaction off | 19.27 / 152.72 | 153.52 | 0.00% | 1.02 | 37.3 | 8237 |
| vm | Spatial isolation only (no colouring) | 465.17 / 736.52 | 742.17 | 95.95% | 15.65 | 993.2 | 8227 |
| vm | Guest coloured 8/32, root unrestricted | 464.89 / 771.46 | 776.61 | 99.91% | 14.93 | 1017.8 | 8356 |
| vm | Guest coloured 8/32, root kept out of guest colours | 362.35 / 626.41 | 632.63 | 91.89% | 14.94 | 712.2 | 8222 |
| vm | Guest coloured 8/32, root coloured by the kernel, compaction off | 314.36 / 598.41 | 603.41 | 88.95% | 15.78 | 562.8 | 8244 |
| pwalk | Spatial isolation only (no colouring) | 14.52 / 103.56 | 103.85 | 0.00% | 0.70 | 13.9 | 6358 |
| pwalk | Guest coloured 8/32, root unrestricted | 22.89 / 111.61 | 111.92 | 0.04% | 0.67 | 80.0 | 8248 |
| pwalk | Guest coloured 8/32, root kept out of guest colours | 22.63 / 108.04 | 108.35 | 0.02% | 0.65 | 77.0 | 8242 |
| pwalk | Guest coloured 8/32, root coloured by the kernel, compaction off | 20.10 / 95.56 | 95.92 | 0.00% | 1.00 | 48.1 | 8240 |

## S2: 100 stress-ng stressors x 30 s on the root cell

## S4: UnixBench on the root cell

| Copies | Plain Linux (3 CPUs, no hypervisor) | Jailhouse root cell | Overhead | Root-colour kernel root cell | Overhead |
|---|---|---|---|---|---|
