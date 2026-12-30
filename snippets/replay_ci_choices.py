# /// script
# dependencies = ["pyyaml"]
# ///
"""Which checks would the CI rules choose for changes of the past?

    uv run snippets/replay_ci_choices.py origin/main           main against the last commit
    uv run snippets/replay_ci_choices.py <old> <new> <number>  two commits, how many changes

Run it from the repo, also from another repo with the full path. It takes the last merges
and commits of <old> (default 30) and lets the rules of both commits choose. A repo can have
paths-filter in ci.yaml, mise (mise.toml with choose_checks.py), or both. It prints:

  DIFFER   the old and the new rules choose differently
  DISAGREE paths-filter and mise, in the same commit, choose differently
  ERROR    the rules could not choose

The rules are mise.toml and .github/ as in those two commits, so commit new rules first. It
works in temporary copies and changes nothing in the repo. Needs git, uv, R, and mise when
the rules use it. It shows which checks are chosen, not whether they work on GitHub.

For paths-filter it reads `filters`, runs the steps that look into the R files, and works out
the `if:` of every job that uses a workflow of the repo. It knows the patterns *, ** and
!(...), and in `if:` only needs.<job>.outputs.<name>, ==, !=, && and ||.
"""

import json
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from queue import Queue

import yaml

COPIES = 4  # how many changes at the same time


def run(command, folder, **variables):
    done = subprocess.run(
        command,
        cwd=folder,
        capture_output=True,
        text=True,
        check=False,
        env={**os.environ, **variables},
    )
    if done.returncode != 0:
        raise RuntimeError((done.stderr or done.stdout).strip()[-300:])
    return done.stdout.strip()


def git(folder, *command):
    return run(["git", "-c", "core.quotePath=false", *command], folder)


def to_regex(pattern):
    parts = {r"\*\*/": "(?:.*/)?", r"\*\*": ".*", r"\*": "[^/]*"}

    def translate(text):
        found = re.split(r"(\*\*/|\*\*|\*)", text)
        return "".join(parts.get(re.escape(part), re.escape(part)) for part in found)

    pieces = re.split(r"!\(([^)]*)\)([^/]*)", pattern)
    regex = translate(pieces[0])
    for i in range(1, len(pieces), 3):
        rest = translate(pieces[i + 1])
        regex += f"(?!{translate(pieces[i])}{rest}(?:/|$))[^/]*{rest}{translate(pieces[i + 2])}"
    return re.compile(regex + "$")


def is_true(condition, outputs):
    def value(match):
        return repr(outputs.get(match[1], {}).get(match[2], ""))

    text = re.sub(r"needs\.([\w-]+)\.outputs\.([\w-]+)", value, str(condition))
    text = text.replace("&&", " and ").replace("||", " or ").replace("\n", " ")
    return bool(eval(text, {"__builtins__": {}}))


def read_outputs(file):
    lines = (line.split("=", 1) for line in file.read_text().splitlines() if "=" in line)
    return dict(lines)


def filters_of(jobs):
    for step in jobs.get("changes", {}).get("steps", []):
        if "paths-filter" in step.get("uses", ""):
            return yaml.safe_load(step["with"]["filters"])
    return None


def choose_with_filters(copy, jobs, filters, change):
    base = change + "^1"
    files = git(copy, "diff", "--name-only", "--no-renames", base, change).splitlines()
    outputs = {"changes": {}}
    for name, patterns in filters.items():
        hit = any(to_regex(pattern).match(file) for pattern in patterns for file in files)
        outputs["changes"][name] = "true" if hit else "false"
    # the jobs that look into the files, such as r-code
    for name, job in jobs.items():
        if name == "changes" or not job.get("outputs"):
            continue
        written = copy.with_suffix(".steps")
        written.write_text("")
        for step in job["steps"]:
            wanted = "id" in step and "run" in step and "choose_checks.py" not in step["run"]
            if wanted and is_true(step.get("if", "True"), outputs):
                run(
                    ["bash", "-e", "-c", step["run"]],
                    copy,
                    BASE=base,
                    GITHUB_OUTPUT=str(written),
                    RUNNER_TEMP=str(copy.with_suffix(".temp")),
                )
        outputs[name] = read_outputs(written)
    return {
        name
        for name, job in jobs.items()
        if job.get("uses", "").startswith("./") and is_true(job.get("if", "True"), outputs)
    }


