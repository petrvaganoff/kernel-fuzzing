# kernel-fuzzing-tools

Tools and configs for Linux kernel fuzzing with [Syzkaller](https://github.com/google/syzkaller).

## Configs

Each config targets a specific sanitizer and fuzzing goal. Run with:

```bash
syzkaller/bin/syz-manager -config <config-file>
```

| Config | Sanitizer | Focus | HTTP port |
|--------|-----------|-------|-----------|
| `kasan-manager.cfg` | KASAN | General | 22201 |
| `kmsan-manager.cfg` | KMSAN | General — all syscalls, SELinux/AppArmor disabled | 22202 |
| `kmsan-selinux-manager.cfg` | KMSAN | Directed — SELinux + XFRM + af_key weighted 10× | 22202 |
| `kcsan-manager.cfg` | KCSAN | General | 22203 |

### Directed fuzzing (kmsan-selinux-manager.cfg)

Uses syzkaller's `experimental.focus_areas` to bias coverage collection toward:

- `security/selinux/` — SELinux core (21 files)
- `net/xfrm/` — IPsec transform layer (14 files)
- `net/key/af_key.c` — PF_KEY socket interface

Programs that touch these paths get 10× weight when syzkaller selects candidates for mutation. The rest of the kernel is still fuzzed but at lower priority.

The kernel cmdline enables SELinux in permissive mode (`security=selinux enforcing=0`) so the subsystem is active but panics are attributed to real bugs, not policy denials.

## How syzkaller works

Syzkaller runs in three phases after startup:

**1. Triage (candidate phase)**

The manager loads the on-disk corpus and built-in seeds, then sends every program to the VMs to collect coverage. This is fast — no mutations yet, just execution. Programs that produce no new coverage on this kernel are discarded. `candidates=N` in the log counts what remains to be triaged.

**2. Minimization**

Each surviving program is minimized: syzkaller removes syscalls one by one and keeps the smallest version that still triggers the same coverage. `N to be reminimized` means older corpus entries that need a re-check (e.g. after a kernel rebuild).

**3. Fuzzing**

The main loop: pick a program from the corpus, mutate it (splice, insert/remove syscalls, randomize arguments), execute on a VM, and if it hits new coverage — add the mutant to the corpus. `corpus=N coverage=M` in the log tracks progress. This phase runs indefinitely.

Crashes found during any phase are saved to `workdir/crashes/` and optionally reproduced.

## Tools

See `tools/` for kernel rebuild scripts:

| Script | Purpose |
|--------|---------|
| `kasan-rebuild.sh` | Rebuild kernel with KASAN |
| `kmsan-rebuild.sh` | Rebuild kernel with KMSAN (generic) |
| `kmsan-selinux-rebuild.sh` | Rebuild kernel with KMSAN + SELinux + XFRM |
| `kcsan-rebuild.sh` | Rebuild kernel with KCSAN |

## See also

- [docs/SANITIZERS.md](docs/SANITIZERS.md) — KASAN / KMSAN / KCSAN overview
- [docs/CORPUS.md](docs/CORPUS.md) — how to download and merge public syzbot corpora
- [pkg/mgrconfig/config.go](https://github.com/google/syzkaller/blob/master/pkg/mgrconfig/config.go) — full reference for all syz-manager config options
