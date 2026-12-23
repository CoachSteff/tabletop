# Tabletop's BACKLOG.md and Backlog.md (MrLesk)

Written 2026-12-22 for B-070. It feeds B-098 (detect the other format) and B-099 (read it).

How to read the references. Paths starting with `up:` are in
[MrLesk/Backlog.md](https://github.com/MrLesk/Backlog.md) at commit `6225062`. `skill:` is our
agent skill, `~/.agents/skills/backlog/SKILL.md`, the copy the app follows
(`SPEC.md:4`). `public:` is `backlog/SKILL.md` in the public `backlog-sprint-skills` repository at
`801b116`, an older text without the push rule. Everything else is a path in this repository.
Upstream was read, not run.

## In one paragraph

Both keep a project's work as Markdown in the repository, and that is where the likeness ends.
Tabletop's format is one file that a person can read top to bottom, edited by the app and by agent
skills. Backlog.md is a program with its own store: one file per task, a config file, a CLI, a
terminal board and a web page. The names are close enough to confuse people, agents and, in two
narrow cases, tools.

## File layout

Tabletop reads one `BACKLOG.md` in the repository root (`SPEC.md:30`). It has a small frontmatter,
six `##` sections and one `###` block per item with `- Key: value` lines (`skill:67-110`,
`TabletopKit/Sources/TabletopKit/BacklogDocument.swift:3-11`). The skill moves old Done and Dropped
entries to `backlog/archive-YYYY.md` (`skill:124-125`), so a repository of ours can have a
`backlog/` folder too.

Backlog.md keeps a folder, by default `backlog/`, with `tasks/`, `completed/`, `drafts/`,
`archive/`, `docs/`, `decisions/` and `milestones/` (`up:src/constants/index.ts:9-43`). Each task is
its own file with YAML frontmatter and `##` sections for description, criteria and Definition of
Done (`up:backlog/tasks/back-1015 - Ask-before-leaving-a-document-or-decision-with-unsaved-edits.md:1-60`).
The folder may also be `.backlog/` or any project-relative path (`up:README.md:176`).

One file gives a cheap read, a readable diff and one version to check when saving. It also means
every edit touches the same file. A file per task merges better between branches but needs a tool
to list it.

## IDs

Ours are `B-` plus three digits, taken from `next_id`, never reused (`skill:114-115`,
`BacklogDocument.swift:254-258`, `:316`). The parser accepts only the `B-` prefix
(`BacklogDocument.swift:144`).

Upstream's are a configurable letter prefix (default `TASK`) and a number, with dotted sub-tasks
(`up:src/utils/prefix-config.ts:6-8`, `:371`). There is no counter: the next number is the highest
one found plus one (`up:src/utils/prefix-config.ts:331-357`). A deleted task's ID can therefore be
used again once no branch holds it (`up:CLI-INSTRUCTIONS.md:173`).

## Statuses

For us the section is the status, and there are exactly six, with rules on entering Ready, Done
and Dropped (`skill:116-121`, `SPEC.md:47-51`). Priority is P1, P2 or P3 (`skill:118`).

Upstream's status is a text field. The list is configurable and defaults to To Do, In Progress and
Done (`up:src/constants/index.ts:57`). The last one in the list means finished
(`up:src/utils/terminal-status.ts:3-7`). Ready is not a status there: it is computed for a task in
the first status whose dependencies are all completed (`up:src/formatters/json-output.ts:62-67`).
Our Ready means something else, namely that the item has a checkable criterion.

## Agent use

Upstream's interface for agents is its CLI. `backlog init` can write a short block into
`AGENTS.md` and `CLAUDE.md` that sends agents to `backlog agent-instructions` and tells them to
record changes through the CLI only (`up:src/guidelines/cli-agent-nudge.md:1-6`,
`up:README.md:172-174`). Scripts get versioned JSON, `schemaVersion` 2
(`up:src/formatters/json-output.ts:30-34`). Version 2.0 removed its MCP server
(`up:MIGRATING-TO-2.0.md:22-26`).

Ours is a different thing: agent skills, which are instructions, with no program behind them. The
agent edits the Markdown itself (`skill:14-17`, `:129-182`). Tabletop reads and writes the same
file through the repository service and runs no agent commands (`SPEC.md:30-39`,
`Tabletop/AgentCommandsView.swift:17`). We have no CLI and no JSON output.

## Licence

Backlog.md is MIT, copyright 2025 Backlog.md (`up:LICENSE:1-3`). The public skill text is CC BY-SA
4.0, which asks for credit and the same licence on adaptations (`public:185`, and the repository's
`LICENSE`). The two do not mix freely: copying upstream code into Tabletop needs the MIT notice,
and copying our skill wording elsewhere carries the share-alike condition. Reading the other
format, which B-098 and B-099 do, copies neither. This repository has no licence file of its own.

## What to learn

A version number on the data and on any machine output
(`up:src/constants/index.ts:3-4`, `up:src/formatters/json-output.ts:30-34`). If our format ever
changes shape, an app and a skill of different ages need to tell.

Acceptance Criteria and Definition of Done as two checklists with a state per line
(`up:src/markdown/structured-sections.ts:56-59`). "Is it what was asked" and "is it finished
properly" are different questions. Our single `Done when` line holds both (`skill:80`, `:119-121`).

Dependencies as IDs (`up:src/formatters/json-output.ts:52`). We have only the free text of
`Waiting on:` (`skill:100`), which nothing can follow.

A workflow history per task (`up:CLI-INSTRUCTIONS.md:177-181`), as a reminder that dates of change
are useful. Git already gives us most of this, so it is not worth copying.

## What to avoid

Converting either format into the other. IDs, statuses and Ready do not map one to one, so a
conversion would lose meaning and break every commit that cites an ID.

A second writable board in one repository. Two places for the same work drift apart, and our skill
says one backlog per project (`skill:354`).

Writing upstream's files by hand or from Tabletop. Upstream asks for changes through its CLI
(`up:src/guidelines/cli-agent-nudge.md:6`), and its files carry history and timestamps that only
its own commands maintain (`up:CLI-INSTRUCTIONS.md:179-181`).

Deriving the next ID from what is on disk. It allows reuse, and our `next_id` does not.

Running upstream's CLI on a user's repository to read it. Opening a 1.x project upgrades its data
and refreshes agent instructions (`up:MIGRATING-TO-2.0.md:9`, `:36`), which is a write.

## Can the shared name confuse people and tools?

### (a) People: yes

"The backlog file" and "Backlog.md" sound identical. On the default macOS file system they are
also the same path: in this repository `ls Backlog.md` finds `BACKLOG.md` (checked on this Mac,
2026-12-22). Someone who asks "does this repo use Backlog.md?" can get yes for either meaning. In
text for users, write "BACKLOG.md file" for ours and "Backlog.md (the tool)" or "Backlog.md task
folder" for theirs.

### (b) Tools: yes, in these cases

Upstream's CLI in a repository that has only our `BACKLOG.md` is not fooled. It accepts a project
only when it finds a config file (or a legacy `backlog.json`), so it answers "No Backlog.md project
found" (`up:src/utils/find-backlog-root.ts:25-41`, `up:src/cli.ts:807-815`). It never looks for
`BACKLOG.md`. This also holds when our archive has created `backlog/`, because that folder has no
config.

The risk is `backlog init` in such a repository. The directory resolver counts a `backlog/` folder
without a config (`up:src/utils/backlog-directory.ts:124-130`), and init takes its default from it
(`up:src/cli.ts:1288-1291`). Upstream's store would then share the folder with our archive files.
The files do not clash by name, but the repository ends up with two boards.

Tabletop in a repository that has only upstream's folder: yes, it misleads. It looks for the root
file `BACKLOG.md`, gets "not found" (`Tabletop/AppModel.swift:482-485`,
`TabletopKit/Sources/TabletopKit/GitHubClient.swift:44-45`), says the repository "has no
BACKLOG.md" under "No backlog yet" and offers Create backlog (`Tabletop/BacklogView.swift:31-35`,
`Tabletop/ContentView.swift:250`). Pressing it writes an empty `BACKLOG.md` beside their tasks
(`Tabletop/AppModel.swift:517-523`). That is the second board B-098 has to prevent.

