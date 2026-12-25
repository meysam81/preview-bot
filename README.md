<h1 align="center">preview-bot</h1>

<p align="center">
  <strong>Posts a pull request comment that tells reviewers where its preview deployment is, and replaces that comment on every run. It does not deploy anything: you bring whatever creates the preview.</strong>
</p>

<p align="center">
  <a href="https://github.com/meysam81/preview-bot/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/meysam81/preview-bot/ci.yml?branch=main&label=CI&logo=githubactions&logoColor=white&style=flat-square"></a>
  <a href="https://github.com/meysam81/preview-bot/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/meysam81/preview-bot?label=release&logo=github&style=flat-square"></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/github/license/meysam81/preview-bot?style=flat-square"></a>
  <a href="https://developer.mend.io/github/meysam81/preview-bot"><img alt="Renovate" src="https://img.shields.io/badge/renovate-enabled-1f8b4c?logo=renovatebot&logoColor=white&style=flat-square"></a>
  <br>
  <a href="go.mod"><img alt="Go version" src="https://img.shields.io/github/go-mod/go-version/meysam81/preview-bot?logo=go&logoColor=white&style=flat-square"></a>
  <a href="https://github.com/meysam81/preview-bot/pkgs/container/preview-bot"><img alt="Image built FROM scratch" src="https://img.shields.io/badge/image-FROM%20scratch-2496ED?logo=docker&logoColor=white&style=flat-square"></a>
  <a href="https://github.com/meysam81/preview-bot/pkgs/container/preview-bot"><img alt="linux/amd64 and linux/arm64" src="https://img.shields.io/badge/arch-amd64%20%7C%20arm64-2496ED?logo=linux&logoColor=white&style=flat-square"></a>
  <a href="#verify-the-image"><img alt="Image signed with cosign" src="https://img.shields.io/badge/signed-cosign-5b3cc4?logo=sigstore&logoColor=white&style=flat-square"></a>
  <a href="https://github.com/marketplace/actions/preview-bot-action"><img alt="GitHub Marketplace" src="https://img.shields.io/badge/marketplace-preview--bot--action-2088FF?logo=github&logoColor=white&style=flat-square"></a>
</p>

