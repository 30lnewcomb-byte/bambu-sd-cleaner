# Tests

The cleaner is designed to be tested against disposable sample directories before it is used on a real printer card.

Planned test coverage:

- Calibration writes and reads its identifier correctly.
- Reformatted/un-calibrated cards are refused without deletion.
- Multiple removable drives require explicit selection during setup.
- Cleanup rules only match configured directories/extensions.
- Path traversal and absolute paths are rejected.
- Dry-run mode never deletes files.
- A declined confirmation never deletes files.
- Exactly one calibrated card is required before cleanup.

Hardware testing should separately verify that the harmless identifier file does not interfere with normal Bambu printer behavior before the project makes stronger compatibility claims.
