# ishell-next: baseline and notes

## Running

```sh
# Try it without installing (stop the current shell first with `qs kill`)
qs -p path/to/repo/quickshell/.config/quickshell-next

# Talk to that instance
qs -p path/to/repo/quickshell/.config/quickshell-next ipc call launcher toggle
```

To make it the shell Hyprland starts at login:

```sh
bash scripts/install.sh          # add --undo to go back
```

This links `~/.config/quickshell-next` and `~/.config/hypr` to this checkout. `hyprland.lua`
starts the shell and exports `QS_CONFIG_PATH`, so the existing `qs ipc call ...` binds reach it.
`qs -c quickshell-next` does not work here: Quickshell only looks for named configs inside
`~/.config/quickshell/`.

## Motion contract

`Motion.qml` and the `easy` spring in `hypr/modules/looknfeel.lua` share these values:

| mass | stiffness | damping | ratio | 90% reached | overshoot | at rest |
|---|---|---|---|---|---|---|
| 1 | 320 | 26 | 0.73 | ~150 ms | ~3.5% | ~370 ms |

The spring is solved analytically in `spring.js`. Retargeting keeps velocity. One
`FrameAnimation` drives every spring and stops when all are at rest.

## Measurements

Machine: Intel Iris Xe, 3840x2400 at scale 2, 60 Hz, Quickshell 0.3.2, 2026-12-30.

### Previous shell, live session (up for 5 h)

| shell | state | RSS MiB | anon MiB | CPU | children CPU | wakeups/s | GPU | Hyprland CPU |
|---|---|---|---|---|---|---|---|---|
| ishell-live | idle | 490.3 | 237.8 | 3.11% | 1.12% | 106 | 31.9% (system) | 6.35% |

### Side by side, same conditions

Both shells freshly started in an offscreen 1920x1200 window with software rendering, without
D-Bus, PipeWire or Hyprland. 4 s samples. Compare the rows with each other; absolute numbers on
a real GPU session will differ.

| shell | state | RSS MiB | anon MiB | CPU | wakeups/s |
|---|---|---|---|---|---|
| quickshell | idle | 308.5 | 155.2 | 2.48% | 57 |
| quickshell | launcher | 316.3 | 162.8 | 3.23% | 83 |
| quickshell-next | idle | 211.5 | 69.9 | 0.25% | 37 |
| quickshell-next | launcher | 222.6 | 74.8 | 0.74% | 42 |

Private memory is about 55% lower and total RSS about 30% lower.

To measure on the real session:

```sh
bash ~/.config/quickshell-next/scripts/baseline.sh next 10
bash ~/.config/quickshell-next/scripts/frametime.sh 10
```

## Own compositor: not started

The gate for a Smithay or wlroots prototype is evidence that, with this shell in place, frame
time is dominated by Hyprland. There is no such evidence: the measurements above were taken
without GPU access, and the shell now draws no frames while idle.

Revisit only if `scripts/frametime.sh` on the real session, with other apps closed, shows both:

- more than 5% slow frames, and
- Hyprland using clearly more CPU than the shell during the run.