def choose_with_mise(copy, change):
    written = copy.with_suffix(".mise")
    written.write_text("")
    run(
        [sys.executable, ".github/scripts/choose_checks.py", change + "^1"],
        copy,
        GITHUB_OUTPUT=str(written),
        GITHUB_STEP_SUMMARY=os.devnull,
        MISE_TRUSTED_CONFIG_PATHS=str(copy.parent),
    )
    return set(json.loads(read_outputs(written)["checks"]))


def choose(copy, rules, change):
    """The choice per kind of rules. The first one is the one that decides."""
    git(copy, "checkout", "--quiet", "--force", change)
    has_mise = "mise.toml" in git(copy, "ls-tree", "--name-only", rules).splitlines()
    git(copy, "checkout", "--quiet", rules, "--", ".github", *["mise.toml"] * has_mise)
    jobs = yaml.safe_load((copy / ".github/workflows/ci.yaml").read_text())["jobs"]
    filters = filters_of(jobs)
    choices = {}
    if filters is not None:
        choices["paths-filter"] = choose_with_filters(copy, jobs, filters, change)
    if has_mise:
        choices["mise"] = choose_with_mise(copy, change)
    if not choices:
        raise RuntimeError("These rules have neither paths-filter nor mise.toml")
    return choices


def difference(first, second, names):
    return "; ".join(
        f"only {name}: {', '.join(sorted(extra))}"
        for name, extra in zip(names, (first - second, second - first), strict=True)
        if extra
    )


def compare(choices):
    """What is wrong for one change, as lines of text."""
    problems = []
    for age, choice in choices.items():
        if len(choice) == 2 and choice["paths-filter"] != choice["mise"]:
            text = difference(choice["paths-filter"], choice["mise"], ("paths-filter", "mise"))
            problems.append(f"DISAGREE in the {age} rules: {text}")
    old, new = (next(iter(choices[age].values())) for age in ("old", "new"))
    if old != new:
        problems.append("DIFFER   " + difference(old, new, ("old", "new")))
    return problems


def main():
    arguments = dict(enumerate(sys.argv[1:]))
    repo = git(".", "rev-parse", "--show-toplevel")
    old = git(repo, "rev-parse", arguments.get(0, "origin/main") + "^{commit}")
    new = git(repo, "rev-parse", arguments.get(1, "HEAD") + "^{commit}")
    log = ["log", "--first-parent", "--min-parents=1", "-n", arguments.get(2, "30")]
    changes = git(repo, *log, "--format=%H", old).splitlines()

    with tempfile.TemporaryDirectory() as folder:
        copies = Queue()
        for i in range(COPIES):
            copy = Path(folder).resolve() / f"copy{i}"
            git(repo, "clone", "--quiet", "--shared", "--no-checkout", repo, str(copy))
            copy.with_suffix(".temp").mkdir()
            copies.put(copy)

        def check(change):
            copy = copies.get()
            try:
                choices = {"old": choose(copy, old, change)}
                choices["new"] = choices["old"] if new == old else choose(copy, new, change)
                return compare(choices), choices
            except RuntimeError as error:
                return [f"ERROR    {error}"], {}
            finally:
                copies.put(copy)

        with ThreadPoolExecutor(COPIES) as pool:
            results = list(pool.map(check, changes))

    for change, (problems, _) in zip(changes, results, strict=True):
        if problems:
            print(git(repo, "log", "-1", "--format=%h %cs %s", change))
            print("\n".join("  " + problem for problem in problems))
    kinds = {age: " and ".join(kind) for _, choices in results for age, kind in choices.items()}
    print(", ".join(f"{age} rules: {kind}" for age, kind in kinds.items()))
    bad = sum(bool(problems) for problems, _ in results)
    print(f"{len(results)} changes, {len(results) - bad} without a difference, {bad} with one")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
