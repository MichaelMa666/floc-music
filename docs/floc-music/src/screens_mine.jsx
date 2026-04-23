// My page, Playlist detail, Settings.

function MyScreen({ dark, themeColor }) {
  const recentSongs = window.RECENT.map(id => window.songById(id));

  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="04 我的页面">
      <window.StatusBar dark={dark} />
      <window.NavBar
        title="我的"
        dark={dark}
        left={<span style={{ display: 'inline-flex', alignItems: 'center', gap: 2 }}><window.ChevronLeft size={22}/></span>}
        right={<span style={{ color: 'var(--text)' }}><window.GearIcon size={22}/></span>}
      />

      <div className="no-scroll" style={{ position: 'absolute', left: 0, right: 0, top: 98, bottom: 98, overflow: 'hidden' }}>
        {/* Recently played */}
        <window.SectionHeader title="最近播放"/>
        <div className="no-scroll" style={{ display: 'flex', gap: 14, overflowX: 'auto', padding: '0 20px 4px' }}>
          {recentSongs.slice(0, 8).map(s => (
            <div key={s.id} style={{ width: 108, flexShrink: 0 }}>
              <window.Cover id={s.id} size={108} radius={10} mono={s.title} />
              <div style={{ fontSize: 13, color: 'var(--text)', marginTop: 8, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', fontWeight: 500 }}>{s.title}</div>
              <div style={{ fontSize: 11, color: 'var(--text-2)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', marginTop: 2 }}>{s.artist}</div>
            </div>
          ))}
        </div>

        {/* Playlists */}
        <window.SectionHeader title="我的歌单" right={<span style={{ color: 'var(--accent)', display: 'inline-flex' }}><window.PlusIcon size={22}/></span>}/>
        <div>
          {window.PLAYLISTS.map(p => (
            <div key={p.id} style={{ display: 'flex', alignItems: 'center', gap: 14, padding: '8px 20px', height: 72, position: 'relative' }}>
              <PlaylistCover playlist={p} size={56}/>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: 16, color: 'var(--text)', fontWeight: 500, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{p.name}</div>
                <div style={{ fontSize: 13, color: 'var(--text-2)', marginTop: 3 }}>{p.count} 首歌曲</div>
              </div>
              <button style={{
                width: 34, height: 34, borderRadius: 17, border: `1.3px solid var(--accent)`,
                background: 'transparent', color: 'var(--accent)',
                display: 'inline-flex', alignItems: 'center', justifyContent: 'center',
                padding: 0, marginRight: 2,
              }}>
                <window.PlayIcon size={14}/>
              </button>
              <div style={{ position: 'absolute', left: 90, right: 20, bottom: 0, height: 0.5, background: 'var(--hair)' }}/>
            </div>
          ))}
        </div>
      </div>

      <window.MiniPlayer dark={dark} />
      <window.HomeIndicator dark={dark} />
    </window.PhoneFrame>
  );
}

// Playlist cover — 2x2 grid of included song covers, or 1 if fewer.
function PlaylistCover({ playlist, size = 56 }) {
  const songs = playlist.songs || [];
  const radius = size >= 100 ? 12 : 8;
  if (songs.length >= 4) {
    const cell = size / 2;
    return (
      <div style={{ width: size, height: size, borderRadius: radius, overflow: 'hidden', display: 'grid', gridTemplateColumns: '1fr 1fr', gridTemplateRows: '1fr 1fr', flexShrink: 0 }}>
        {songs.slice(0, 4).map((id, i) => (
          <div key={i} style={{ ...window.coverStyle(id, { radius: 0 }) }}/>
        ))}
      </div>
    );
  } else if (songs.length > 0) {
    return <window.Cover id={songs[0]} size={size} radius={radius} mono={playlist.name} />;
  }
  return <div style={{ width: size, height: size, borderRadius: radius, background: 'var(--chip-bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-3)', flexShrink: 0 }}><window.MusicNoteIcon size={size * 0.4}/></div>;
}

function PlaylistDetail({ dark, themeColor }) {
  const p = window.PLAYLISTS[1]; // 周杰伦经典
  const songs = p.songs.map(id => window.songById(id));

  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="04b 收藏夹详情">
      <window.StatusBar dark={dark} />
      <window.NavBar
        dark={dark}
        transparent
        title=""
        left={<span style={{ display: 'inline-flex', alignItems: 'center', gap: 2, color: 'var(--accent)' }}><window.ChevronLeft size={22}/><span style={{ fontSize: 16 }}>我的</span></span>}
      />

      <div className="no-scroll" style={{ position: 'absolute', left: 0, right: 0, top: 98, bottom: 98, overflow: 'hidden' }}>
        {/* Hero */}
        <div style={{ padding: '4px 20px 16px', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 14 }}>
          <div style={{ boxShadow: '0 14px 30px rgba(0,0,0,0.18)', borderRadius: 14 }}>
            <PlaylistCover playlist={p} size={170}/>
          </div>
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontSize: 22, fontWeight: 700, color: 'var(--text)', letterSpacing: '-0.02em' }}>{p.name}</div>
            <div style={{ fontSize: 13, color: 'var(--text-2)', marginTop: 4 }}>{p.count} 首歌曲</div>
          </div>
        </div>

        {/* list */}
        <div>
          {songs.map(s => <window.SongRow key={s.id} song={s} dark={dark} active={s.id === window.NOW_PLAYING.songId}/>)}
        </div>
      </div>

      <window.MiniPlayer dark={dark} />
      <window.HomeIndicator dark={dark} />
    </window.PhoneFrame>
  );
}

