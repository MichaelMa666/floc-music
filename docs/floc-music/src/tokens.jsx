// Design tokens — iOS / Apple Music inspired.
// Theme & dark mode are driven via CSS custom props on the phone frame.

const TOKENS_LIGHT = {
  '--bg': '#FFFFFF',
  '--bg-2': '#F2F2F7',
  '--bg-3': '#FFFFFF',
  '--text': '#000000',
  '--text-2': '#8E8E93',
  '--text-3': '#C7C7CC',
  '--hair': '#E5E5EA',
  '--chip-bg': '#EFEFF4',
  '--overlay-glass': 'rgba(248,248,250,0.72)',
  '--pressed': 'rgba(0,0,0,0.05)',
};

const TOKENS_DARK = {
  '--bg': '#000000',
  '--bg-2': '#1C1C1E',
  '--bg-3': '#2C2C2E',
  '--text': '#FFFFFF',
  '--text-2': '#8E8E93',
  '--text-3': '#48484A',
  '--hair': '#2C2C2E',
  '--chip-bg': '#2C2C2E',
  '--overlay-glass': 'rgba(28,28,30,0.72)',
  '--pressed': 'rgba(255,255,255,0.08)',
};

const SOURCE_META = {
  KW: { name: '酷我', bg: '#E8F4FD', fg: '#1890FF', bgDark: 'rgba(24,144,255,0.18)', fgDark: '#69B4FF' },
  KG: { name: '酷狗', bg: '#E6F9F0', fg: '#00B96B', bgDark: 'rgba(0,185,107,0.18)', fgDark: '#5CD28D' },
  TX: { name: '腾讯', bg: '#FFF0E6', fg: '#FF6900', bgDark: 'rgba(255,105,0,0.18)', fgDark: '#FFA24F' },
  MG: { name: '咪咕', bg: '#F0E6FF', fg: '#722ED1', bgDark: 'rgba(114,46,209,0.22)', fgDark: '#B084F2' },
};

// Phone frame dimensions (iPhone 14 Pro-ish, no device chrome)
const PHONE_W = 390;
const PHONE_H = 844;

Object.assign(window, { TOKENS_LIGHT, TOKENS_DARK, SOURCE_META, PHONE_W, PHONE_H });
