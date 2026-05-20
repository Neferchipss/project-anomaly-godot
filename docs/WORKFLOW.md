# Workflow

## Recommended Iteration Loop

1. Pick one mechanic or feel problem.
2. Add or adjust the smallest possible scene/script change.
3. Add a test fixture if the mechanic is hard to test naturally.
4. Run Godot headless validation.
5. Play the prototype in the editor.
6. Update `docs/PROTOTYPE_STATUS.md` and `CHANGELOG.md` when feature scope changes.

## Working With LLMs

When starting a new LLM session, provide or reference:

- `AGENTS.md`
- `README.md`
- `docs/PROJECT_CONTEXT.md`
- `docs/ARCHITECTURE.md`
- `docs/PROTOTYPE_STATUS.md`
- the specific file or scene you want changed

Good prompt pattern:

```text
Read AGENTS.md and docs/PROTOTYPE_STATUS.md first.
Work only on [specific mechanic].
Keep the change prototype-scoped.
Run Godot headless validation if possible.
Update docs if feature behavior changes.
```

## Scene Editing

Prefer editing scenes in Godot when possible. Text edits to `.tscn` files are acceptable for small additions, but validate after editing because scene files are easy to break.

## Naming

- Runtime gameplay scripts: descriptive names, e.g. `player_controller.gd`.
- Test-only scripts: prefix with `test_`.
- Prototype-only scenes: use clear names that explain their role.

## Version Control

This folder was not detected as a git repository during setup. Before collaborating across tools or LLMs, initialize git or place the project inside a repo:

```powershell
git init
git add .
git commit -m "Initial Godot prototype"
```

Commit before large LLM-assisted changes so experiments can be compared or reverted.

