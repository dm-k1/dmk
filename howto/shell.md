# Shell

### Check a script for mistakes: ShellCheck

ShellCheck reads a shell script without running it and points out likely
mistakes, such as a variable without quotes. The shell itself seldom stops at
these. Install it once with `brew install shellcheck`. Then, for every script in
a repo:

```sh
git ls-files -z '*.sh' | xargs -0 shellcheck -x
```

No output means that it found nothing. Every warning has a code, such as
`SC2086`, with a page that explains it: <https://www.shellcheck.net/wiki/SC2086>.

- `-x` also reads a file that a script loads. When its name is in a variable,
  say above that line which file to read, from the folder where you run the
  check:

  ```sh
  # shellcheck source=cluster/settings.example
  . "$settings"
  ```

- To allow one warning, put `# shellcheck disable=SC2034` with the reason above
  the line.
- It does not know what the script should do: only a real run shows that.

On GitHub, `ubuntu-latest` already has it. Add the job to the `needs` of `ci-ok`
([ci.md](ci.md#one-check-that-sums-them-up-ci-ok)):

```yaml
  shellcheck:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - run: git ls-files -z '*.sh' | xargs -0 shellcheck -x
```

Source: <https://www.shellcheck.net>

### Find large files

```sh
du -ah . | sort -rh | head -n 20
```

Lists the 20 largest files and folders under the current directory. Source: <https://www.gnu.org/software/coreutils/du>

### Count files by extension

```sh
find . -type f | sed 's/.*\.//' | sort | uniq -c | sort -rn
```

Tallies files by extension, most common first. Source: <https://www.gnu.org/software/findutils/>

### Search text in files

```sh
grep -rn "pattern" --include="*.R" .
```

Recursively searches R files for a pattern, with line numbers. Source: <https://www.gnu.org/software/grep/>
