# Git

Including how to get out of trouble.

[All pages](README.md)

## Daily

### What changed

🟩 **Read-only check** · Your machine · bash

```bash
git status -sb
git diff
git log --oneline --graph -15
```

### Branch, commit and push

🟧 **Change** · Your machine · bash

```bash
git switch -c fix/login-error
git add -p
git commit -m "Fix login error"
git push -u origin HEAD
```

### Update your branch from main

🟧 **Change** · Your machine · bash

```bash
git fetch origin
git rebase origin/main
```

> If it goes wrong: `git rebase --abort`. Don't rebase a branch that other people are using.

## Undo

### Fix the last commit, before pushing

🟧 **Change** · Your machine · bash

```bash
git commit --amend
```

### Undo the last commit but keep the work

🟧 **Change** · Your machine · bash

```bash
git reset --soft HEAD~1
```

### Undo a commit that's already pushed

🟧 **Change** · Your machine · bash

```bash
git revert HEAD
```

> This adds a new commit that reverses the old one, so nobody else's history breaks.

### Throw away changes to one file

🟧 **Change** · Your machine · bash

```bash
git restore path/to/file
```

> **You can't get these changes back.**

### Unstage a file

🟧 **Change** · Your machine · bash

```bash
git restore --staged path/to/file
```

## Rescue

### Find a "lost" commit

🟩 **Read-only check** · Your machine · bash

```bash
git reflog -20
```

### Bring it back

🟧 **Change** · Your machine · bash

```bash
SHA=abc1234   # EDIT: from the reflog
git branch rescue "$SHA"
```

### Put work aside for a minute

🟧 **Change** · Your machine · bash

```bash
git stash push -u -m "half done"
git stash list
git stash pop
```

### Who changed this line, and when did this text appear

🟩 **Read-only check** · Your machine · bash

```bash
git blame -L 10,20 path/to/file
git log -S 'search text' --oneline
```

### Did I commit a secret

🟩 **Read-only check** · Your machine · bash

```bash
git log --all --oneline -- .env
```

> If yes, **change the secret first**. Deleting it from history doesn't help once it's been pushed.

---

_Status: draft, 2026-12-22. Run in a test repository._
