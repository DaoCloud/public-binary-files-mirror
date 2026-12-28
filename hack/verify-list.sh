#!/usr/bin/env bash
# Check that allows.txt and blocks.txt are formatted, that every entry has a
# reason and a link, and that no path is listed twice within or across the two files.
#
# Usage: ./hack/verify-list.sh

set -o errexit
set -o nounset
set -o pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

files=(allows.txt blocks.txt)
failed=0
tmpdir="$(mktemp -d)"
trap 'rm -rf "${tmpdir}"' EXIT

for file in "${files[@]}"; do
    cp "${file}" "${tmpdir}/${file}"
    ./hack/fmt-list.sh "${tmpdir}/${file}"
    if ! diff -u --label "${file}" --label "${file} (formatted)" "${file}" "${tmpdir}/${file}"; then
        echo "Please run './hack/fmt-list.sh ${file}'"
        failed=1
    fi

    if head -n 1 "${file}" | grep -q '^#'; then
        echo "${file}: must not start with a comment"
        failed=1
    fi

    if ! awk '!/^#/ && !/^[ \t]*$/ && !/^[^ \t]+ # [^|]+ \| https:\/\/[^ ]+( ; https:\/\/[^ ]+)*$/ {
            print FILENAME ":" FNR ": expected \"<path> # <reason> | <link>\": " $0
            bad = 1
        } END { exit bad }' "${file}"; then
        failed=1
    fi
done

if ! awk '!/^#/ && NF {
        if ($1 in seen) {
            print FILENAME ":" FNR ": " $1 " is already listed at " seen[$1]
            bad = 1
        } else {
            seen[$1] = FILENAME ":" FNR
        }
    } END { exit bad }' "${files[@]}"; then
    failed=1
fi

exit "${failed}"
