# floc_music

个人用的多源音乐 app — 一个平台搜不到、听不了、版权下架的歌，换个源接着听。

基于 lx-music-mobile 的源解析思路，用 Flutter 重写，只支持 Android + iOS。

**不分发、不上架、不做账号体系。**

## 功能

一期（M1-M8）全部落地：

| 模块 | 来自里程碑 | 状态 |
|---|---|---|
| 5 源搜索（kg / kw / wy / tx / mg） | M1-M2 | ✓ |
| 搜索建议 tipSearch（5 源，防抖 200ms + 竞态处理） | M3 | ✓ |
| 跨源模糊匹配 findMusic（8 级排序 + ±5s 时长容差） | M2 | ✓ |
| 搜索历史（drift，15 条上限） | M3 | ✓ |
| 播放 URL 代理（lxmusicapi 兼容） | M4 | ✓ |
| just_audio + audio_service（后台播放、锁屏、耳机线控） | M4 | ✓ |
| 播放队列状态机（搜索/收藏夹/最近播放三种语义） | M4 | ✓ |
| 换源重播（URL 失效自动走 findMusic） | M4 | ✓ |
| 逐行歌词高亮 + 手动滚动 | M5 | ✓ |
| 最近播放（100 条上限，UI 显示前 10） | M6 | ✓ |
| 收藏夹（多夹、CRUD、夹内增删、详情页） | M6 | ✓ |
| 下载 + 缓存（进度圆环、状态图标、500MB 上限提示） | M7 | ✓ |
| 本地优先播放（已下载则从 file:// 读） | M7 | ✓ |
| 设置页（API 代理 / 音质 / 缓存管理） | M8 | ✓ |

**不做**：账号、云同步、社交、评论、分享、广告、付费、桌面端、Web。

## 运行

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # 生成 drift 的 .g.dart
flutter run                                                 # 真机或模拟器
```

第一次构建需要几分钟（pointycastle / drift 都有原生 sqlite 依赖）。

## 开发

```bash
flutter analyze        # 当前要求 clean
flutter test           # 当前 255 个测试全绿
```

drift 表改动后要重跑 codegen：

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 目录

```
lib/
├── app.dart, main.dart            # 入口 + MaterialApp
├── core/
│   ├── async/                     # DebouncedTipSearch
│   ├── http/                      # Dio 工厂
│   ├── lrc/                       # LRC 解析
│   └── storage/                   # drift 数据库 + 所有 DAO
├── music_sdk/                     # ★ 纯 Dart，不依赖 Flutter
│   ├── types.dart                 # MusicInfo / Quality / 异常类
│   ├── music_sdk.dart             # searchAll / searchOthers / findMusic
│   ├── api_source.dart            # MusicUrlProvider + LxmusicApiProvider
│   ├── internal/                  # 序列化、格式化 helpers
│   ├── matching/                  # findMusic 算法 + Levenshtein + normalize
│   └── sources/
│       ├── source.dart            # Source 抽象类
│       └── {kg,kw,wy,tx,mg}/      # 每源独立子目录（music_search / tip_search / lyric / crypto / pic / _source）
└── features/
    ├── bootstrap/                 # AppDependencies（依赖注入）
    ├── player/                    # just_audio + audio_service handler + UI
    ├── download/                  # 下载队列、缓存管理、local-first resolver
    ├── search/                    # 搜索 UI + provider
    ├── library/                   # 最近播放 + 收藏夹 UI
    ├── settings/                  # 设置页
    └── shell/                     # 顶部 Tab + 底部 mini player

