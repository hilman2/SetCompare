addon := "ForeverCompareStats"
version := `sed -n 's/^## Version: //p' ForeverCompareStats/ForeverCompareStats.toc`

# Lint und Smoke-Test.
fast: lint test

lint:
    luacheck -q {{addon}} tests

test:
    lua5.1 tests/smoke.lua

# Baut dist/ForeverCompareStats-<Version>.zip zum Entpacken nach Interface/AddOns.
package:
    mkdir -p dist
    rm -f dist/{{addon}}-{{version}}.zip
    zip -q -r dist/{{addon}}-{{version}}.zip {{addon}}
    @echo dist/{{addon}}-{{version}}.zip
