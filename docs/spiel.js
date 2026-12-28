// The red die on the start of the page: the sound of the app for a distance, on the camera of werkzeug/seite.
// Numbers and formulas come from RadarKit: beat() and score() in Sounds.swift, Voice in Synthesis.swift, Settings in Types.swift.
'use strict'

const $ = (id) => document.getElementById(id)
const calm = matchMedia('(prefers-reduced-motion: reduce)')

// MARK: Camera, as SceneCamera(height: 34, dist: 24, f: 0.98, aim: 0.44) sees a field of 28.5 x 21 cm, in a picture 1000 wide

const FIELD = { width: 28.5, depth: 21 }
const eye = [FIELD.width / 2, -24, 34], focal = 980
const unit = (v) => { const l = Math.hypot(...v); return v.map((x) => x / l) }
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const ahead = unit([0, FIELD.depth * 0.44 - eye[1], -eye[2]]), right = unit(cross(ahead, [0, 0, 1])), down = cross(ahead, right)

/** cm on and above the table to a point of the picture */
function see(x, y, z = 0) {
  const d = [x - eye[0], y - eye[1], z - eye[2]], far = dot(d, ahead)
  return [500 + focal * dot(d, right) / far, 500 + focal * dot(d, down) / far]
}

/** A point of the picture to cm on the table */
function touch(px, py) {
  const a = (px - 500) / focal, b = (py - 500) / focal, ray = ahead.map((v, i) => v + a * right[i] + b * down[i])
  const t = -eye[2] / Math.min(ray[2], -0.05)
  return [eye[0] + t * ray[0], eye[1] + t * ray[1]]
}

const path = (points) => 'M' + points.map((p) => p.map((v) => v.toFixed(1)).join(' ')).join('L') + 'Z'
const circle = (x, y, r) => path(Array.from({ length: 48 }, (_, i) => see(x + r * Math.cos(i * Math.PI / 24), y + r * Math.sin(i * Math.PI / 24))))

function draw(parent, d, look) {
  const shape = document.createElementNS('http://www.w3.org/2000/svg', 'path')
  shape.setAttribute('d', d)
  for (const [k, v] of Object.entries(look)) shape.setAttribute(k, v)
  parent.append(shape)
  return shape
}

// MARK: The die

const SIZE = 2.4, TURN = 0.5
const PIPS = { 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]] }

function drawDie(x, y, lift) {
  const group = $('wuerfel'), h = SIZE / 2, c = Math.cos(TURN), s = Math.sin(TURN)
  group.replaceChildren()
  const at = (u, v, z) => [x + c * u - s * v, y + s * u + c * v, z]
  const corners = [[-h, -h], [h, -h], [h, h], [-h, h]]
  // The lamp stands behind on the left, as in the pictures. Foot and lid of the die thrown on the table, and what lies between.
  const shade = (z) => corners.map(([u, v]) => { const p = at(u, v, 0); return [p[0] + z * 0.55, p[1] - z * 0.44] })
  const all = [...shade(lift), ...shade(lift + SIZE)]
  draw(group, path(hull(all).map((p) => see(...p))), { fill: '#0b1417', 'fill-opacity': 0.34 })
  const face = (points, fill, spots, spot) => {
    draw(group, path(points([[-h, -h], [h, -h], [h, h], [-h, h]])), { fill })
    for (const [a, b] of PIPS[spots]) {
      const round = Array.from({ length: 16 }, (_, i) => [a * 0.28 * SIZE + 0.13 * SIZE * Math.cos(i * Math.PI / 8), b * 0.28 * SIZE + 0.13 * SIZE * Math.sin(i * Math.PI / 8)])
      draw(group, path(points(round)), { fill: spot })
    }
  }
  // Sides that look towards the camera
  for (const [normal, side, fill, spots] of [[[0, -1], (a) => [a, -h], '#b3231c', 2], [[-1, 0], (a) => [-h, a], '#cf2f27', 3], [[1, 0], (a) => [h, a], '#8f1b16', 3]]) {
    const middle = at(normal[0] * h, normal[1] * h, 0), out = [c * normal[0] - s * normal[1], s * normal[0] + c * normal[1]]
    if (out[0] * (eye[0] - middle[0]) + out[1] * (eye[1] - middle[1]) <= 0) continue
    face((list) => list.map(([a, b]) => see(...at(...side(a), lift + h + b))), fill, spots, '#e4d9d4')
  }
  face((list) => list.map(([a, b]) => see(...at(a, b, lift + SIZE))), '#ed3f35', 1, '#ffffff')
  const [px, py] = see(x, y, lift + h)
  $('griff').style.left = px / 10 + '%'
  $('griff').style.top = py / 10 + '%'
}

function hull(points) {
  const sorted = [...points].sort((a, b) => a[0] - b[0] || a[1] - b[1])
  const half = (list) => {
    const out = []
    for (const p of list) {
      while (out.length > 1 && (out.at(-1)[0] - out.at(-2)[0]) * (p[1] - out.at(-2)[1]) - (out.at(-1)[1] - out.at(-2)[1]) * (p[0] - out.at(-2)[0]) <= 0) out.pop()
      out.push(p)
    }
    return out.slice(0, -1)
  }
  return [...half(sorted), ...half(sorted.reverse())]
}

