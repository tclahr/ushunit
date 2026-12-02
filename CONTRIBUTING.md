# Welcome

We welcome contributions to the ushunit project in many forms, and there's always plenty to do!

First things first, please review the project's [Code of Conduct](CODE_OF_CONDUCT.md) before participating. We must keep things civil.

Here are a couple of things we are looking for help with:

## New features

You can request a new feature by submitting an issue to our GitHub Repository. If you would like to implement a new feature, please submit an issue with a proposal for your work first, to be sure that we can use it. This will also allow us to better coordinate our efforts, prevent duplication of work, and help you to craft the change so that it is successfully accepted into the project.

## Found a bug?

If you are a user and you find a bug, please submit an [issue](https://github.com/tclahr/ushunit/issues). Please try to provide sufficient information for someone else to reproduce the issue. One of the project's [maintainers](MAINTAINERS.md) should respond to your issue soon.

Please search within our [already-reported bugs](https://github.com/tclahr/ushunit/issues) before raising a new one to make sure you're not raising a duplicate.

## Submission guidelines

### Submitting an issue

Before you submit an issue, please search the issue tracker, maybe an issue for your problem already exists and the discussion might inform you of workarounds readily available.

We want to fix all the issues as soon as possible, but before fixing a bug we need to reproduce and confirm it. To reproduce bugs we will systematically ask you to provide sufficient information for someone else to reproduce the issue.

Unfortunately, we are not able to investigate/fix bugs without a minimal reproduction, so if we don't hear back from you we are going to close an issue that doesn't have enough info to be reproduced.

### Submitting a Pull Request (PR)

Before you submit your Pull Request (PR) consider the following guidelines. We are using the [GitHub flow](https://guides.github.com/introduction/flow/) process to manage code contributions. If you are unfamiliar, please review that link before proceeding.

The repo holds a single main branch:

**main**: Where the source code of HEAD always reflects the latest delivered development changes for the next release. Every change reaches **main** through a Pull Request that passes the automated tests. Releases are tagged with a release number (e.g. ```v1.0.0```): use a tagged release, not **main**, when you need a stable version.

All Pull Requests must be submitted to the **main** branch. Create your changes in a dedicated branch (e.g. ```fix/issue-15``` or ```feat/new-assert```).

1. Create your code following our [Coding Rules](#coding-rules).

1. Add or update tests in the ```tests``` directory (```tests/asserts.sh``` for the asserts, ```tests/runner.sh``` for the behavior of the runner itself) and make sure the whole test suite passes:

    ```sh
    ./ushunit tests/asserts.sh tests/runner.sh
    ./ushunit -i tests/asserts.sh tests/isolation.sh tests/runner.sh
    ```

1. Test your code against as many systems and shells as you can. For instance, your code can fully work on a Linux but not on a FreeBSD system. To run the test suite with a specific shell, use the same shell to run ushunit and set ```USHUNIT_TEST_SHELL```, which is used by ```tests/runner.sh``` to start the child ushunit processes:

    ```sh
    USHUNIT_TEST_SHELL="bash --posix" bash --posix ./ushunit tests/asserts.sh tests/runner.sh
    ```

    Pull Requests are also tested on several shells (dash, bash, busybox, ksh, mksh, yash, zsh) and on macOS by GitHub Actions.

1. Commit your changes using a descriptive commit message that follows our [commit message guidelines](#commit-message-guidelines). *Don’t commit code as an unrecognized author. Having commits with unrecognized authors makes it more difficult to track who wrote which part of the code. Ensure your Git client is configured with the correct email address and linked to your GitHub user.*

## Coding rules

To ensure consistency throughout the source code, keep these rules in mind as you are working:

- You can use the [Shell Style Guide](https://google.github.io/styleguide/shellguide.html) as a reference. Keep in mind that ushunit is meant to run on any bourne shell, so some features like arrays, command substitution ```$(command)``` and tests ```[[ ... ]]``` are not fully supported by most of them.
- Use [ShellCheck](https://www.shellcheck.net) to identify common bugs and warnings in your code.

## Commit message guidelines

We have very precise rules over how our git commit messages can be formatted. This leads to more readable messages that are easy to follow when looking through the project history.

Each commit message consists of a **header**, a **blank line** and a **body**. The header has a special format that includes a **type** and a **subject**. 

```
<type>: <subject>
<BLANK LINE>
<body>
```

Any line of the commit message cannot be longer than 100 characters! This allows the message to be easier to read on GitHub as well as in various git tools.

Samples:

```
docs: update changelog to v2.0.0
fix: fixed issue #15
```

### Type

Must be one of the following:

- **docs**: Documentation only changes.
- **feat**: A new feature.
- **fix**: A bug fix.
- **perf**: A code change that improves performance.
- **refactor**: A code change that neither fixes a bug nor adds a feature.
- **style**: Changes that do not affect the meaning of the code (white space, formatting, missing semi-colons, etc).
- **test**: Adding missing tests or correcting existing tests.

### Subject

The subject must contain a succinct description of the change:

- use the imperative, present tense: "change" not "changed" nor "changes"
- don't capitalize the first letter
- no dot (.) at the end

### Body

Just as in the **subject**, use the imperative, present tense: "change" not "changed" nor "changes". The body should include the motivation for the change and contrast this with previous behavior. It also needs to include any references to issue(s) being addressed (e.g. Closes #15, Fixes #21).
