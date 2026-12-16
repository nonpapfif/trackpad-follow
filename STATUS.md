# Status

Lifecycle: on demand.

## Current state

- Runs as a LaunchAgent on both Macs, triggered by the KVM's dock hub.
- Measured switch time: about 7.5 s in both directions.
- Public on GitHub with release v0.1.0 (prebuilt zip).
- Not yet verified: sleep/wake.

## Next task

Confirm the trackpad comes back after sleep/wake without clicks.
Done when, after one sleep/wake of the Mac the KVM points to, its log
(`~/Library/Logs/trackpad-follow.log`) ends with `trackpad ready in X s` and the trackpad works.
This is passive: the owner reports when it fails.

## Open owner questions

- None.

## Task type -> worker

Not needed: one Swift file; the lead does small changes directly.
Any run that unpairs or pairs needs the owner present (see AGENTS.md).
