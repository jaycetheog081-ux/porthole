# PortHole

A rootless iOS tweak (iOS 15.0–27) for SpringBoard that adds a floating black-hole button to the Home Screen.

- Tap the button once to spawn a black hole at its position; it glides to the center, glows with accretion rings and orbiting particles, and sucks every visible app icon (including the Dock) into its center along curved paths.
- After a short pause it spits all the icons back to their original slots with a springy bounce, then the black hole shrinks away.
- **Only one black hole can exist at a time**: the button is disabled and taps are ignored while an animation is running.
- Leaving the Home Screen mid-animation cleanly restores all icons and removes the overlay.

## Build

The tweak is a rootless Theos package (`THEOS_PACKAGE_SCHEME = rootless`):

```sh
export THEOS=~/theos
make package FINALPACKAGE=1
```

CI builds the rootless `.deb` on macOS. Install with Sileo/Zebra/Filza on a rootless jailbroken device (Dopamine/ElleKit-style rootless environment) and respring SpringBoard.

## Files

- `Tweak.x` — Logos hook on `SBHomeScreenViewController` to attach/detach the overlay.
- `PortHoleController.{h,m}` — floating button, black-hole rendering (CAShapeLayer/CAGradientLayer/particles), icon snapshot animation, one-at-a-time guard.

## Notes

- Icons are captured with `snapshotViewAfterScreenUpdates:` and the real icon views are hidden during the animation, then restored — no SpringBoard layout state is modified.
- The icon search is runtime-based (`SBIconView` subclasses) so it works across iOS 15–27 without private headers.
- No kernel exploit or sandbox escape is involved; this is a SpringBoard UI tweak for rootless-jailbroken devices only.
