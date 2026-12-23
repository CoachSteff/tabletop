# Who else reads BACKLOG.md, and do they accept the new format? (B-139)

Checked on 23 December 2026, on one Mac. Nothing outside this repository was changed.

The new format is `format_version: 1`, `- Depends on: B-005, B-012` and the two checklists
(`Acceptance criteria`, `Definition of Done`), as described in [SPEC.md](../SPEC.md). Tabletop
writes it only behind `BacklogFormat.writesNewFormat`, which is off in every real build.

**Verdict: not yet.** Do not turn `writesNewFormat` on until the changes at the end are made.

## The test file

One invented backlog: `format_version: 1`; a Ready item with `Depends on`, both checklists
(ticked and not ticked) and no `Done when`; old-style items with `Done when`; items in Doing,
Ready, Open and Done. A throwaway TabletopKit test read it as version 1 and wrote it back byte
for byte.

## How readers were found

```bash
grep -rIlE "BACKLOG\.md|Backlog\.md" ~/.agents ~/.craft-agent/workspaces/*/{skills,scripts,automations.json} \
  ~/.claude/{skills,hooks,settings.json} ~/.codex/skills ~/.gemini/config ~/.vibe/skills ~/Library/LaunchAgents
grep -rIlE "BACKLOG\.md" ~/Developer   # without .git, node_modules, .build, tabletop*
find ~/Developer ~/.agents ~/.craft-agent/workspaces/*/{scripts,skills,pages,sources} -type f \
  \( -name '*.ts' -o -name '*.js' -o -name '*.py' -o -name '*.sh' -o -name '*.swift' \) | xargs grep -li backlog
grep -c -i backlog ~/.craft-agent/workspaces/*/automations.json    # 0 everywhere
crontab -l                                                          # none
grep -rn BACKLOG scripts/                                           # nothing in this repo
```

