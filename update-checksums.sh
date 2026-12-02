#!/usr/bin/env sh
set -e
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
MIRROR=https://download.docker.com

dl()
{
    local ver=$1
    local app=$2
    local os=$3
    local arch=$4
    local url=$MIRROR/$os/static/stable/$arch/$app-$ver.tgz
    local lfile=$DIR/$app-$os-$arch-$ver.tgz

    curl -fsSL --proto '=https' --tlsv1.2 -o "$lfile" "$url"
    local sum
    sum=$(sha256sum "$lfile" | awk '{print $1}')
    rm -f "$lfile"
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'
    then
        echo "bad checksum for $url: '$sum'" >&2
        exit 1
    fi
    printf "      # %s\n" "$url"
    printf "      %s: sha256:%s\n" "$arch" "$sum"
}

dl_ver_root () {
    local ver=$1

    printf "  '%s':\n" $ver
    printf "    %s:\n" linux
    dl $ver docker linux aarch64
    dl $ver docker linux armel
    dl $ver docker linux armhf
    dl $ver docker linux x86_64
    printf "    %s:\n" mac
    dl $ver docker mac x86_64
    dl $ver docker mac aarch64
}

dl_ver_rootless() {
    local ver=$1

    printf "  '%s':\n" $ver
    printf "    %s:\n" linux
    dl $ver docker-rootless-extras linux aarch64
    dl $ver docker-rootless-extras linux armel
    dl $ver docker-rootless-extras linux armhf
    dl $ver docker-rootless-extras linux x86_64
}

dl_ver() {
    local ver=$1
    # generate fully before appending so a failed download leaves the files untouched
    dl_ver_root $ver > "$DIR/root.yml"
    dl_ver_rootless $ver > "$DIR/rootless.yml"
    cat "$DIR/root.yml" >> defaults/main/checksums.yml
    cat "$DIR/rootless.yml" >> defaults/main/rootless-checksums.yml
}

for v in "${@:-29.10.1}"; do
    dl_ver "$v"
done
