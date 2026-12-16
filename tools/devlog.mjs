import { readFileSync, writeFileSync, existsSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

process.chdir(fileURLToPath(new URL('../', import.meta.url)))
const entries = JSON.parse(readFileSync('devlog/entries.json', 'utf8')).reverse()
const fields = { decision: 'Decisión', auto: 'Pruebas automáticas', visual: 'Revisión visual', pending: 'Pendiente' }
const escape = s => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;')
const date = new Intl.DateTimeFormat('es-ES', { dateStyle: 'long', timeZone: 'UTC' })
const html = []
const md = ['# Historial de cambios', '<!-- Generado a partir de devlog/entries.json -->']
for (const e of entries) {
  const { version, title, status, text, image, alt } = e
  if (image && (!/^[\w.-]+\.(png|webp|jpg|gif)$/.test(image) || !existsSync('devlog/' + image) || !alt)) {
    throw Error('Revisa la captura y el texto alternativo de ' + version)
  }
  const lines = Object.entries(fields).filter(([key]) => e[key])
  const words = [text, ...lines.map(([k]) => e[k])].join(' ').trim().split(/\s+/).length
  if (words < 30 || words > 80) console.warn(version, words + ' palabras')
  html.push(`<article id="v${escape(version)}">
  <header><span>v${escape(version)}</span><time datetime="${escape(e.date)}">${date.format(new Date(e.date))}</time><b>${escape(status)}</b></header>
  <h2>${escape(title)}</h2>
  <div class="entry">
${image ? `    <a href="${image}"><img src="${image}" alt="${escape(alt)}" loading="lazy"></a>\n` : ''}    <div><p>${escape(text)}</p><dl>
      ${lines.map(([k, label]) => `<dt>${label}</dt><dd>${escape(e[k])}</dd>`).join('\n      ')}
    </dl></div>
  </div>
</article>`)
  md.push(`## ${version} · ${title} · ${e.date} · ${status}`, text,
    lines.map(([k, label]) => `- **${label}** — ${e[k]}`).join('\n'))
  if (image) md.push(`[Captura del juego](devlog/${image})`)
}
const page = `<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Diario de desarrollo · Survival Horror Coop</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<main>
  <div class="mast"><span>Survival Horror Coop</span><a href="../CHANGELOG.md">Changelog ↗</a></div>
  <h1>Diario de desarrollo</h1>
  ${html.join('\n  ')}
</main>
</body>
</html>
`
for (const [path, content] of [['devlog/index.html', page], ['CHANGELOG.md', md.join('\n\n') + '\n']]) {
  if (process.argv.includes('--check')) {
    if (readFileSync(path, 'utf8').replaceAll('\r\n', '\n') !== content) throw Error('Regenera ' + path)
  } else writeFileSync(path, content)
}
console.log(entries.length, 'hitos · devlog/index.html · CHANGELOG.md')