Other hits were notes, logs, READMEs and already-run one-off prompts, which do not process the
file. No workspace holds its own copy of these skills. The `.claude` and `.codex` skill folders
link to the same files as `~/.agents/skills` (as does Antigravity's), and the `.vibe` ones only
point to them.

## Results

Pass: the new lines survive and nothing errors. Breaks: a line is lost or changed outside the
intended edit, or the file is called wrong. "Model run" means one `call_llm` (Sonnet) call with
the skill text and the test file; the answer was compared with the input and read again by
TabletopKit. All ten answers still read as version 1, and all kept `format_version` and the
`Depends on` line.

**What matters for the decision:** the file format survived all ten model runs (still version 1,
still readable); what the sprint skill loses is content, namely ticks and someone else's wording.
The readers that misjudge a valid file are the project census and Tabletop before 0.10.0.

| Reader (source) | Found by | Reads / writes | Ran or read | Command or mode | Result | Verdict |
|---|---|---|---|---|---|---|
| Backlog skill, `~/.agents/skills/backlog/SKILL.md` | grep | both | model runs | add, groom, start, drop | only intended edits | pass |
| Same skill | grep | both | model run | done | moved the item and ticked its open boxes, as verified in the prompt; the skill does not say whether to tick | pass |
| Sprint skill, `~/.agents/skills/sprint/SKILL.md` (with `HARNESSES.md`) | grep | both | model run | sharpen criteria, add `Sprint:` line | removed both existing ticks, so finished work looks open; it also replaced the existing wording (some rewording was asked for) | **breaks** (lost ticks) |
| Sprint lead, `~/.agents/skills/sprint-lead/SKILL.md` | grep | both | model run | write sharpened criteria and `Sprint:` line | kept all lines and ticks, but added a line to Acceptance criteria, which the backlog skill says not to add yet | pass, with that remark |
| Sprint orchestrator, `~/.agents/skills/sprint-orchestrator/SKILL.md` | known list | reads (never edits a backlog) | read only | none | no line that depends on the format | pass |
| Release skill, `~/.agents/skills/release/SKILL.md` | grep | both | model run | add `Released:` | one line added | pass |
| Go-public skill, `~/.agents/skills/go-public/SKILL.md` | grep | reads | read only | none | only scans the file for private content | pass |
| Public backlog skill, `~/Developer/backlog-sprint-skills/backlog/SKILL.md` | grep | both | model run | groom | unticked one criterion and said why in `Notes`; the prompt said the bug was still there, which contradicts that tick. No line lost, no wording changed | pass, with a remark: the skill has no rule for ticks |
| Public sprint skill, `~/Developer/backlog-sprint-skills/sprint/SKILL.md` | grep | both | model run | sharpen criteria | removed both existing ticks and replaced the wording, like the private sprint skill | **breaks** (lost ticks) |
| Public sprint lead and orchestrator, same repository | grep | lead both, orchestrator reads | read only | none | no rule for the new shapes at all | unknown |
| Project census, `~/.craft-agent/workspaces/master/scripts/project-census.ts` | grep | reads | ran | `bun project-census.ts --json` on a fake home folder; exit 0, file unchanged | `format: invalid`, "1 Ready item without a Done when"; with a `Done when` added the problem is gone | **breaks** |
| Backlog tab of the session dashboard, `~/.agents/skills/mission-control/dashboard.py`, branch `feat/backlog-tab` (pull request still open) | session notes | reads | ran (its parser functions only) | parser on a copy; exit 0, file unchanged | no warnings, correct counts, checklists shown as field text | pass. The version on `main`, which runs today, does not read BACKLOG.md |
| One-off sprint helper, `~/.agents/sprints/<project>/codex-20261223-1246-lead/start.py` | find | both | ran | on a scratch git repository with a fake launcher; exit 0 | moved four items to Doing and added two lines to each; every original line kept | pass |
| `~/.agents/skills/sprint/worktree-sweep.sh` | known list | neither | ran (dry run) | on a scratch repository; exit 0, file unchanged | never opens the file | pass |
| `~/.agents/skills/sprint/cli-worker.sh` | known list | neither | ran `status` only | exit 0 | never opens the file | pass |
| Tabletop before format versions (tag v0.9.0) | own reasoning: an installed app is a reader too | both | ran | its TabletopKit on the test file | bytes kept, but refuses to move the item without `Done when` to Doing | **breaks** for such items |

`bootstrap-new-machine.sh` and `vibe-pointers.sh` only name or copy skills. They do not read a
backlog.

### Not built yet: the autopilot dispatcher

It is B-004 in `~/.agents/skills/BACKLOG.md`, still in Open. No script or launch agent for it was
found on this Mac. When built it must: accept `format_version: 1` and skip any other value; count
a Ready item as having criteria when it has a `Done when` **or** at least one acceptance
criterion; ignore the indented checklist lines when reading fields; and, if it writes (pausing),
keep every other line as it is.

## Lines in the skills that can lead a model to break the new shapes

- Sprint, `SKILL.md` line 98 (same in the public copy): "rewrite `Done when` until every line is
  checkable by someone who was not here". Nothing says what to do when the criteria are a
  checklist.
- Sprint, line 92: "Each lens must change the item or it was done for show". This pushes a model
  to rewrite what is there.
- Backlog, line 131: "Accept them and leave them as they are, but do not add them yet." Once
  Tabletop writes them, this and the two "reserved" paragraphs above it are out of date.
- Backlog, line 137: "Ready means it has a real `Done when`." Lines 131-132 make an exception for
  acceptance criteria; the public copy (line 94) has no exception.
- Backlog, line 188: "Read the item's `Done when`. Check every line". An item with only
  checklists has none. The model run coped.

## How far this goes

- A model run is one answer from one model on one small file. It is not proof for every run, and
  another model or a long file may behave differently. The model also did not use tools, so it
  never checked anything itself.
- The sprint runs were asked to sharpen criteria, so some rewording was expected. They are marked
  as breaking for the lost ticks.
- Skills only read, and the public lead and orchestrator, were not run.
- Only this Mac was searched. Other people who use the public skills cannot be checked.
- Which Tabletop version is installed on each device was not checked.
- This is a document change only; no app build was run.

## Verdict on writesNewFormat

**Not until:**

1. The sprint skill says how to sharpen an item with checklists without removing ticks or
   replacing lines.
2. The public sprint skill says the same as point 1.
3. The project census counts acceptance criteria as criteria.
4. The backlog skill's "reserved, do not add yet" wording is replaced in the same step as the
   switch.
5. Every device that opens these backlogs runs Tabletop 0.10.0 or later.

The public backlog skill does not block the switch. It does not describe the new shapes, and its
"Ready means it has a real `Done when`" (line 94) has no exception, so a groom could move an item
with only acceptance criteria back to Open. No run showed that: the groom run left such an item in
Ready. It is worth fixing for others who use the public skills.

The dispatcher does not block this, because it does not exist yet; its rules are above. B-125
(undoing a format upgrade) is a separate condition.
