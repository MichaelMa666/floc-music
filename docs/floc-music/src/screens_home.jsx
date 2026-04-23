// Home / Search screen (with empty state variant + results + suggestions)

function HomeScreen({ dark, themeColor, variant = 'results' }) {
  // variant: 'empty' | 'results' | 'suggestions'
  const query = variant === 'empty' ? '' : window.SEARCH_QUERY;
  const results = window.SEARCH_RESULTS_IDS.map(id => window.songById(id));

  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="01 主页 · 搜索">
      <window.StatusBar dark={dark} />
      {/* Header */}
      <div style={{ padding: '4px 16px 12px', background: 'var(--bg)', borderBottom: '0.5px solid var(--hair)', display: 'flex', alignItems: 'center', gap: 10 }}>
        <div style={{
          flex: 1, height: 36, borderRadius: 10, background: 'var(--chip-bg)',
          display: 'flex', alignItems: 'center', padding: '0 10px', gap: 6, color: 'var(--text-2)',
        }}>
          <window.SearchIcon size={17} />
          {query ? (
            <span style={{ color: 'var(--text)', fontSize: 15 }}>{query}</span>
          ) : (
            <span style={{ fontSize: 15 }}>搜索歌曲、歌手</span>
          )}
          {query && <span style={{ marginLeft: 'auto', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', width: 17, height: 17, borderRadius: 999, background: 'var(--text-3)', color: 'var(--bg)' }}>
            <svg width="9" height="9" viewBox="0 0 9 9" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round"><path d="m1.5 1.5 6 6M7.5 1.5l-6 6"/></svg>
          </span>}
        </div>
        <div style={{ width: 36, height: 36, borderRadius: 999, background: 'var(--chip-bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-2)' }}>
          <window.PersonIcon size={22} />
        </div>
      </div>

      {/* Body */}
      {variant === 'empty' && (
        <div style={{ position: 'absolute', top: 106, left: 0, right: 0, bottom: 98, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', color: 'var(--text-2)', gap: 18 }}>
          <div style={{ width: 88, height: 88, borderRadius: 24, background: 'var(--chip-bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-3)' }}>
            <window.MusicNoteIcon size={40} />
          </div>
          <div style={{ fontSize: 17, fontWeight: 500, color: 'var(--text)' }}>搜索你喜欢的音乐</div>
        </div>
      )}

      {variant === 'results' && (
        <div className="no-scroll" style={{ position: 'absolute', left: 0, right: 0, top: 106, bottom: 98, overflow: 'hidden' }}>
          {results.map(s => <window.SongRow key={s.id} song={s} dark={dark} active={s.id === window.NOW_PLAYING.songId}/>)}
        </div>
      )}

      {variant === 'suggestions' && (
        <div style={{ position: 'absolute', left: 0, right: 0, top: 106, bottom: 98, background: 'var(--bg)' }}>
          {/* suggestion dropdown */}
          <div style={{ padding: '4px 0', background: 'var(--bg)' }}>
            {window.SEARCH_SUGGESTIONS.map((s, i) => (
              <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '12px 20px', borderBottom: '0.5px solid var(--hair)', color: 'var(--text)' }}>
                <window.SearchIcon size={16} style={{ color: 'var(--text-2)' }}/>
                <span style={{ fontSize: 15 }}>
                  <span style={{ fontWeight: 500 }}>{window.SEARCH_QUERY}</span>
                  <span style={{ color: 'var(--text-2)' }}>{s.slice(window.SEARCH_QUERY.length)}</span>
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      <window.MiniPlayer dark={dark} />
      <window.HomeIndicator dark={dark} />
    </window.PhoneFrame>
  );
}

// Long-press action sheet overlay variant
function HomeActionSheet({ dark, themeColor }) {
  const song = window.songById('s3');
  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="01b 长按操作">
      <window.StatusBar dark={dark} />
      <div style={{ padding: '4px 16px 12px', background: 'var(--bg)', borderBottom: '0.5px solid var(--hair)', display: 'flex', alignItems: 'center', gap: 10, opacity: 0.5 }}>
        <div style={{ flex: 1, height: 36, borderRadius: 10, background: 'var(--chip-bg)' }}/>
        <div style={{ width: 36, height: 36, borderRadius: 999, background: 'var(--chip-bg)' }}/>
      </div>
      <div className="no-scroll" style={{ position: 'absolute', left: 0, right: 0, top: 148, bottom: 98, overflow: 'hidden', opacity: 0.4 }}>
        {window.SEARCH_RESULTS_IDS.slice(0, 6).map(id => <window.SongRow key={id} song={window.songById(id)} dark={dark}/>)}
      </div>

      {/* dim backdrop */}
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.35)', zIndex: 5 }}/>

      {/* action sheet — 直接展示所有收藏夹 */}
      <div style={{ position: 'absolute', left: 10, right: 10, bottom: 44, zIndex: 6, display: 'flex', flexDirection: 'column', gap: 8 }}>
        <div style={{ background: dark ? '#2C2C2E' : '#F2F2F7EE', backdropFilter: 'blur(20px)', borderRadius: 14, overflow: 'hidden' }}>
          <div style={{ padding: '14px 18px', display: 'flex', alignItems: 'center', gap: 10, borderBottom: '0.5px solid var(--hair)' }}>
            <window.Cover id={song.id} size={36} radius={6} mono={song.title}/>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 15, fontWeight: 500, color: 'var(--text)' }}>{song.title}</div>
              <div style={{ fontSize: 12, color: 'var(--text-2)' }}>{song.artist} · {song.duration}</div>
            </div>
          </div>
          <div style={{ padding: '10px 18px 6px', fontSize: 12, color: 'var(--text-2)', letterSpacing: '0.04em' }}>加入收藏夹</div>
          {window.PLAYLISTS.map((p, i, arr) => (
            <div key={p.id} style={{ padding: '10px 18px', display: 'flex', alignItems: 'center', gap: 12, color: 'var(--text)', borderBottom: i < arr.length - 1 ? '0.5px solid var(--hair)' : 'none' }}>
              <window.PlaylistCover playlist={p} size={36}/>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: 15, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{p.name}</div>
                <div style={{ fontSize: 12, color: 'var(--text-2)', marginTop: 2 }}>{p.count} 首</div>
              </div>
              <span style={{ color: 'var(--accent)' }}><window.PlusIcon size={20}/></span>
            </div>
          ))}
        </div>
        <div style={{ background: dark ? '#2C2C2E' : '#FFFFFFEE', backdropFilter: 'blur(20px)', borderRadius: 14, padding: '14px 18px', textAlign: 'center', color: 'var(--accent)', fontSize: 17, fontWeight: 500 }}>取消</div>
      </div>

      <window.HomeIndicator dark={dark} />
    </window.PhoneFrame>
  );
}

Object.assign(window, { HomeScreen, HomeActionSheet, HomeMoreMenu });

// Tap the three-dot icon on a song row → iOS-style context menu with all the
// per-song actions. Exposes: 下一首播放 / 加入收藏夹 / 查看歌手 / 分享 / 下载 / 举报。
function HomeMoreMenu({ dark, themeColor }) {
  const song = window.songById('s3'); // 七里香 · 周杰伦
  const items = [
    { icon: <window.PlayIcon size={19}/>,     label: '立即播放' },
    { icon: <window.QueueIcon size={19}/>,    label: '下一首播放' },
    { icon: <window.PlusIcon size={19}/>,     label: '加入收藏夹',      chevron: true },
    { icon: <window.HeartIcon size={19}/>,    label: '添加到喜欢' },
    { icon: <window.DownloadIcon size={19}/>, label: '下载到本地' },
    { icon: <window.PersonIcon size={19}/>,   label: '查看歌手',        chevron: true, divider: true },
    { icon: <ShareIcon size={19}/>,           label: '分享' },
    { icon: <window.SparkleIcon size={19}/>,  label: '查看歌词' },
    { icon: <FlagIcon size={19}/>,            label: '举报',            danger: true },
  ];

  // Position the menu to appear to float out of the 3-dot icon on the 3rd row.
  // Row centre: top(106 search header bottom) + 64*2 + 32 = 266 roughly.
  const anchorY = 176;

  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="01c 三点更多菜单">
      <window.StatusBar dark={dark} />
      {/* dimmed search header */}
      <div style={{ padding: '4px 16px 12px', background: 'var(--bg)', borderBottom: '0.5px solid var(--hair)', display: 'flex', alignItems: 'center', gap: 10 }}>
        <div style={{ flex: 1, height: 36, borderRadius: 10, background: 'var(--chip-bg)', display: 'flex', alignItems: 'center', padding: '0 10px', gap: 6, color: 'var(--text-2)' }}>
          <window.SearchIcon size={17}/>
          <span style={{ color: 'var(--text)', fontSize: 15 }}>{window.SEARCH_QUERY}</span>
        </div>
        <div style={{ width: 36, height: 36, borderRadius: 999, background: 'var(--chip-bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-2)' }}>
          <window.PersonIcon size={22}/>
        </div>
      </div>
      {/* blurred list */}
      <div className="no-scroll" style={{ position: 'absolute', left: 0, right: 0, top: 106, bottom: 98, overflow: 'hidden', filter: 'blur(0.5px)' }}>
        {window.SEARCH_RESULTS_IDS.slice(0, 6).map(id => (
          <window.SongRow key={id} song={window.songById(id)} dark={dark} active={id === 's3'}/>
        ))}
      </div>

      {/* dim backdrop */}
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.22)', zIndex: 5, backdropFilter: 'blur(2px)' }}/>

      {/* iOS-style context menu anchored to the three-dot icon */}
      <div style={{
        position: 'absolute', right: 14, top: anchorY, width: 240, zIndex: 7,
        background: dark ? 'rgba(44,44,46,0.92)' : 'rgba(249,249,251,0.92)',
        backdropFilter: 'saturate(180%) blur(24px)',
        WebkitBackdropFilter: 'saturate(180%) blur(24px)',
        borderRadius: 14, overflow: 'hidden',
        boxShadow: '0 12px 32px rgba(0,0,0,0.25), 0 0 0 0.5px rgba(0,0,0,0.04)',
      }}>
        {/* title */}
        <div style={{ padding: '10px 14px 8px', display: 'flex', alignItems: 'center', gap: 10, borderBottom: '0.5px solid var(--hair)' }}>
          <window.Cover id={song.id} size={32} radius={5} mono={song.title}/>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: 14, fontWeight: 500, color: 'var(--text)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{song.title}</div>
            <div style={{ fontSize: 11, color: 'var(--text-2)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{song.artist}</div>
          </div>
        </div>
        {items.map((it, i) => (
          <React.Fragment key={i}>
            <div style={{
              padding: '0 14px', height: 40,
              display: 'flex', alignItems: 'center', justifyContent: 'space-between',
              color: it.danger ? '#FF3B30' : 'var(--text)',
            }}>
              <span style={{ fontSize: 14 }}>{it.label}</span>
              <span style={{ color: it.danger ? '#FF3B30' : 'var(--text-2)', display: 'inline-flex', alignItems: 'center', gap: 8 }}>
                {it.chevron && <window.ChevronRight size={13} style={{ color: 'var(--text-3)' }}/>}
                {it.icon}
              </span>
            </div>
            {it.divider && <div style={{ height: 0.5, background: 'var(--hair)' }}/>}
            {!it.divider && i < items.length - 1 && <div style={{ height: 0.5, background: 'var(--hair)', marginLeft: 14 }}/>}
          </React.Fragment>
        ))}
      </div>

      <window.HomeIndicator dark={dark}/>
    </window.PhoneFrame>
  );
}

function ShareIcon(p) {
  return (
    <window.Icon {...p}>
      <path d="M12 4v11"/><path d="m8 8 4-4 4 4"/><path d="M5 12v7h14v-7"/>
    </window.Icon>
  );
}

function FlagIcon(p) {
  return (
    <window.Icon {...p}>
      <path d="M5 21V4"/><path d="M5 4h11l-2 4 2 4H5"/>
    </window.Icon>
  );
}