An agent told to "use Backlog.md": yes. In a repository with our file, on a Mac, opening
`Backlog.md` opens `BACKLOG.md`, so an agent that meant the tool finds a file and may hand-edit it
as if it were theirs. An agent with our backlog skill, told the same in an upstream repository,
finds no `BACKLOG.md` and is instructed to create one (`skill:57-65`). On a case-sensitive system
or through the GitHub API, `Backlog.md` and `BACKLOG.md` are two names, so the same sentence gives
a different result there. Git can hold both, and a checkout on the Mac then keeps only one on disk.

## Facts for detection and reading

### Which directory upstream uses

In order (`up:src/utils/backlog-directory.ts:234-270`):

1. `backlog.config.yml` in the root, but only if it has `project_name` or `projects`
   (`:75-85`). Then its `backlog_directory`, if set (`:150-168`). If not set, the built-in
   choice below (`:170-182`), with the root file as config. With `projects` and no folder,
   `backlog/` is assumed even if missing (`:184-195`).
2. `backlog/` with `config.yml` or `config.yaml` (`:87-94`, `:108-114`).
3. `.backlog/` with a config (`:116-122`).
4. `backlog/` without a config (`:124-130`).
5. `.backlog/` without a config (`:132-138`).

A custom folder can only be named in `backlog.config.yml`; the same key in a folder config is
ignored (`up:ADVANCED-CONFIG.md:71`). Absolute paths and paths that leave the project are ignored
(`up:src/utils/backlog-directory.ts:209-226`).

