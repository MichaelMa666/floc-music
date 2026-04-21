# floc_music 接口契约

> 最后更新：2026-04-21
> 状态：设计阶段，尚未落到代码
> 配套：[plan.md](plan.md)、[ui-spec.md](ui-spec.md)
> 读者：做"音乐源迁移"的 agent（Agent A）和做 UI 的 agent（Agent B），以及未来接手代码的人。

本文档定义 `lib/music_sdk/` 对外暴露的**全部类型、抽象类和方法签名**。两边 agent 按此契约独立开发，最后合并。契约一旦敲定，改动需双方同步。

源码对照：所有设计都直接对标 [lx-music-mobile](../../lx-music-mobile/)（以下简称 lx）。引用格式为 `lx: path:line`。

---

## 1. 基础枚举

### 1.1 `MusicSource`

对标 lx: `src/types/common.d.ts:4`（`type OnlineSource`）。

```dart
enum MusicSource {
  kw,   // 酷我
  kg,   // 酷狗
  tx,   // QQ（腾讯）
  wy,   // 网易云
  mg,   // 咪咕
}

extension MusicSourceX on MusicSource {
  String get code => name;                    // 'kw' / 'kg' / ...
  String get displayName => switch (this) {
    MusicSource.kw => '酷我音乐',
    MusicSource.kg => '酷狗音乐',
    MusicSource.tx => 'QQ音乐',
    MusicSource.wy => '网易音乐',
    MusicSource.mg => '咪咕音乐',
  };
}
```

**不含 `local`**：一期不做本地文件播放。

### 1.2 `Quality`

对标 lx: `src/types/common.d.ts:6`（`type Quality`）。

```dart
enum Quality {
  q128k,       // '128k'
  q320k,       // '320k'
  flac,        // 'flac'
  flac24bit,   // 'flac24bit'
}

extension QualityX on Quality {
  String get code => switch (this) {
    Quality.q128k => '128k',
    Quality.q320k => '320k',
    Quality.flac => 'flac',
    Quality.flac24bit => 'flac24bit',
  };
}
```

**一期播放 URL 代理只支持 `q128k` / `q320k`**。`flac` / `flac24bit` 保留 enum 值，但 `MusicUrlProvider` 对其返回 `UnsupportedQualityException`。搜索结果可能返回这些高音质，UI 展示"含 flac"标记，但点播时降级到 `q320k`。

---

## 2. 歌曲信息模型

### 2.1 `MusicInfo`

对标 lx: `src/types/music.d.ts:40`（`MusicInfoBase`）+ `:85`（`MusicInfoOnline` 联合类型）。

```dart
class MusicInfo {
  final String id;              // 稳定唯一 ID，格式："{source}_{songId}"，用于 UI key 和 drift 主键
  final String name;            // 歌曲名
  final String singer;          // 歌手，多个用 '、' 拼接
  final MusicSource source;
  final Duration? interval;     // 时长；lx 里是 "03:55" 字符串，我们用 Duration 统一
  final MusicInfoMeta meta;     // sealed，源差异藏在这里

  const MusicInfo({
    required this.id,
    required this.name,
    required this.singer,
    required this.source,
    required this.interval,
    required this.meta,
  });

  MusicInfo copyWith({...});
}
```

**说明**：
- `interval` 为 `null` 表示未知（lx 里写作 `string | null`），影响 `findMusic` 时长容差判断。
- `id` 生成规则：`'${source.code}_${meta.songId}'`。`songId` 定义见下方 meta。
- 所有字段 `final`，不可变。更新用 `copyWith`。

### 2.2 `MusicInfoMeta`（sealed）

对标 lx: `src/types/music.d.ts:21-83`（`MusicInfoMetaBase` + 源差异子类型）。

