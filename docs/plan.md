# floc_music 项目计划

> 最后更新：2026-04-21
> 状态：起步阶段，仅包含 `flutter create` 生成的脚手架
> 配套文档：[ui-spec.md](ui-spec.md) —— 交互设计文档（页面结构、手势、菜单、队列语义）

## 1. 定位与约束

- **产品形态**：移动端多源音乐 app，用于自用，主要解决"想听的歌在一个平台搜不到 / 听不了 / 偶尔版权下架"的问题。
- **目标用户**：仅作者本人。不分发、不上架、不做账号体系。
- **平台**：Android + iOS（`flutter create` 时已限定）。
- **后端策略**：**不自建服务器**。播放 URL 走公共代理。搜索/歌词等在客户端本地解析。代理挂了就在设置里换地址。
- **默认播放 URL 代理**：
  - Base URL：`https://lxmusicapi.onrender.com`
  - Request Key：`share-v3`（作为 HTTP Header `X-Request-Key` 传递）
  - 调用形式：`GET {base}/url/{source}/{songId}/{quality}`，返回 `{ code, url, msg }`，`code == 0` 即拿到播放地址。参考 [`huibq/latest.js`](https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js)。
  - 上述两个值写入 `core/constants.dart` 作为默认，**可在设置页覆盖**。

## 2. 核心参考项目

- [`/Users/maxiaobo/workspace/my/projects/lx-music-mobile`](/Users/maxiaobo/workspace/my/projects/lx-music-mobile)
  — React Native + TypeScript。音乐源解析逻辑集中在 `src/utils/musicSdk/`（~10,600 行 TS/JS）。
- [`pdone/lx-music-source` 的 `huibq/latest.js`](https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js)
  — lx-music 用户源脚本，89 行，仅代理 `musicUrl` 动作。是 Flutter 端"播放 URL 代理"的调用范本。

## 3. 范围

### 3.1 一期（MVP）

以 [ui-spec.md](ui-spec.md) 为产品蓝本，一期目标 = 让这份交互跑通。

| 模块 | 内容 | 对应 lx-music 参考 |
|---|---|---|
| **5 源搜索** | 酷狗 kg / 酷我 kw / 网易云 wy / QQ tx / 咪咕 mg | `src/utils/musicSdk/{src}/musicSearch.*` |
| **搜索建议 (tipSearch)** | 输入时实时弹候选词，5 源都做，防抖 200ms | `src/utils/musicSdk/{src}/tipSearch.*` |
| **跨源模糊匹配 (findMusic)** | 8 级优先级、字符串归一化、±5s 时长容差 | `src/utils/musicSdk/index.js:73-167` |
| **搜索结果排序** | Levenshtein 编辑距离打分、跨源去重 | `src/store/search/music/action.ts:21-59`、`src/utils/common.ts:137-160` |
| **搜索历史** | 本地存储，最多 15 条，去重上移 | `src/store/search/action.ts:49-56` |
| **播放 URL 代理** | 调 `lxmusicapi` 类接口，可在设置里切换 base URL + request key | 源脚本 `huibq/latest.js:27-56` |
| **just_audio 播放器** | 后台播放、锁屏/通知栏控制、耳机线控、断网缓冲 | — |
| **播放队列语义** | 搜索 → 单曲循环无队列；收藏夹 → 该夹全部；最近播放 → 最近列表 | 参考 `src/core/player/` |
| **换源重播** | 当前源播放失败时，用 `findMusic` 结果自动切到其他源 | `src/core/music/utils.ts:20-76` |
| **迷你播放条** | 常驻底部，点击展开全屏，左右滑切歌 | — |
| **全屏播放页** | 封面/歌词切换、手势（下滑收起、左右滑切歌）、播放模式、下载/收藏按钮 | — |
| **歌词（逐行高亮）** | 解析 LRC 时间戳，按进度高亮当前行并滚动居中，支持手动滚动 | `src/utils/musicSdk/{src}/lyric.*` + 自写渲染 |
| **最近播放** | 自动记录、最多 10 首展示、长按可移除 | `src/store/list/` |
| **收藏夹** | 多夹、新建/重命名/删除、夹内添加/移除、收藏夹详情页 | `src/store/list/`、`src/core/list/` |
| **下载与缓存** | 单曲下载（长按菜单 + 播放页按钮）、下载状态图标、缓存大小计算与清理、默认 500MB 上限超出提示 | — |
| **设置页** | 从我的库右上齿轮进入：缓存管理、缓存上限、默认音质、播放 URL API 地址与 Request Key、关于 | — |

