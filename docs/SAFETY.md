# Safety model

Bambu SD Cleaner is designed to make accidental deletion difficult.

## Hard boundaries

1. The configured card must be positively identified before cleanup.
2. A missing or reformatted card identity causes a safe stop, not a fallback to another drive.
3. Cleanup rules use paths relative to the configured card root.
4. Absolute paths and `..` traversal are rejected.
5. Only extensions explicitly listed by a rule are eligible.
6. Calibration never deletes files.
7. Preview/dry-run should be the normal development and troubleshooting path.
8. Deletion requires an explicit user confirmation.
9. The future AI layer may propose rules but cannot directly delete files.

## Factory card contents

Factory Bambu files are not treated as a security credential or a permanent requirement. Users may use the original card, a purchased replacement, or a reformatted card. The utility's generated identity is the primary configured-card check.

## Identifier file

The calibration identifier is deliberately small, random, and non-secret. The utility may request hidden/system attributes where Windows supports them, but it must not claim that this guarantees invisibility to printer firmware. Hardware compatibility needs to be verified on the target printer before making such a claim.

## Future AI layer

A model should output a constrained proposal such as:

- which configured rule to run;
- whether the request is ambiguous;
- which files are candidates based on the existing rule;
- a human-readable explanation.

The model must not receive unrestricted filesystem-delete capabilities. The deterministic PowerShell layer remains the final authority.
