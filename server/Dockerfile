# Back2Uo CoD2 1.3 dedicated server: zk_libcod v16 with the Back2Uo extra modules (extra/).
#
# Built like the image of github.com/rutkowski-tomasz/cod2-server (server/Dockerfile), but not
# FROM it: zk_libcod comes straight from github.com/ibuddieat/zk_libcod at ZK_LIBCOD_VERSION.
# The runtime matches the cod2-server image (paths under /cod2, user 1001:1002, COD2_SET_* and
# PARAMS_* variables of entrypoint.sh), so the docker-compose files work unchanged.
#
# Taken from cod2-server (tag v$TOMASZ_VERSION):
#   server/cod2_lnxded/1_$cod2_patch    the dedicated server binary
#   server/entrypoint.sh                turns COD2_SET_* into +set arguments, preloads libcod
#   server/extra/nl_level.cpp, nl.hpp   getPlayersByViewOriginInRange & co. (not in zk_libcod v16)
# Not taken, zk_libcod v16 has its own: hooks.patch, gsc_graph* (graph*), nl_utils.cpp (sha256,
# collapseColors, stripColors: would clash at link time), setReloadSpeedScale of nl_player.cpp
# (v16: setPlayerWeaponReloadTime). The rest of nl_*.cpp is not used by Back2Uo.
#
# The script functions and methods of extra/ are registered in extra/back2uo_hooks.cpp.

ARG UBUNTU_VERSION=24.04

# --- Build: libcod.so ---------------------------------------------------------------------------
FROM ubuntu:${UBUNTU_VERSION} AS build

ARG ZK_LIBCOD_VERSION=v16.0
ARG TOMASZ_VERSION=0.35
ARG cod2_patch=3
# 0 = no MySQL, 1 = default variant, 2 = VoroN's variant
ARG mysql_variant=1
ARG enable_unsafe=true
# httpFetch and webSocket: builds mbedTLS and libwebsockets from the zk_libcod submodules
ARG enable_http=true

RUN dpkg --add-architecture i386 \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
        g++-multilib \
        make \
        cmake \
        python3 \
        python3-jinja2 \
        python3-jsonschema \
        libmysqlclient-dev:i386 \
    && rm -rf /var/lib/apt/lists/*

# zk_libcod; the submodules are only needed for http (mbedTLS needs its own submodules too)
RUN git -c advice.detachedHead=false clone -q --depth 1 --branch "$ZK_LIBCOD_VERSION" \
        https://github.com/ibuddieat/zk_libcod.git /libcod \
    && if [ "$enable_http" = true ]; then \
        git -C /libcod submodule update -q --init --recursive --depth 1 code/lib/mbedtls \
        && git -C /libcod submodule update -q --init --depth 1 code/lib/libwebsockets; \
    fi

# cod2-server: only the files listed above
RUN git init -q /tomasz \
    && git -C /tomasz fetch -q --depth 1 https://github.com/rutkowski-tomasz/cod2-server.git \
        "refs/tags/v$TOMASZ_VERSION:refs/tags/v$TOMASZ_VERSION" \
    && git -C /tomasz checkout -q "v$TOMASZ_VERSION" \
    && mkdir -p /libcod/code/extra /out \
    && cp /tomasz/server/extra/nl.hpp /tomasz/server/extra/nl_level.cpp /libcod/code/extra/ \
    && cp /tomasz/server/cod2_lnxded/1_${cod2_patch} /out/cod2_lnxded \
    && cp /tomasz/server/entrypoint.sh /out/entrypoint.sh \
    && rm -rf /tomasz

COPY extra/ /libcod/code/extra/

WORKDIR /libcod/code
RUN ./doit.sh \
        "$([ "$mysql_variant" = 0 ] && echo nomysql || echo "mysql${mysql_variant}")" \
        nospeex \
        "$([ "$enable_unsafe" = true ] && echo unsafe)" \
        "$([ "$enable_http" = true ] && echo http)" \
    && cp bin/libcod2.so /out/libcod.so

# --- Runtime ------------------------------------------------------------------------------------
FROM ubuntu:${UBUNTU_VERSION}

ARG mysql_variant=1
ARG user=cod2
ARG group=cod2
ARG uid=1001
ARG gid=1002

# libstdc++5: cod2_lnxded; libstdc++6: libcod.so (g++); netcat: health check
RUN dpkg --add-architecture i386 \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        netcat-openbsd \
        libstdc++5:i386 \
        libstdc++6:i386 \
        $([ "$mysql_variant" = 0 ] || echo libmysqlclient21:i386) \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -g ${gid} ${group} \
    && useradd -u ${uid} -g ${group} -s /bin/sh -d /cod2 ${user} \
    && mkdir -p /cod2/main /cod2/library /cod2/home \
    && chown -R ${uid}:${gid} /cod2

WORKDIR /cod2
COPY --from=build --chown=${uid}:${gid} --chmod=755 /out/ /cod2/

USER ${uid}:${gid}

# Server info every 5 seconds, 7 times (enough for a map change without a restart)
HEALTHCHECK --interval=5s --timeout=3s --retries=7 \
    CMD printf '\377\377\377\377getinfo' | nc -w 1 -u 127.0.0.1 "${COD2_SET_net_port:-28960}" | grep -q .

ENTRYPOINT ["/cod2/entrypoint.sh"]