```dart
sealed class MusicInfoMeta {
  /// 歌曲源内唯一 ID。kg=Audioid、wy=songmid、tx=strMediaMid、kw=MUSICRID、mg=copyrightId
  String get songId;
  String get albumName;
  String? get picUrl;
  List<MusicQuality> get qualities;

  const MusicInfoMeta();
}

class MusicInfoMetaKg extends MusicInfoMeta {
  @override final String songId;
  @override final String albumName;
  @override final String? picUrl;
  @override final List<MusicQuality> qualities;
  final String hash;                  // 酷狗特有：用于拉播放 URL、歌词
  final String? albumId;
  const MusicInfoMetaKg({...});
}

class MusicInfoMetaTx extends MusicInfoMeta {
  // 对标 lx: MusicInfoMeta_tx
  final String strMediaMid;
  final int? innerSongId;             // lx 叫 id，我们改名避免和外层 id 混
  final String? albumMid;
  ...
}

class MusicInfoMetaMg extends MusicInfoMeta {
  // 对标 lx: MusicInfoMeta_mg
  final String copyrightId;
  final String? lrcUrl;
  final String? mrcUrl;
  final String? trcUrl;
  ...
}

/// 对标 lx: MusicInfoMeta_online（kw/wy 共用）
class MusicInfoMetaOnline extends MusicInfoMeta {
  @override final String songId;
  @override final String albumName;
  @override final String? picUrl;
  @override final List<MusicQuality> qualities;
  final String? albumId;
  const MusicInfoMetaOnline({...});
}
```

**为什么 sealed**：
- Dart 3 的 `sealed class` + `switch` 能在编译期穷尽检查，对应 lx 的 TypeScript 联合类型。
- 拿 kg 特有的 `hash` 时：`if (info.meta case MusicInfoMetaKg(:final hash)) { ... }`。

### 2.3 `MusicQuality`

对标 lx: `src/types/music.d.ts:3`（`MusicQualityType`）。

```dart
class MusicQuality {
  final Quality quality;
  final String? formattedSize;   // "3.56M"，显示用。lx 的 size 就是预格式化字符串
  final String? hash;            // 仅 kg 有，其他源为 null

  const MusicQuality({required this.quality, this.formattedSize, this.hash});
}
```

**说明**：lx 里 kg 的 `MusicQualityTypeKg` 比通用多一个 `hash`。我们合并到一个类，`hash` 对非 kg 为 null；sealed meta 已经足以区分源，这里再分类太琐碎。

---

## 3. 歌词与播放 URL

### 3.1 `LyricInfo`

对标 lx: `src/types/music.d.ts:88-97`。

```dart
class LyricInfo {
  final String lyric;       // 带时间戳的 LRC 正文
  final String? tlyric;     // 翻译歌词
  final String? rlyric;     // 罗马音
  final String? lxlyric;    // 逐字歌词（酷狗 krc 解密后）

  const LyricInfo({required this.lyric, this.tlyric, this.rlyric, this.lxlyric});
}
```

**一期只使用 `lyric`**，其他字段保留给二期逐字/翻译展示。获取时 5 源都填 `lyric`，能填哪个填哪个，没的就 `null`。

### 3.2 `MusicUrlInfo`

对标 lx: `src/types/music.d.ts:104-107`。

```dart
class MusicUrlInfo {
  final String id;          // 对应 MusicInfo.id
  final String url;         // 可直接给 just_audio 播放的 URL
  final Quality quality;    // 实际返回的音质（可能降级）

  const MusicUrlInfo({required this.id, required this.url, required this.quality});
}
```

---

## 4. 搜索结果

### 4.1 `SearchResult`

对标 lx: `src/utils/musicSdk/kg/musicSearch.js:98-104`（`{ list, allPage, limit, total, source }`）。

```dart
class SearchResult {
  final MusicSource source;
  final List<MusicInfo> list;
  final int page;            // 当前页，从 1 开始
  final int limit;           // 本次请求的 limit
  final int total;           // 总条数（若源不支持可为 -1）
  final int allPage;         // 总页数 = ceil(total / limit)，若 total = -1 则为 -1

  const SearchResult({...});

  bool get hasMore => allPage == -1 ? list.isNotEmpty : page < allPage;
}
```

### 4.2 `SearchException`

```dart
sealed class SearchException implements Exception {
  final MusicSource source;
  const SearchException(this.source);
}

class NetworkSearchException extends SearchException { final Object? cause; ... }
class EmptySearchException extends SearchException { ... }       // 源返回空列表
class ParseSearchException extends SearchException { ... }       // 字段缺失、格式变化
class BlockedSearchException extends SearchException { ... }     // 风控 / 限流
```

