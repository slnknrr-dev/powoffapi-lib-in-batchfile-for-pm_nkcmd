# powoff: shutdown, reboot, sleep, lock, battery for nkcmd

| field | value |
|---|---|
| kind | package |
| name | powoff |
| version | 0.1.0 |
| category | power |
| builds | js ps |
| abi | 1 |

Shuts down, reboots, logs off, locks, sleeps and hibernates the computer with one word each, and reports the battery charge. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: JScript, PowerShell. nkcmd runs the faster build first and passes a command it lacks to the other one; `--help` comes from the build with more features (`nkcmd pm ls` shows them). `NKCMD_HOST=js` or `NKCMD_HOST=ps` puts that build first.

## Install

```bat
nkcmd pm add powoff
```

From a local file instead of the index: `nkcmd pm add powoff.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd powoff shutdown|reboot [--in <sec>] [--force]   <computer> OK|FAIL <VERB>; errorlevel = failures
nkcmd powoff logoff|lock|sleep|hibernate               the same line
nkcmd powoff cancel                                    cancels a pending shutdown or reboot
nkcmd powoff battery                                   <percent> AC|BATTERY; errorlevel = percent; -5 without a battery
--dry                                                  print the command instead of running it
```

```bat
call nkcmd powoff reboot --in 60 && echo rebooting in a minute; "nkcmd powoff cancel" stops it
call nkcmd powoff battery
if %errorlevel% lss 20 if %errorlevel% geq 0 echo the battery is low
```

The commands are `shutdown.exe` and `rundll32.exe` (`LockWorkStation`, `SetSuspendState`). `sleep` hibernates instead when hibernation is on: that is how `SetSuspendState` works. `cancel` with nothing pending reports `FAIL CANCEL NOTHING_SCHEDULED`.

From another batch file, call it with `call nkcmd powoff ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\powoff.nkpkg from every src\powoff.<host>.bat; version from the table above
tests\test-powoff.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `powoff.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
