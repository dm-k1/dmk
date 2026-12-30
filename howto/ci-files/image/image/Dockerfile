# The environment of the real run: R, the packages of renv.lock and what they
# need. The code and the data are not in it: the project folder is mounted when
# it runs.
#
#   docker run --rm -v "$PWD":/project -w /project <image> Rscript run.R

# The version of R in renv.lock. Rocker rebuilds its images now and then, so the
# tag alone is not always the same image; the digest is. Change both together:
#   docker buildx imagetools inspect rocker/r-ver:4.6.2
FROM rocker/r-ver:4.6.2@sha256:110cf95959f349835d9885b80772332a2bae4512c19afce99828d4a194ebe84c

# What the packages need from the system. renv::sysreqs() lists it for this
# project
RUN apt-get update && apt-get install -y --no-install-recommends \
      git \
      libcurl4-openssl-dev \
      libssl-dev \
      libxml2-dev \
    && rm -rf /var/lib/apt/lists/*

# Large parts that seldom change, such as CmdStan with a fixed version, go here:
# before renv.lock, so a new package does not build them again

# The versions in renv.lock, ready-built for the Ubuntu of this image where they
# exist
COPY renv.lock /tmp/renv.lock
RUN . /etc/os-release \
  && export CRAN="https://p3m.dev/cran/__linux__/$VERSION_CODENAME/latest" \
  && Rscript -e 'install.packages("renv", repos = Sys.getenv("CRAN"))' \
  && Rscript -e 'renv::restore(lockfile = "/tmp/renv.lock", library = .libPaths()[1], repos = c(CRAN = Sys.getenv("CRAN")), prompt = FALSE)'

# Does every package load? Better to fail here than in the real run
RUN Rscript -e 'for (p in names(renv::lockfile_read("/tmp/renv.lock")$Packages)) loadNamespace(p)'

WORKDIR /project
