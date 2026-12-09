# systemd-analyze security: scoring a unit step by step

Companion files for the post [systemd-analyze security: Harden a Unit](https://sumguy.com/systemd-analyze-security/).

## What it does

`score.sh` runs `systemd-analyze security --offline=true` against six versions of the same static-user unit and prints the overall exposure score for each. It then shows where `--threshold=` flips the exit code, because that flag uses a 0-100 scale (a score of 1.3 is compared as 13).

Offline mode scores the unit files as written. Nothing is installed, started, or changed on the host.

## Files

| File | Purpose |
| --- | --- |
| `units/notes-app.service` | Baseline: `User=notes`, Python `http.server` on 127.0.0.1:8080. Scores 9.0 UNSAFE. |
| `units/s_full.service` | Baseline plus `ProtectSystem=full`. Scores 8.9. |
| `units/s_strict.service` | Baseline plus `ProtectSystem=strict`. Scores 8.8. |
| `units/step1.service` | Filesystem set: strict, `ReadWritePaths=`, `ProtectHome=`, `PrivateTmp=`, `NoNewPrivileges=`. Scores 8.3. |
| `units/step2.service` | Plus the kernel-facing `Protect*` set. Scores 6.3. |
| `units/step3.service` | Plus capabilities, syscall filter, address families, umask. Scores 1.3 OK. |
| `override.conf` | The step 3 directives as a drop-in for `systemctl edit`. |
| `results/*.txt` | Full scorecards from one run, one file per unit. |
| `results/score-output.txt` | Output of `score.sh`. |
| `score.sh` | Scores all six units and probes `--threshold=`. |

## Prerequisites

- systemd 250 or newer (`--offline=` was added in 250).
- Tested on Arch Linux with systemd 262.

## Run

```bash
./score.sh
```

Compare the output with `results/score-output.txt`. Other systemd versions can weight rows differently, so small score differences are expected.

## Apply to a real service

1. Make sure every path in `ReadWritePaths=` exists, or prefix it with `-`. A missing path stops the service with status `226/NAMESPACE`.
2. Run `sudo systemctl edit <your-service>` and paste the contents of `override.conf`.
3. Restart the service and read `journalctl -u <your-service>` before you trust the score.
4. If the daemon is a JIT runtime (Node, Java), remove `MemoryDenyWriteExecute=yes` first if it crashes at start.
