// Soundboard audio engine.
// Short clips go through the Web Audio API so any number of them can
// overlap freely. Songs use HTMLAudioElement so they stream and carry
// play/stop state. Songs are also allowed to overlap clips and each other.

let ctx: AudioContext | null = null
const clipBuffers = new Map<string, Promise<AudioBuffer>>()

function ensureContext(): AudioContext {
  if (!ctx) ctx = new AudioContext()
  if (ctx.state === 'suspended') void ctx.resume()
  return ctx
}

// A short synthesized "boop" so buttons still respond while the real
// audio files haven't been dropped in yet.
function fallbackBoop() {
  const ac = ensureContext()
  const osc = ac.createOscillator()
  const gain = ac.createGain()
  osc.type = 'triangle'
  osc.frequency.setValueAtTime(523, ac.currentTime)
  osc.frequency.exponentialRampToValueAtTime(784, ac.currentTime + 0.12)
  gain.gain.setValueAtTime(0.3, ac.currentTime)
  gain.gain.exponentialRampToValueAtTime(0.001, ac.currentTime + 0.25)
  osc.connect(gain).connect(ac.destination)
  osc.start()
  osc.stop(ac.currentTime + 0.25)
}

export async function playClip(file: string): Promise<void> {
  const ac = ensureContext()
  let pending = clipBuffers.get(file)
  if (!pending) {
    pending = fetch(file)
      .then((res) => {
        if (!res.ok) throw new Error(`HTTP ${res.status} for ${file}`)
        return res.arrayBuffer()
      })
      .then((data) => ac.decodeAudioData(data))
    clipBuffers.set(file, pending)
  }
  try {
    const buffer = await pending
    const source = ac.createBufferSource()
    source.buffer = buffer
    source.connect(ac.destination)
    source.start()
  } catch (err) {
    clipBuffers.delete(file)
    console.warn(`Không phát được "${file}", dùng tiếng bíp thay thế.`, err)
    fallbackBoop()
  }
}

export class Song {
  private el: HTMLAudioElement
  playing = false
  onchange: (playing: boolean) => void = () => {}

  constructor(file: string) {
    this.el = new Audio(file)
    this.el.preload = 'auto'
    this.el.addEventListener('ended', () => this.setPlaying(false))
    this.el.addEventListener('error', () => {
      if (!this.playing) return
      console.warn(`Không phát được bài "${file}".`)
      this.setPlaying(false)
      fallbackBoop()
    })
  }

  stop() {
    if (!this.playing) return
    this.el.pause()
    this.el.currentTime = 0
    this.setPlaying(false)
  }

  toggle() {
    if (this.playing) {
      this.stop()
    } else {
      ensureContext() // unlock audio on the same user gesture
      this.el.play().then(
        () => this.setPlaying(true),
        (err) => {
          console.warn('Không phát được bài hát.', err)
          this.setPlaying(false)
          fallbackBoop()
        },
      )
    }
  }

  private setPlaying(value: boolean) {
    if (this.playing === value) return
    this.playing = value
    this.onchange(value)
  }
}
