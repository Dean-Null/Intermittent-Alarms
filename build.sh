#!/usr/bin/env bash
# Builds a .prg for each device using the Connect IQ compiler (monkeyc).
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: ./build.sh [-d device] [-o output_dir] [-k developer_key] [-g]

  -d  Device to build for (default: every product in manifest.xml)
  -o  Output folder (default: deviceBuilds)
  -k  Developer key (default: $CIQ_DEVELOPER_KEY, then ./developer_key)
  -g  Debug build (default: release, as in "Build for Device")
  -h  Show this help

The SDK is found from $CIQ_SDK, then monkeyc on PATH, then the SDK selected
in the Connect IQ SDK Manager.
EOF
}

die() {
    echo "error: $*" >&2
    exit 1
}

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
devices=""
out_dir="$root/deviceBuilds"
key="${CIQ_DEVELOPER_KEY:-$root/developer_key}"
release=true

while getopts ":d:o:k:gh" opt; do
    case "$opt" in
        d) devices="$OPTARG" ;;
        o) out_dir="$OPTARG" ;;
        k) key="$OPTARG" ;;
        g) release=false ;;
        h) usage; exit 0 ;;
        :) usage >&2; die "-$OPTARG needs a value" ;;
        *) usage >&2; die "unknown option -$OPTARG" ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || { usage >&2; die "unexpected argument: $1"; }

find_monkeyc() {
    if [ -n "${CIQ_SDK:-}" ]; then
        echo "$CIQ_SDK/bin/monkeyc"
        return
    fi
    if command -v monkeyc; then
        return
    fi
    local cfg
    for cfg in "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" \
               "$HOME/.Garmin/ConnectIQ/current-sdk.cfg"; do
        if [ -f "$cfg" ]; then
            local sdk
            sdk="$(tr -d '\r\n' < "$cfg")"
            echo "${sdk%/}/bin/monkeyc"
            return
        fi
    done
}

monkeyc="$(find_monkeyc)"
[ -n "$monkeyc" ] || die "Connect IQ SDK not found. Install it with the SDK Manager (https://developer.garmin.com/connect-iq/sdk/) or set CIQ_SDK."
[ -f "$monkeyc" ] || die "monkeyc not found at $monkeyc"

# macOS ships a java stub that exists but fails, so run it rather than look for it.
# Homebrew's openjdk is not linked onto PATH by default, so fall back to it.
if ! java -version >/dev/null 2>&1; then
    for jdk in /opt/homebrew/opt/openjdk /usr/local/opt/openjdk; do
        if [ -x "$jdk/bin/java" ]; then
            export PATH="$jdk/bin:$PATH"
            break
        fi
    done
    java -version >/dev/null 2>&1 || die "Java runtime not found. monkeyc needs one, for example: brew install openjdk"
fi

[ -f "$key" ] || die "developer key not found at $key. Pass -k or set CIQ_DEVELOPER_KEY."

if [ -z "$devices" ]; then
    devices="$(sed -n 's/.*<iq:product id="\([^"]*\)".*/\1/p' "$root/manifest.xml")"
    [ -n "$devices" ] || die "no products listed in manifest.xml"
fi

mkdir -p "$out_dir"
out_dir="$(cd "$out_dir" && pwd)"

for device in $devices; do
    prg="$out_dir/Workday-$device.prg"
    args=(-f "$root/monkey.jungle" -d "$device" -o "$prg" -y "$key" -w)
    if $release; then
        args+=(-r)
    fi

    echo "Building $device..."
    "$monkeyc" "${args[@]}"
    [ -f "$prg" ] || die "monkeyc finished but did not create $prg"
    echo "Built $prg"
done
