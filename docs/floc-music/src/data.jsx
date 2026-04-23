// Sample data — 华语经典曲库 for demos.

const SONGS = [
  { id: 's1',  title: '晴天',         artist: '周杰伦',   source: 'KW', duration: '4:29', state: 'downloaded' },
  { id: 's2',  title: '稻香',         artist: '周杰伦',   source: 'TX', duration: '3:43', state: 'downloaded' },
  { id: 's3',  title: '七里香',       artist: '周杰伦',   source: 'KG', duration: '4:59', state: 'none' },
  { id: 's4',  title: '夜曲',         artist: '周杰伦',   source: 'MG', duration: '3:45', state: 'none' },
  { id: 's5',  title: '十年',         artist: '陈奕迅',   source: 'TX', duration: '3:25', state: 'downloaded' },
  { id: 's6',  title: '好久不见',     artist: '陈奕迅',   source: 'KW', duration: '4:31', state: 'downloading', progress: 0.62 },
  { id: 's7',  title: '浮夸',         artist: '陈奕迅',   source: 'KG', duration: '4:34', state: 'none' },
  { id: 's8',  title: '遥远的她',     artist: '张学友',   source: 'TX', duration: '4:15', state: 'none' },
  { id: 's9',  title: '勇气',         artist: '梁静茹',   source: 'KW', duration: '4:17', state: 'downloaded' },
  { id: 's10', title: '小情歌',       artist: '苏打绿',   source: 'MG', duration: '4:19', state: 'none' },
  { id: 's11', title: '你的背包',     artist: '陈奕迅',   source: 'KW', duration: '4:30', state: 'none' },
  { id: 's12', title: '光年之外',     artist: 'G.E.M.邓紫棋', source: 'TX', duration: '3:55', state: 'downloaded' },
  { id: 's13', title: '演员',         artist: '薛之谦',   source: 'KG', duration: '4:21', state: 'none' },
  { id: 's14', title: '后来',         artist: '刘若英',   source: 'KW', duration: '5:40', state: 'downloaded' },
  { id: 's15', title: '青花瓷',       artist: '周杰伦',   source: 'TX', duration: '3:58', state: 'downloaded' },
];

// Recent plays for My page
const RECENT = ['s1', 's5', 's12', 's9', 's15', 's2', 's6', 's14', 's10'];

// Playlists / 收藏夹
const PLAYLISTS = [
  { id: 'p1', name: '深夜 emo 时刻',     count: 42, songs: ['s5', 's6', 's7', 's11'] },
  { id: 'p2', name: '周杰伦经典',        count: 28, songs: ['s1', 's2', 's3', 's4', 's15'] },
  { id: 'p3', name: '开车循环',          count: 18, songs: ['s9', 's12', 's13', 's14'] },
  { id: 'p4', name: '周末咖啡馆',        count: 12, songs: ['s10', 's11', 's5'] },
  { id: 'p5', name: '冷门但好听',        count: 6,  songs: ['s8', 's10'] },
];

// Search suggestions dropdown (when user has typed)
const SEARCH_QUERY = '晴天';
const SEARCH_SUGGESTIONS = [
  '晴天 周杰伦',
  '晴天娃娃',
  '晴天快乐',
  '晴天 伴奏',
];
const SEARCH_RESULTS_IDS = ['s1', 's3', 's15', 's2', 's5', 's12', 's6'];

// Current playing — for mini bar + full player demos
const NOW_PLAYING = {
  songId: 's1',
  progress: 0.38,      // 0..1
  currentTime: '1:42',
  duration: '4:29',
  isPlaying: true,
  queueSource: '我的歌单 · 周杰伦经典',
  currentLyric: '刮风这天 我试过握着你手',
};

// Lyrics for the active song (s1 晴天) — mocked, with the currently-sung line marked
const LYRICS = [
  { t: '0:00', text: '故事的小黄花' , past: true },
  { t: '0:06', text: '从出生那年就飘着', past: true },
  { t: '0:12', text: '童年的荡秋千', past: true },
  { t: '0:17', text: '随记忆一直晃到现在', past: true },
  { t: '0:28', text: '刮风这天 我试过握着你手', active: true },
  { t: '0:35', text: '但偏偏 雨渐渐 大到我看你不见' },
  { t: '0:42', text: '还要多久 我才能在你身边' },
  { t: '0:49', text: '等到放晴的那天 也许我会比较好一点' },
  { t: '1:00', text: '从前从前 有个人爱你很久' },
  { t: '1:07', text: '但偏偏 风渐渐 把距离吹得好远' },
  { t: '1:14', text: '好不容易 又能再多爱一天' },
  { t: '1:21', text: '但故事的最后你好像还是说了拜拜' },
];

function songById(id) { return SONGS.find(s => s.id === id); }

Object.assign(window, {
  SONGS, RECENT, PLAYLISTS, NOW_PLAYING, LYRICS,
  SEARCH_QUERY, SEARCH_SUGGESTIONS, SEARCH_RESULTS_IDS,
  songById,
});
