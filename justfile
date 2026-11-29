addon := "SetCompare"
version := `sed -n 's/^## Version: //p' SetCompare/SetCompare.toc`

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

# Rendert assets/icon.svg nach SetCompare/icon.tga (64x64, 32 Bit).
icon:
    uv run -q --no-project --with cairosvg --with pillow python -I -c "import cairosvg, io; from PIL import Image; Image.open(io.BytesIO(cairosvg.svg2png(url='assets/icon.svg', output_width=64, output_height=64))).convert('RGBA').save('{{addon}}/icon.tga')"
