// Procedural album artwork — each song gets a distinctive cover.
// Uses hash of id to pick palette + composition, so covers feel real
// without needing imported images.

const COVER_PALETTES = [
  ['#FF2D55', '#FF9500', '#FFCC00'],     // warm
  ['#0A84FF', '#5E5CE6', '#BF5AF2'],     // cool blues/purples
  ['#34C759', '#30D158', '#AEE9FD'],     // fresh green
  ['#FF375F', '#BF5AF2', '#5E5CE6'],     // pink→purple
  ['#FF9F0A', '#FF453A', '#AF52DE'],     // sunset
  ['#32D74B', '#0A84FF', '#5E5CE6'],     // aurora
  ['#FFD60A', '#FF9F0A', '#FF453A'],     // fire
  ['#64D2FF', '#5E5CE6', '#BF5AF2'],     // ocean
  ['#8E8E93', '#1C1C1E', '#FF2D55'],     // mono + accent
  ['#E5989B', '#B5838D', '#6D6875'],     // dusk
  ['#2A9D8F', '#264653', '#E9C46A'],     // retro
  ['#F4A261', '#E76F51', '#264653'],     // muted
];

function hashStr(s) {
  let h = 0;
  for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) | 0;
  return Math.abs(h);
}

// Returns an inline style object for a square cover based on id.
// Variant 0: diagonal gradient. 1: radial pop. 2: split bands. 3: soft mesh.
function coverStyle(id, { radius = 8 } = {}) {
  const h = hashStr(id || 'x');
  const palette = COVER_PALETTES[h % COVER_PALETTES.length];
  const variant = Math.floor(h / 7) % 4;
  const [a, b, c] = palette;
  let background;
  if (variant === 0) {
    background = `linear-gradient(${(h % 360)}deg, ${a}, ${b} 55%, ${c})`;
  } else if (variant === 1) {
    background = `radial-gradient(circle at ${20 + (h % 60)}% ${20 + ((h >> 3) % 60)}%, ${c}, ${a} 60%, ${b})`;
  } else if (variant === 2) {
    background = `linear-gradient(135deg, ${a} 0%, ${a} 38%, ${b} 38%, ${b} 62%, ${c} 62%, ${c} 100%)`;
  } else {
    background = `
      radial-gradient(circle at 20% 30%, ${a} 0%, transparent 45%),
      radial-gradient(circle at 80% 20%, ${b} 0%, transparent 50%),
      radial-gradient(circle at 60% 85%, ${c} 0%, transparent 55%),
      linear-gradient(135deg, ${a}, ${b})
    `;
  }
  return { background, borderRadius: radius, position: 'relative', overflow: 'hidden' };
}

function dominantColor(id) {
  const h = hashStr(id || 'x');
  return COVER_PALETTES[h % COVER_PALETTES.length][0];
}

// Album cover component — background gradient + subtle monogram.
const Cover = ({ id, size = 40, radius = 8, mono, style, children, className }) => {
  const s = coverStyle(id, { radius });
  const letter = (mono || id || '').trim().charAt(0).toUpperCase();
  return (
    <div className={className} style={{ width: size, height: size, flexShrink: 0, ...s, ...style }}>
      {letter && (
        <span style={{
          position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: 'rgba(255,255,255,0.85)', fontWeight: 700, fontSize: size * 0.34, letterSpacing: '-0.02em',
          fontFamily: 'Georgia, "Times New Roman", serif', fontStyle: 'italic',
          textShadow: '0 1px 2px rgba(0,0,0,0.18)',
        }}>{letter}</span>
      )}
      {/* soft vignette + gloss */}
      <div style={{ position:'absolute', inset:0, background:'linear-gradient(180deg, rgba(255,255,255,0.12), transparent 30%, rgba(0,0,0,0.15))', pointerEvents:'none' }} />
      {children}
    </div>
  );
};

Object.assign(window, { coverStyle, dominantColor, hashStr, Cover, COVER_PALETTES });