test/                              # 与 lib/ 镜像的单测目录
docs/
├── contract.md                    # music_sdk 接口契约（对标 lx-music）
├── plan.md                        # 项目计划 + 里程碑
└── ui-spec.md                     # 交互设计
```

### 源代码对标 (lx-music)

所有源解析逻辑直接对标 [`lx-music-mobile/src/utils/musicSdk/`](../../lx-music-mobile/src/utils/musicSdk/)：

| lx (TS/JS) | floc_music (Dart) |
|---|---|
| `musicSdk/index.js` | `music_sdk/music_sdk.dart` + `matching/find_music.dart` |
| `musicSdk/{src}/musicSearch.js` | `music_sdk/sources/{src}/music_search.dart` |
| `musicSdk/{src}/tipSearch.js` | `music_sdk/sources/{src}/tip_search.dart` |
| `musicSdk/{src}/lyric.js` | `music_sdk/sources/{src}/lyric.dart` |
| `musicSdk/kg/util.js`（KRC 解密） | `music_sdk/sources/kg/crypto.dart` |
| `musicSdk/wy/utils/crypto.js`（EAPI + weapi） | `music_sdk/sources/wy/crypto.dart` |
| `musicSdk/tx/utils/crypto.js`（zzcSign） | `music_sdk/sources/tx/crypto.dart` |
| `musicSdk/mg/musicSearch.js`（MD5 签名） | `music_sdk/sources/mg/crypto.dart` |
| `utils/common.ts` · `similar` | `music_sdk/matching/levenshtein.dart` |

## 已知的"延后处理"

- **kw 歌词**用了 `m.kuwo.cn/newh5/singles/songinfoandlrc` 的 JSON 端点，而不是 lx 的二进制 GB18030+XOR 路径。为了不往项目里塞 ~100KB 的 GB18030 查找表。代价：没有逐字歌词。
- **mg 歌词**只走 `lrcUrl`（普通 LRC），没有实现 lx 的 MRC 文件 XXTEA 解密。代价：没有逐字歌词。
- **wy 逐字歌词**（yrc 字段）没解析，只走 per-line。同上。

M5 只要求"逐行高亮"，上面三条都在一期范围外。真想补的时候三个位置都有 TODO/注释。

## 真机验收清单

以下步骤需要在真机上跑一遍才算"通过"：

**M4 播放**
- [ ] 搜索 → 点播 → 歌曲开始播放
- [ ] 切后台，App 继续播
- [ ] 锁屏显示封面 + 播放控制按钮
- [ ] 耳机线控：暂停 / 上下首
- [ ] 飞行模式打开 → 当前 URL 失效 → 自动换到其他源继续播

**M5 歌词**
- [ ] 播放页点击封面切到歌词视图
- [ ] 当前行居中高亮
- [ ] 手动上下滑动歌词，3 秒后恢复自动跟随

**M6 我的库**
- [ ] 播过的歌出现在最近播放横向卡片
- [ ] 最近播放点进去能继续播下一首（队列 = 最近列表）
- [ ] 新建收藏夹 → 从搜索/最近长按加入 → 进入夹再点播，队列 = 夹内全部

**M7 下载**
- [ ] 长按歌曲选下载，tile 上圆环进度 → 已下载图标
- [ ] 重启 app，点同一首歌从本地文件播放（飞行模式验证）
- [ ] 设置 → 清除缓存，确认文件消失、DB 行消失
- [ ] 缓存超过上限时，设置页顶部出现黄色警告条

**M8 设置**
- [ ] 修改 API Base URL → 重启 App → 播放仍然正常（或换成挂掉的 URL 验证报错）
- [ ] 默认音质切换 128k / 320k，搜索结果列表显示的"含 flac"标记一致

## 平台配置

**Android** (`android/app/src/main/AndroidManifest.xml`):
- `INTERNET` / `ACCESS_NETWORK_STATE` / `WAKE_LOCK`
- `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK`
- `audio_service` service + `MediaButtonReceiver`

**iOS** (`ios/Runner/Info.plist`):
- `UIBackgroundModes=[audio]` 后台播放
- `NSAllowsArbitraryLoads=true`（因为 kg/kw/mg 的流 URL 有些是 `http://`）

## 技术栈

| 层 | 选型 |
|---|---|
| 状态管理 | `flutter_riverpod` |
| 路由 | 目前用 `Navigator` + `PageRouteBuilder`，够用就没上 `go_router` |
| HTTP | `dio` |
| 播放 | `just_audio` + `audio_service` |
| 本地数据库 | `drift`（SQLite，4 张表 / 4 个 DAO） |
| 加密 | `crypto`（MD5/SHA1）+ `encrypt`（AES）+ `pointycastle`（RSA NoPadding，wy weapi 要）+ `archive`（zlib，kg KRC 要） |
| KV 存储 | `shared_preferences`（设置 + 模式记忆） |
| 文件/路径 | `path_provider` |

一期共 255 个单测，`flutter analyze` clean。