### 3.2 二期（之后再说，不在一期排期内）

- 热搜词（`hotSearch`）
- 逐字歌词高亮 + 翻译歌词
- 歌单 / 榜单（酷狗的签名库 `infSign.min.js` 是坑）
- 超出缓存上限的自动清理策略（一期只提示不自动删）
- 私密模式（搜索历史 / 最近播放不落盘）
- 自定义源脚本（会涉及嵌 JS 引擎，复杂度极高，目前不做）

### 3.3 明确不做

- 用户账号、云同步
- 社交、评论、分享
- 广告、付费
- 桌面端 / Web（一期只 Android + iOS）

## 4. 技术栈

| 层 | 选型 | 理由 |
|---|---|---|
| 语言 | Dart 3.8（Flutter 3.32 自带） | 跟随 Flutter |
| 状态管理 | **Riverpod** (`flutter_riverpod` + `riverpod_generator`) | 类型友好、无 BuildContext 耦合、生态活跃 |
| 路由 | `go_router`（ShellRoute 放顶部 Tab + 底部 mini player） | 官方推荐，持久化布局方便 |
| HTTP | `dio` | 拦截器/取消/超时/下载进度都有 |
| 播放 | `just_audio` + `audio_service` | 后台播放 + 锁屏 + 耳机线控的行业标准组合 |
| 加密 | `crypto`（MD5/SHA1）+ `encrypt`（AES）+ `pointycastle`（RSA，二期才可能用） | 标准库，足够应付搜索/歌词级别的加密 |
| 编解码 | `archive`（gzip）、`convert`（Base64） | 酷狗歌词要 Base64+XOR+gzip 解密 |
| 本地数据库 | **`drift`**（SQLite 封装） | 一期要存：搜索历史、收藏夹（多表）、收藏夹-歌曲关系、最近播放、下载记录。drift 类型安全、支持 reactive 查询 |
| KV 存储 | `shared_preferences` | 只放设置类标量值（API base、音质、缓存上限） |
| 文件/路径 | `path_provider` | 下载文件目录、缓存目录 |
| 下载 | `dio` 的 `download()` + 自管理队列 | 无需额外包；便于和现有 HTTP 拦截器统一 |
| 歌词解析 | 自写 LRC parser（~50 行） | 不引入包，LRC 格式足够简单 |
| 序列化 | `freezed` + `json_serializable` | 不可变 model、类型安全 |
| Lint | `flutter_lints`（默认） | |

## 5. 架构与目录

```
lib/
├── main.dart                       # 入口
├── app.dart                        # MaterialApp + 路由 + 全局 Provider
├── core/
│   ├── constants.dart              # UA、API 默认值等常量
│   ├── http/                       # dio 实例 + 拦截器
│   ├── crypto/                     # MD5/SHA1/AES/Base64/XOR/gzip 封装
│   ├── storage/                    # drift database + DAO（历史、收藏夹、最近播放、下载记录）
│   ├── download/                   # 下载调度、状态管理、缓存大小/清理
│   ├── lrc/                        # LRC 解析器（时间戳 → 行数组）
│   └── result.dart                 # Result<T, E> 类型或 AsyncValue
├── music_sdk/                      # ★ 纯 Dart，不依赖 Flutter（对标 lx/src/utils/musicSdk/）
│   ├── music_sdk.dart              # 统一入口 + findMusic（对标 musicSdk/index.js）
│   ├── types.dart                  # MusicInfo / Quality / SearchResult 等模型
│   ├── api_source.dart             # 播放 URL 代理调用（对标 api-source.js + huibq/latest.js）
│   ├── sources/
│   │   ├── source.dart             # 抽象接口：search / tipSearch / lyric / getMusicUrl
│   │   ├── kg/ kw/ wy/ tx/ mg/     # 5 源目录，每个含 music_search.dart / tip_search.dart / lyric.dart / crypto.dart / {src}_source.dart
│   └── matching/
│       ├── find_music.dart         # 跨源模糊匹配（对标 musicSdk/index.js:73-167）
│       ├── levenshtein.dart        # 编辑距离（对标 utils/common.ts:137-160）
│       └── normalize.dart          # 字符串归一化、歌手排序
├── features/
│   ├── search/                     # 搜索 tab：输入框 / 建议 / 历史 / 结果列表 / 长按菜单
│   ├── library/                    # 我的库 tab
│   │   ├── library_page.dart       # 最近播放 + 收藏夹列表
│   │   ├── recent_played.dart
│   │   ├── playlists/              # 收藏夹列表 + 新建 / 重命名 / 删除
│   │   └── playlist_detail_page.dart
│   ├── player/
│   │   ├── mini_player.dart        # 常驻底部
│   │   ├── player_page.dart        # 全屏（封面/歌词切换、手势）
│   │   ├── lyric_view.dart         # 逐行高亮滚动
│   │   └── player_providers.dart   # 播放器、队列、播放模式的 Riverpod providers
│   ├── download/                   # 下载状态角标、下载管理页（二期可能扩）
│   └── settings/                   # 从 library 右上齿轮进入；缓存 / 音质 / API / 关于
└── shared/
    ├── widgets/                    # 封面占位、歌曲列表项、长按菜单等复用 widget
    └── theme/
test/
├── music_sdk/                      # findMusic 单元测试 + 每源 search smoke test
└── core/lrc/                       # LRC parser 测试
```