单源搜索失败**不抛到外层**，在 `MusicSdk.searchAll` 里每源独立 catch，保证一个挂了不影响其他源展示。

---

## 5. `Source` 抽象类

对标 lx: 每个源的 `src/utils/musicSdk/{src}/index.js`（导出对象的统一形态）。

```dart
abstract class Source {
  MusicSource get id;
  String get displayName;
  List<Quality> get supportedQualities;

  /// 歌曲搜索。
  ///
  /// 对标 lx: `{src}/musicSearch.js`，返回前要调 `handleResult()` 过滤去重。
  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 30,
    CancelToken? cancel,
  });

  /// 搜索建议（输入时的实时候选词）。
  ///
  /// 对标 lx: `{src}/tipSearch.js`，返回 `string[]`。
  /// UI 层再做 200ms 防抖和竞态处理，SDK 层不管这些。
  Future<List<String>> tipSearch(String keyword, {CancelToken? cancel});

  /// 获取歌词。
  ///
  /// 对标 lx: `{src}/lyric.js`。酷狗需要 Base64+XOR+gzip 解密，其他源简单。
  /// 若该源无该歌歌词，返回 `LyricInfo(lyric: '')`，不抛错。
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel});

  /// 获取封面 URL。
  ///
  /// 若 `info.meta.picUrl` 已有，优先返回它；否则调 lx 对应的 `pic.js` 逻辑。
  /// 无封面返回 `null`。
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel});
}
```

### 5.1 一期**不包含**（对照 lx 但省略）

- `hotSearch`（热搜词）→ 二期
- `leaderboard`（榜单）→ 二期
- `songList`（歌单）→ 二期
- `comment`（评论）→ 不做
- `getMusicDetailPageUrl`（详情页 URL）→ 不做
- `getMusicUrl`（播放 URL）→ **不走 Source，单独 `MusicUrlProvider`**，见第 7 节

### 5.2 `CancelToken`

用 Dio 的 `CancelToken`（来自 `package:dio/dio.dart`）。对标 lx 的 `{ promise, cancelHttp }` 模式，统一到 Dart 生态的标准做法。

---

## 6. `MusicSdk` 顶层

### 6.1 类定义

```dart
class MusicSdk {
  final Map<MusicSource, Source> sources;
  final MusicUrlProvider urlProvider;

  const MusicSdk({required this.sources, required this.urlProvider});

  /// 聚合搜索所有 5 个源。
  ///
  /// **lx 里没有这个方法**（lx 的搜索页按 tab 分源搜），我们 UI 一次展示所有源，
  /// 在 SDK 层封装。实现要点：
  /// - 并发调用每个源的 `search(keyword, page, limit)`
  /// - 单源失败（抛 `SearchException`）在 result 里省略该源，不影响其他源
  /// - 不做跨源合并排序，合并/排序/去重由调用方（或 UI 层）做
  Future<List<SearchResult>> searchAll(
    String keyword, {
    int page = 1,
    int perSourceLimit = 30,
    CancelToken? cancel,
  });

  /// 搜索除 `target.source` 外的所有源，用于 `findMusic`。
  ///
  /// 对标 lx: `src/utils/musicSdk/index.js:61-71`（`searchMusic`）。
  /// 与 `searchAll` 的区别：
  /// - 排除当前源
  /// - 关键词是 `"${target.name} ${target.singer}"`（拼接后 trim）
  Future<List<SearchResult>> searchOthers(
    MusicInfo target, {
    int perSourceLimit = 25,
    CancelToken? cancel,
  });

  /// 跨源模糊匹配。当前源找不到或播放失败时，返回其他源里匹配的同一首歌。
  ///
  /// 对标 lx: `src/utils/musicSdk/index.js:73-167`（`findMusic`，95 行算法）。
  /// 必须忠实复刻 lx 的匹配策略，见下方第 6.2 节。
  Future<List<MusicInfo>> findMusic(MusicInfo target, {CancelToken? cancel});
}
```

### 6.2 `findMusic` 算法规格（必须逐行对照 lx 复刻）

实现位置：`lib/music_sdk/matching/find_music.dart`。

**步骤**：

1. 调 `searchOthers(target, perSourceLimit: 25)` 拿到每个其他源的最多 25 条候选。

