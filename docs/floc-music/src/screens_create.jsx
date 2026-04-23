// 新建歌单 — iOS 风 alert 弹窗：仅一个名称输入框。
function CreatePlaylistScreen({ dark, themeColor }) {
  return (
    <window.PhoneFrame dark={dark} themeColor={themeColor} label="07 新建歌单">
      {/* 底层：模糊的"我的"页 */}
      <div style={{ position: 'absolute', inset: 0, background: 'var(--bg)' }}/>
      <div style={{ position: 'absolute', inset: 0, opacity: 0.4, filter: 'blur(5px)' }}>
        <window.MyScreen dark={dark}/>
      </div>
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.35)' }}/>

      {/* iOS style alert */}
      <div style={{
        position: 'absolute', left: '50%', top: '42%', transform: 'translate(-50%, -50%)',
        width: 270, borderRadius: 14, overflow: 'hidden',
        background: 'rgba(242,242,247,0.86)',
        backdropFilter: 'saturate(180%) blur(30px)',
        WebkitBackdropFilter: 'saturate(180%) blur(30px)',
        boxShadow: '0 12px 40px rgba(0,0,0,0.2)',
      }}>
        <div style={{ padding: '18px 16px 14px', textAlign: 'center' }}>
          <div style={{ fontSize: 17, fontWeight: 600, color: '#000', letterSpacing: '-0.01em' }}>新建歌单</div>
          <div style={{ fontSize: 13, color: 'rgba(0,0,0,0.7)', marginTop: 4 }}>给你的歌单取个名字</div>
          <div style={{
            marginTop: 14, borderRadius: 6, background: '#fff',
            border: '0.5px solid rgba(0,0,0,0.15)',
            padding: '8px 10px', textAlign: 'left',
            fontSize: 14, color: '#000', position: 'relative', minHeight: 32,
          }}>
            深夜电台
            <span style={{
              position: 'absolute', left: 'calc(4em + 10px)', top: 7, bottom: 7,
              width: 1.5, background: 'var(--accent)',
            }}/>
          </div>
        </div>
        <div style={{ display: 'flex', borderTop: '0.5px solid rgba(0,0,0,0.18)' }}>
          <div style={{ flex: 1, padding: '11px 0', textAlign: 'center', fontSize: 17, color: '#007AFF', borderRight: '0.5px solid rgba(0,0,0,0.18)' }}>取消</div>
          <div style={{ flex: 1, padding: '11px 0', textAlign: 'center', fontSize: 17, color: '#007AFF', fontWeight: 600 }}>创建</div>
        </div>
      </div>

      <window.HomeIndicator dark={dark}/>
    </window.PhoneFrame>
  );
}

Object.assign(window, { CreatePlaylistScreen });