A preview environment is only useful if reviewers can find it. preview-bot is the last step of that
chain: given a pull request number, a commit and a URL, it writes the comment that links to the
preview. It does not build, deploy or host anything. Something else has to create the environment
first, for example FluxCD on Kubernetes, as in the
[blog post this was written for](https://developer-friendly.blog/blog/2025/03/10/how-to-setup-preview-environments-with-fluxcd-in-kubernetes/).

![The preview-bot comment on a pull request: a Preview Deployment heading and a table with the commit and the URL](./assets/preview-bot-comment.png)

It ships three ways: a Go binary, a `FROM scratch` container image, and a GitHub Action.

## Quick start

You need a token that can comment on the pull request, and the login of the account that token
belongs to (`github-actions[bot]` for a workflow's `GITHUB_TOKEN`). With the container image:

```sh
docker run --rm \
  -e GITHUB_TOKEN \
  -e USER_LOGIN=<token-owner-login> \
  -e PR_NUMBER=<pull-request-number> \
  -e COMMIT_SHA=<commit-sha> \
  -e URL=https://pr-<pull-request-number>.example.com \
  ghcr.io/meysam81/preview-bot:v<version> <owner>/<repo>
```

Replace `v<version>` with a [release](https://github.com/meysam81/preview-bot/releases) tag.
`-e GITHUB_TOKEN` passes the variable from your shell. The comment appears on that pull request.

The binary takes the same variables. Download `preview-bot_<os>_<arch>.tar.gz` from a release (see
[Install](#install)), or run it from a clone with `go run . <owner>/<repo>`.

## How it works

On every run it does this, in order:

1. Lists the comments on the pull request.
2. Deletes every one of them written by `USER_LOGIN`.
3. Posts one new comment, rendered from the template.

It does not edit in place, so each run produces a new comment and a new notification. Step 2 matches
on the author only, not on the comment's text: every other comment from that account on the pull
request goes too. With a workflow's `GITHUB_TOKEN` that is every comment from `github-actions[bot]`,
including those of other actions. Use a dedicated account's token if other automation comments on
the same pull requests.

If anything fails before the new comment is posted (a missing variable, a failed listing, a failed
post) it prints the error and exits with status 1. A failure to delete an old comment is only
logged as a warning, and the run goes on. It reads only the first page of comments (30 on GitHub's
default), so on a long thread an older comment of its own can be missed and left behind.

`--mode delete-all` runs steps 1 and 2 and stops, which is how you remove the comment when the
pull request closes. `--file <path>` posts the file's contents as the comment instead of the
template, and then `URL` and `COMMIT_SHA` are not needed.

## Configuration

The repository goes on the command line as `<owner>/<repo>`, or in `REPOSITORY` if no argument is
given.

| Variable       | Default                | Meaning                                                                           |
| -------------- | ---------------------- | --------------------------------------------------------------------------------- |
| `GITHUB_TOKEN` | required               | Token that can list, create and delete comments on the pull request.              |
| `USER_LOGIN`   | required               | Login of the account the token belongs to. Its comments are the ones it replaces. |
| `PR_NUMBER`    | required               | Pull request number.                                                              |
| `URL`          | required               | Preview URL. Not needed with `--file`.                                            |
| `COMMIT_SHA`   | required               | Commit the preview was built from. Not needed with `--file`.                      |
| `TITLE`        | `# Preview Deployment` | First line of the comment.                                                        |
| `ASSETS_DIR`   | current directory      | Where `preview-body.md.tpl` is read from. The image sets it to `/`.               |
| `DEBUG`        | `false`                | `true` prints the resolved settings (never the token) before the API calls.       |
| `REPOSITORY`   | none                   | `<owner>/<repo>`, used when no argument is given.                                 |

`--mode delete-all` needs only `GITHUB_TOKEN`, `USER_LOGIN` and `PR_NUMBER`.

With `--url-is-template`, `URL` is read as a Go template and `{{.PR_NUMBER}}` is replaced by the
pull request number: `https://pr{{.PR_NUMBER}}.example.com`. No other field is available there.

## Template

The comment is built from `preview-body.md.tpl` in `ASSETS_DIR`. The one shipped in this
repository, and inside the image, is:

```text
{{TITLE}}

| Key    | Data           |
| ------ | -------------- |
| Commit | {{COMMIT_SHA}} |
| URL    | {{URL}}        |
```

`{{TITLE}}`, `{{COMMIT_SHA}}` and `{{URL}}` are replaced by plain text substitution; these are the
only three. To change the comment, put your own `preview-body.md.tpl` in a directory and point
`ASSETS_DIR` at it (mount it into the container). The GitHub Action always uses the template that
ships with it.

## GitHub Action

```yaml
name: preview

on:
  pull_request:

jobs:
  comment:
    runs-on: ubuntu-latest
    permissions:
      pull-requests: write
    steps:
      - uses: meysam81/preview-bot@v<version>
        with:
          url: https://pr{{.PR_NUMBER}}.example.com
          url-is-template: true
```

Inputs, from `action.yml`:

| Input             | Default                    | Meaning                                           |
| ----------------- | -------------------------- | ------------------------------------------------- |
| `url`             | required                   | Preview URL.                                      |
| `url-is-template` | `false`                    | Treat `url` as a template with `{{.PR_NUMBER}}`.  |
| `title`           | `# Preview Deployment`     | First line of the comment.                        |
| `token`           | `${{ github.token }}`      | Token used to download the binary and to comment. |
| `user-login`      | `github-actions[bot]`      | Login of the account the token belongs to.        |
| `repository`      | `${{ github.repository }}` | `<owner>/<repo>` of the pull request.             |
| `debug`           | `false`                    | `true`, `1`, `yes` or `y` turns on debug output.  |

Set `url-is-template: true`, as above; a URL without a placeholder works too. With the default
`false`, the action's command line gets a stray `false` before the repository name and preview-bot
exits with an error.

The action downloads the release binary named by the ref you use, so pin a release tag such as
`v<version>`. A commit SHA does not work, and there is no moving `v1` tag. It installs the
`linux_amd64` binary with `sudo`, so it needs a Linux x86-64 runner such as `ubuntu-latest`. It
reads the pull request number and head commit from the event, so run it on `pull_request`. On a
pull request from a fork `GITHUB_TOKEN` is read-only and the comment fails with a 403.

## Run it on Kubernetes

The setup this was written for adds preview-bot as an init container of the preview deployment, so
the comment is posted when the pod starts and carries that environment's URL. The token comes from
a Secret:

```yaml
initContainers:
  - name: preview-bot
    image: ghcr.io/meysam81/preview-bot:v<version>
    args: ["<owner>/<repo>"]
    env:
      - name: GITHUB_TOKEN
        valueFrom:
          secretKeyRef: { name: github-auth, key: password }
      - name: USER_LOGIN
        valueFrom:
          secretKeyRef: { name: github-auth, key: username }
      - name: PR_NUMBER
        value: "123"
      - name: COMMIT_SHA
        value: <commit-sha>
      - name: URL
        value: https://pr123.example.com
    securityContext:
      readOnlyRootFilesystem: true
      runAsNonRoot: true
      runAsUser: 65534
```

An init container runs every time a pod starts, so each restart replaces the comment again. The
[blog post](https://developer-friendly.blog/blog/2025/03/10/how-to-setup-preview-environments-with-fluxcd-in-kubernetes/)
shows the whole thing with FluxCD, where the pull request number and commit are filled in per
preview.

## Install

- **Image:** `ghcr.io/meysam81/preview-bot`, for `linux/amd64` and `linux/arm64`. A release is
  tagged `v<version>`; `latest` is the newest build of `main`, not the newest release.
- **Binary:** each [release](https://github.com/meysam81/preview-bot/releases) has
  `preview-bot_<os>_<arch>.tar.gz` for linux and darwin, and `.zip` for windows (`amd64`, `arm64`
  and, on linux and windows, `i386`), plus `checksums.txt` and an SBOM per archive.

### Verify the image

The image is signed with cosign. Run `cosign verify` with the repository's identity:

```sh
cosign verify ghcr.io/meysam81/preview-bot:v<version> \
  --certificate-identity-regexp '^https://github.com/meysam81/preview-bot/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

### Verify a download

`checksums.txt` lists the hash of every archive, and `checksums.txt.sigstore.json` is the cosign
signature over that list. Verify the list, then the download:

```sh
cosign verify-blob --bundle checksums.txt.sigstore.json \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/meysam81/preview-bot/' \
  checksums.txt
sha256sum --ignore-missing -c checksums.txt
```

Releases up to v1.6.0 have a `.sig` and a `.pem` per binary instead.

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Please report vulnerabilities privately, as
[SECURITY.md](SECURITY.md) describes.

To comment arbitrary text on a pull request, not a preview link, see
[comment-pr](https://github.com/meysam81/comment-pr).

## License

[Apache-2.0](LICENSE).

---

If preview-bot saved reviewers a hunt for the preview link, a
[star](https://github.com/meysam81/preview-bot) helps other people find it.
