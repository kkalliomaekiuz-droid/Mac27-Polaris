#!/bin/bash
# Rebuilds the helper programs into ../dateien
set -eu; cd "$(dirname "$0")"; Z=../dateien
clang -arch x86_64 -mmacosx-version-min=26.0 -O1 -framework IOKit -o $Z/freigeben freigeben.c; codesign -f -s - $Z/freigeben
clang -arch x86_64 -mmacosx-version-min=26.0 -O1 -Wno-everything -dynamiclib -lobjc -lffi -install_name /Library/NullMoth/lib/rbdest.dylib -o $Z/rbdest.dylib uebersetzerhilfe.c; codesign -f -s - $Z/rbdest.dylib
