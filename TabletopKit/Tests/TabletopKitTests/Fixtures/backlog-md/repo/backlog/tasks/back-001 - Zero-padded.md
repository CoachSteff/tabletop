---
id: BACK-001
title: Zero-padded # and a comment
status: Building
dependencies: [back-002, "BACK-5.1", 'BACK-040'] # as written
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
First paragraph.

<!-- a note to tools -->

Second paragraph, with `<!-- AC:BEGIN -->` quoted.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Numbered and checked
- [ ] Without a number
- [x] #7 A number out of order
- [X] #4 An upper-case mark is no item
* [ ] #5 Nor is another bullet
<!-- AC:END -->

## Definition of Done
<!-- DOD:BEGIN -->
- [x] #1 Tests pass
- [ ] #2 Docs updated
<!-- DOD:END -->
