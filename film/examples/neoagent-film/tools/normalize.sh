#!/bin/sh
# Two-pass linear loudnorm: -14 LUFS, -1 dBTP, without lifting the quiet passages
# (single-pass loudnorm is dynamic and would fill in the silence).
set -e
J=$(ffmpeg -hide_banner -nostats -i assets/audio/score-raw.wav -af loudnorm=I=-14:TP=-1.0:LRA=20:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
v() { echo "$J" | grep "\"$1\"" | sed 's/.*: "\(.*\)".*/\1/'; }
ffmpeg -y -loglevel error -i assets/audio/score-raw.wav -af "loudnorm=I=-14:TP=-1.0:LRA=20:linear=true:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset)" -ar 48000 assets/audio/score.wav
