# Contributing

Thanks for looking. preview-bot is a small project with one maintainer, so a little coordination
saves both of us time.

- **Bugs:** open an issue with what you did, what you expected and what happened. A fix is welcome
  as a pull request.
- **Features:** open an issue first. Not every idea fits, and it is better to find out before you
  write the code.
- **Security:** never in a public issue. See [SECURITY.md](SECURITY.md).

## Build it

You need Go (the version in `go.mod`). Docker is optional.

```sh
go build -o preview-bot .
./preview-bot --help
docker build -t preview-bot:dev .
```

The program calls the real GitHub API and has no test suite, so a run that posts needs a token and
a pull request you own. Without the required variables it exits before any API call.

## Pull requests

- Keep a pull request to one change.
- Run `go vet ./...` before you push. The repository has a pre-commit configuration (it includes commitlint).
- Write commit messages as [Conventional Commits](https://www.conventionalcommits.org)
  (`fix: ...`, `feat: ...`): releases and the changelog are generated from them.

## License

By contributing you agree that your contribution is licensed under the
[Apache License 2.0](LICENSE), the license of this project.
