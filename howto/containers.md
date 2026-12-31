# Containers: the same software on another machine

An image holds a whole system: R, the packages, CmdStan and the system's own
files. A container is an image that runs. With one, a cluster or a cloud machine
uses exactly what the tests used.

## Find what you need

| I want to | Section |
|---|---|
| know if I need one | [Is an image needed?](#is-an-image-needed) |
| give a study its image | [Set up](#set-up) |
| know what goes in it, and what does not | [What goes in](#what-goes-in) |
| be sure which image made a result | [Name and digest](#name-and-digest-which-image-made-this-result) |
| test in the same image as the real run | [ci-studies.md](ci-studies.md#test-with-the-versions-of-the-real-run) |
| run it on a cluster | [Run it](#run-it) |
| remove old images, or give the repo another name | [Clean up](#clean-up-and-another-name-for-the-repo) |
| keep the image when I publish | [Archive](#keep-the-image-when-you-publish) |

## Is an image needed?

| Where it runs | What to use |
|---|---|
| on your own computer | `renv.lock`, no image |
| a package | no image: it has to work with the versions its users have |
| on a cluster or in the cloud | an image |

An image costs time: the first build of one with CmdStan can take hours.

## Install

Nothing: GitHub builds it. Docker is only needed to run or build one on your own
computer.

## Set up

1. Record the versions: `renv::snapshot()`.
2. Copy the files, from the folder of the project:

   ```sh
   cp -Rn path/to/dmk/howto/ci-files/image/. .
   ```

3. In `image/Dockerfile`: the version of R that is in `renv.lock`, with its
   digest, and what the packages need from the system (`renv::sysreqs()`).
4. Push. GitHub builds the image and publishes it as
   `ghcr.io/<owner>/<repo>:env-<fingerprint>`.
5. Look once whether the package is public (on GitHub: Packages > the package >
   Package settings). A new one can start as private, and then a cluster cannot
   download it without logging in.
6. Let the tests
   [wait for the image and run in it](ci-studies.md#test-with-the-versions-of-the-real-run).

**One package per repo, with the name of the repo, made by the repo's own
workflow.** Then it belongs to that repo, and the workflow may write to it
without any setting. An image pushed by hand does not.

## Use

### What goes in

| In the image | Not in the image |
|---|---|
| R, the packages of `renv.lock`, CmdStan, system files | the code: mounted, so a changed line needs no new image |
| all with a fixed version, never `latest` | data: mounted, and never private data |
| | passwords and keys |

- Code in the image is fine too, and usual for software that others only run.
  For a study that still changes, mounting is quicker. Then the results have to
  say which commit ran.
- **What changes least goes first** in the `Dockerfile`. A change builds
  everything after it again, so CmdStan goes before `renv.lock`.
- **Fix the base image with its digest too.** `rocker/r-ver:4.6.2` always has
  that R, but Rocker rebuilds it now and then with other system files. Fixed
  also means no security updates: fine for a study, not for a website.

### Name and digest: which image made this result?

**Problem.** A name can move. An image that is built again under the same name
replaces the old one, also with the same `renv.lock`. The name in the notes then
points to an image that never made the results.

**How it works.** An image has two names:

| | Example | Can it move? |
|---|---|---|
| tag | `env-c4893495cf21` | yes |
| digest | `sha256:8ba2984a...` | no |

- The **tag** is a fingerprint of the files the image is built from
  (`image/image_tag.sh`). So every commit finds its own image, and one without
  an image stops at the start and does not run in the wrong one.
- The **digest** goes with the results, next to the commit. It is on the page of
  the run that built the image, and:

  ```sh
  docker buildx imagetools inspect "$IMAGE" --format '{{.Manifest.Digest}}'
  ```

- The workflow never builds over an image that is there. Never do it by hand
  either.
- Keep the log of the real run: it has the digest that was used, whatever the
  notes say.

### Run it

```sh
IMAGE="ghcr.io/<owner>/<repo>:$(image/image_tag.sh)"
docker run --rm -v "$PWD":/project -w /project "$IMAGE" Rscript run.R
```

Clusters seldom allow Docker. Apptainer runs the same image:

```sh
apptainer pull study.sif "docker://$IMAGE"
apptainer exec --bind "$PWD":/project --pwd /project study.sif Rscript run.R
```

For the real run, use the digest: `ghcr.io/<owner>/<repo>@sha256:...`.

### Clean up, and another name for the repo

Keep the images that a result names. The others were for testing and may go.

1. List every result that has to stay, also the older ones at a Git tag. Each
   has its image, also when its notes only say `main` or `latest`.
2. Find the digest in the log of the run: `docker pull` prints it
   (`Digest: sha256:...`). No log? Compare dates: an image made **after** the
   results did not make them, so the tag moved.
3. Save the list of all images with their dates, then delete. **GitHub can
   restore a package for 30 days, but not once its name is used again.**

A package keeps its old name when the repo gets another one. Copy the images
that results name to the new package, in a workflow of the repo
(`packages: write`). skopeo is already on GitHub's Ubuntu machines:

```sh
echo "$TOKEN" | skopeo login ghcr.io --username "$GITHUB_ACTOR" --password-stdin   # TOKEN: secrets.GITHUB_TOKEN
skopeo copy --all --preserve-digests "docker://$OLD@$DIGEST" "docker://$NEW:$TAG"
skopeo inspect --raw "docker://$NEW:$TAG" | sha256sum   # has to be $DIGEST
```

Compare the digest, and start R in the copy once, before deleting the old
package.

### Keep the image when you publish

GitHub is for sharing, not for keeping: a package can be deleted. And a
`Dockerfile` seldom gives exactly the same image again years later. So when the
paper comes out, save the image as a file and put it in an archive with a DOI,
such as Zenodo, together with the results:

```sh
docker pull "$IMAGE"
docker save "$IMAGE" | gzip > image.tar.gz   # back with: docker load -i image.tar.gz
```

## Not this

- `latest`, or the name of a branch, as the only name: both move with every
  build.
- Building over an image that results name.
- An image pushed from your own computer: nobody can see how it was made.
- An image for a package or for work that only runs here: `renv.lock` or CI is
  enough.

Fixed versions, building with CI, data outside the image and archiving are
advice from the sources below. The fingerprint as name, one package per repo and
what to clean up are choices made here.

Sources:
[Nüst and others (2020), Ten simple rules for writing Dockerfiles for reproducible data science](https://doi.org/10.1371/journal.pcbi.1008316);
[Docker, best practices](https://docs.docker.com/build/building/best-practices/);
[GitHub, container registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry);
[GitHub, deleting and restoring a package](https://docs.github.com/en/packages/learn-github-packages/deleting-and-restoring-a-package);
[Rocker, reproducibility](https://rocker-project.org/use/reproducibility.html);
[renv with Docker](https://rstudio.github.io/renv/articles/docker.html)
