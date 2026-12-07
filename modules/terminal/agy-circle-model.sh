# shellcheck shell=bash disable=SC2154
# Sourced by agy's wrapper, before it runs agy, with `circle_model` set to a
# model slug. A start in the sigil-workings project, the crafting circle's,
# takes that model unless the command line names its own model, effort or
# settings; any other start, and the saved default, are left alone. The
# flags go in front, where agy takes its own: only a command line that
# opens with a flag is changed, so no subcommand sees them.
agy_circle_project=
agy_circle_named=
agy_circle_previous=
case "${1-}" in
-*)
    for agy_circle_arg in "$@"; do
        case "$agy_circle_arg" in
        --) break ;;
        -project=* | --project=*) agy_circle_project=${agy_circle_arg#*=} ;;
        -model | --model | -model=* | --model=* | -effort | --effort | -effort=* | --effort=* | -settings | --settings | -settings=* | --settings=*)
            agy_circle_named=1
            ;;
        *)
            case "$agy_circle_previous" in
            -project | --project) agy_circle_project=$agy_circle_arg ;;
            esac
            ;;
        esac
        agy_circle_previous=$agy_circle_arg
    done
    if [ "$agy_circle_project" = sigil-workings ] && [ -z "$agy_circle_named" ]; then
        set -- --model "$circle_model" "$@"
    fi
    ;;
esac
unset agy_circle_project agy_circle_named agy_circle_previous agy_circle_arg