### 架构分层（从下到上）

1. **core** — 无业务、可复用：HTTP、加密、存储、下载、LRC
2. **music_sdk** — 纯 Dart，**不依赖 Flutter**，方便独立测试。对应 lx-music 的 `src/utils/musicSdk` + 一部分 `src/core/music`
3. **features** — 每个功能一个目录，UI + Riverpod provider 局部同置
4. **app / main** — 装配层

### 路由设计（go_router）

```
ShellRoute (Scaffold: 顶部 TabBar[搜索/我的库] + 底部 MiniPlayer)
├── /search
└── /library
    └── /library/playlist/:id      (收藏夹详情)

独立全屏页（push 上来，支持下滑收起动画）：
├── /player                        (全屏播放页)
└── /settings                      (设置页)
```

### 关键原则

- `music_sdk/` 内部**不引用 `package:flutter`**（只用 `dart:*` 和 `dio`/`crypto` 这类纯 Dart 包），保证可以独立跑单测、未来也可以抽成独立 package。
- 每个源实现同一个 `Source` 抽象接口，上层按 `Map<String, Source>` 索引，和 lx-music 的 `musicSdk[source].xxx` 调用方式同构。
- `findMusic` 是独立模块，不属于任何单源。
- 播放队列是**全局单例** provider，但队列**语义与来源绑定**（从搜索 / 收藏夹 / 最近播放进入，队列构造方式不同，见 ui-spec 四节末表）。

## 6. 关键决策的"为什么"

| 决策 | 选定 | 理由 |
|---|---|---|
| 播放 URL 来源 | **代理 API** | 规避网易 AES+RSA、QQ/酷狗复杂签名；代理挂了改配置就行 |
| 搜索实现位置 | **客户端本地** | 没有现成的搜索代理；搜索加密远比播放 URL 轻（kg/kw 无加密，其他都是标准算法） |
| 歌词形态（一期） | **逐行高亮 LRC** | UI 要求。逐字 / 翻译留二期 |
| 首发源 | **5 源全做** | 用户决策 |
| 搜索建议 | **一期做** | 用户决策；`tipSearch` 每源 ~60 行，性价比高 |
| 热搜 | **二期** | 用户决策 |
| 收藏夹 + 最近播放 | **一期做** | UI 规格里是核心交互，不能缺 |
| 下载 | **一期做** | UI 规格要求；自用不涉及分发风险 |
| 本地数据库 | **drift (SQLite)** | 多表关系（夹/歌/最近/下载）+ reactive 查询，`shared_preferences` 不够用 |
| 状态管理 | **Riverpod** | 类型安全、生态活跃、可测试 |
| 播放器 | **just_audio + audio_service** | 后台 + 锁屏 + 耳机线控必须 |
| 播放 URL API 可切换 | **做成设置项** | 代理挂了不用改代码重打包 |

## 7. 源码迁移对照表（从 `lx-music-mobile/src/` → `floc-music/lib/`）

