#!/usr/bin/env bash
# Compiles the mod against the game in ./vs and packs it into ./out, then its test mods ("beside" in base.json) into ./out-beside.
#   build.sh [net10.0]
# The mod's own and not Base's: the mod's project packs its zip itself (into release/). The second half is Base's in short.
set -uo pipefail
eval "$(python3 .github/scripts/modcfg.py)" || exit 1
tfm="${1:-net10.0}"
mkdir -p ci
rm -rf out out-beside build-out release && mkdir -p out out-beside

build() { # project, where to
  dotnet build "$1" -c Release -p:VintageStoryDir="$PWD/vs" -p:VintageStoryPath="$PWD/vs" -p:TargetFramework="$tfm" -o "$2" 2>&1 | tee -a ci/build.log
  [ "${PIPESTATUS[0]}" -eq 0 ] && return
  grep -E " error " ci/build.log | sed -E 's/ \[[^]]*\]$//' | sort -u | head -10 | while read -r line; do echo "::error::$line"; done
  echo "BUILD FAILED ($1)" >&2
  exit 1
}
: > ci/build.log
build "$ASSEMBLY.csproj" "$PWD/build-out"
zip="$PWD/out/${MODID}_${VERSION}.zip"
cp "release/${MODID}_${VERSION}.zip" "$zip" || exit 1
python3 tools/check_release.py --zip 2>&1 | tee ci/release-check.txt
[ "${PIPESTATUS[0]}" -eq 0 ] || { rm -f "$zip"; exit 1; }

for d in $BESIDE; do
  build "$(ls "$d"/*.csproj | head -1)" "$PWD/out-beside/built/$d"
  stage=$(mktemp -d)
  cp "$d/modinfo.json" "$stage/" || exit 1
  # its DLL and the libraries it brings, without what the game and the mod itself have: a second copy of those would be loaded too
  for f in "out-beside/built/$d"/*.dll; do
    n=${f##*/}
    [ "$n" = "$ASSEMBLY.dll" ] || [ -e "vs/$n" ] || [ -e "vs/Lib/$n" ] || [ -e "vs/Mods/$n" ] || cp "$f" "$stage/" || exit 1
  done
  ls "$stage"/*.dll > /dev/null 2>&1 || { echo "::error::$d made no DLL"; exit 1; }
  [ -d "$d/assets" ] && cp -r "$d/assets" "$stage/"
  (cd "$stage" && zip -qr "$OLDPWD/out-beside/$(basename "$d").zip" .) || exit 1
  echo "Packed out-beside/$(basename "$d").zip"
done

# The release holds the mod and nothing else: no test, no harness
inside=$(unzip -Z1 "$zip" | grep -v '/$' | sort | tee ci/zip-contents.txt | tr '\n' ' ')
wanted="$( (cd assets && find . -type f | sed 's|^\./|assets/|'; cd ..; printf '%s\n' "$ASSEMBLY.dll" moddb.json modicon.png modinfo.json) | sort | tr '\n' ' ')"
[ "$inside" = "$wanted" ] || { echo "::error::the released zip holds something else than it should: $inside"; rm -f "$zip"; exit 1; }
if grep -qaF TestHarness "build-out/$ASSEMBLY.dll"; then echo "::error::there are tests in the released DLL"; rm -f "$zip"; exit 1; fi
