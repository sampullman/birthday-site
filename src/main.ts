import '@fontsource/baloo-2/700.css'
import '@fontsource/baloo-2/800.css'
import '@fontsource/quicksand/500.css'
import '@fontsource/quicksand/700.css'
import './style.css'

import confetti from 'canvas-confetti'
import { BIRTHDAY_AGE, BIRTHDAY_NAME, POP_SOUND, SONGS, VOICES } from './config'
import { playClip, Song } from './audio'

const PALETTE = ['#FF7BAC', '#FFD335', '#5ED97B', '#9B6BF2', '#3BB8E8']
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches

// ---------- Copy that includes the birthday girl's name ----------

document.title = `Chúc mừng sinh nhật ${BIRTHDAY_NAME}!`
document.getElementById('subtitle')!.textContent =
  `${BIRTHDAY_NAME} tròn ${BIRTHDAY_AGE} tuổi rồi! 🥳`
document.getElementById('footer')!.textContent =
  `Chú Sam và cô Khuê yêu ${BIRTHDAY_NAME} nhiều lắm! ❤️`

// ---------- Headline: each letter becomes a bouncing rainbow sticker ----------

const headline = document.getElementById('headline')!
const text = headline.textContent ?? ''
headline.textContent = ''
let letterIndex = 0
for (const [w, word] of text.split(' ').entries()) {
  if (w > 0) headline.append(' ')
  const wordSpan = document.createElement('span')
  wordSpan.className = 'word'
  for (const char of word) {
    const wrap = document.createElement('span')
    wrap.className = 'letter-wrap'
    wrap.style.setProperty('--i', String(letterIndex))
    const letter = document.createElement('span')
    letter.className = 'letter'
    letter.style.color = PALETTE[letterIndex % PALETTE.length]
    letter.textContent = char
    wrap.append(letter)
    wordSpan.append(wrap)
    letterIndex++
  }
  headline.append(wordSpan)
}

// ---------- Balloons drifting up behind the content ----------

const balloonLayer = document.getElementById('balloons')!
if (!reducedMotion) {
  for (let i = 0; i < 9; i++) {
    const balloon = document.createElement('span')
    balloon.className = 'balloon'
    balloon.style.left = `${(i * 11.5 + Math.random() * 6) % 100}%`
    balloon.style.fontSize = `${1.6 + Math.random() * 1.8}rem`
    const duration = 14 + Math.random() * 10
    balloon.style.animationDuration = `${duration}s`
    balloon.style.animationDelay = `${-Math.random() * duration}s`
    const sway = document.createElement('span')
    sway.className = 'balloon-sway'
    sway.textContent = '🎈'
    sway.style.animationDuration = `${2.5 + Math.random() * 2}s`
    sway.style.filter = `hue-rotate(${Math.floor(Math.random() * 360)}deg)`
    balloon.append(sway)
    balloonLayer.append(balloon)
  }
}

// ---------- Confetti ----------

function fireConfetti(big: boolean) {
  const opts = {
    colors: PALETTE,
    disableForReducedMotion: true,
    origin: { y: 0.4 },
  }
  confetti({ ...opts, particleCount: big ? 140 : 40, spread: big ? 100 : 60 })
  if (big) {
    confetti({ ...opts, particleCount: 60, angle: 60, origin: { x: 0, y: 0.6 } })
    confetti({ ...opts, particleCount: 60, angle: 120, origin: { x: 1, y: 0.6 } })
  }
}

window.setTimeout(() => fireConfetti(true), 600)

const cake = document.getElementById('cake')!
cake.addEventListener('click', () => {
  fireConfetti(true)
  void playClip(POP_SOUND)
  cake.classList.remove('cake-pop')
  void (cake as HTMLElement).offsetWidth // restart the pop animation
  cake.classList.add('cake-pop')
})

// ---------- Voice messages: tap a button to hear a recorded wish ----------

// Ignore repeat taps on the same button within this window so a clip can't be
// retriggered on top of itself (only the fire-and-forget voice buttons — the
// play/stop songs manage their own state).
const VOICE_DEBOUNCE_MS = 700

const voiceGrid = document.getElementById('voice-grid')!
VOICES.forEach((def, i) => {
  const btn = document.createElement('button')
  btn.type = 'button'
  btn.className = 'voice-btn'
  btn.style.setProperty('--btn-color', PALETTE[i % PALETTE.length])
  btn.innerHTML =
    `<span class="voice-emoji" aria-hidden="true">${def.emoji}</span><span class="voice-label">${def.label}</span>`
  let lastPlayed = 0
  btn.addEventListener('click', () => {
    const now = performance.now()
    if (now - lastPlayed < VOICE_DEBOUNCE_MS) return
    lastPlayed = now
    void playClip(def.file)
  })
  voiceGrid.append(btn)
})

// ---------- Songs: stateful play/stop ----------

const songList = document.getElementById('song-list')!
for (const def of SONGS) {
  const song = new Song(def.file)
  const btn = document.createElement('button')
  btn.type = 'button'
  btn.className = 'song-btn'
  btn.setAttribute('aria-pressed', 'false')
  btn.innerHTML = `
    <span class="song-emoji" aria-hidden="true">${def.emoji}</span>
    <span class="song-text">
      <span class="song-title">${def.label}</span>
      <span class="song-status">Bấm để phát</span>
    </span>
    <span class="song-icon" aria-hidden="true">▶</span>`
  const status = btn.querySelector('.song-status')!
  const icon = btn.querySelector('.song-icon')!
  song.onchange = (playing) => {
    btn.classList.toggle('is-playing', playing)
    btn.setAttribute('aria-pressed', String(playing))
    status.textContent = playing ? 'Đang phát… 🎶' : 'Bấm để phát'
    icon.textContent = playing ? '⏹' : '▶'
  }
  btn.addEventListener('click', () => song.toggle())
  songList.append(btn)
}
