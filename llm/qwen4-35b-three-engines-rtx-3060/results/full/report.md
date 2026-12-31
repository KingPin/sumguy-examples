| Setup | Essay tok/s | Prompt tok/s, from TTFT |
|---|---|---|
| a-llamacpp-qwen4 | 29.3 (29.3, 29.3, 31.2) | 818 (819, 814, 818) |
| b-betelgeuse-qwen4 | 55.0 (53.8, 55.8, 55.0) | 827 (827, 826, 828) |
| c-strata-qwen4-mtp-off | 79.4 (79.4, 79.4, 79.5) | 2087 (2048, 2087, 2091) |
| d-strata-qwen4-mtp | 93.0 (90.4, 93.0, 98.7) | 1739 (1742, 1739, 1734) |
| e-llamacpp-gemma | 64.4 (65.0, 64.2, 64.4) | 1211 (1211, 1206, 1213) |
| f-betelgeuse-gemma | 64.3 (64.3, 63.6, 66.8) | 1204 (1202, 1204, 1205) |
| g-betelgeuse-muse | 10.9 (12.5, 10.9, 8.9) | - () |

| Setup | Thinking | Answers | Median s | Slowest s | Median s to first token | Median s to answer text | Median tok/s | Median output tokens | Drafts accepted | Fields correct | All fields correct | Field errors | Requests not finished |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a-llamacpp-qwen4 | on | 24 | 43.2 | 86.54 | 14.6 | 22.6 | 34.0 | 972.5 | - | 86/87 | 23/24 | decoy 1 | none |
| a-llamacpp-qwen4 | off | 16 | 29.3 | 38.46 | 14.5 | 14.5 | 29.1 | 435.0 | - | 55/58 | 15/16 | decoy 3 | none |
| b-betelgeuse-qwen4 | on | 24 | 32.9 | 52.2 | 14.5 | 19.8 | 53.1 | 976.5 | - | 87/87 | 24/24 | none | none |
| b-betelgeuse-qwen4 | off | 16 | 25.1 | 31.63 | 14.4 | 14.4 | 44.5 | 476.0 | - | 57/58 | 15/16 | decoy 1 | none |
| c-strata-qwen4-mtp-off | on | 24 | 16.7 | 30.0 | 5.9 | 8.7 | 86.7 | 970.5 | 46% of 12264 | 86/87 | 23/24 | decoy 1 | none |
| c-strata-qwen4-mtp-off | off | 16 | 10.8 | 14.17 | 5.9 | 5.9 | 82.4 | 402.5 | 42% of 3260 | 55/58 | 15/16 | decoy 3 | none |
| d-strata-qwen4-mtp | on | 24 | 15.7 | 23.93 | 6.7 | 9.9 | 111.1 | 991.5 | 80% of 19126 | 87/87 | 24/24 | none | none |
| d-strata-qwen4-mtp | off | 16 | 11.6 | 13.31 | 6.7 | 6.7 | 111.2 | 534.5 | 82% of 5973 | 56/58 | 14/16 | decoy 2 | none |
| e-llamacpp-gemma | on | 24 | 64.8 | 85.22 | 9.5 | 62.4 | 91.9 | 5216.5 | 79% of 97796 | 78/87 | 21/24 | decoy 9 | none |
| e-llamacpp-gemma | off | 16 | 12.3 | 14.84 | 9.5 | 9.5 | 81.5 | 234.0 | 65% of 4584 | 52/58 | 14/16 | decoy 6 | none |
| f-betelgeuse-gemma | on | 24 | 38.3 | 81.81 | 9.5 | 35.7 | 91.3 | 2609.0 | 80% of 78456 | 76/87 | 19/24 | decoy 9, wrong 2 | none |
| f-betelgeuse-gemma | off | 16 | 12.1 | 14.71 | 9.5 | 9.5 | 82.2 | 206.0 | 68% of 4312 | 50/58 | 12/16 | wrong 2, decoy 6 | none |

| Setup | Load s | Peak VRAM MiB | Container RAM at the end | Median GPU W | Median PCIe in MB/s | Median host CPU % | Other GPU busy, mean % |
|---|---|---|---|---|---|---|---|
| a-llamacpp-qwen4 | 6, 9, 7 | 10877 | 1.112GiB, 1.754GiB, 1.015GiB | 87.0 | 66.0 | 100 | 0 |
| b-betelgeuse-qwen4 | 9, 106, 9 | 11593 | 11.38GiB, 11.49GiB, 11.32GiB | 110.0 | 1896.0 | 13 | 0 |
| c-strata-qwen4-mtp-off | 175, 175, 172 | 11311 | 21.36GiB, 22.24GiB, 22.4GiB | 162.0 | 1326.0 | 100.0 | 0 |
| d-strata-qwen4-mtp | 178, 178, 176 | 11333 | 22.3GiB, 22.43GiB, 22.28GiB | 145.0 | 1491.0 | 86 | 0 |
| e-llamacpp-gemma | 9, 5, 4 | 7823 | 15.23GiB, 8.648GiB, 6.483GiB | 166.0 | 35.0 | 14.0 | 0 |
| f-betelgeuse-gemma | 5, 5, 4 | 7971 | 8.808GiB, 8.701GiB, 6.53GiB | 166.0 | 33.0 | 14 | 0.0 |
| g-betelgeuse-muse | 9 | 11729 | 16.74GiB | 99.0 | 6794.0 | 13 | 0 |
