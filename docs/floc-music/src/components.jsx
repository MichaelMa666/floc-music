// Shared iOS-style primitives: PhoneFrame, StatusBar, HomeIndicator,
// SourceChip, SongRow, MiniPlayer, NavBar, SectionHeader.

const { useState, useEffect, useRef } = React;

function PhoneFrame({ id, dark = false, themeColor = '#FF2D55', children, label }) {
  const tokens = dark ? window.TOKENS_DARK : window.TOKENS_LIGHT;
  const cssVars = { ...tokens, '--accent': themeColor };
  return (
    <div data-screen-label={label} style={{
      width: window.PHONE_W, height: window.PHONE_H,
      borderRadius: 44, overflow: 'hidden', position: 'relative',
      background: tokens['--bg'], color: tokens['--text'],
      boxShadow: '0 1px 2px rgba(0,0,0,0.04)',
      ...cssVars,
    }}>
      {children}
    </div>
  );
}

// iOS status bar (9:41, bars, battery)
function StatusBar({ dark, transparent }) {
  const fg = dark ? '#fff' : '#000';
  return (
    <div style={{
      height: 54, display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between',
      padding: '0 28px 10px', color: fg, fontSize: 15, fontWeight: 600,
      background: transparent ? 'transparent' : 'inherit',
      position: 'relative', zIndex: 2,
    }}>
      <span>9:41</span>
      <div style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
        {/* signal */}
        <svg width="18" height="11" viewBox="0 0 18 11" fill={fg}><rect x="0" y="7" width="3" height="4" rx="0.5"/><rect x="5" y="5" width="3" height="6" rx="0.5"/><rect x="10" y="2.5" width="3" height="8.5" rx="0.5"/><rect x="15" y="0" width="3" height="11" rx="0.5"/></svg>
        {/* wifi */}
        <svg width="17" height="11" viewBox="0 0 17 11" fill={fg}><path d="M8.5 2c2.7 0 5.2 1 7 2.6l-1.3 1.3A7.9 7.9 0 0 0 8.5 4c-2.1 0-4 .7-5.7 2l-1.3-1.4A10 10 0 0 1 8.5 2Zm0 3.5a6.4 6.4 0 0 1 4.4 1.7l-1.3 1.3a4.6 4.6 0 0 0-3.1-1.2c-1.2 0-2.3.4-3.1 1.2L4.1 7.2A6.4 6.4 0 0 1 8.5 5.5Zm0 3.4c.7 0 1.4.3 1.9.8L8.5 11 6.6 9.6c.5-.5 1.2-.8 1.9-.8Z"/></svg>
        {/* battery */}
        <svg width="26" height="12" viewBox="0 0 26 12"><rect x="0.5" y="0.5" width="22" height="11" rx="3" fill="none" stroke={fg} strokeOpacity="0.4"/><rect x="24" y="3.5" width="1.5" height="5" rx="0.5" fill={fg} fillOpacity="0.4"/><rect x="2" y="2" width="19" height="8" rx="1.5" fill={fg}/></svg>
      </div>
    </div>
  );
}

function HomeIndicator({ dark }) {
  return (
    <div style={{
      position: 'absolute', bottom: 8, left: 0, right: 0, display: 'flex', justifyContent: 'center', zIndex: 3,
    }}>
      <div style={{ width: 134, height: 5, borderRadius: 3, background: dark ? '#fff' : '#000', opacity: dark ? 0.5 : 0.85 }}/>
    </div>
  );
}

function SourceChip({ source, dark }) {
  const meta = window.SOURCE_META[source];
  if (!meta) return null;
  const bg = dark ? meta.bgDark : meta.bg;
  const fg = dark ? meta.fgDark : meta.fg;
  return (
    <span style={{
      display: 'inline-flex', alignItems: 'center', justifyContent: 'center',
      padding: '1px 6px', borderRadius: 4, fontSize: 10, fontWeight: 600,
      background: bg, color: fg, letterSpacing: '0.02em', lineHeight: 1.4,
    }}>{source}</span>
  );
}

function StateIndicator({ song, dark }) {
  if (song.state === 'downloaded') {
    return <span style={{ color: 'var(--text-2)', display: 'inline-flex' }}><window.CloudFilled size={20} /></span>;
  }
  if (song.state === 'downloading') {
    const p = song.progress || 0.5;
    const r = 8, c = 2 * Math.PI * r;
    return (
      <span style={{ display: 'inline-flex' }}>
        <svg width="20" height="20" viewBox="0 0 20 20">
          <circle cx="10" cy="10" r={r} fill="none" stroke="var(--hair)" strokeWidth="1.6"/>
          <circle cx="10" cy="10" r={r} fill="none" stroke="var(--accent)" strokeWidth="1.6"
                  strokeDasharray={c} strokeDashoffset={c * (1 - p)} transform="rotate(-90 10 10)" strokeLinecap="round"/>
          <rect x="8.5" y="8.5" width="3" height="3" rx="0.5" fill="var(--accent)"/>
        </svg>
      </span>
    );
  }
  return <span style={{ color: 'var(--text-2)', display: 'inline-flex' }}><window.DownloadIcon size={18} /></span>;
}

