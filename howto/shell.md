# Shell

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
