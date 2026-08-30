# AI boundary

The optional TensorFlow assistant is an interpreter, not the cleanup authority.

## Allowed

The assistant may:

- understand a natural-language request such as "clean my recordings";
- select from cleanup rules that the user has already configured;
- explain which rule it proposes to run;
- ask for clarification when a request is ambiguous.

## Not allowed

The assistant must not:

- invent arbitrary filesystem paths;
- decide that an unconfigured file type is safe to delete;
- bypass calibrated-card verification;
- delete files directly;
- suppress the user's confirmation step.

The deterministic PowerShell cleanup plan is generated from the configured rules. A future model adapter should return structured intent that is validated before it reaches that plan builder.
