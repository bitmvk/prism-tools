# Agents

Prism Tools has no comments and no documentation apart from README.md, the licence
and notice files, and this file. The code is the documentation: an agent that
reads it should be able to understand the whole project.

## Knowledge lives in the code

Put what you know into the code itself:

- precise names for modules, types, functions and variables
- named constants instead of bare literals
- an extracted function for any step that would need explaining
- newtypes and enums for units, states and invariants
- asserts with messages for assumptions, including the ones a SAFETY note would hold
- tests named after the behaviour they pin

`scripts/deny_comments.py` runs first in `release.sh` and stops the release on any
comment in WGSL, Luau, TOML, shell or Python. Prism's build runs its own lint over
this repo too. If you feel a comment is needed, the code is not clear yet:
restructure it until the comment adds nothing.

## No workarounds

Fix the cause, in the place that owns it. These are workarounds: a special case
for one caller, a flag that switches off normal behaviour, a sleep or retry that
hides a race, a swallowed error, a fallback that hides a failure, a copy of code
that nearly fits, a silenced warning, a loosened test.

When the normal path cannot do what you need, change the normal path so that
every caller gets it. When the cause is in a dependency or the fix would change
the public API, stop and tell the user what the proper fix is. Never leave a
workaround behind, not even one you plan to remove later.

## One owner for everything

Search for the code that already does the job before you write any. Each fact,
rule and piece of state has one owner, and everything else asks it. When a
second caller needs almost the same thing, make the first one general instead of
copying it. When a change leaves code without a caller, delete it in the same
change.

## Missed patterns are bad patterns

When you find you didn't follow a pattern the codebase already uses, the
pattern is at fault, not you: its structure didn't make it the obvious way.
Tell the user which pattern you missed and why it wasn't obvious. Then
propose how to make it a good one, by changing its types, module boundaries
or names so that following it is the natural thing to do.

## Tests

The tools are tested by Prism, which also owns the package format and the Luau API:
change either only together with Prism. To test a commit, check it out in the
`prism-tools` submodule of a Prism worktree and run `cargo test -p prism-tools`
there. Prism has one test file per tool in `crates/prism-tools/tests/main`, and
benches in `crates/prism-tools/benches`.

While iterating, run only the tests your change touches, by name filter. After a
fix, re-run only the test that failed. Run the full suite once, at the end. Pipe
test output through `tee` to a log file so progress is visible while it runs.

`./release.sh` without `--upload` checks the scripts and packs every tool. Compare
its zips with those of the commit before to see which tools a change reaches.

## Report what changed

Tell the user about every change in behaviour, even a small one, and about
anything you did not test. Claim a gain in speed, size or memory only with the
numbers from before and after.
