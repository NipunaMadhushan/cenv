---
description: Draft release notes from the commits since the last tag
---

Read `git log $(git describe --tags --abbrev=0)..HEAD` and draft release notes: one line per user-visible change, grouped into Added, Changed and Fixed. Leave out internal refactors and test-only changes.
