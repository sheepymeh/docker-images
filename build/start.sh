#!/bin/sh

set -eu

for var in $START_ARGS; do
	eval "value=\${$var:-} file=\${${var}_FILE:-}"
	if [ -z "$value" ] && [ -n "$file" ]; then
		value="$(cat "$file")"
		export "$var=$value"
	fi
	if [ -z "$value" ]; then
		echo "Missing $var variable" >&2
		exit 1
	fi
done

eval "${START_HOOK:-}"
exec $START_CMD
