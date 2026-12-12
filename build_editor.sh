#!/usr/bin/env bash
# Builds the offline editor bundle into assets/editor (needs Node.js 18+, run once and after editing editor_src).
set -e
cd "$(dirname "$0")/editor_src"
npm install
npm run build
cp node_modules/katex/dist/katex.min.css ../assets/editor/
cp node_modules/katex/dist/fonts/* ../assets/editor/fonts/
cp index.html ../assets/editor/index.html
# --- export assets (offline PDF/DOCX): KaTeX js + css with inlined fonts, Noto fonts ---
cp node_modules/katex/dist/katex.min.js ../assets/export/
node inline_katex.js
for pkg in noto-sans-bengali noto-serif-bengali noto-sans noto-serif; do
  cp node_modules/@fontsource/$pkg/files/$pkg-{bengali,latin}-{400,700}-normal.woff2 ../assets/fonts/ 2>/dev/null || true
  cp node_modules/@fontsource/$pkg/files/$pkg-latin-400-italic.woff2 ../assets/fonts/ 2>/dev/null || true
done
echo "Editor + export assets ready."
