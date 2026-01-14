# Dockerfile
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
SHELL ["/bin/bash", "-lc"]

# 1) Base deps (Luckfox + Buildroot + Yocto) + ccache
RUN set -euxo pipefail; \
    apt-get update; \
    apt-get install -y --no-install-recommends software-properties-common ca-certificates; \
    add-apt-repository -y universe; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      build-essential binutils gcc g++ make patch sed file findutils bc \
      bzip2 gzip tar cpio unzip xz-utils zstd \
      git cvs subversion mercurial bzr curl wget rsync \
      python-is-python3 python2 python3 python3-dev \
      python3-git python3-jinja2 python3-pexpect python3-pip python3-subunit \
      perl gawk \
      ssh libssl-dev liblz4-tool expect expect-dev patchelf chrpath texinfo \
      diffstat binfmt-support qemu-user-static live-build bison flex fakeroot \
      cmake gcc-multilib g++-multilib device-tree-compiler libncurses5-dev ncurses-dev \
      libgucharmap-2-90-dev expat gpgv2 cpp-aarch64-linux-gnu libgmp-dev libmpc-dev \
      debianutils iputils-ping libacl1 locales socat \
      ccache \
      bsdmainutils bsdextrautils gnupg2 \
      sudo; \
    rm -rf /var/lib/apt/lists/*

# 2) luckfox scripts want python2 as python
RUN set -eux; \
    ln -sf /usr/bin/python2 /usr/local/bin/python; \
    python --version; python2 --version; python3 --version

# 3) configure locale for yocto (requires en_US.UTF-8)
RUN set -eux; \
    sed -i 's/# en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen || true; \
    locale-gen en_US.UTF-8; \
    update-locale LANG=en_US.UTF-8

ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8

# 4) make ccache automatic: compiler "wrappers" first in PATH
# when a build calls gcc/g++/cc/c++, it hits /usr/local/lib/ccache-wrappers/* which runs ccache
RUN set -eux; \
    mkdir -p /usr/local/lib/ccache-wrappers; \
    for c in gcc g++ cc c++ clang clang++; do \
      ln -sf /usr/bin/ccache "/usr/local/lib/ccache-wrappers/$c"; \
    done

ENV PATH="/usr/local/lib/ccache-wrappers:${PATH}"

# 5) create an unprivileged user matching host UID/GID (passed by compose build args)
ARG UID=1000
ARG GID=100

RUN set -eux; \
    # create group only if this numeric GID doesn't already exist
    if ! getent group "${GID}" >/dev/null; then \
      groupadd -g "${GID}" builder; \
    fi; \
    # create user only if it doesn't already exist
    if ! id -u builder >/dev/null 2>&1; then \
      useradd -m -u "${UID}" -g "${GID}" -s /bin/bash builder; \
    else \
      usermod -u "${UID}" -g "${GID}" builder; \
    fi; \
    # make sure home exists and is owned correctly
    mkdir -p /home/builder; \
    chown -R "${UID}:${GID}" /home/builder; \
    # allow builder to use sudo without password
    echo "builder ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers


WORKDIR /work
USER builder
CMD ["/bin/bash"]

