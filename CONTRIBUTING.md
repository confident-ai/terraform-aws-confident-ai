# Contributing

Thanks for your interest in improving the Confident AI **AWS** Terraform module.

## Ways to contribute

- Report bugs or request features through GitHub Issues.
- Improve the docs (`README.md`, the `examples/`).
- Send fixes or enhancements as pull requests.

## Development setup

You'll need:

- [Terraform](https://developer.hashicorp.com/terraform/downloads) 1.5 or newer
- The AWS CLI (`aws`), authenticated to a test account
- `kubectl` and `helm` if you're testing the full deploy
- [tflint](https://github.com/terraform-linters/tflint), [trivy](https://github.com/aquasecurity/trivy) and [terraform-docs](https://terraform-docs.io) for the checks below

There are runnable configs in [`examples/quickstart`](./examples/quickstart) and [`examples/complete`](./examples/complete).

## Before you open a pull request

Run these and make sure they pass:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform validate
terraform test
tflint --init && tflint --recursive
trivy config --exit-code 1 .
for dir in . examples/quickstart examples/complete; do terraform-docs -c .terraform-docs.yml "$dir"; done
```

CI runs the same checks. `terraform test` plans against mock providers, so it needs no AWS credentials.

- Keep changes focused and backward-compatible where you can.
- If you add or change input variables or outputs, give them a description and regenerate the README with terraform-docs; CI fails when it is stale.
- Never rename an existing resource, bucket, role or input: that replaces infrastructure for current users. Add a test in `tests/` for new behaviour.
- Follow the existing `confident_*` variable-naming convention.

## Commit messages

We use conventional prefixes:

- `feat:` a new capability
- `fix:` a bug fix
- `chore:` tooling or maintenance
- `refac:` refactor with no behavior change
- `docs:` documentation only

## Releases

[release-please](https://github.com/googleapis/release-please) opens a release pull request from the commit messages on `main`; merging it tags the release and updates `CHANGELOG.md`.

## Pull request flow

1. Fork the repo and branch off `main`.
2. Make your change and run the checks above.
3. Open a PR describing what changed and why; link any related issue.
4. A maintainer will review. Please respond to feedback and keep your branch current.

## Reporting security issues

Please do **not** file public issues for security problems. See [SECURITY.md](./SECURITY.md).

## License

By contributing, you agree that your contributions are licensed under the [MIT License](./LICENSE).