### Config-less case

The resolver returns a folder without a config, but the CLI does not treat it as a project
(`up:src/utils/find-backlog-root.ts:27-40`). A meaningful root config counts even when the folder
is elsewhere or empty. `backlog.json` also marks a project (`:37-38`). A folder called `backlog/`
alone proves nothing: ours holds `archive-YYYY.md` (`skill:125`), and the public skills repository
has a `backlog/` folder that holds a skill. So identify upstream by a config, or by
`tasks/<prefix>-<n> - <title>.md` files with `id` and `status` frontmatter.

### Config keys that matter

| Key | Use | Reference |
|---|---|---|
| `project_name` | makes a root config count | `up:src/utils/backlog-directory.ts:75-85` |
| `backlog_directory` | custom folder, root config only | `up:ADVANCED-CONFIG.md:43` |
| `projects` | workspace: tasks live in child folders | `up:ADVANCED-CONFIG.md:73`, `up:src/utils/find-backlog-root.ts:31-33` |
| `statuses` | list and order; default To Do, In Progress, Done | `up:src/file-system/operations.ts:3134`, `:3193` |
| `default_status` | status of new tasks | `up:src/file-system/operations.ts:3166` |
| `task_prefix` | default `task` | `up:src/file-system/operations.ts:3182-3185` |
| `zero_padded_ids` | width of new IDs | `up:src/file-system/operations.ts:3176` |
| `check_active_branches` | CLI list also reads other branches | `up:backlog/config.yml:15` |

The config is real YAML and must be a mapping (`up:src/file-system/operations.ts:3098-3113`). Lists
may be inline or block; a list key with a scalar value is an error (`:216-242`). Note that
`ADVANCED-CONFIG.md` prints some keys in camelCase, while files use snake_case.

A workspace (`projects`) is a case of its own. B-099 should say it is not read, or plan for it.

### Task files and which folders the list covers

Name: `<id in lower case> - <sanitised title>.md`
(`up:src/file-system/operations.ts:1071-1083`, `up:src/utils/prefix-config.ts:429-431`). The ID
pattern in a name is `<letters>-<body> -` (`up:src/utils/task-path.ts:8`). The working-copy loader
matches `<prefix in lower case>-*.md` (`up:src/file-system/operations.ts:1405-1413`).

| Folder | Listed by |
|---|---|
| `tasks/` | `task list` |
| `completed/` | `task list --completed` |
| `archive/tasks/` | `task list --archived` |
| `drafts/` | `draft list` |

References: `up:src/cli.ts:2486-2487`, `up:src/file-system/operations.ts:636-660`,
`up:CLI-INSTRUCTIONS.md:169`. Damaged files are skipped silently in lists
(`up:src/file-system/operations.ts:1382-1389`).

The CLI list can include tasks from other branches and linked worktrees (`up:src/cli.ts:2447`). A
reader of one branch will not match it, so compare B-099 fixtures against a single branch or set
`check_active_branches: false`.

Order without `--sort`: ordinal, then priority, then ID (`up:CLI-INSTRUCTIONS.md:189`).

### ID rules

Prefix: letters only; `draft`, `doc` and `decision` are reserved
(`up:src/utils/prefix-config.ts:29`, `:44-55`). Shown IDs are upper case, file names lower case
(`:93-100`, `:429-431`). Matching ignores case and leading zeros in every numeric segment
(`up:src/utils/task-id.ts:32-35`, `:72-85`). Padding uses `zero_padded_ids`
(`up:src/utils/prefix-config.ts:352-354`). Sub-tasks are `TASK-5.1`, nested further with more
dots; with padding on, the sub-task number is padded to two digits (`:411-413`). A prefix of `b`
would give IDs that look like ours, so never tell the formats apart by ID alone. Two files can
claim one ID, which upstream reports as ambiguous (`up:src/utils/task-path.ts:66-77`).

