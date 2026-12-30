"""Did paths-filter (the jobs that ran) and mise choose the same checks?

Run by ci-ok, with the results of its jobs in JOBS. Stops with an error when they differ.
"""

import json
import os
import sys

from choose_checks import NO_CHECKS

jobs = json.loads(os.environ["JOBS"])
ran = {name for name, job in jobs.items() if job["result"] != "skipped"} - NO_CHECKS
mise = set(json.loads(jobs["same-choice"]["outputs"]["checks"]))
if jobs["changes"]["outputs"].get("release") == "true":
    mise |= {"R-CMD-check", "slow-tests"}  # a release gets these whatever changed

problems = [f"{name}: started by ci.yaml, but not by mise.toml" for name in sorted(ran - mise)]
problems += [f"{name}: started by mise.toml, but not by ci.yaml" for name in sorted(mise - ran)]
if problems:
    print("::error::The two lists of checks differ: " + "; ".join(problems))
    sys.exit(
        "The files of each check are in ci.yaml (filters) and in mise.toml: make them the same.\n"
        "The reasons are on the summary page, in the table of same-choice."
    )
print("The same choice:", ", ".join(sorted(mise)) or "no checks")