| lx-music (TS/JS) | floc_music (Dart) | 说明 |
|---|---|---|
| `utils/musicSdk/index.js` | `music_sdk/music_sdk.dart` | 统一入口、`findMusic` |
| `utils/musicSdk/api-source.js` | `music_sdk/api_source.dart` | 播放 URL 代理 |
| `utils/musicSdk/{src}/index.js` | `music_sdk/sources/{src}/{src}_source.dart` | 单源入口 |
| `utils/musicSdk/{src}/musicSearch.*` | `music_sdk/sources/{src}/music_search.dart` | 搜索 |
| `utils/musicSdk/{src}/tipSearch.*` | `music_sdk/sources/{src}/tip_search.dart` | 搜索建议 |
| `utils/musicSdk/{src}/lyric.*` | `music_sdk/sources/{src}/lyric.dart` | 歌词 |
| `utils/musicSdk/{src}/utils/crypto.*` | `music_sdk/sources/{src}/crypto.dart` | 源私有加密 |
| `utils/common.ts:137-160` (`similar`) | `music_sdk/matching/levenshtein.dart` | Levenshtein |
| `utils/request.js` | `core/http/` | HTTP 封装 |
| `utils/nativeModules/crypto.ts` | `core/crypto/` | 通用加密 |
| `core/music/utils.ts:20-76` (`getOtherSource`) | 整合进 `music_sdk/matching/find_music.dart` 对外接口 | 换源 |
| `store/search/action.ts` | `features/search/` 的 Riverpod providers | 搜索状态 |
| `store/list/*`、`core/list/*` | `features/library/` + `core/storage/`（收藏夹持久化） | 我的库 / 收藏夹 |
| `screens/Home/Views/Search/*` | `features/search/*` | 搜索 UI |

## 8. 里程碑

### M0：脚手架（已完成）
- `flutter create` ✓
- 待做：建立 `lib/` 下的目录骨架、写 `pubspec.yaml` 依赖、跑一次 `flutter analyze`、首次 commit

### M1：搜索 - 单源最小可用（2-3 天）
- 先做 **酷狗 kg**（无加密，最简单）
- `music_sdk/sources/kg/music_search.dart` + `types.dart`
- 一个最简搜索页（输入 → 列表），能跑真实网络
- **验收**：输入"周杰伦" 能看到酷狗的搜索结果

### M2：搜索 - 5 源 + findMusic（1 周）
- 补齐 kw、wy、tx、mg 的 `musicSearch`
- 实现 `findMusic` + Levenshtein + 归一化
- 多源并发 + 跨源去重 + 相似度排序
- **验收**：一个关键词 5 源结果融合展示，相似度排序合理

### M3：搜索建议 + 搜索历史（2-3 天）
- 5 源 `tipSearch`
- 防抖 200ms、竞态处理（关键词变更后忽略旧响应）
- 搜索历史存 drift（15 条上限）

### M4：播放 - 代理 URL + just_audio + 播放页（1 周）
- `api_source.dart`：调 `lxmusicapi` 接口拿 URL
- `just_audio` + `audio_service`：播放、暂停、上一首、下一首、进度
- 播放队列 provider（队列来源 + 播放模式）
- 迷你播放条 + 全屏播放页（封面态、手势、播放模式切换）
- 断网/URL 失效 → 自动触发 `findMusic` 换源
- **播放模式状态保留**：从搜索进入会强制单曲循环，但用户上次手动选择的模式（顺序/随机/单曲）持久化到 `shared_preferences`；从非搜索来源（收藏夹/最近播放）切入时恢复该模式
- **验收**：搜索 → 点播 → 锁屏控制可用 → 随便拔网触发换源；从搜索播完再点最近播放，播放模式自动恢复

### M5：歌词（逐行高亮）（3-4 天）
- 5 源 `lyric`（酷狗要 Base64+XOR+gzip 解密，其他简单）
- `core/lrc/` LRC parser
- 播放页切换到歌词视图：按播放进度找到当前行、平滑滚动居中、手动滚动时临时不跟随
- **验收**：播放时歌词与进度同步，手动滑动不抖

### M6：我的库 - 最近播放 + 收藏夹（1 周）
- drift 表：`playlist`、`playlist_song`、`recent_played`
- 最近播放自动记录（播放开始即记，同歌去重上移）；**表内保留最近 100 条，UI 横向卡片展示取前 10**
- 收藏夹 CRUD + 夹内添加/移除
- 收藏夹详情页
- 长按菜单（加入夹 / 从夹移除 / 从最近播放移除）
- **"加入收藏夹" 交互**：弹一个 bottom sheet 列出所有现有夹（含搜索框若夹太多），顶部留"新建收藏夹…" 按钮；不做两级菜单
- 播放队列根据"来源"构造（ui-spec 四节末表）
- **验收**：从收藏夹进入播放，上下首走该夹；从搜索进入，队列仅当前歌；最近播放超过 100 时自动丢最老一条

