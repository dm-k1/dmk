# Python environments

One virtual environment (`.venv`) per project, made with uv. The global Python
stays as it is: nothing is installed into it, and it does not need upgrading
for a project.

## Install

```sh
brew install uv
```

uv also downloads the Python version a project asks for.

## Set up

### Block global installs

In `~/.zshrc`, so that `pip install` outside an environment fails instead of
changing the global Python:

```sh
export PIP_REQUIRE_VIRTUALENV=true
```

### A new project

From the project folder:

```sh
uv venv --python 3.12
uv pip install pandas ipykernel   # what the project needs
uv pip freeze > requirements-frozen.txt
```

`uv pip` finds the `.venv` in the folder, so activating it is not needed. To
run something with it: `.venv/bin/python script.py`. uv puts a `.gitignore`
inside `.venv`, so git skips it.

In an R package, also keep it out of the build:

```r
usethis::use_build_ignore(".venv")
```

### Rebuild on another computer

```sh
uv venv --python 3.12
uv pip install -r requirements-frozen.txt
```

## Use

### VS Code and Data Wrangler

Data Wrangler needs an environment with pandas and ipykernel, also in an R
project where it only opens CSV files:

```sh
uv venv --python 3.12 && uv pip install pandas ipykernel
```

Then run **Developer: Reload Window** and pick `.venv` as the kernel.

- Open the folder that holds the `.venv`. VS Code may not find it from a
  subfolder; then choose it with **Python: Select Interpreter**.
- "Data Wrangler requires Python 3.8 or above" can also mean that it found no
  Python it can use. Check for a `.venv` before upgrading anything.
- Pythons listed in the setting `jupyter.kernels.excludePythonEnvironments`
  are hidden from the kernel picker.

### Try something without a project

Python with any package, without a folder or an environment to look after:

```sh
uv run --no-project --python 3.12 --with pandas --with matplotlib python
```

This opens Python with those packages; put `script.py` after `python` to run a
script instead. Nothing is added to the global Python. The first run downloads
the packages, later runs use uv's cache. For work worth keeping, make a
project with its own `.venv`, so the versions are recorded.

### After moving or renaming a project

An environment holds absolute paths, so it breaks when its folder moves. Make
it again:

```sh
uv venv --clear --python 3.12
uv pip install -r requirements-frozen.txt
```

A kernel registered with `ipykernel install` still points to the old folder.
List them, and remove the old one:

```sh
.venv/bin/jupyter kernelspec list
.venv/bin/jupyter kernelspec remove <name>
```

VS Code finds the `.venv` of the open folder by itself, so registering a
kernel is usually not needed.

## Not this

- Installing packages into the system or Homebrew Python: projects then share
  versions, and a Homebrew upgrade can break them.
- Upgrading the global Python to fix one project: give the project its own
  version with `uv venv --python`.
- conda, pyenv or pipx next to uv: uv covers Python versions, environments and
  command line tools (`uv tool install`).
- One shared environment for all projects: an update for one can break
  another.