// MARK: Sound

const RED = 523.25, TOLERANCE = 4, FAR = 12, BEEP = 0.05, HIT = 0.8

/** Every centimetre closer is one beep more, and they follow each other a quarter faster */
function beat(distance) {
  const nearer = Math.min(FAR, Math.max(0, FAR - distance))
  return [2 + Math.round(nearer), Math.max(0.055, 0.48 * 1.26 ** -nearer)]
}

function score(distance, before) {
  const sounds = []
  if (distance <= TOLERANCE) {
    sounds.push({ at: 0, d: HIT, f: RED, kind: 'long' })
    for (const [i, f] of [RED, 2 * RED].entries()) sounds.push({ at: HIT + 0.4 + 0.15 * i, d: 0.17, f, kind: 'short' })
    return sounds
  }
  const [count, step] = beat(distance), d = Math.min(BEEP, 0.6 * step)
  for (let n = 0; n < count; n++) sounds.push({ at: n * step, d, f: RED, kind: 'beep' })
  if (before != null && Math.abs(before - distance) >= 1) {
    const end = (count - 1) * step + d + 0.08, notes = distance < before ? [932.33, 1396.91] : [1396.91, 932.33]
    notes.forEach((f, i) => sounds.push({ at: end + 0.1 * i, d: 0.1, f, kind: 'trend' }))
  }
  return sounds
}

/** Partials: ratio, weight, decay. Then gain, attack, release. */
const VOICES = {
  beep: (d) => [[[1, 1, d * 0.6], [2, 0.18, d * 0.4], [4, 0.34, d * 0.25], [10, 0.1, d * 0.08]], 0.85, 0.003, d * 0.3],
  short: (d) => [[[1, 1, d * 0.5], [2, 0.3, d * 0.4], [4, 0.2, d * 0.2]], 0.75, 0.005, d * 0.4],
  long: (d) => [[[1, 1, d * 1.6], [2, 0.38, d * 1.1], [3, 0.2, d * 0.7], [4, 0.12, d * 0.3]], 0.75, 0.014, 0.16],
  trend: (d) => [[[1, 1, d * 2], [3, 0.06, d]], 0.5, 0.012, d * 0.35],
}
const ramp = (t) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, t)))

let audio, playing
function wake() {
  audio ??= new (window.AudioContext ?? window.webkitAudioContext)()
  if (audio.state !== 'running') audio.resume()
}

function play(sounds) {
  playing?.stop()
  const rate = audio.sampleRate, buffer = audio.createBuffer(1, Math.ceil((sounds.at(-1).at + sounds.at(-1).d + 0.05) * rate), rate), out = buffer.getChannelData(0)
  for (const { at, d, f, kind } of sounds) {
    const [partials, gain, attack, release] = VOICES[kind](d), sum = partials.reduce((a, p) => a + p[1], 0), start = Math.ceil(at * rate)
    for (let i = 0; i < d * rate; i++) {
      const t = i / rate
      let x = 0
      for (const [ratio, weight, decay] of partials) x += weight * Math.exp(-t / decay) * Math.sin(2 * Math.PI * ratio * f * t)
      out[start + i] += gain * ramp(t / Math.min(attack, 0.2 * d)) * ramp((d - t) / release) * x / sum
    }
  }
  playing = new AudioBufferSourceNode(audio, { buffer })
  playing.connect(audio.destination)
  playing.start()
}

// MARK: Rings

/** Rings that run over the table, one for every beep. `moments` in s from now. */
let wave = 0
function ripple(moments, reach, width) {
  const mine = ++wave, start = performance.now(), group = $('ringe'), [x, y] = place, last = moments.at(-1)
  function frame(now) {
    if (mine !== wave) return
    const t = (now - start) / 1000
    group.replaceChildren()
    showTarget()
    for (const m of moments) {
      const k = (t - m) / 0.7
      if (k > 0 && k < 1) draw(group, circle(x, y, 1.6 + reach * k * (2 - k)), { fill: 'none', stroke: '#ed3f35', 'stroke-width': width * (1 - k), 'stroke-opacity': 1 - k * k })
    }
    if (t < last + 0.7) requestAnimationFrame(frame)
  }
  requestAnimationFrame(frame)
}

// MARK: Game

let place = [20.5, 6], target, last = null, best = false

function newTarget() {
  do target = [3 + Math.random() * 22.5, 3 + Math.random() * 15]
  while (Math.hypot(target[0] - place[0], target[1] - place[1]) < 9)
  last = null
  best = false
}

/** Only once the piece sits: nothing may give the place away before */
function showTarget() {
  if (best) draw($('ringe'), circle(...target, TOLERANCE), { fill: 'none', stroke: '#8fe3d0', 'stroke-width': 7 })
}

const cm = (d) => d.toLocaleString('de-DE', { maximumFractionDigits: 1, minimumFractionDigits: 1 }) + ' cm'

