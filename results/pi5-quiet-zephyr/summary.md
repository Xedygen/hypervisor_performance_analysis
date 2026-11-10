# Pi 5 results: thesis scenarios S1-S4

## S1: baseline, root cell idle

| Config | Runs | Lat min/avg/max (us) | Lat >100 us | Task avg/max (us) | Resp max (us) | Resp >100 us |
|---|---|---|---|---|---|---|
| Spatial isolation only (no colouring) | 1 | 0.56 / 0.57 / 1.17 | 0.000% | 13.84 / 65.02 | 65.61 | 0.000% |
| Guest coloured 8/32, root unrestricted | 1 | 0.56 / 0.57 / 1.26 | 0.000% | 21.16 / 109.72 | 110.61 | 0.063% |
| Guest coloured 8/32, root kept out of guest colours | 1 | 0.56 / 0.57 / 1.39 | 0.000% | 21.14 / 108.24 | 108.83 | 0.036% |

## S3: targeted memory interference (3 root cores), per load

Per period: task = pointer-chase control task; L3 refills and bus accesses are PMU counts on the guest CPU.

| Load | Config | Task avg/max (us) | Resp max (us) | Resp >100 us | Lat max (us) | L3 refills/period | Bus accesses/period |
|---|---|---|---|---|---|---|---|
| idle | Spatial isolation only (no colouring) | 13.84 / 64.44 | 65.04 | 0.00% | 1.05 | 0.7 | 6328 |
| idle | Guest coloured 8/32, root unrestricted | 21.22 / 108.83 | 109.65 | 0.04% | 0.93 | 44.9 | 8275 |
| idle | Guest coloured 8/32, root kept out of guest colours | 21.12 / 105.78 | 106.35 | 0.04% | 0.89 | 43.9 | 8276 |
| cache | Spatial isolation only (no colouring) | 368.42 / 572.41 | 579.35 | 99.58% | 11.91 | 848.9 | 7357 |
| cache | Guest coloured 8/32, root unrestricted | 423.80 / 591.54 | 600.61 | 99.97% | 11.91 | 1033.2 | 8334 |
| cache | Guest coloured 8/32, root kept out of guest colours | 185.08 / 535.39 | 542.31 | 78.97% | 11.55 | 322.5 | 8293 |
| stream | Spatial isolation only (no colouring) | 382.56 / 461.74 | 467.52 | 100.00% | 10.93 | 1041.4 | 8612 |
| stream | Guest coloured 8/32, root unrestricted | 390.98 / 458.19 | 466.43 | 100.00% | 12.13 | 1047.5 | 8623 |
| stream | Guest coloured 8/32, root kept out of guest colours | 300.25 / 415.57 | 420.06 | 100.00% | 10.74 | 760.4 | 8275 |
| memcpy | Spatial isolation only (no colouring) | 13.85 / 54.19 | 54.78 | 0.00% | 0.98 | 0.6 | 6331 |
| memcpy | Guest coloured 8/32, root unrestricted | 21.55 / 113.31 | 113.91 | 0.01% | 0.94 | 48.5 | 8275 |
| memcpy | Guest coloured 8/32, root kept out of guest colours | 21.55 / 106.56 | 107.19 | 0.01% | 0.91 | 48.8 | 8288 |
| vm | Spatial isolation only (no colouring) | 478.82 / 711.11 | 722.41 | 96.32% | 18.93 | 1006.6 | 8308 |
| vm | Guest coloured 8/32, root unrestricted | 497.59 / 719.26 | 724.63 | 99.96% | 18.15 | 1036.0 | 8439 |
| vm | Guest coloured 8/32, root kept out of guest colours | 413.78 / 691.09 | 696.72 | 96.14% | 15.76 | 822.0 | 8265 |
| pwalk | Spatial isolation only (no colouring) | 15.07 / 65.70 | 66.54 | 0.00% | 1.33 | 14.0 | 6331 |
| pwalk | Guest coloured 8/32, root unrestricted | 24.25 / 112.35 | 113.26 | 0.06% | 1.28 | 80.5 | 8279 |
| pwalk | Guest coloured 8/32, root kept out of guest colours | 25.18 / 110.83 | 111.87 | 0.05% | 1.09 | 90.5 | 8289 |

## S2: 100 stress-ng stressors x 30 s on the root cell

## S4: UnixBench on the root cell

| Copies | Plain Linux (3 CPUs, no hypervisor) | Jailhouse root cell | Overhead | Root-colour kernel root cell | Overhead |
|---|---|---|---|---|---|
