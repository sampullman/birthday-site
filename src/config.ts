// Đổi tên và tuổi của bé ở đây — the birthday girl's name and age.
export const BIRTHDAY_NAME = 'Chito'
export const BIRTHDAY_AGE = 8

export interface VoiceDef {
  id: string
  label: string
  emoji: string
  file: string
}

export interface SongDef {
  id: string
  label: string
  emoji: string
  file: string
}

// Recorded voice messages for Chito. These are produced from the raw
// recordings in original-media/ by scripts/convert-voice-messages.sh
// (run: pnpm audio:convert). Edit the labels/emoji to match who recorded
// each one, and reorder them freely — they play one at a time.
export const VOICES: VoiceDef[] = [
  { id: 'chu-chito', label: 'Gửi Chito', emoji: '🎈', file: '/audio/chu-chito.mp3' },
  { id: 'hello-lucy', label: 'Hello Lucy', emoji: '👋', file: '/audio/hello-lucy.mp3' },
  { id: 'happy-birthday', label: 'Happy Birthday!', emoji: '🎂', file: '/audio/happy-birthday.mp3' },
  { id: 'love-lucy', label: 'Yêu Lucy', emoji: '💕', file: '/audio/love-lucy.mp3' },
  { id: 'chuc-chito', label: 'Chúc Chito', emoji: '🎉', file: '/audio/chuc-chito.mp3' },
]

// Confetti "pop" the birthday cake plays when tapped.
export const POP_SOUND = '/audio/phao-giay.wav'

// Full songs with play/stop state.
export const SONGS: SongDef[] = [
  { id: 'hbd', label: 'Chúc mừng sinh nhật', emoji: '🎂', file: '/audio/chuc-mung-sinh-nhat.mp3' },
  { id: 'party', label: 'Nếu vui thì vỗ tay', emoji: '👏', file: '/audio/neu-vui-thi-vo-tay.mp3' },
  { id: 'alligator', label: 'Hẹn gặp lại, cá sấu', emoji: '🐊', file: '/audio/see-you-later.mp3' },
]
