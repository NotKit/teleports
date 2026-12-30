# TELEports GitHub mirror

Mirror of https://gitlab.com/ubports/development/apps/teleports, used to build
the app with GitHub Actions. Please send changes and issues to GitLab.

This branch (`github-ci`) only holds the workflow. `main` and the tags are
copied from GitLab every 30 minutes. `mr/*` and `manual` hold the code of manual
runs.

- New commits on `main` and new tags are built automatically.
- To build another GitLab branch or a merge request, run the
  [Build workflow](../../actions/workflows/build.yml) by hand and enter the ref
  or the merge request number.
- Click packages are attached to each run as artifacts.
