// Play queue — 简化版：一个从播放器升起的 bottom sheet，只列歌单列表。

function QueueScreen({ dark, themeColor }) {
  const nowId = window.NOW_PLAYING.songId;
  // 一条整齐的播放列表：当前 + 接下来
  const order = ['s1', 's2', 's15', 's5', 's9', 's12', 's14', 's6', 's11', 's7'];
  const songs = order.map(id => window.songById(id));

  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="06 播放队列">
      {/* 底层：一张虚化的播放器，暗示 sheet 升起的来源 */}
      <PlayerBackdrop song={window.songById(nowId)}/>

      {/* dim */}
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.28)' }}/>

      {/* bottom sheet */}
      <div style={{
        position: 'absolute', left: 0, right: 0, bottom: 0, top: 120,
        background: 'var(--bg)', borderRadius: '20px 20px 0 0',
        boxShadow: '0 -8px 32px rgba(0,0,0,0.18)',
        display: 'flex', flexDirection: 'column',
      }}>
        {/* handle */}
        <div style={{ display: 'flex', justifyContent: 'center', paddingTop: 8, paddingBottom: 12 }}>
          <div style={{ width: 36, height: 5, borderRadius: 3, background: 'var(--text-3)', opacity: 0.6 }}/>
        </div>

        {/* title row */}
        <div style={{ padding: '0 20px 12px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
            <span style={{ fontSize: 17, fontWeight: 600, color: 'var(--text)', letterSpacing: '-0.01em' }}>播放列表</span>
            <span style={{ fontSize: 13, color: 'var(--text-2)' }}>{songs.length} 首</span>
          </div>
          <button style={{
            background: 'transparent', border: 'none', padding: '6px 0',
            display: 'inline-flex', alignItems: 'center', gap: 4,
            color: 'var(--text-2)', fontSize: 13, letterSpacing: '-0.01em',
          }}>
            <TrashIcon size={15}/><span>清空</span>
          </button>
        </div>

        {/* list */}
        <div className="no-scroll" style={{ flex: 1, overflow: 'hidden' }}>
          {songs.map(s => <QueueRow key={s.id} song={s} active={s.id === nowId}/>)}
        </div>
      </div>

      <window.HomeIndicator dark={dark}/>
    </window.PhoneFrame>
  );
}

function QueueRow({ song, active }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '0 20px', height: 56, position: 'relative' }}>
      <window.Cover id={song.id} size={38} radius={6} mono={song.title}/>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{
          fontSize: 15, fontWeight: active ? 600 : 400,
          color: active ? 'var(--accent)' : 'var(--text)',
          whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', letterSpacing: '-0.01em',
          display: 'flex', alignItems: 'center', gap: 8,
        }}>
          <span style={{ whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{song.title}</span>
          {active && <EqBars color="var(--accent)"/>}
        </div>
        <div style={{ fontSize: 12, color: 'var(--text-2)', marginTop: 2, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{song.artist}</div>
      </div>
      <div style={{ position: 'absolute', left: 70, right: 20, bottom: 0, height: 0.5, background: 'var(--hair)' }}/>
    </div>
  );
}

function EqBars({ color }) {
  const heights = [7, 12, 9, 14];
  return (
    <div style={{ display: 'flex', alignItems: 'flex-end', gap: 2, height: 14, flexShrink: 0 }}>
      {heights.map((h, i) => (
        <div key={i} style={{ width: 2.5, height: h, borderRadius: 1.5, background: color }}/>
      ))}
    </div>
  );
}

// 底层播放器虚影 — 提示 sheet 是从哪儿升起的
function PlayerBackdrop({ song }) {
  const accent = window.dominantColor(song.id);
  const tint = hexMix(accent, '#ffffff', 0.78);
  const tintDeep = hexMix(accent, '#ffffff', 0.62);
  return (
    <div style={{ position: 'absolute', inset: 0, background: `linear-gradient(180deg, ${tintDeep}, ${tint} 55%, #f7f6f4)` }}>
      {/* 大封面虚影 */}
      <div style={{
        position: 'absolute', top: 120, left: 48, right: 48, aspectRatio: '1 / 1', borderRadius: 20,
        ...window.coverStyle(song.id, { radius: 20 }),
        filter: 'blur(1px)', opacity: 0.95,
      }}/>
    </div>
  );
}

Object.assign(window, { QueueScreen });
function hexMix(a, b, t) {
  const pa = parseInt(a.slice(1), 16), pb = parseInt(b.slice(1), 16);
  const ar = (pa >> 16) & 255, ag = (pa >> 8) & 255, ab = pa & 255;
  const br = (pb >> 16) & 255, bg = (pb >> 8) & 255, bb = pb & 255;
  const r = Math.round(ar * (1 - t) + br * t);
  const g = Math.round(ag * (1 - t) + bg * t);
  const bl = Math.round(ab * (1 - t) + bb * t);
  return `#${((1 << 24) + (r << 16) + (g << 8) + bl).toString(16).slice(1)}`;
}

function TrashIcon({ size = 15 }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round" strokeLinejoin="round">
      <path d="M4 7h16"/><path d="M9 7V5a2 2 0 0 1 2-2h2a2 2 0 0 1 2 2v2"/><path d="M6 7v12a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V7"/>
    </svg>
  );
}
