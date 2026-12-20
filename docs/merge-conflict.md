# Merge conflict write-up

## How it happened
Two branches were created from the same commit on `main`:
- `feature/title-a` changed the `<h1>` in `app/index.html` to "Welcome to My DevOps Project".
- `feature/title-b` changed the same line to "DevOps Project - Live on nginx".

PR #3 (title-a) was merged first. PR #4 (title-b) then conflicted, because both branches edited the same line and Git cannot choose between them.

## How I resolved it
1. `git checkout feature/title-b`
2. `git pull origin main` (Git reported: CONFLICT in app/index.html)
3. Opened the file and found the markers `<<<<<<<`, `=======`, `>>>>>>>`.
4. Combined both headings into one line: "Welcome to My DevOps Project - Live on nginx", and removed all markers.
5. `git add app/index.html`, then `git commit`, then `git push`.
6. The PR showed no conflicts and was merged on GitHub.

## Lesson
Merge conflicts happen when two people change the same lines. Pulling `main` often and keeping branches small reduces them.
