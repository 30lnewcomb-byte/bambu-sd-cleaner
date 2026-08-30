# Bambu SD Cleaner

A cautious, open-source Windows/PowerShell utility for keeping a Bambu printer microSD card tidy.

The project is designed around one rule: **the cleanup engine should be predictable even when the user-facing personality is silly.**

## Goals

- Detect and verify the user's configured microSD card before cleanup.
- Support both factory Bambu cards and user-purchased/reformatted cards.
- Treat factory card contents as optional reference information, never as a requirement.
- Let users define exactly which folders/files are safe to clean.
- Ask for confirmation before deleting anything.
- Keep an audit log of cleanup actions.
- Provide a friendly, customizable mascot/personality layer.
- Leave room for an optional local TensorFlow assistant that can translate a user's request into a proposed cleanup plan, while deterministic PowerShell code performs the actual file operations.
- Keep the entire project inspectable and modifiable on GitHub.

## Safety model

The AI/model layer must **never** get unrestricted authority over the SD card. It may propose a cleanup plan; the deterministic cleanup engine validates the plan against the user's configured rules and requires confirmation before deletion.

The card calibration process creates a small utility identity file. The utility must not claim that the printer can never see that file; instead, the identifier is intentionally harmless and placed where it should not interfere with normal printer workflows. The project should test this behavior on real A1 Mini cards before making stronger compatibility claims.

If a card was reformatted and the calibration file is gone, the utility should explain that the card needs to be calibrated again rather than treating missing factory files as an error.

## Planned workflow

```text
setup.ps1
   |
   +--> User profile / name
   +--> Factory-card question (optional)
   +--> Card detection
   +--> Card calibration
   +--> Cleanup rule selection
   +--> Configuration validation

Normal use
   |
   +--> Detect removable drives
   +--> Match configured card identity
   +--> Scan only configured cleanup targets
   +--> Show silly confirmation prompt
   +--> Delete only approved targets
   +--> Write audit log
```

## Current status

Early project scaffold. The first implementation focuses on configuration, card identity, dry-run scanning, and conservative cleanup behavior before adding the optional TensorFlow personality/command layer.

## Requirements

- Windows 10/11
- PowerShell 7+ recommended
- A removable microSD card

The project should remain usable without TensorFlow.

## License

MIT. See `LICENSE`.
