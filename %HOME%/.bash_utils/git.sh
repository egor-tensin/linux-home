# Copyright (c) 2016 Egor Tensin <egor@tensin.name>
# This file is part of the "linux-home" project.
# For details, see https://github.com/egor-tensin/linux-home
# Distributed under the MIT License.

branch_eol_normalized() (
    _bash_func_prelude

    local status
    status="$( git status --porcelain )"

    if [ -n "$status" ]; then
        echo "${FUNCNAME[0]}: repository isn't clean" >&2
        return 1
    fi

    local normalized=0

    local line
    git ls-files -z --eol | while IFS= read -d '' -r line; do
        local eolinfo
        if ! eolinfo="$( expr "$line" : 'i/\([^ ]*\)' )"; then
            echo "${FUNCNAME[0]}: couldn't extract eolinfo from: $line" >&2
            return 1
        fi

        local path
        if ! path="$( expr "$line" : $'[^\t]*\t\\(.*\\)' )"; then
            echo "${FUNCNAME[0]}: couldn't extract file path from: $line" >&2
            return 1
        fi

        if [ "$eolinfo" == crlf ]; then
            echo "${FUNCNAME[0]}: CRLF line endings in file: $path" >&2
        elif [ "$eolinfo" == mixed ]; then
            echo "${FUNCNAME[0]}: mixed line endings in file: $path" >&2
        else
            continue
        fi

        normalized=1
    done

    return "$normalized"
)

branch_doslint() (
    _bash_func_prelude

    local -a paths

    local path
    git ls-tree -r --name-only -z HEAD | while IFS= read -d '' -r path; do
        paths+=("$path")
    done

    doslint ${paths[@]+"${paths[@]}"}
)

branch_lint() (
    _bash_func_prelude

    local -a paths

    local path
    git ls-tree -r --name-only -z HEAD | while IFS= read -d '' -r path; do
        paths+=("$path")
    done

    lint ${paths[@]+"${paths[@]}"}
)

git_replace() (
    _bash_func_prelude

    if [ "$#" -ne 2 ]; then
        echo "usage: ${FUNCNAME[0]} STR SUB" 1>&2
        exit 1
    fi

    local str="$1"
    local sub="$2"

    local path
    local -a paths=()

    git grep -z --files-with-matches -- "$str" |
    while IFS= read -d '' -r path; do
        paths+=("$path")
    done

    file_replace "$str" "$sub" ${paths[@]+"${paths[@]}"}
)

git_replace_word() (
    _bash_func_prelude

    if [ "$#" -ne 2 ]; then
        echo "usage: ${FUNCNAME[0]} STR SUB" 1>&2
        exit 1
    fi

    local str="$1"
    local sub="$2"

    local path
    local -a paths=()

    git grep -z --files-with-matches -- "$str" |
    while IFS= read -d '' -r path; do
        paths+=("$path")
    done

    file_replace_word "$str" "$sub" ${paths[@]+"${paths[@]}"}
)

clone() (
    _bash_func_prelude

    if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
        echo "usage: ${FUNCNAME[0]} NAME [bb]" >&2
        exit 1
    fi

    local username=egor-tensin
    local host=
    [ "$#" -gt 1 ] && host="$2"
    local name="$1"

    case "$host" in
        '')
            host='github.com'
            ;;
        bb)
            host='ssh.bitbucket.org'
            ;;
        *)
            echo "${FUNCNAME[0]}: invalid host: $host" >&2
            return 1
            ;;
    esac

    git clone --recursive "ssh://git@$host/egor-tensin/$name.git"
)