### M7：下载与缓存（3-4 天）
- drift 表：`download`（音乐 hash → 本地路径 + 状态 + 大小）
- 下载调度器（dio `download`，并发上限 2-3）
- 下载状态图标（未下载 / 圆环进度 / 已下载）
- 缓存大小计算、清除缓存（单清全清）
- 播放时优先读本地已下载文件
- **验收**：长按歌曲下载，重启 app 后直接播本地；清缓存后文件消失

### M8：设置页 + 收尾（2-3 天）
- 设置项：API base URL（默认 `https://lxmusicapi.onrender.com`）、Request Key（默认 `share-v3`）、默认音质、缓存上限、清除缓存、关于
- 所有 UI 细节收口（暗色主题可选，有余力再做）
- README

**一期总工时估算：~4-5 周（单人全职）**

## 9. 风险 & 已知坑

| 风险 | 影响 | 缓解 |
|---|---|---|
| `lxmusicapi.onrender.com` 挂掉 / 限流 | 播放不了 | 设置页可切换 API base + Request Key；监控用户脚本仓库找替代 |
| 源 API 变更（例如网易云改加密、QQ 改签名） | 对应源搜索不工作 | 每源解耦，单独修；搜索/歌词坏了不影响别的源 |
| 网易 EAPI / QQ zzcSign 移植有误 | 对应源零可用 | 对照 lx-music 的实际请求报文做单测，用抓包比对 |
| 酷狗歌词解密（Base64 + XOR + gzip） | 歌词乱码 | 硬编码 XOR key（lx-music `kg/util.js:10-17` 可查），先跑通再说 |
| iOS 后台播放 Info.plist / AVAudioSession 配置 | 切后台断播、锁屏不显示 | `audio_service` 官方 iOS 配置清单照做，真机验证 |
| 下载文件存储位置的 iOS/Android 差异 | 清缓存不彻底 / 被系统回收 | 用 `path_provider` 的 `getApplicationSupportDirectory()`（不会被系统自动清） |
| 播放队列 + 播放模式 + 来源组合复杂 | 切歌逻辑 bug 多 | 把队列语义封成 state machine，单测覆盖所有来源 × 模式组合 |
| 高频写 drift（搜索历史、最近播放每次都写） | 性能 / 电量 | 批量写、debounce；最近播放更新用 upsert |
| 并发下载占带宽 / 抢播放 URL 请求 | 播放卡顿 | 下载队列限并发 ≤2；播放请求走单独的 dio 实例或拦截器优先级 |

## 10. 开放问题（一期过程中需要拍板，不阻塞动工）

- **默认音质**：代理 API 支持 128k / 320k。默认给哪档？播放页里是否提供临时切换？
- **搜索页自动获焦**：进入搜索 tab 就弹键盘，还是手动点一下？（iOS 从其他 tab 切过来时弹键盘可能打扰）
- **下载的文件命名 / 格式**：按 `{source}_{hash}.m4a` 命名？带元数据？（一期可以先丢原始二进制，不管标签）
- **错误提示风格**：SnackBar / Toast / 页内空状态？
- **迷你播放条的进度条**：`ui-spec` 说"不可拖动"，那是纯指示还是点击也不响应？

## 11. 不做 / 延后 / 危险区

- **自定义 JS 源脚本**：要嵌 QuickJS 或 Hermes，1+ 月工作量，而且生态在 lx-music 里已经很成熟，不重复造。
- **酷狗歌单** (`kg/songList.js`)：依赖混淆签名库 `infSign.min.js`（11.7k 字节，代码已混淆），逆向成本太高。一期二期都不做。
- **桌面端 (macOS/Windows/Linux/Web)**：本次 `flutter create` 已限定只生成 android/ios，后续要补再说。
- **账号、云同步、社交**：不在产品定位里。

---

附：如果要从 lx-music 源码里摘代码做参考，建议的阅读顺序：

1. `src/utils/musicSdk/index.js`（入口 + `findMusic`，一把摸清全貌）
2. `src/utils/musicSdk/kw/index.js`（最简单的源，看单源长什么样）
3. `src/utils/musicSdk/kg/util.js`（MD5 签名 + 歌词解密）
4. `src/utils/musicSdk/wy/utils/crypto.js`（网易 EAPI，加密里的最复杂但仍标准）
5. `src/utils/musicSdk/tx/utils/crypto.js`（QQ zzcSign）
6. `src/core/music/utils.ts`（换源调度）
7. `src/store/list/`（收藏夹 / 我的列表的数据结构）
8. `src/screens/Home/Views/Search/*`（UI 参考）
