#!/bin/bash
# Compiles every shader; says how many, and any that fail. The headless tests cannot see a broken shader.
rm -rf $S/shc; $S/bin/pic shaders $S/shc 100 none | grep SHADERS; grep -ah -A3 "SHADER ERROR" $S/shc/look.log | grep -v "^--" | head -${1:-12}; echo "shader errors: $(grep -ac 'SHADER ERROR' $S/shc/look.log)"
