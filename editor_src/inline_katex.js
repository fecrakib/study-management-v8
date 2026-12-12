const fs = require('fs');
const d = 'node_modules/katex/dist/';
let css = fs.readFileSync(d + 'katex.min.css', 'utf8');
css = css.replace(/,url\(fonts\/[^)]+\) format\("(woff|truetype)"\)/g, '');
css = css.replace(/url\(fonts\/([^)]+\.woff2)\)/g, (m, f) => 'url(data:font/woff2;base64,' + fs.readFileSync(d + 'fonts/' + f).toString('base64') + ')');
fs.writeFileSync('../assets/export/katex_inline.css', css);
