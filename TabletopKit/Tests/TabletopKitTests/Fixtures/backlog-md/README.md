# Backlog.md (MrLesk) fixtures

`repo/` is a small repo in that format, read as data by `UpstreamTaskTests`. `expected/` holds, per task file, what
upstream's command line prints in JSON (`task list --json`, `task view --json`) for the fields Tabletop shows. Those
values were worked out from upstream's source and tests at commit 6225062, not by running it; `rules` says from where.
`unreadable` means that upstream's parser refuses the file and leaves it out.

One file is a copy: `repo/backlog/tasks/back-629 - …md` is `backlog/tasks/back-629 - …md` from
https://github.com/MrLesk/Backlog.md at 6225062. The others were written by hand. The licence of the copy:

MIT License

Copyright (c) 2025 Backlog.md

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
