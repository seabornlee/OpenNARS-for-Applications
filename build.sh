#!/bin/sh
rm -f NAR
rm -f src/RuleTable.c
set -e

ARCH=$(uname -m)
if [ "$ARCH" = "arm64" ]; then
    echo "Detected ARM64 (Apple Silicon) - using ARM64 build configuration"
    SSEFLAGS=""
else
    echo "Detected x86_64 - using SSE2 build configuration"
    SSEFLAGS="-mfpmath=sse -msse2"
fi

Str=$(ls src/*.c src/NetworkNAR/*.c | xargs)
echo "Compiling source files: $Str"
echo "Compilation started:"

BaseFlags="-flto -g -pthread -lpthread -D_POSIX_C_SOURCE=199506L -pedantic -std=c99 -g3 -O3 $Str -lm -o NAR"
NoWarn="-Wno-unknown-pragmas -Wno-tautological-compare -Wno-dollar-in-identifier-extension -Wno-unused-parameter -Wno-unused-variable -Wno-strict-prototypes"

gcc $@ -DSTAGE=1 -Wall -Wextra -Wformat-security $NoWarn $BaseFlags
echo "Stage 1 done, generating RuleTable.c..."

./NAR NAL_GenerateRuleTable > ./src/RuleTable.c

echo "Stage 2: compiling with RuleTable.c..."
if [ -n "$SSEFLAGS" ]; then
    gcc $@ $SSEFLAGS -DSTAGE=2 $NoWarn $BaseFlags src/RuleTable.c || (echo "Error with SSE, compiling without SSE..." && gcc $@ -DSTAGE=2 $NoWarn $BaseFlags src/RuleTable.c)
else
    gcc $@ -DSTAGE=2 $NoWarn $BaseFlags src/RuleTable.c
fi

echo "Done."