function judge() {
  const d = Math.hypot(target[0] - place[0], target[1] - place[1]), sounds = score(d, last)
  const trend = last == null || Math.abs(last - d) < 1 ? '' : d < last ? ' Wärmer.' : ' Kälter.'
  best = d <= TOLERANCE
  $('urteil').textContent = best ? `Sitzt! ${cm(d)} neben der Mitte, das zählt als Treffer.`
    : `${cm(d)} daneben.${trend} ${d > FAR ? 'Langsamer piept es nicht.' : 'Schieb weiter.'}`
  last = d
  play(sounds)
  $('ringe').replaceChildren()
  showTarget()
  if (!calm.matches) ripple(best ? [0, 1.2, 1.35] : sounds.filter((s) => s.kind === 'beep').map((s) => s.at), best ? 9 : 4, best ? 26 : 12)
}

function move(x, y) {
  place = [Math.min(FIELD.width - 2, Math.max(2, x)), Math.min(FIELD.depth - 2, Math.max(2, y))]
}

if ($('tisch')) {
  const table = $('tisch'), handle = $('griff')
  let held = null
  newTarget()
  drawDie(...place, 0)

  const point = (e) => { const r = table.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * 1000, (e.clientY - r.top) / r.height * 1000] }
  handle.addEventListener('pointerdown', (e) => {
    wake()
    handle.setPointerCapture(e.pointerId)
    const p = point(e), foot = see(...place)
    held = [foot[0] - p[0], foot[1] - p[1]]
    wave++
    best = false
    $('ringe').replaceChildren()
    drawDie(...place, 0.8)
  })
  handle.addEventListener('pointermove', (e) => {
    if (!held) return
    const p = point(e)
    move(...touch(p[0] + held[0], p[1] + held[1]))
    drawDie(...place, 0.8)
  })
  for (const end of ['pointerup', 'pointercancel']) handle.addEventListener(end, () => {
    if (!held) return
    held = null
    drawDie(...place, 0)
    if (end === 'pointerup') { wake(); judge() }
  })
  handle.addEventListener('keydown', (e) => {
    const step = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, 1], ArrowDown: [0, -1] }[e.key]
    if (step) {
      e.preventDefault()
      wave++
      best = false
      $('ringe').replaceChildren()
      move(place[0] + step[0], place[1] + step[1])
      drawDie(...place, 0)
    } else if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); wake(); judge() }
  })
  $('hoeren').addEventListener('click', () => { wake(); judge() })
  $('neu').addEventListener('click', () => {
    wave++
    newTarget()
    $('ringe').replaceChildren()
    $('urteil').textContent = 'Der Platz ist jetzt woanders. Schieb den Würfel und lass los.'
  })
  // Without a sound, until somebody touches the die: here is something to move
  const invite = setInterval(() => {
    if (held || last != null || best) return clearInterval(invite)
    if (!calm.matches && !document.hidden) ripple([0, 0.45], 4, 10)
  }, 2600)
}

// The judgement in the fourth picture: red sits, blue and yellow do not
if ($('urteilsringe')) {
  const rings = document.createElementNS('http://www.w3.org/2000/svg', 'g')
  // The small pictures are taken with f 1.15 instead of 0.98
  rings.setAttribute('transform', 'translate(500 500) scale(1.1735) translate(-500 -500)')
  $('urteilsringe').append(rings)
  draw(rings, circle(7.6, 9.4, 2.6), { fill: 'none', stroke: '#ed3f35', 'stroke-width': 16 })
  for (const [x, y, colour] of [[17, 11.5, '#ffc700'], [13, 5.5, '#1d5ccc']]) {
    draw(rings, circle(x, y, 2.6), { fill: 'none', stroke: colour, 'stroke-width': 9 })
    draw(rings, circle(x, y, 3.6), { fill: 'none', stroke: colour, 'stroke-width': 4, 'stroke-opacity': 0.7 })
  }
}

// MARK: Voice

let voice
for (const button of document.querySelectorAll('[data-ton]')) button.addEventListener('click', () => {
  voice?.pause()
  document.querySelector('.laeuft')?.classList.remove('laeuft')
  voice = new Audio(button.dataset.ton)
  const mine = voice
  button.classList.add('laeuft')
  const done = () => { if (voice === mine) button.classList.remove('laeuft') }
  voice.addEventListener('ended', done)
  voice.play().catch(done)
})

// MARK: Parts come in one after the other

if ('IntersectionObserver' in window) {
  const watch = new IntersectionObserver((seen) => {
    for (const s of seen) if (s.isIntersecting) { s.target.classList.add('da'); watch.unobserve(s.target) }
  }, { rootMargin: '0px 0px -8% 0px' })
  for (const part of document.querySelectorAll('.ablauf, .dieb, .stimme, .app, .fragen, footer')) {
    part.querySelectorAll('h2, .kopf > p, .stimme > p, .feld > img, .feld > .bild, .feld > p, figure, .dieb > details, li, .schirme img, .fragen details, .gross').forEach((el, i) => {
      if (el.closest('.schirme')) return
      el.classList.add('kommt')
      el.style.setProperty('--i', i % 5)
      watch.observe(el)
    })
  }
}
