#!/usr/bin/env bash
# Format allows.txt / blocks.txt in place.
#
# Comment and blank lines stay where they are and split the file into blocks.
# Inside a block, entries are sorted by path (C locale, as in
# DaoCloud/public-image-mirror), repeated
# paths are dropped (the first one wins), and so are entries already covered
# by a "/*" or "/**" pattern of the same block. blocks.txt records a reason on
# each line, so covered entries are kept there.
#
# Usage: ./hack/fmt-list.sh <file>...

set -o errexit
set -o nounset
set -o pipefail

export LC_ALL=C

function format() {
    local keep_covered=0
    if [[ "$(basename "$1")" == blocks.txt* ]]; then
        keep_covered=1
    fi

    awk -v keep_covered="${keep_covered}" '
    function covered(path,    i, p, prefix, rest) {
        for (i = 1; i <= n; i++) {
            p = paths[i]
            if (p == path) continue
            if (p ~ /\/\*\*$/) {
                prefix = substr(p, 1, length(p) - 2)
                if (index(path, prefix) == 1) return 1
            } else if (p ~ /\/\*$/) {
                prefix = substr(p, 1, length(p) - 1)
                rest = substr(path, length(prefix) + 1)
                if (index(path, prefix) == 1 && rest != "**" && index(rest, "/") == 0) return 1
            }
        }
        return 0
    }
    function flush(    i, cmd) {
        cmd = "sort -t \"\t\" -k1,1 -k2 | cut -f2-"
        for (i = 1; i <= n; i++)
            if (keep_covered || !covered(paths[i]))
                print paths[i] "\t" entries[i] | cmd
        close(cmd)
        fflush()
        n = 0
        split("", seen)
    }
    { sub(/[ \t\r]+$/, "") }
    /^$/ || /^#/ { flush(); print; fflush(); next }
    !($1 in seen) { seen[$1] = 1; n++; paths[n] = $1; entries[n] = $0 }
    END { flush() }
    ' "$1"
}

for file in "$@"; do
    tmp="$(mktemp)"
    format "${file}" >"${tmp}"
    cat "${tmp}" >"${file}"
    rm -f "${tmp}"
done
