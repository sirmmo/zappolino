#!/bin/sh
# Runs Godot 4.4.1 (headless) in Docker on this project: sh tools/godot.sh <godot args...>
#   sh tools/godot.sh --headless --import
#   sh tools/godot.sh --headless -s tests/run_tests.gd
# GODOT_TIMEOUT (seconds, default 900) stops a run that hangs; GODOT_DOCKER_ARGS adds docker flags.
set -e
cd "$(dirname "$0")/.."
exec docker run --rm -i -v "$PWD":/p -w /p ${GODOT_DOCKER_ARGS:-} barichello/godot-ci:4.4.1 \
  timeout "${GODOT_TIMEOUT:-900}" godot "$@"
