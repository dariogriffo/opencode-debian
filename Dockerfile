# opencode: upstream's OpenCode desktop .deb, repackaged with our control data
FROM debian:bookworm

ARG opencode_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG OPENCODE_RELEASE

RUN mkdir -p /output/DEBIAN

# Upstream's payload, checked and extracted by build_debian.sh: usr/bin/opencode
# (the desktop app), its bundled terminal agent usr/share/opencode/opencode-cli,
# the apparmor profile, .desktop files and icons, and the opt/OpenCode symlink
COPY ${OPENCODE_RELEASE}/usr /output/usr/
COPY ${OPENCODE_RELEASE}/opt /output/opt/

# Upstream's maintainer scripts and dpkg trigger, kept as they are
COPY ${OPENCODE_RELEASE}.ctl/postinst ${OPENCODE_RELEASE}.ctl/postrm ${OPENCODE_RELEASE}.ctl/triggers /output/DEBIAN/

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/copyright /output/usr/share/doc/opencode/
COPY output/changelog.Debian /output/usr/share/doc/opencode/
COPY output/README.md /output/usr/share/doc/opencode/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/opencode/changelog.Debian
RUN sed -i "s/opencode_VERSION/$opencode_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control

# COPY keeps the host's file modes (a 002 umask gives group-writable files)
RUN chmod -R u=rwX,go=rX /output \
    && chmod 755 /output/usr/bin/opencode /output/usr/share/opencode/opencode-cli \
                 /output/DEBIAN/postinst /output/DEBIAN/postrm \
    && chmod 644 /output/DEBIAN/triggers

RUN dpkg-deb -Zxz --build /output /opencode_${FULL_VERSION}.deb
