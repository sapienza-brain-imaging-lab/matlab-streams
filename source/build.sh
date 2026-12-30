#!/bin/sh
# Compiles zlibmex for all platforms, on a Mac with the Xcode tools and Docker.
# Only the headers of MATLAB are needed. Usage: build.sh /Applications/MATLAB_R20XXx.app
set -e
cd "$(dirname "$0")"
# A copy, since Docker cannot access the applications
include=$(mktemp -d)
trap 'rm -r "$include"' EXIT
cp "$1/extern/include/"*.h "$include"
output="$PWD/../toolbox/+stream/+internal"
sources="zlibmex.c zlib/adler32.c zlib/crc32.c zlib/deflate.c zlib/inffast.c zlib/inflate.c zlib/inftrees.c zlib/trees.c zlib/zutil.c"

# The other functions, such as those of zlib, are hidden: MATLAB has its own version of them
for arch in arm64:maca64 x86_64:maci64; do
	clang -arch ${arch%:*} -mmacosx-version-min=11 -O2 -bundle -undefined dynamic_lookup \
		-Wl,-exported_symbol,_mexFunction -I"$include" -o "$output/zlibmex.mex${arch#*:}" $sources
done

# The libraries of MATLAB are replaced by empty ones, with the same names and functions.
docker run --rm -i --platform linux/amd64 -v "$PWD:/source:ro" -v "$include:/include:ro" -v "$output:/output" \
	-w /source -e SOURCES="$sources" ubuntu:24.04 sh -e <<'END'
apt-get update -qq
apt-get install -qq -y --no-install-recommends gcc libc6-dev gcc-mingw-w64-x86-64 > /dev/null 2>&1
for name in mx mex; do
	gcc -shared -nostdlib -Wl,-soname,lib$name.so -o /tmp/lib$name.so -x c /dev/null
done
echo '{ global: mexFunction; local: *; };' > /tmp/exported
gcc -shared -fPIC -O2 -I/include -Wl,--version-script=/tmp/exported -Wl,--no-as-needed \
	-o /output/zlibmex.mexa64 $SOURCES -L/tmp -lmx -lmex

x86_64-w64-mingw32-gcc -c -O2 -I/include -o /tmp/zlibmex.o zlibmex.c
functions=$(x86_64-w64-mingw32-nm -u /tmp/zlibmex.o | awk '{print $2}' | sed 's/^__imp_//' | grep '^me\?x[A-Z]' | sort -u)
for name in mx mex; do
	{ echo "LIBRARY lib$name.dll"; echo EXPORTS; echo "$functions" | grep "^$name[A-Z]"; } > /tmp/$name.def
	(cd /tmp; x86_64-w64-mingw32-dlltool -d $name.def -l lib$name.a)
done
echo 'EXPORTS mexFunction' > /tmp/exported.def
x86_64-w64-mingw32-gcc -shared -static-libgcc -O2 -I/include -o /output/zlibmex.mexw64 $SOURCES /tmp/exported.def -L/tmp -lmx -lmex
x86_64-w64-mingw32-strip /output/zlibmex.mexw64
END
