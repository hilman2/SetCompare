addon := "ForeverCompareStats"
version := `sed -n 's/^## Version: //p' ForeverCompareStats/ForeverCompareStats.toc`

# WowUp sucht in einem GitHub-Release das Archiv, dessen Name auf -forever endet.
zip := "dist/" + addon + "-" + version + "-forever.zip"

# Lint und Smoke-Test.
fast: lint test

lint:
    luacheck -q {{addon}} tests

test:
    lua5.1 tests/smoke.lua

# Baut das Archiv zum Entpacken nach Interface/AddOns.
package:
    mkdir -p dist
    rm -f {{zip}}
    zip -q -r {{zip}} {{addon}}
    @echo {{zip}}