2. **字符串归一化**（lx: `index.js:111`）：
   ```
   filterStr(s) = s 去掉所有 ['\s', '\'', '.', ',', '，', '&', '"', '、', '(', ')', '（', '）',
                              '`', '~', '-', '<', '>', '|', '/', ']', '[', '!', '！']
                   .toLowerCase()
   ```

3. **歌手排序归一化**（lx: `index.js:78-81`）：
   - 多个歌手用正则 `/、|&|;|；|\/|,|，|\|/` 分隔
   - 按字符串升序排序后用 `、` 重连
   - 保证 "周杰伦、陶喆" 与 "陶喆、周杰伦" 归一化为同一串

4. **时长容差 ±5 秒**（lx: `index.js:116`）：
   - `isEqualsInterval(intv) = abs((fInterval || intv) - (intv || fInterval)) < 5`
   - 秒为单位

5. **三轮扫描**（lx: `index.js:121-144`）：
   - 每个源的 25 条候选，先过滤掉时长超 5 秒差的
   - 第 1 轮：`fMusicName == target.fMusicName && fSinger 包含 target.fSinger`
   - 第 2 轮：`fSinger == target.fSinger && fMusicName 包含 target.fMusicName`
   - 第 3 轮：`fAlbumName == target.fAlbumName && 歌手包含 && 歌名包含`
   - 每个源取第一个命中项（三轮任一命中即返回）

6. **9 级排序**（lx: `index.js:147-156`），从严到松依次抽走：
   1. `fSinger == && fMusicName == && interval ==`
   2. `fMusicName == && fSinger == && fAlbumName ==`
   3. `fSinger == && fMusicName ==`
   4. `fMusicName == && interval ==`
   5. `fSinger == && interval ==`
   6. `interval ==`
   7. `fMusicName ==`
   8. `fSinger ==`
   9. `fAlbumName ==`
   剩余的按原顺序追加。

**注意**：lx 的原实现有些不够一致的地方（比如第 1 轮 `isEqualsInterval` 检查后给 `item.name = null` 作标记），Dart 实现不需要照搬突变，用不可变中间结构即可，但**排序结果必须和 lx 产出一致**。

### 6.3 搜索结果跨源合并与排序（供 UI 层）

UI 层拿到 `List<SearchResult>` 后，通常要合并成一个扁平列表展示。这部分**不在 SDK 里实现**，由 `features/search/` 的 provider 做：

- 合并：把每个源的 `list` 拼起来
- 排序：用 Levenshtein 相似度 `similar(keyword, "${item.name} ${item.singer}")` 降序排
- 去重：以 `MusicInfo.id` 为 key

对标 lx: `src/store/search/music/action.ts:21-59`（`handleSortList` + `deduplicationList`）+ `src/utils/common.ts:137-160`（`similar`）。

Levenshtein 相似度实现放 `lib/music_sdk/matching/levenshtein.dart`（SDK 层，纯函数，无网络），UI 层调用。

---

## 7. `MusicUrlProvider` — 播放 URL

### 7.1 抽象

```dart
abstract class MusicUrlProvider {
  /// 获取歌曲播放 URL。
  /// 网络错、风控、URL 失效都抛 `MusicUrlException`。
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  });
}

sealed class MusicUrlException implements Exception { ... }
class NetworkUrlException extends MusicUrlException { ... }
class BlockedUrlException extends MusicUrlException { ... }        // IP 被封
class UnsupportedQualityException extends MusicUrlException { ... } // 该源/该歌不支持该音质
class RateLimitedUrlException extends MusicUrlException { ... }     // 触发限流
class UrlNotFoundException extends MusicUrlException { ... }        // 拿不到 URL
```

### 7.2 `LxmusicApiProvider`（默认实现）

对标 `pdone/lx-music-source` 的 [`huibq/latest.js:27-56`](https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js)。

```dart
class LxmusicApiProvider implements MusicUrlProvider {
  final String baseUrl;        // 默认 'https://lxmusicapi.onrender.com'
  final String requestKey;     // 默认 'share-v3'
  final Dio dio;

  const LxmusicApiProvider({
    required this.baseUrl,
    required this.requestKey,
    required this.dio,
  });

