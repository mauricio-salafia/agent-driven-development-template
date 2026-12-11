# Git conventions (git, pr-reviewer)

Conventions for branches, commits, pull requests and merges, plus the **Hard stops** the `git` agent must never cross. `pr-reviewer` checks pull requests against this file.

## Base branch

The repository's default branch, read at run time and never hardcoded:

```
gh repo view --json defaultBranchRef --jq .defaultBranchRef.name
```

Do not assume `main` or `master`: the remote's default branch, the local `init.defaultBranch` and the Default branch row in the Delivery table of `.ai/project/profile.md` can differ. If the profile and the remote disagree, use the remote and report it.

## Branches

- Name: `<type>/<WI-NNN>-<slug>` (for example `feat/WI-001-button-disabled`). Without a work item: `<type>/<ticket-or-slug>`.
- `<type>` is one of: `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `chore`, `ci`, `build`.
- Lowercase, hyphen-separated, at most 50 characters.
- Branch from the up-to-date base branch.

## Commits (Conventional Commits)

```
<type>(<scope>)<!>: <subject>

<body: why, not what; wrapped at 72>

<footer>
```

- Subject: imperative, no trailing period, at most 72 characters. Scope is the component or area (`button`, `docs`).
- Footer: `Refs: WI-NNN`, `Closes #123` when a GitHub issue exists, `BREAKING CHANGE: <what and how to migrate>`.
- One logical change per commit; code and its tests together.
- Never commit: secrets, `.env`, keys or certificates, build output and dependencies (for example `bin/`, `obj/`, `dist/`, `node_modules/`), test and end-to-end reports, `.ai/work/` (local state, git-ignored), large binaries.

## Pull requests

- Title: a Conventional Commit subject. It becomes the squash-commit subject.
- Body: `.github/pull_request_template.md`, every section filled. Work item folders are local and invisible to reviewers, so the body itself must carry the summary, the ticket, the acceptance criteria with evidence, how it was verified and the risks. Do not link to local files.
- Target the base branch. Open as ready for review unless the user asks for a draft.
- Size: aim for at most about 400 changed lines and 15 files. Larger PRs say why they are not split.
- Ticket: use the link format of the active connector (`.ai/connectors/`); for GitHub Issues `Closes #N`, otherwise `Ticket: <key or URL>`. If there is none, the body says `Ticket: none` and states the task in words.

## Merging

- Default method: squash (`gh pr merge <n> --squash`), subject = PR title, body = PR summary. Use another method only when the user asks.
- Always pass `--match-head-commit <sha>` so only the verified commit is merged.
- Preconditions (all required): user approved the merge (G4 for a work item, or an explicit request); PR is open, not draft, mergeable (`mergeStateStatus` is `CLEAN`); required checks are green; the head is the reviewed commit, or differs from it only in process files (see `.ai/workflow/workflow.md`).
- Delete the branch after merging only when the user asks (`--delete-branch`).
- Afterwards: switch to the base branch and `git pull --ff-only`.

## Hard stops

The `git` agent never does these. If a request requires one, stop and report what the user can do instead.

1. Force-push the base branch, `release/*` or any protected branch, or any branch other than the feature branch you were asked to work on, or one that has commits from other authors. Never `--force` or `-f`. After a rebase, amend or squash use only `git push --force-with-lease --force-if-includes origin <branch>`.
2. Commit or push directly to the base branch or a protected branch.
3. Run destructive commands unless the user names the exact target in the current chat: `git reset --hard`, `git clean -f`, `git checkout -- .`, `git restore .`, `git branch -D`, `git push --delete`, `git stash drop` or `clear`, `git reflog expire`, `git gc --prune`, `git filter-branch`, `git filter-repo`.
4. Rewrite history (rebase, squash, amend of a pushed commit, reset of commits) without first creating a local `backup/<branch>-<yyyyMMdd-HHmmss>` branch and telling the user. Never push `backup/*` branches.
5. Skip hooks or signing (`--no-verify`, `--no-gpg-sign`), or change git configuration, hooks, remotes or credential helpers.
6. Commit or push secrets or forbidden files. Scan the staged diff first and stop on any hit.
7. Open an interactive editor or pager. Always pass `-m` or `-F`, use `GIT_EDITOR=true` for `--continue`, and run `git --no-pager`.
8. Merge, approve, mark ready, close or delete a pull request or remote branch without the user's approval in the current chat.
9. Resolve a conflict that is not mechanical. Mechanical means adjacent additions, import or `using` order, whitespace, or changelog entries. Anything that changes logic: abort (`git rebase --abort` or `git merge --abort`) and report both sides.
10. Push to any remote other than `origin`, push tags, or push to a repository other than the one `origin` points to.
11. Push after a rebase or merge when the build or unit test command from the profile's Commands table fails.
