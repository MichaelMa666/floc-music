// Root app — assembles all screens into a DesignCanvas. 主题色固定 Apple 红。

const THEME = '#FF2D55';

function App() {
  const commonProps = { dark: false, themeColor: THEME };

  return (
    <window.DesignCanvas>
      <window.DCSection id="search" title="① 主页 · 搜索" subtitle="搜索框、结果、空状态、建议下拉、长按操作">
        <window.DCArtboard id="home-empty" label="空状态" width={window.PHONE_W} height={window.PHONE_H}>
          <window.HomeScreen {...commonProps} variant="empty" />
        </window.DCArtboard>
        <window.DCArtboard id="home-suggest" label="建议下拉" width={window.PHONE_W} height={window.PHONE_H}>
          <window.HomeScreen {...commonProps} variant="suggestions" />
        </window.DCArtboard>
        <window.DCArtboard id="home-results" label="结果 · 多源混合" width={window.PHONE_W} height={window.PHONE_H}>
          <window.HomeScreen {...commonProps} variant="results" />
        </window.DCArtboard>
        <window.DCArtboard id="home-sheet" label="长按 · 加入收藏夹" width={window.PHONE_W} height={window.PHONE_H}>
          <window.HomeActionSheet {...commonProps} />
        </window.DCArtboard>
      </window.DCSection>

      <window.DCSection id="player" title="② 播放 · 全屏 & 迷你" subtitle="主方案 · 封面 / 歌词 / 搜索态">
        <window.DCArtboard id="player-cover" label="封面 · 默认" width={window.PHONE_W} height={window.PHONE_H}>
          <window.FullPlayer {...commonProps} variant="cover" />
        </window.DCArtboard>
        <window.DCArtboard id="player-lyrics" label="歌词视图" width={window.PHONE_W} height={window.PHONE_H}>
          <window.FullPlayer {...commonProps} variant="lyrics" />
        </window.DCArtboard>
        <window.DCArtboard id="player-search" label="搜索态 · 单曲循环" width={window.PHONE_W} height={window.PHONE_H}>
          <window.FullPlayer {...commonProps} variant="search" />
        </window.DCArtboard>
        <window.DCArtboard id="player-downloaded" label="已下载状态" width={window.PHONE_W} height={window.PHONE_H}>
          <window.FullPlayer {...commonProps} variant="cover" downloaded />
        </window.DCArtboard>
        <window.DCArtboard id="player-queue" label="播放列表 · Bottom Sheet" width={window.PHONE_W} height={window.PHONE_H}>
          <window.QueueScreen {...commonProps} />
        </window.DCArtboard>
      </window.DCSection>

      <window.DCSection id="mine" title="③ 我的 · 歌单 · 设置" subtitle="最近播放、收藏夹列表、收藏夹详情、设置">
        <window.DCArtboard id="my" label="我的主页" width={window.PHONE_W} height={window.PHONE_H}>
          <window.MyScreen {...commonProps} />
        </window.DCArtboard>
        <window.DCArtboard id="my-detail" label="收藏夹详情" width={window.PHONE_W} height={window.PHONE_H}>
          <window.PlaylistDetail {...commonProps} />
        </window.DCArtboard>
        <window.DCArtboard id="my-create" label="新建歌单 · 弹窗" width={window.PHONE_W} height={window.PHONE_H}>
          <window.CreatePlaylistScreen {...commonProps} />
        </window.DCArtboard>
        <window.DCArtboard id="my-settings" label="设置" width={window.PHONE_W} height={window.PHONE_H}>
          <window.SettingsScreen {...commonProps} />
        </window.DCArtboard>
      </window.DCSection>

      <window.DCPostIt x={40} y={40} w={260}>
        <strong>floc music</strong><br/>
        Apple Music / iOS 原生风。宽松圆角、线条图标、毛玻璃迷你条。所有封面为占位渐变，实际可替换为专辑封面。
      </window.DCPostIt>
    </window.DesignCanvas>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
