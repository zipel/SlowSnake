/* Puts src/ together into one file, index.html, that opens anywhere without a server. Run: node tools/build.js */
const fs = require('fs'), path = require('path'), src = path.join(__dirname, '..', 'src');
const page = fs.readFileSync(path.join(src, 'page.html'), 'utf8').replace(/<script src="([\w.]+)"><\/script>/g, (_, f) => `<script>\n${fs.readFileSync(path.join(src, f), 'utf8').replace(/<\/script/g, '<\\/script')}</script>`);
if (/<script src=/.test(page)) throw new Error('a script was not put in'); fs.writeFileSync(path.join(__dirname, '..', 'index.html'), page); console.log('index.html', Math.round(page.length / 1024) + ' KB');