function SettingsScreen({ dark, themeColor }) {
  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="05 设置">
      <div style={{ position: 'absolute', inset: 0, background: 'var(--bg-2)' }}/>
      <div style={{ position: 'relative' }}>
        <window.StatusBar dark={dark} />
        <window.NavBar dark={dark}
          title="设置"
          left={<span style={{ display: 'inline-flex', alignItems: 'center', gap: 2, color: 'var(--accent)' }}><window.ChevronLeft size={22}/><span style={{ fontSize: 16 }}>我的</span></span>}
        />
      </div>

      <div style={{ position: 'absolute', left: 0, right: 0, top: 98, bottom: 34, padding: '24px 16px', background: 'var(--bg-2)' }}>
        {/* Cache group */}
        <Group label="缓存">
          <Row label="缓存占用" trailing={<span style={{ color: 'var(--text-2)' }}>342.8 MB</span>} />
          <Row label="清除缓存" danger trailing={<window.ChevronRight size={16} style={{ color: 'var(--text-3)' }}/>}/>
          <Row label="缓存上限" trailing={
            <div style={{ display: 'flex', alignItems: 'center', gap: 4, color: 'var(--text-2)' }}>
              <span>512 MB</span><window.ChevronRight size={16} style={{ color: 'var(--text-3)' }}/>
            </div>
          }/>
        </Group>

        <Group label="音质">
          <Row label="音质偏好" trailing={
            <div style={{ display: 'flex', alignItems: 'center', gap: 4, color: 'var(--text-2)' }}>
              <span>高品质</span><window.ChevronRight size={16} style={{ color: 'var(--text-3)' }}/>
            </div>
          }/>
          <Row label="仅 Wi-Fi 下高品质" trailing={<Toggle on/>}/>
        </Group>

        <Group label="关于">
          <Row label="版本" trailing={<span style={{ color: 'var(--text-2)' }}>2.4.1</span>}/>
          <Row label="开源许可" trailing={<window.ChevronRight size={16} style={{ color: 'var(--text-3)' }}/>}/>
        </Group>
      </div>

      <window.HomeIndicator dark={dark} />
    </window.PhoneFrame>
  );
}

function Group({ label, children }) {
  return (
    <div style={{ marginBottom: 28 }}>
      <div style={{ padding: '0 16px 6px', fontSize: 12, color: 'var(--text-2)', textTransform: 'uppercase', letterSpacing: '0.04em' }}>{label}</div>
      <div style={{ background: 'var(--bg)', borderRadius: 12, overflow: 'hidden' }}>{children}</div>
    </div>
  );
}

function Row({ label, trailing, danger }) {
  return (
    <div style={{ position: 'relative', display: 'flex', alignItems: 'center', padding: '0 16px', height: 44 }}>
      <div style={{ fontSize: 15, color: danger ? '#FF3B30' : 'var(--text)', flex: 1 }}>{label}</div>
      <div>{trailing}</div>
      <div style={{ position: 'absolute', left: 16, right: 0, bottom: 0, height: 0.5, background: 'var(--hair)' }}/>
    </div>
  );
}

function Toggle({ on }) {
  return (
    <div style={{ width: 51, height: 31, borderRadius: 999, background: on ? 'var(--accent)' : '#E5E5EA', position: 'relative', transition: 'background 0.2s' }}>
      <div style={{ position: 'absolute', top: 2, left: on ? 22 : 2, width: 27, height: 27, borderRadius: 999, background: '#fff', boxShadow: '0 2px 4px rgba(0,0,0,0.15)', transition: 'left 0.2s' }}/>
    </div>
  );
}

Object.assign(window, { MyScreen, PlaylistDetail, SettingsScreen, PlaylistCover });