  @override
  Future<MusicUrlInfo> getUrl(MusicInfo info, Quality quality, {...}) async {
    final songId = _resolveSongId(info);   // kg → meta.hash；其他 → meta.songId
    final resp = await dio.get(
      '$baseUrl/url/${info.source.code}/$songId/${quality.code}',
      options: Options(
        headers: {
          'X-Request-Key': requestKey,
          'User-Agent': 'floc_music/1.0',
        },
      ),
    );
    // body.code: 0=ok, 1=block ip, 2=get failed, 4=server error,
    //            5=too many requests, 6=param error
    final body = resp.data as Map;
    final code = int.tryParse('${body['code']}');
    switch (code) {
      case 0:   return MusicUrlInfo(id: info.id, url: body['url'], quality: quality);
      case 1:   throw BlockedUrlException(...);
      case 2:   throw UrlNotFoundException(...);
      case 5:   throw RateLimitedUrlException(...);
      default:  throw NetworkUrlException(...);
    }
  }

  String _resolveSongId(MusicInfo info) => switch (info.meta) {
    MusicInfoMetaKg(:final hash) => hash,             // lx-source 脚本用的是 hash
    MusicInfoMeta m => m.songId,
  };
}
```

**配置来源**：`baseUrl` 和 `requestKey` 从 `shared_preferences` 读，没配就用默认值。写在 `features/settings/`，构造 `LxmusicApiProvider` 时注入。

---

## 8. `FakeSource` — 给 UI agent 用

### 8.1 目的

让 Agent B 在**不依赖真实网络**的前提下，跑完搜索 / 搜索建议 / 歌词 / 播放 URL 的 UI 流程。Agent B 不碰 Agent A 的目录，只从 `lib/music_sdk/sources/fake/` 拿 mock 实现。

### 8.2 实现要求

```dart
class FakeSource implements Source {
  final MusicSource sourceId;

  const FakeSource(this.sourceId);

  @override
  Future<SearchResult> search(String keyword, {...}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (keyword.contains('empty')) return SearchResult(list: [], ...);
    if (keyword.contains('slow')) await Future.delayed(const Duration(seconds: 3));
    if (keyword.contains('fail')) throw NetworkSearchException(sourceId);
    return SearchResult(
      source: sourceId,
      list: List.generate(20, (i) => _fakeMusicInfo(keyword, i)),
      page: 1, limit: 30, total: 20, allPage: 1,
    );
  }

  @override
  Future<List<String>> tipSearch(String keyword, {...}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (keyword.length < 2) return [];
    return ['$keyword 热门歌曲', '$keyword 的歌', '$keyword 精选'];
  }

  @override
  Future<LyricInfo> getLyric(MusicInfo info, {...}) async => const LyricInfo(
    lyric: '[00:00.00]假歌词\n[00:05.00]第二行\n[00:10.00]第三行',
  );

  @override
  Future<String?> getPicUrl(MusicInfo info, {...}) async => info.meta.picUrl;
}