### Status rules

Custom list, in config order; the last is the finished one
(`up:src/utils/terminal-status.ts:3-7`, `:39-44`). Grouping and filtering compare without regard
to case and map to the configured spelling (`:14-17`, `up:src/utils/status-filter.ts:14-22`).
Status arguments also ignore spaces, so `todo` means `To Do` (`:21-46`). The stored text is passed
through unchanged: a missing status reads as `""`
(`up:src/markdown/parser.ts:138`). A status outside the list stays readable, so show it rather
than dropping the task. Drafts use `Draft` (`up:src/core/backlog.ts:2454`).

### How YAML can write titles and lists

Frontmatter is parsed with a YAML library (`up:src/markdown/frontmatter.ts:1-67`), so a reader
needs all of these:

- plain: `title: Ask before leaving...` (`up:backlog/tasks/back-1015 - ...md:3`)
- quoted: `title: 'Web UI: Include completed records in All Tasks'`
  (`up:backlog/tasks/back-260 - ...md:3`)
- folded: `title: >-` with indented lines that join with a space
  (`up:backlog/tasks/back-1001 - ...md:3-5`)
- inline lists: `dependencies: []`, `dependencies: ["task-3"]`, `dependencies: [task-4.2]`
  (the last in `up:backlog/completed/back-4.3 - cli-task-edit.md`)
- block lists: `dependencies:` then `  - BACK-999`

`assignee` and `reporter` may start with `@` unquoted, which upstream quotes before parsing
(`up:src/markdown/frontmatter.ts:250-295`). A byte-order mark and CRLF line ends occur
(`:5-15`). The frontmatter may also hold block mappings and inline maps
(`workflow_history`, `up:backlog/tasks/back-1015 - ...md:29-38`).

### Checklists

Sections are `## Acceptance Criteria` and `## Definition of Done`
(`up:src/markdown/structured-sections.ts:50-53`).

- Current form: between `<!-- AC:BEGIN -->` and `<!-- AC:END -->` (or `DOD:`), lines
  `- [ ] #1 text` or `- [x] #1 text` (`:56-59`, `:1041`).
- Inside markers the `#n` is optional when reading the full list (`:729-731`).
- Older form without markers: `- [ ] text` under the heading, any letter case in the heading
  (`:729-731`, `:779-825`). There a `#1` stays part of the text.
- If any marked items exist, unmarked sections are ignored (`:1191-1204`).
- Only a lower-case `x` counts as checked; `[X]` lines are not items (`:730`).
- Unbalanced or repeated markers give an empty list (`:416-449`, `:1196`).
- The `index` in output is the position, 1 to n, not the written `#n` (`:1494-1497`,
  `:1553-1556`).
- The Definition of Done is read from the task file only; config defaults are not merged in at
  read time (`up:src/markdown/task-body.ts:29`).

### JSON field names and value rules

Envelopes (`up:src/formatters/json-output.ts:375-377`, `:410-415`):
`{"schemaVersion":2,"kind":"task-list","tasks":[...]}` (with `total` and `nextSkip` when the list
is cut, `:371-373`) and `{"schemaVersion":2,"kind":"task-view","task":{...}}`.

| Field | In | Value rule | Reference in `up:src/formatters/json-output.ts` |
|---|---|---|---|
| `id` | list, view | string, upper case for tasks on the board | `:203`; `up:src/utils/task-path.ts:11-24` |
| `title` | list, view | string, the YAML value; `""` if missing | `:204`; `up:src/markdown/parser.ts:137` |
| `status` | list, view | string as stored; `""` if missing | `:205`; `up:src/markdown/parser.ts:138` |
| `dependencies` | list, view | array of strings as written, `[]` if none | `:216`; `up:src/markdown/parser.ts:150` |
| `acceptanceCriteria` | view only | array of `{index, text, checked}`, sorted by index | `:117`, `:243-248`, `:285` |
| `definitionOfDone` | view only | same shape | `:118`, `:286` |

The list has `acceptanceCriteriaCompleted` and `acceptanceCriteriaCount` instead of the items
(`:214-215`) and no Definition of Done counts. A dependency that is a map or a nested list makes
the task unreadable (`up:src/markdown/parser.ts:122-128`). The view also gives `path`, relative to
the project (`:275`), which is what a link to the original task needs. A test shows the checklist
shape (`up:src/test/cli-json-output.test.ts:334-335`).