function SongRow({ song, dark, active, hidePlayHint }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', gap: 12, height: 64,
      padding: '0 16px 0 20px', position: 'relative',
      background: active ? 'var(--pressed)' : 'transparent',
    }}>
      {active && <div style={{ position: 'absolute', left: 0, top: 10, bottom: 10, width: 3, borderRadius: 2, background: 'var(--accent)' }}/>}
      <window.Cover id={song.id} size={44} radius={6} mono={song.title} />
      <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 3 }}>
        <div style={{
          fontSize: 16, fontWeight: 400, color: active ? 'var(--accent)' : 'var(--text)',
          whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', letterSpacing: '-0.01em',
        }}>{song.title}</div>
        <div style={{ fontSize: 13, color: 'var(--text-2)', display: 'flex', alignItems: 'center', gap: 6, minWidth: 0 }}>
          <span style={{ whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{song.artist}</span>
          <span>·</span>
          <SourceChip source={song.source} dark={dark} />
          <span style={{ color: 'var(--text-3)' }}>{song.duration}</span>
        </div>
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: 14, color: 'var(--text-2)' }}>
        <StateIndicator song={song} dark={dark} />
      </div>
      {/* hairline */}
      <div style={{ position: 'absolute', left: 76, right: 0, bottom: 0, height: 0.5, background: 'var(--hair)' }}/>
    </div>
  );
}

// Mini player — fixed 64pt bar with lyric on progress track.
function MiniPlayer({ dark, lyrics = true }) {
  const song = window.songById(window.NOW_PLAYING.songId);
  const pct = window.NOW_PLAYING.progress;
  return (
    <div style={{
      position: 'absolute', left: 0, right: 0, bottom: 34, height: 64,
      background: 'var(--overlay-glass)',
      backdropFilter: 'saturate(180%) blur(24px)',
      WebkitBackdropFilter: 'saturate(180%) blur(24px)',
      borderTop: '0.5px solid var(--hair)',
      display: 'flex', alignItems: 'center', padding: '0 14px', gap: 12,
      zIndex: 2,
    }}>
      {/* col1 — 缩略图 */}
      <window.Cover id={song.id} size={44} radius={6} mono={song.title} />

      {/* col2 — 上下两行 */}
      <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: 6 }}>
        {/* row1 — 歌名 · 作者 同一行 */}
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 6, minWidth: 0 }}>
          <span style={{ fontSize: 14, fontWeight: 500, color: 'var(--text)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', flexShrink: 1 }}>{song.title}</span>
          <span style={{ fontSize: 12, color: 'var(--text-2)', flexShrink: 0 }}>·</span>
          <span style={{ fontSize: 12, color: 'var(--text-2)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', flexShrink: 2 }}>{song.artist}</span>
        </div>
        {/* row2 — 歌词 + 进度条（歌词叠在进度条上） */}
        <div style={{ position: 'relative', height: 14 }}>
          <div style={{ position: 'absolute', inset: 0, borderRadius: 999, background: 'var(--hair)', opacity: 0.6 }}/>
          <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: `${pct * 100}%`, borderRadius: 999, background: 'var(--accent)', opacity: 0.55 }}/>
          {lyrics && (
            <div style={{
              position: 'absolute', left: 10, right: 10, top: 0, bottom: 0,
              display: 'flex', alignItems: 'center', gap: 5,
              fontSize: 11, color: 'var(--text)', opacity: 0.82,
              pointerEvents: 'none', overflow: 'hidden', whiteSpace: 'nowrap',
              fontWeight: 500,
            }}>
              <window.SparkleIcon size={11} style={{ color: 'var(--accent)', opacity: 0.9 }}/>
              <span>{window.NOW_PLAYING.currentLyric}</span>
            </div>
          )}
        </div>
      </div>

      {/* col3 — 控制器 */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 14, color: 'var(--accent)', paddingRight: 4, flexShrink: 0 }}>
        <window.PrevIcon size={22} />
        {window.NOW_PLAYING.isPlaying ? <window.PauseIcon size={26} /> : <window.PlayIcon size={26} />}
        <window.NextIcon size={22} />
      </div>
    </div>
  );
}

function NavBar({ title, left, right, dark, large, transparent }) {
  return (
    <div style={{
      height: large ? 96 : 44, display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '0 16px', color: 'var(--text)',
      borderBottom: transparent ? 'none' : '0.5px solid var(--hair)',
      background: transparent ? 'transparent' : 'var(--bg)',
      position: 'relative', zIndex: 1,
    }}>
      <div style={{ minWidth: 44, display: 'flex', alignItems: 'center', color: 'var(--accent)', gap: 2, fontSize: 17 }}>{left}</div>
      <div style={{ fontSize: 17, fontWeight: 600, letterSpacing: '-0.01em' }}>{title}</div>
      <div style={{ minWidth: 44, display: 'flex', alignItems: 'center', justifyContent: 'flex-end', color: 'var(--text)', gap: 14 }}>{right}</div>
    </div>
  );
}

function SectionHeader({ title, right }) {
  return (
    <div style={{ padding: '18px 20px 10px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
      <div style={{ fontSize: 17, fontWeight: 600, color: 'var(--text)', letterSpacing: '-0.01em' }}>{title}</div>
      {right}
    </div>
  );
}

Object.assign(window, {
  PhoneFrame, StatusBar, HomeIndicator, SourceChip, StateIndicator,
  SongRow, MiniPlayer, NavBar, SectionHeader,
});
