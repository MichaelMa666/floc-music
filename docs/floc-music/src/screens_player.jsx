// Full-screen player — cover rotating, lyric overlay alt, search-mode variant.

function FullPlayer({ dark, variant = 'cover', downloaded = false, themeColor = '#FF2D55' }) {
  // variant: 'cover' | 'lyrics' | 'search'
  const song = window.songById(window.NOW_PLAYING.songId);
  const accent = themeColor; // 用全局主题色，让酒红贯穿播放器
  const isSearch = variant === 'search';

  // 清新浅色背景：主色混白形成淡粉彩渐变，底部接近白
  const tint = mix(accent, '#ffffff', 0.78);
  const tintDeep = mix(accent, '#ffffff', 0.62);
  const bg = `linear-gradient(180deg, ${tintDeep} 0%, ${tint} 45%, #f7f6f4 100%)`;
  const textMain = '#1c1c1e';
  const textDim = 'rgba(28,28,30,0.6)';
  const textFaint = 'rgba(28,28,30,0.42)';

  return (
    <window.PhoneFrame dark={false} themeColor={accent} label={`03${variant === 'lyrics' ? 'b 歌词' : variant === 'search' ? 'c 搜索态' : ' 全屏播放'}`}>
      <div style={{ position: 'absolute', inset: 0, background: bg }}/>
      {/* Noise / blur overlay if lyrics mode */}
      {variant === 'lyrics' && (
        <div style={{ position: 'absolute', inset: 0, background: `radial-gradient(80% 60% at 50% 20%, ${accent}33, transparent 70%)` }}/>
      )}

      <div style={{ position: 'relative', color: textMain, height: '100%' }}>
        <window.StatusBar dark={false} transparent />

        {/* handle + header */}
        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', padding: '4px 0 20px' }}>
          <div style={{ width: 40, height: 5, borderRadius: 3, background: 'rgba(28,28,30,0.25)' }}/>
        </div>
        <div style={{ padding: '0 28px', display: 'flex', alignItems: 'center', color: textDim }}>
          <window.ChevronDown size={22}/>
        </div>

        {/* Artwork / lyrics center */}
        <div style={{ padding: '36px 32px 10px' }}>
          {variant === 'cover' || variant === 'search' ? (
            <div style={{ aspectRatio: '1 / 1', borderRadius: 24, boxShadow: '0 24px 48px rgba(40,30,60,0.18), 0 6px 16px rgba(40,30,60,0.1)',
              ...window.coverStyle(song.id, { radius: 24 }),
              position: 'relative',
            }}>
              <div style={{ position: 'absolute', inset: 0, borderRadius: 24, background: 'linear-gradient(180deg, rgba(255,255,255,0.18), transparent 40%, rgba(0,0,0,0.2))' }}/>
              <div style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
                color: 'rgba(255,255,255,0.92)', fontStyle: 'italic', fontFamily: 'Georgia, serif', fontSize: 120, fontWeight: 700 }}>
                {song.title.charAt(0)}
              </div>
            </div>
          ) : (
            <div style={{ height: 326, borderRadius: 18, padding: '16px 6px', display: 'flex', flexDirection: 'column', gap: 14, justifyContent: 'center' }}>
              {window.LYRICS.slice(2, 9).map((l, i) => {
                const d = Math.abs(i - 2);
                return (
                  <div key={i} style={{
                    textAlign: 'left', fontSize: l.active ? 22 : 17, fontWeight: l.active ? 700 : 500,
                    color: l.active ? accent : `rgba(28,30,36,${Math.max(0.32, 0.7 - d * 0.1)})`,
                    lineHeight: 1.35, letterSpacing: '-0.01em',
                    padding: '0 2px',
                    transform: l.active ? 'scale(1.02)' : 'none', transformOrigin: 'left',
                  }}>{l.text}</div>
                );
              })}
            </div>
          )}
        </div>

        {/* title */}
        <div style={{ padding: '18px 28px 0' }}>
          <div style={{ fontSize: 22, fontWeight: 700, letterSpacing: '-0.02em', color: textMain }}>{song.title}</div>
          <div style={{ fontSize: 16, color: textDim, marginTop: 3 }}>{song.artist}</div>
        </div>

        {/* progress */}
        <div style={{ padding: '22px 28px 0' }}>
          <div style={{ position: 'relative', height: 6, borderRadius: 3, background: 'rgba(28,30,36,0.14)' }}>
            <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: `${window.NOW_PLAYING.progress * 100}%`, borderRadius: 3, background: accent, opacity: 0.85 }}/>
            <div style={{ position: 'absolute', left: `calc(${window.NOW_PLAYING.progress * 100}% - 6px)`, top: -4, width: 14, height: 14, borderRadius: 7, background: '#fff', boxShadow: '0 1px 3px rgba(0,0,0,0.2)' }}/>
          </div>
          <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 6, fontSize: 11, color: textFaint, fontVariantNumeric: 'tabular-nums' }}>
            <span>{window.NOW_PLAYING.currentTime}</span>
            <span>-2:47</span>
          </div>
        </div>

        {/* controls */}
        <div style={{ padding: '22px 28px 0', display: 'flex', alignItems: 'center', justifyContent: 'space-around' }}>
          <span style={{ opacity: isSearch ? 0.3 : 1, color: accent }}><window.PrevIcon size={34}/></span>
          <span style={{
            width: 72, height: 72, borderRadius: 36, background: accent, color: '#fff',
            display: 'inline-flex', alignItems: 'center', justifyContent: 'center',
            boxShadow: `0 10px 24px ${accent}55`,
          }}>
            <window.PauseIcon size={34} style={{ color: '#fff' }}/>
          </span>
          <span style={{ opacity: isSearch ? 0.3 : 1, color: accent }}><window.NextIcon size={34}/></span>
        </div>

        {/* bottom actions — 模式 · 下载 · 收藏 · 队列 一排 */}
        <div style={{ position: 'absolute', left: 24, right: 24, bottom: 54, display: 'flex', alignItems: 'center', justifyContent: 'space-between', color: textDim }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, opacity: isSearch ? 0.4 : 1, color: isSearch ? textDim : accent }}>
            <window.RepeatIcon size={20}/><span>{isSearch ? '单曲' : '列表'}</span>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: downloaded ? accent : textDim }}>
            {downloaded ? <window.CloudFilled size={20}/> : <window.DownloadIcon size={20}/>}
            <span>{downloaded ? '已下载' : '下载'}</span>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: accent }}>
            <window.HeartIcon filled size={20}/><span>已收藏</span>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13 }}>
            <window.QueueIcon size={20}/><span>队列</span>
          </div>
        </div>
      </div>
    </window.PhoneFrame>
  );
}

// Simple hex mix for background gradient
function mix(a, b, t) {
  const pa = parseInt(a.slice(1), 16), pb = parseInt(b.slice(1), 16);
  const ar = (pa >> 16) & 255, ag = (pa >> 8) & 255, ab = pa & 255;
  const br = (pb >> 16) & 255, bg = (pb >> 8) & 255, bb = pb & 255;
  const r = Math.round(ar * (1 - t) + br * t);
  const g = Math.round(ag * (1 - t) + bg * t);
  const bl = Math.round(ab * (1 - t) + bb * t);
  return `#${((1 << 24) + (r << 16) + (g << 8) + bl).toString(16).slice(1)}`;
}

Object.assign(window, { FullPlayer });