class FakeMusicUrlProvider implements MusicUrlProvider {
  @override
  Future<MusicUrlInfo> getUrl(MusicInfo info, Quality quality, {...}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MusicUrlInfo(
      id: info.id,
      url: 'https://www.kozco.com/tech/LRMonoPhase4.mp3',  // 公共测试音频
      quality: quality,
    );
  }
}
```

### 8.3 异常注入约定

通过关键词触发：
- `'empty'` → 搜索返回空列表
- `'fail'` → 搜索抛 `NetworkSearchException`
- `'slow'` → 搜索延迟 3 秒（测 UI 加载态、取消）
- `'blocked'` → 播放 URL 抛 `BlockedUrlException`
- `'quality'` → 播放 URL 抛 `UnsupportedQualityException`

Agent B 在 UI 上测边界用这些关键词。

---

## 9. 源码迁移对照（供 Agent A）

| 契约文件 | 对标 lx 源文件 | 说明 |
|---|---|---|
| `music_sdk/types.dart` | `src/types/music.d.ts` + `src/types/common.d.ts` | 类型定义 |
| `music_sdk/music_sdk.dart` | `src/utils/musicSdk/index.js` | 顶层入口、searchMusic、findMusic |
| `music_sdk/api_source.dart`（`MusicUrlProvider`） | `huibq/latest.js`（源脚本，不是 lx 本身）| 代理 API 调用 |
| `music_sdk/sources/source.dart` | 各源 `{src}/index.js` 的共性 | 抽象接口 |
| `music_sdk/sources/kg/kg_source.dart` | `src/utils/musicSdk/kg/index.js` | 酷狗入口 |
| `music_sdk/sources/kg/music_search.dart` | `src/utils/musicSdk/kg/musicSearch.js` | 酷狗搜索 |
| `music_sdk/sources/kg/tip_search.dart` | `src/utils/musicSdk/kg/tipSearch.js`（lx 当前注释掉了，看 kw 的结构）| 搜索建议 |
| `music_sdk/sources/kg/lyric.dart` | `src/utils/musicSdk/kg/lyric.js` | 酷狗歌词（Base64+XOR+gzip） |
| `music_sdk/sources/kg/crypto.dart` | `src/utils/musicSdk/kg/util.js` | MD5 签名、XOR key |
| `music_sdk/sources/kw/*.dart` | `src/utils/musicSdk/kw/` | 酷我（最简单，无加密） |
| `music_sdk/sources/wy/*.dart` | `src/utils/musicSdk/wy/` | 网易云（EAPI AES-ECB-128 + MD5） |
| `music_sdk/sources/wy/crypto.dart` | `src/utils/musicSdk/wy/utils/crypto.js` | EAPI 加密 |
| `music_sdk/sources/tx/*.dart` | `src/utils/musicSdk/tx/` | QQ |
| `music_sdk/sources/tx/crypto.dart` | `src/utils/musicSdk/tx/utils/crypto.js` | zzcSign（SHA1 + 位提取） |
| `music_sdk/sources/mg/*.dart` | `src/utils/musicSdk/mg/` | 咪咕（MD5 + 时间戳 + deviceId） |
| `music_sdk/matching/find_music.dart` | `src/utils/musicSdk/index.js:73-167` | findMusic 算法 |
| `music_sdk/matching/levenshtein.dart` | `src/utils/common.ts:137-160` | 相似度（UI 层用） |
| `music_sdk/matching/normalize.dart` | `src/utils/musicSdk/index.js:78-111` | 字符串归一化、歌手排序 |

---

## 10. 通用约定（两边 agent 都要遵守）

### 10.1 错误语义
- **SDK 层内部捕获并归类**：把 Dio 的各种 `DioException` 映射成本契约定义的 sealed exception（`SearchException` / `MusicUrlException`）。UI 层只 catch 契约类型，不 catch `DioException`。
- **单源失败不传染**：`searchAll` / `searchOthers` 里每源独立 try/catch，不抛整体错。
- **空结果不是错**：搜索返回 0 条是 `SearchResult(list: [])`，不是异常。

### 10.2 取消
- 所有带网络 IO 的方法都接受 `CancelToken? cancel`。
- UI 层（防抖、页面退出）主动调 `cancel.cancel()`，SDK 层透传给 Dio。

### 10.3 不可变
- 所有 model 类字段 `final`，提供 `copyWith`。
- `MusicSdk` 和 `Source` 实现是无状态的（除 HTTP client 这种外部依赖）。

### 10.4 UI 层不直接用 Dio
- UI 层只通过 Riverpod provider 拿 `MusicSdk` 和 `MusicUrlProvider`。
- HTTP 细节、拦截器、UA 全部在 SDK 内部。

### 10.5 `music_sdk/` 不引入 `package:flutter`
- 只允许用 `dart:*`、`dio`、`crypto`、`encrypt`、`archive`、`convert` 这些纯 Dart 包。
- 方便独立单测，未来也能抽成 package。

---

## 11. 版本管理约定

- **契约改动必须先改本文档**，两边 agent 都会把本文件当 single source of truth。
- 字段新增是 additive 变化，不破坏 agent B 的 Fake 实现即可。
- 字段删除 / 改名 / 语义变化是 breaking 改动，必须在本文件顶部 changelog 记一行。

### Changelog

- 2026-04-21：初版，对齐 lx-music 类型体系，敲定 sealed meta、searchAll 新增、FakeSource 约定。
