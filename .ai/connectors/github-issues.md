# GitHub Issues connector

Tool: GitHub CLI (`gh`). Scope: issues of this repository (the `origin` remote), or of another repository named with `-R owner/repo`.

## Ticket reference

- `#12` or `12`: an issue in this repository.
- `owner/repo#12` or `https://github.com/owner/repo/issues/12`: an issue in another repository. Add `-R owner/repo` to every command (or pass the URL instead of the number).
- A reference in another format (`ABC-123`, a Jira or Azure DevOps URL) is not a GitHub issue: record it in `01-request.md` as given, do not call `gh` for it, and skip publishing.

## Auth check

```
gh auth status
```

Must show a logged-in account for `github.com`. A private repository needs the `repo` scope. On failure, stop and report; the user runs `gh auth login`.

## Read ticket

```
gh issue view <n> [-R owner/repo] --json number,title,body,state,labels,url,comments
```

Capture `title`, `body`, `state`, `labels[].name`, `url`, and for every comment `author.login`, `createdAt`, `url` and `body`. Read every comment: decisions are often only there. A `pull/<n>` URL is a pull request, not an issue.

## Post comment

```
gh issue comment <n> [-R owner/repo] --body-file - <<'EOF'
<comment body>
EOF
```

- Use the quoted heredoc (`<<'EOF'`) so that `$` and backticks in the body are not expanded by the shell.
- Limit: 65,536 characters per comment. If the body is longer, post the summary and the acceptance criteria (story) or the summary, contract and NFR table (tech spec), and say that the rest is in the pull request.
- `gh` prints the URL of the new comment (`https://github.com/<owner>/<repo>/issues/<n>#issuecomment-<id>`). If it prints nothing, read it back with `gh issue view <n> [-R owner/repo] --json comments --jq '.comments[-1].url'` and check that the author is you.

## Link formats

- PR body and commit footer: `Closes #12` (same repository) or `Closes owner/repo#12`. Non-closing: `Refs #12`.
- Dependency link (`DEP-nn`, `TD-nn`): the issue or pull request URL.

## Hard stops

- The minimum hard stops in `.ai/connectors/README.md`.
- The only writing command is `gh issue comment` without `--edit-last`, `--delete-last`, `--create-if-none`, `--attach`, `--web` or `--editor`.
- Never run `gh issue create`, `edit`, `close`, `reopen`, `delete`, `transfer`, `lock`, `unlock`, `pin`, `unpin` or `develop`, and never call `gh api` with a method other than `GET`.
