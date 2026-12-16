# 数字人陪伴 App 技术架构文档

| 项目 | 内容 |
| --- | --- |
| 版本与日期 | V2.0，2026-12-13 |
| 对应需求 | [PRD V2.0](./PRD.md)；[双 Tab 页面功能列表](./APP_PAGE_FUNCTIONS.md) |
| 平台与地区 | Flutter Android / iOS，面向海外用户；服务器在新加坡，接入 Vidu 国际版 |
| 界面语言 | 简体中文 `zh`、英文 `en`；默认简体中文，可手动选择 |
| 架构基线 | 温言账号制托管服务：App 连接自建后端（Rust + PostgreSQL），后端持有 Vidu Key 并代理通话控制；媒体仍由 App 直连声网 |
| 文档状态 | V2 改造方案已确定，尚未实现；真实通话未验证、未获授权 |
| 适用范围 | PRD V2 P0 功能；SDK、系统最低版本与性能目标在实现后冻结 |

## 1. 架构结论与决策

采用 Flutter 分层客户端架构。UI 使用 MVVM，由 Riverpod 提供依赖和状态，Repository 管理业务数据，Service 封装后端 API、控制通道、RTC 与系统能力；Vidu 的 HTTP 与信令实现已移至后端，客户端不再直接连接 Vidu。复杂的通话生命周期由应用级协调器负责，页面只订阅状态和发起命令。

| 决策 | 选择与原因 |
| --- | --- |
| ADR-01：运行方式 | 账号制托管服务：App 只连接温言后端；后端持有 Vidu Key、创建通话并代理控制信令（V2 修订，取代“App 直连 Vidu、不建后端”） |
| ADR-02：数字人链路 | 平台仍使用 `/live/s_avatar/realtime`，由后端调用；不复用组件版的二进制 PCM 上行协议 |
| ADR-03：RTC | 显式选择 `agora`，集成 Agora Flutter SDK 6.6.4；iOS 使用 SPM，入会凭证由后端转发 |
| ADR-04：语音模型 | 默认 `qwen_omni`；音色目录由后端下发并带版本号，RTC 和语音模型分别配置 |
| ADR-05：本地持久化 | Drift + SQLite 只做缓存与草稿，私有文件目录保存图片，系统安全存储保存登录令牌（V2 修订：Key 存储改为令牌存储） |
| ADR-06：角色 | 完整角色配置以服务端为准，本地缓存；Vidu avatar 只是形象资产（V2 修订） |
| ADR-07：知识与记忆 | 知识库与长期记忆管理移出 V2 范围；记忆分区标识由服务端定义（V2 修订） |
| ADR-08：资源所有权 | 后端拥有对 Vidu 的上游控制连接并执行看门狗强制挂断；客户端仍保持每台设备一路活动通话（V2 修订） |
| ADR-09：失败语义 | 本地连接释放、服务端通话状态、结算结果分别记录，不互相推定；结束原因与计费由后端给出 |
| ADR-10：前台范围 | 后台/锁屏结束通话；短暂失焦、权限弹窗与真正后台分别处理 |
| ADR-11：状态管理 | 确定采用 Riverpod，使用不可变状态、Notifier / AsyncNotifier 与流订阅；不再采用 Provider 包 + ChangeNotifier 方案 |
| ADR-12：本地化 | 官方 flutter_localizations + intl + ARB / gen-l10n；默认简体中文，支持英文与应用内语言选择 |
| ADR-13：账号与令牌（V2 新增） | 邮箱验证码登录；访问令牌 15 分钟、刷新令牌 30 天且使用即轮换，存 flutter_secure_storage；无游客模式 |
| ADR-14：控制通道经后端代理（V2 新增） | App 连接 `GET /v1/calls/{id}/ws`，用访问令牌加一次性通话凭证鉴权；对 Vidu 的上游连接由后端持有 |
| ADR-15：初始化由后端完成（V2 新增） | 初始化握手与 NOT_READY 重试在后端执行并确定计费起点；App 不发送初始化帧，只发送文字、动作、打断和换音色 |
| ADR-16：额度与看门狗服务端权威（V2 新增） | 冻结、结算、强制挂断、并发与单次上限全部在后端执行；客户端只展示，不自行执行限制 |
| ADR-17：数据服务端为准（V2 新增） | 角色、历史、对话内容服务端存储并多设备同步；本地 SQLite 只做缓存与草稿 |
| ADR-18：对话内容服务端加密（V2 新增） | 对话内容在后端以 AES-256-GCM 加密落库；客户端不持有内容密钥 |
| ADR-19：OpenAPI 契约生成 Dart 客户端（V2 新增） | 后端接口以 OpenAPI 文件为契约，由它生成 Dart 客户端；不手写请求模型 |
| ADR-20：测试缝（V2 新增） | 客户端测试使用 C1～C4 四条缝，全部离线对着假 API 与假信令执行；真实通话未经运营者授权不进行 |
| ADR-21：Vidu 实现移到后端（V2 新增） | Vidu 的 HTTP 接口、控制 WebSocket 与心跳实现全部移到后端；客户端不维护 Vidu 域名、帧白名单之外的协议细节 |

Vidu 默认通道就是阿里 ARTC。首版不同时集成多个 RTC SDK，因此声网不可用时提示通道问题，不自动切到未集成的 ARTC。

## 2. 系统与数据流

```mermaid
flowchart LR
    subgraph Device[Android / iPhone]
        UI[Flutter 页面与 ViewModel]
        Repo[Repository 与通话协调器]
        API[后端 API 客户端（OpenAPI 生成）]
        WS[后端控制通道 Service]
        RTC[声网 RTC Adapter]
        DB[(SQLite 缓存与草稿)]
        FS[私有文件目录]
        Token[Keychain / Keystore 令牌存储]
        UI --> Repo
        Repo --> API
        Repo --> WS
        Repo --> RTC
        Repo --> DB
        Repo --> FS
        Repo --> Token
    end
    API <-->|HTTPS + 访问令牌：登录、配置、角色、形象、通话、额度| Backend[温言后端（Rust）]
    WS <-->|WSS + 通话凭证：文字、动作、打断、挂断与事件帧| Backend
    Backend <-->|HTTPS / WSS + Vidu Key| Vidu[Vidu 国际版]
    RTC <-->|用户麦克风与数字人音视频| Media[声网 RTC 通道]
    Backend -->|入会信息与通话凭证| Repo
```

| 数据 | 传输与归属 |
| --- | --- |
| Vidu Key | 只存在于后端环境配置；客户端不可见、不传输、不存储 |
| 访问令牌与刷新令牌 | 登录后由后端签发；存系统安全存储；不进入日志与诊断导出 |
| 通话凭证 | 创建通话后由后端返回；一次性、60 秒有效，仅内存持有 |
| RTC App ID、房间、用户、Token | 后端创建通话时返回，直接交给对应 RTC SDK；媒体不经过后端 |
| 麦克风与数字人音视频 | 经 RTC 直连声网传输；App 不经控制通道上传音频，也不在 Dart 层逐帧搬运视频 |
| 角色配置与形象 | 服务端为准，本地缓存；原图经后端上传（去元数据）并存对象存储 |
| 聊天原文与用量 | 服务端存储并加密（对话内容 AES-256-GCM）；本地 SQLite 缓存；不默认录制整场音视频 |
| 音色目录与官方形象 | 由后端下发并带版本号；试听音频仍随 App 打包 |

## 3. 技术栈与依赖管理

| 范围 | 技术 | 使用约束 |
| --- | --- | --- |
| UI / 语言 | Flutter stable + Dart | 建立工程时锁定具体 Flutter 版本并记录 Dart、Xcode、JDK 版本 |
| 状态与依赖注入 | flutter_riverpod | Provider 注入服务；Notifier / AsyncNotifier 管理状态；StreamProvider 观察数据；构造器注入保留在业务对象中 |
| 路由 | go_router | 路由跳转不销毁应用级通话对象 |
| HTTP | 后端 OpenAPI 契约生成的 Dart API 客户端（V2 修订） | 按操作定义超时；创建通话不自动重试，依赖幂等键 |
| 控制 WS | `dart:io` WebSocket 连接后端控制通道（V2 修订） | 移动端使用 Header 携带访问令牌与通话凭证；不需要浏览器代理 |
| RTC | agora_rtc_engine | 固定 6.6.4；原生 SDK 4.6.4；iOS 经 SPM 接入 |
| 领域模型 | freezed / json_serializable | 生成不可变模型与 DTO，协议模型与领域模型分离 |
| 数据库 | Drift + SQLite | 事务、索引和 schema migration；仅缓存与草稿；DB 执行放到后台 isolate |
| 多语言 | flutter_localizations、intl、ARB、gen-l10n | `zh` 为简体中文资源，另有 `en`；默认简体中文，生成源代码到项目内 |
| 令牌存储 | flutter_secure_storage（V2 修订） | 保存访问令牌与刷新令牌；通话凭证仅内存使用 |
| 本地文件 | path_provider、path | 使用 App 私有目录及可迁移的相对路径 |
| 权限与相册 | permission_handler、image_picker | 麦克风与相册按需申请，不因显示远端视频申请用户摄像头 |
| 播放预览 | video_player / just_audio，按实际需要引入 | 试听/预览播放与 RTC 独占音频焦点，进入通话前停止试听 |
| 标识 | uuid | 客户端生成创建幂等键与本地请求 ID |
| 后端（V2 新增） | Rust + PostgreSQL，Docker Compose 部署 | 独立仓库实现；客户端只依赖其 OpenAPI 契约与控制通道协议 |

Flutter、业务依赖和 RTC 的版本构成一个整体，不能只固定 Dart 包而任由底层原生库升级。提交应用 `pubspec.lock`，iOS 原生依赖锁文件也纳入版本管理；构建结果记录 Android/iOS 实际 RTC SDK 版本。

已核对 Agora Flutter SDK 6.6.4 发布包：Android 插件 minSdk 21，iOS Package.swift 声明最低 12.0；应用以 Android 8 / API 26、iOS 15 为验证基线。Flutter 插件和 iris_method_channel 均有 SPM manifest，原生 AgoraRtcEngine_iOS 固定 4.6.4。

iOS 权限使用 pub 官方 `permission_handler`，由其自动引入 `permission_handler_apple`，无本地源码副本或依赖覆盖。SPM 从宿主 Info.plist 推导权限开关。双端业务代码统一调用 `Permission.microphone.request()`，Runner 不注册自定义权限通道。项目根目录的 Flutter 命令可自动发现配置；直接从 Xcode 构建的官方路径配置与缓存说明见 [iOS 权限配置](IOS_PERMISSIONS.md)。

### 3.1 Riverpod 与数据库选型

Riverpod 用于组合异步依赖、按角色隔离查询、统一 loading / error / data 与替换测试依赖。首版直接使用 `flutter_riverpod`，代码生成按需要增加 `riverpod_annotation` / `riverpod_generator`，不要求引入实验性的离线持久化或 Mutation API。

| 对象 | Riverpod 组织方式 | 生命周期与约束 |
| --- | --- | --- |
| DB、Repository、HTTP Service | Provider | 应用级创建；对象通过构造器注入依赖，退出时集中释放 |
| CallCoordinator | 应用级、不自动释放的 Provider | 初始化只创建协调器，不创建收费 live；不依赖 locale、当前路由或页面监听人数 |
| 数字人列表、历史、当前通话状态 | StreamProvider | 观察 Repository / Coordinator；页面暂停订阅不停止底层通话与必要数据归档 |
| 编辑表单与提交状态 | Notifier / AsyncNotifier | 角色 ID 对应的 family；返回离开前处理未保存内容；locale 变化不重建草稿 |
| 额度、音色、角色读取 | FutureProvider / AsyncNotifier + family | 只读加载可有界重试；参数包含角色和账号范围 |
| 语言偏好 | Notifier + SettingsRepository | 应用级不可变状态，持久化偏好；仅更新 App locale，不重建 router 或通话依赖 |

Provider 是 Riverpod 内的依赖提供器名称，不代表同时引入 `provider` 包。根节点使用 ProviderScope；视图通过 ref.watch 读取状态，通过明确命令执行写操作，业务层不依赖 WidgetRef。

Riverpod 3 的初始化失败自动重试不能用来重试通话创建。收费创建和删除等写操作仅从显式命令执行，按接口规则处理结果未知；不能放进因 watch 变化而重新运行的 build。keepAlive 不阻止依赖变化导致重新计算，因此 CallCoordinator 不 watch 会变化的令牌或语言；开始命令固定角色快照。

保留 Drift + SQLite：本产品有角色 → 通话 → 消息关联、凭证范围、唯一 ID、待核对状态、分页与用量统计，适合关系表和索引；Drift 提供类型安全查询、响应式监听及可测试迁移。Isar Community 的对象、索引、Watcher 与事务也能实现这些功能，但本项目更重视关系约束、SQL 查询与历史数据升级，不基于未经测量的性能差异作选择。

### 3.2 中英文资源与语言切换

Flutter 工程建立后添加 SDK 依赖 `flutter_localizations` 与兼容 Flutter 约束的 `intl`，在 `pubspec.yaml` 设置 `flutter.generate: true`。维护 `lib/l10n/app_en.arb`、`lib/l10n/app_zh.arb`，其中 zh 内容为简体中文。建议 `l10n.yaml`：

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-dir: lib/l10n/generated
output-localization-file: app_localizations.dart
nullable-getter: false
```

使用 `flutter gen-l10n` 生成资源，从本工程 `lib/l10n/generated/app_localizations.dart` 导入；不使用旧 synthetic-package 或 flutter_gen 导入方式。根 App.router 配置 AppLocalizations.localizationsDelegates、supportedLocales 与已解析 locale，保持 routerConfig 对象稳定。

语言偏好值保存为 `system`、`zh`、`en`，由 SettingsRepository 写入现有 settings 表，ProviderScope 启动前尽量完成读取，避免首屏语言闪变；不再复制一份状态到 shared_preferences。首次使用默认 `zh`（V2 修订：不再默认跟随系统）；用户可选 system / zh / en，按设备保存。system 模式按系统语言列表顺序匹配首个 zh / en，中文地区或脚本变体统一映射简体 zh，英文变体映射 en；全部不支持时回退 en。手动选择立即生效、重启保留；仅 system 模式响应系统语言变化。

2026-12-15 起的实现：偏好是领域枚举 `LanguagePreference`（`lib/domain/language.dart`），本机 settings 表的键名是 `language`；解析系统语言列表的规则是同文件里的纯函数 `resolveLanguage`。当前偏好由 Riverpod `Notifier` `LocaleController`（`lib/app/locale_controller.dart`）持有，`main.dart` 在第一帧之前读出偏好并注入 ProviderScope。语言页是独立路由 `/language`，未登录也能进。启动兜底页固定中文，因为那时存储还没打开。

所有界面文案、错误提示、空态、确认弹窗、无障碍标签和内置模板说明进入 ARB；日期、数量、占位符和英文复数由 intl / ICU 格式化，不拼接翻译片段。领域层和历史状态保存错误分类、状态码与参数，不持久化当时语言的提示文本。预置动作保存稳定 ID，显示名称本地化，已保存的用户动作描述保持原文。

用户名称、提示词、角色简介、对话保留原文。界面语言不修改 persona、音色或后端地址，也不自动触发通话创建。英文对话、转写与动作效果按 voice model / voice 组合单独验收，不能用英文界面代替能力验证。

Android / iOS 应用名称与系统权限用途说明需要原生双语资源，Flutter ARB 不会自动翻译权限弹窗；iOS 配置相应 InfoPlist.strings 与支持的本地化，Android 配置适用的 strings.xml。系统弹窗语言遵循平台语言机制，应用内选择不保证修改 OS 弹窗语言。字体按中英文回退，布局允许英文更长与系统字体放大；玻璃控件也需双语可读性与语义标签验收。

## 4. 建议工程结构

温言已在仓库根目录建立 Flutter 工程，直接使用现有 `lib/`、`android/`、`ios/`，不再新增 `mobile/`。cyber-xiaoya-live 只作交互与效果参考，不复制其代码或素材。

```text
./
  lib/
    app/
      bootstrap.dart
      dependency_graph.dart
      router.dart
      lifecycle_coordinator.dart
      locale_controller.dart
    l10n/
      app_en.arb
      app_zh.arb
      generated/
    core/
      result.dart
      app_error.dart
      clocks.dart
      diagnostics.dart
    domain/
      models/
      ports/
      use_cases/
        start_call.dart
    data/
      local/
        database/
        daos/
        session_store.dart
        asset_store.dart
      services/
        backend_api_service.dart
        backend_control_channel.dart
        rtc/agora_rtc_adapter.dart
      repositories/
    application/
      call_coordinator.dart
      call_reducer.dart
      action_scheduler.dart
      transcript_assembler.dart
      sync_service.dart
    ui/
      core/
      integrations/rtc_video_surface.dart
      features/
        auth/
        quota/
        characters/
        character_editor/
        call/
        actions/
        history/
        settings/
  assets/catalogs/
  test/
  integration_test/
  android/
  ios/
  contracts/
    openapi.yaml           # 后端接口契约的副本，是生成下面这个包的输入
  packages/
    wenyan_api/            # 按契约生成的接口客户端；独立子包，不手改
  tool/
    api_client.dart        # 按契约重新生成上面的包，或只做核对
```

UI feature 内再分 `views/` 与 `view_models/`；ViewModel 由 Riverpod Notifier / AsyncNotifier 实现，或由流 Provider 组合领域状态。底部导航仅“首页 / 我的”，feature 目录是代码组织，不等同于 Tab；首页聚合角色模块，我的聚合历史、账号和设置，通话采用全屏路由；V2 新增 auth（登录注册）与 quota（额度与用量）feature。Domain 不依赖生成客户端、Drift、声网插件或 Flutter Widget；RTC 视频视图在 UI integration 层封装，避免供应商类型传遍页面。

V2 的结构性变化：Vidu 的 HTTP 服务与信令服务已移至后端，客户端不再有 `vidu_api_service` 与 `vidu_signaling_service`。`packages/wenyan_api` 是由后端 OpenAPI 契约生成的接口客户端，做成独立子包而不是放进 `lib/`：它带着生成器的分析选项和被压制的检查，不进应用的覆盖率统计；契约的副本在 `contracts/openapi.yaml`；`backend_control_channel` 只负责与后端控制代理的连接、帧编解码和重连。本地数据层退化为缓存与草稿，权威数据在服务端。

## 5. 模块职责与对象生命周期

| 模块 | 职责 | 生命周期 |
| --- | --- | --- |
| CharacterRepository | 角色、草稿、原图和云资产引用的服务端同步与本地缓存 | 应用级 |
| SessionRepository | 登录会话、令牌存取（安全存储）、账号资料 | 应用级 |
| QuotaRepository | 余额与用量明细查询、缓存 | 应用级 |
| VoiceRepository | 后端下发目录缓存、兼容性校验、试听素材 | 应用级；缓存按账号隔离 |
| HistoryRepository | 通话记录、字幕与用量的服务端同步与缓存 | 应用级 |
| SettingsRepository / LocaleController | 语言与普通偏好持久化；计算有效 locale | 应用级，不参与收费会话创建依赖 |
| CallCoordinator | 串行处理命令与事件，拥有当前 CallAttempt | 应用级唯一实例 |
| AccountSession | 这台设备上唯一的登录：签入签出、需要令牌的调用、令牌换新 | 应用级唯一实例；唯一接触令牌的地方 |
| HostedClient | 生成客户端之上的薄适配层：按令牌取连接，把生成的类型转成领域对象，把应答归为应用的失败。路径、请求体和应答的形状都来自契约，这里不手写 | 数据服务；不带登录的连接一条，每个访问令牌一条，令牌变化时关闭旧的。令牌由调用方传入，自己不保存 |
| ControlChannelService | 控制通道连接、序列号、帧编解码、事件流、重连 | 每个通话 / 连接实例 |
| AgoraRtcSession | SDK 引擎、频道、设备、媒体与回调 | 每个通话尝试；结束后完整释放 |
| SyncService | 登录后拉取服务端数据、缓存失效与重同步 | 应用级，有界执行 |
| ViewModel | 将领域状态转换为页面状态，执行界面命令 | 页面级 |

Service 层不承担角色选择和通话重试决策。HTTP Service 接近无状态；WS 和 RTC 因协议需要持有连接状态，但业务生命周期只由协调器决定。

CallViewModel 销毁只解除页面订阅，不调用引擎销毁。音频结束、用户挂断和应用退出统一进入协调器的结束流程，防止页面重建导致重复入会。

仅为跨模块复杂流程建立 Use Case；普通角色 CRUD 直接走 Repository。通话协调器不依赖 UI，Repository 接口和事件模型允许用 fake 实现验证状态变化。

## 6. 模块接口与领域状态

下列是设计契约，名称为 App 自有抽象，不是供应商 SDK 方法；实现时用不可变模型与 Result 类型补齐定义。

```dart
abstract interface class CallGateway {
  Stream<CallSnapshot> watchCall();
  Future<Result<void>> start(StartCallCommand command);
  Future<Result<void>> end(EndCallReason reason);
  Future<Result<void>> sendText(String text);
  Future<Result<void>> sendAction(String description);
  Future<Result<void>> interrupt();
  Future<Result<void>> setMicrophoneMuted(bool muted);
  Future<Result<void>> selectAudioRoute(AudioRouteId route);
  Future<Result<void>> requestVoiceChange(VoiceId voice);
}

abstract interface class RtcSessionPort {
  Stream<RtcEvent> get events;
  Future<Result<void>> join(RtcJoinInfo info);
  Future<Result<void>> setMicrophoneMuted(bool muted);
  Future<Result<void>> selectAudioRoute(AudioRouteId route);
  Future<Result<void>> leaveAndDispose();
}

abstract interface class SignalingSessionPort {
  Stream<SignalEvent> get events;
  Future<Result<void>> connect(); // 连接后端控制通道
  Future<Result<void>> send(SignalCommand command);
  Future<Result<void>> close();
}
```

`join()` 返回成功仅表示 SDK 已接受入会请求；实际入会成功由 `RtcEvent.joined` 确认，后续失败同样通过事件上报。协调器监听事件并设置入会超时，不将 Future 成功视为已接通。`send()` 成功表示本地写出，不代表动作、打断或文字被平台执行业务确认。初始化握手不在客户端端口中：初始化由后端完成，客户端通过后端事件获知通话开始。

| 领域对象 | 关键内容 |
| --- | --- |
| CallAttempt | attemptId、callId、幂等键、不可变角色快照、cancelRequested、生成代号 generation |
| CallSnapshot | phase、controlReady、rtcJoined、audioPublished、remoteAudioReady、videoFirstFrame、micMuted、route |
| CallRecord | callId、创建/就绪/本地释放/服务端结束时间、结束原因、结算状态、计费秒数 |
| CharacterSnapshot | 服务端稳定 characterId、persona、avatarId、voice provider/voice、revision |
| SessionSnapshot | 服务端用户 ID、设备会话 ID；令牌仅在运行期由安全存储读写，不进领域对象字段 |
| RtcJoinInfo | provider、appId、roomId、userId、token、expiresAt，由后端创建通话返回的内存对象 |

不要把 UI phase 变成账单真相。`localReleased` 与结算状态（pending/settled）分开保存；`settled` 只能由后端结算结果触发，本地挂断、页面退出或媒体释放都不改变它。

## 7. 本地数据模型

```mermaid
erDiagram
    SESSIONS ||--o{ CHARACTERS : caches_for
    CHARACTERS ||--o{ ACTIONS : has
    CHARACTERS ||--o{ CALLS : starts
    CALLS ||--o{ MESSAGES : contains
    CHARACTERS ||--o{ DRAFTS : edits
```

本地表是服务端数据的缓存投影，字段以服务端契约为准；服务端权威实体（users、characters、calls、quota、transcripts 等）由托管服务设计文档定义，客户端不重复定义。

| 表 | 关键字段 | 约束 / 索引 |
| --- | --- | --- |
| sessions | user_id、server_session_id、device_name、token_ref、status | 本地只存安全存储引用，不存令牌明文 |
| characters | id（服务端角色 ID）、name、persona、greeting、action_prompt、image_path、avatar_id、asset_status、asset_created_at、voice_provider、voice、revision、last_synced_at | 服务端 ID 唯一；按最近使用索引 |
| actions | id、character_id 可空、name、description、sort_order、source | 本地收藏；character_id + sort_order 索引 |
| calls | id（服务端通话 ID）、attempt_id、character_id、idempotency_key、phase、settlement_status、end_reason、billed_seconds、关键时间 | 非空 call_id 唯一；settlement_status 索引 |
| messages | id、call_id、speaker、remote_message_id、connection_epoch、last_seq、text、finality、delivery_state、created_at | call_id + created_at 索引；按远端 ID 去重 |
| drafts | character 编辑工作副本、上传中资产状态 | 仅本地；不参与服务端同步 |
| settings | key、value_json、schema_version | 仅普通偏好；不存令牌 |

角色缓存以服务端角色 ID 为主键，不做本地 ID 映射；登出或切换账号时按账号清空缓存。`calls.call_id` 为空可表示创建意图已写入、响应尚未拿到；它不是“服务端一定没创建”，后端以幂等键与看门狗兜底。客户端仍以应用级互斥防止本机并发创建，不以页面按钮是否置灰作为唯一保护。

所有服务端 ID 使用字符串，时间戳显式处理秒/毫秒，数据库统一保存 UTC。通话时长统计使用单调时钟，界面展示按设备时区转换；计费秒数直接使用服务端下发的整数秒，不做本地折算。

### 7.1 数据库与文件事务

SQLite 事务不跨网络持有。云端成功与本地落库之间采用操作记录衔接：先写意图，收到资源 ID 后马上写入，之后更新角色引用；中途失败保留可核对状态。

图片先写临时文件、校验并原子移动到私有目录，再提交数据库引用；启动清理超过保留时间且无引用的临时文件。迁移使用 Drift schema version，测试旧版本到新版本升级，不通过删库修复升级错误。

### 7.2 数据目录

```text
app_support/
  database/companion.sqlite
  users/<user_id>/characters/<character_id>/original.jpg
  catalogs/voice_catalog.json
  diagnostics/<date>.jsonl
cache/
  previews/
  voice_samples/
  upload_temp/
```

数据库保存相对路径；安装或恢复位置变化后由 AssetStore 解析实际绝对路径。原图属于长期业务文件，不能放进可被系统随时清理的 cache。

## 8. 账号、令牌与身份

| 令牌 | 形式与有效期 | 存储与轮换 |
| --- | --- | --- |
| 访问令牌 | 后端签发的 JWT，15 分钟 | 存系统安全存储；过期自动用刷新令牌换取，失效方式由后端控制 |
| 刷新令牌 | 256 位随机串，30 天 | 存系统安全存储；使用即轮换，旧令牌被再次使用时整组会话作废 |
| 通话凭证 | 一次性随机串，60 秒有效 | 仅内存持有；用过即废，断线重连时用 `POST /v1/calls/{id}/ticket` 换新 |

| 标识 | 含义 | 变化规则 |
| --- | --- | --- |
| 用户 ID | 服务端账号标识，数据归属与分区的根 | 登录后从 `GET /v1/me` 获取；同一账号在所有设备一致，客户端不生成本地替代 ID |
| character_id | 服务端完整角色标识（含后续记忆分区 ID） | 换图、换音色、重建形象均不变；复制角色由服务端生成新 ID |
| call_id / attempt_id | 服务端通话记录及本地一次创建尝试 | call_id 由后端创建通话时返回；attempt_id 每次用户明确开始本地生成 |
| idempotency_key | 创建通话的幂等键 | 客户端按创建意图生成；同一键重复提交返回同一通话 |

会话与令牌由 `AccountSession`（应用层）经领域端口 `LoginStore` 封装，`SecureLoginStore` 用安全存储实现它：令牌不进入 SQLite、日志、截图导出或诊断文件；刷新被拒、封禁或注销后清除本地令牌与缓存并回到登录页。同一账号可在多台设备登录，每台设备是独立会话，退出单个会话不影响其他设备。

客户端界面（2026-12-15 起）：

- 路由守卫是纯函数 `guardPath(path, signedIn)`（`lib/app/route_guard.dart`），接在 GoRouter 的 `redirect` 上，登录一变化就重新判定当前位置。未登录只能停在 `/login` 和 `/language`。
- 给页面看的登录状态 `accountStateProvider`（`lib/presentation/account_providers.dart`）是同步的 `Notifier`：直接返回会话当前的状态并订阅它的变化。Riverpod 3 会暂停无人监听的流的订阅，所以这里不用流。
- 剩余额度由 `quotaProvider`（`lib/presentation/quota.dart`）读取：只随账号变化重新读取，通话结束后、账号管理页打开时也重新读取；没有登录时直接报 `unauthorized`，不发请求。页面通过 `shownSeconds` 取可显示的数字，只有服务端已经回答的那一份才算数。
- 应用不持有 Vidu Key：`AppRuntime.open()` 不加载旧版本存下的 Key，核对未确认通话时也只用内存里的凭证（本版本为空）。`CredentialRepository` 里读写 Key 的方法还在数据层，应用代码不再调用，M3、M4 换成服务端路径时删除。

HTTP 请求鉴权 Header 为 `Authorization: Bearer <访问令牌>`；控制通道连接时另携带一次性通话凭证，两者都不放进网址。访问令牌在到期前先换新；401 时换新一次并重放一次，仍失败则进入重新登录流程。**同一时刻只允许一个刷新请求**：需要令牌的调用若同时赶到，等待同一次换新，因为同一个刷新令牌提交两次会让后端结束整次登录。验证码接口不返回限流信号：后端对被限流的请求返回与正常相同的结果，以免暴露受邀名单；客户端自己按真实时钟执行 60 秒倒计时，不自动重试。禁止通用日志器输出请求 Header、通话凭证、RTC Token、整张 base64 图片和完整用户对话。

## 9. 角色、人设与形象资产

官方推荐形象由后端统一预建，通过 `GET /v1/official-characters` 下发（V2 修订：客户端不再匿名读取 Vidu 官网接口）。选用后由服务端生成新的角色 ID；形象资产在服务端创建，客户端只保存资产引用与状态。

完整角色通过后端保存。按照 PRD，persona 以用户填写的完整多行提示词为主，不要求重复填写结构化性格、身份和背景。PersonaCompiler 仅组合有明确边界的角色名、用户提示词原文及用户主动设置的应用上下文；分别保存原文、编译结果与模板版本，可预览实际发送内容，不静默扩写、截断或覆盖原文。保存前过服务端敏感词表（SAFE-01）。

| 步骤 | 实现 |
| --- | --- |
| 新建草稿 | 进入编辑页使用本地草稿；显式保存后创建服务端角色，角色 ID 由服务端生成；缺图/音色时也允许保存草稿 |
| 上传原图 | 使用相册选择器，读取后复制到私有目录；处理方向、大小与格式，确认上传授权（SAFE-05）后 `POST /v1/images` 上传到后端 |
| 创建形象 | `POST /v1/avatars`，由后端校验格式与大小、去除 EXIF 元数据并向 Vidu 提交 |
| 查询处理 | 有界查询 `GET /v1/avatars/{id}`，区分 created / processing / success / failed |
| 保存引用 | 资产 ID 保存在服务端角色记录中，本地缓存引用；原图和角色 ID 不依赖云端资产 ID |
| 开始通话 | 由后端使用角色当前的就绪资产创建通话；客户端只校验资产状态为就绪 |
| 失效重建 | 查询确定失效后由用户触发重建；服务端更新资产引用，保持角色 ID |

上传限制由后端执行：大小不超过 20 MB，格式限 PNG、JPEG、WebP，按文件头校验，单人图片。App 设置更保守的压缩目标以减少网络和内存开销，但产品限制要与平台限制区分。编码大图放到 isolate，不在每次 Widget build 重复编码。

图片资产官方保留期为 90 天，由后端在第 80 天前用原图自动重建并更新角色引用。`asset_created_at` 用于展示与提醒，实际可用性以查询结果为准；不能只按本地时间推定已经删除，也不在每天启动时批量重复创建云资产。

### 9.1 会话参数构造

创建 live 的会话参数（model、call_mode、avatar、persona、voice、动作与转写开关、无输入超时等）由后端根据服务端角色记录构造，客户端不再组装该请求。客户端的对应职责是：在输入端校验 persona 与开场提示的平台长度限制、保证角色保存的是兼容的音色组合、并在发起创建前确认形象资产已就绪。功能开关（文字对话、通话中换音色等）按 `GET /v1/config` 下发的开关执行，不发送被禁用功能的配置。

## 10. 后端 HTTP 接入与错误模型

客户端只访问温言后端（前缀 `/v1`，JSON；生产服务器部署在新加坡，地址随构建配置）。除登录相关接口外都携带 `Authorization: Bearer <访问令牌>`。接口模型由后端 OpenAPI 契约生成（ADR-19），DTO 只在 Service 边界使用，通过 Mapper 转领域对象。契约副本是 `contracts/openapi.yaml`，生成的包是 `packages/wenyan_api`，`dart tool/api_client.dart` 重新生成，加 `--check` 只核对。生成客户端给契约里的每个状态码一个带类型的应答，所以错误的归类不用手写：服务端具名的拒绝按名字报告，这个版本不认识的名字是 `unknown`；服务端答了但不是约定的形状是 `protocol`；契约里没有的状态码、不是 JSON 的应答和连接失败都是 `network`，因为它们不是约定好的那个服务发来的。只有具名的 `unauthorized` 会被当作服务端拒绝令牌。不把响应原文直接输出到 UI。

| 接口组 | 用途 | 重试策略 |
| --- | --- | --- |
| `POST /auth/codes`、`/auth/tokens`、`/auth/refresh`、`DELETE /auth/sessions/{id}` | 登录与会话 | 验证码发送与校验不自动重试；刷新令牌失败进入重新登录 |
| `GET/PATCH/DELETE /me` | 账号资料与注销 | GET 可有界重试；注销需明确确认，不重试 |
| `GET /config` | 运行配置、功能开关、通话规则 | 启动与进入前台时拉取；失败用上次缓存并标记过期 |
| `GET /quota`、`/quota/entries` | 余额与用量 | GET 可有界重试 |
| `/characters`、`/images`、`/avatars`、`/official-characters`、`/voices` | 角色与形象 | GET 可重试；POST 先记录意图，响应丢失先查询核对 |
| `POST /calls` | 创建通话 | 带幂等键；不自动重试，超时属结果不确定，转查询核对 |
| `GET /calls`、`/calls/{id}`、`/calls/{id}/messages` | 历史、详情、对话 | GET 可有界重试 |
| `POST /calls/{id}/end`、`/calls/{id}/ticket` | 结束通话、重连换新凭证 | 不自动重试；失败依赖后端看门狗兜底 |

普通读取初始建议连接超时 10 秒、接收超时 20 秒；通话创建接收超时与 PRD 45 秒准备预算协调，形象等长任务单独设置，不共享一套短超时。预算数值属于产品初值，接入后校准。

`POST /calls` 的幂等键由客户端生成：同一键重复提交返回同一通话，因此超时后的核对查询是安全的，换新键重发不安全。

错误模型至少包含 category、可读 messageKey、httpStatus、`code`、`trace_id`、retryDisposition 与 resourceOutcome。后端统一返回 `code`、`message`、`trace_id`，Vidu 的原始错误码不透传给用户；401、403、429、额度不足、平台繁忙、后端不可用分别映射，不用一个“网络异常”覆盖全部情况。

## 11. 后端控制通道协议

控制通道地址为 `GET /v1/calls/{id}/ws`（WSS）。鉴权用请求头携带访问令牌和一次性通话凭证，凭证不放进网址。帧格式沿用 Vidu 的帧格式；后端只放行白名单里的上行类型，并对每帧做 JSON 校验和大小限制（8 KB），拒绝二进制帧。建立连接后先安装唯一接收循环和事件订阅，再发送业务帧。

上行（App → 后端）只允许以下类型，其余类型被后端丢弃并回一个后端错误帧：

```json
{
  "type": 101,
  "live_id": "CURRENT_LIVE_ID",
  "conn_id": "CURRENT_CONNECTION_ID",
  "seq_id": 14,
  "payload": {
    "text_action": {
      "msg_id": "LOCAL_REQUEST_ID",
      "content": "看向镜头，微笑挥手"
    }
  }
}
```

| type | 方向 | 处理 |
| --- | --- | --- |
| 1 / 2 | 上行 / 下行 | 初始化帧不再由客户端发送：初始化由后端完成，初始化回执由后端消化、不转发 |
| 5 / 6 | 上行 / 下行 | requestHangup / forceHangup，保存原因 |
| 7 | 上行 | interruptOutput，不要求独立成功回执 |
| 9 / 10 | 下行 | 用户/角色转写 |
| 97 / 98 | 上行 / 下行 | updateSession / sessionUpdateResult（按服务端开关启用） |
| 102 | 上行 | 只聊天；其余上行类型（含通用文字 99）不在白名单内 |
| 101 | 上行 | 动作文本，无独立成功回执 |
| 103 | 下行 | 错误回执（含敏感词命中的错误帧），按 source、msg_id、可用 seq_id 关联 |

后端自己产生的事件帧带 `from: backend` 字段，与 Vidu 转发帧区分，事件包括：通话开始、即将结束、已结束、被拒绝。客户端必须先判断该字段再分发处理（CALL-17）。命中敏感词的文字和动作由后端拦截并回错误帧，客户端如实提示（SAFE-02）。

连接实例管理上行递增序列号；本地另有 connectionEpoch 区分重连前后的序列。下行序列不与本地上行强行合并。解析异常或未知 type 记录脱敏诊断，不使唯一接收循环崩溃。

### 11.1 心跳与重连

对 Vidu 的 15 秒活性心跳由后端维持，客户端不再负责上游心跳。客户端只维护到后端控制通道的连接：断开后 15 秒内先调 `POST /v1/calls/{id}/ticket` 换取新的通话凭证，再重连控制通道；后端会重新接上同一条上游连接并补发断线期间的帧（有上限）。超过 15 秒未恢复，后端按“客户端失联”强制挂断并结算（END-05）。

发生错误先禁用新业务命令，再由协调器决定有界恢复或等待后端结束事件，不自动创建新通话。重连成功后按后端补发的帧和事件校准本地状态。

### 11.2 音色更新确认

session_update 文档示例的回执未保证有唯一请求关联字段，同一连接最多一个在途配置更新。若回执超时，状态为 `unknown`，暂停后续更新；不能直接发第二条后将迟到回执误认为第二条成功。

区分 preferredVoice（下场通话偏好）、requestedVoice（本次请求）、acceptedVoice（平台确认接受）和 audibleVoiceStatus（是否确认已听到新音色）。ack success 只表示配置被接受，当前播报结束后才生效，不能立即宣称已播放新声音。失败或未知状态不修改已确认的会话配置；新通话从明确的本地偏好重新构造。通话中换音色按服务端功能开关启用。

## 12. 声网 RTC 适配与媒体渲染

### 12.1 字段映射

| 后端返回字段 | App 领域字段 | Agora SDK 用途 |
| --- | --- | --- |
| rtc.provider | provider | 必须为已集成的 agora，否则终止准备并走结束流程 |
| rtc.app_id | appId | RtcEngineContext.appId |
| rtc.channel_id | roomId | joinChannelWithUserAccount.channelId |
| rtc.user_id | userAccount | 原样传入 joinChannelWithUserAccount.userAccount，不转换成数字 UID |
| rtc.token | token | joinChannelWithUserAccount.token |
| rtc.token_expire_at | expiresAt | 后端以到期前 60 秒为硬截止；客户端展示剩余时间，不以本地计时强制挂断 |

Vidu 签发的用户标识是字符串，即便只包含数字也不转换。远端渲染回调中的数值 UID 由 Agora SDK 提供，不能从自己的 userAccount 推算。

### 12.2 SDK 接入顺序

1. 创建 RtcEngine，使用后端创建通话返回的 App ID 初始化并注册 RtcEngineEventHandler。
2. enableVideo 后显式 enableLocalVideo(false)，入会前关闭本地采集；不调用 startPreview。
3. 使用 ChannelMediaOptions(publishMicrophoneTrack: true, publishCameraTrack: false, autoSubscribeAudio: true, autoSubscribeVideo: true)。
4. 使用 joinChannelWithUserAccount(token、channelId、userAccount) 入会。
5. 分别等待入会、上行音频发布、对应远端音频订阅、远端渲染首帧的真实回调，再进入已连接状态。
6. 结束时静音、停止采集、leaveChannel，等待离会回调，注销处理器并 await release(sync: true)；原生释放完成前不创建新引擎。

### 12.3 远端用户与画面

RTC 用户上线、流发布、订阅状态和首帧由适配器转换为领域事件。不能根据自己的 rtc.user_id 推算数字人远端 ID，也不能随意把所有回调绑定到同一视图。接入时核实平台远端用户/流身份，建立与当前 room 关联的选择规则；出现不符合预期的多个远端流时保留诊断，不随机显示。

UI 的 RtcVideoSurface 消费内部 RemoteVideoHandle，封装候选 SDK 的 AgoraVideoView / VideoViewController.remote 等供应商视图。页面可以挂载或卸载渲染视图，但不能直接 leaveChannel。底层视频保持 SDK 原生渲染，不转成 Dart Uint8List 再逐帧刷新 Widget。

静音优先使用 SDK 的音频发布/采集控制实现，对外契约是“不上传用户声音”。具体是否停止采集由版本支持和恢复稳定性决定，使用实际回调更新状态。仅改变按钮图标或关闭远端播放不算麦克风静音。

### 12.4 音频设备

由 RTC 适配器管理扬声器/听筒与可用路由，监听路由变化。蓝牙选择结合 SDK 与系统提供的能力，不承诺能枚举或强制切换所有设备。

iOS 音频会话与 Android 音频焦点以 RTC SDK 管理为主；避免其他音频插件在通话中抢占。开始通话前停止预览音频；结束后恢复播放器状态与系统音频。系统来电、音频中断和路由失败统一进入协调器，不在页面分别执行一套清理。

## 13. 通话建立时序与状态机

### 13.1 正常建立

```mermaid
sequenceDiagram
    participant U as 用户
    participant C as CallCoordinator
    participant D as 本地缓存
    participant B as 后端
    participant R as 声网 RTC
    U->>C: 开始通话
    C->>C: 检查登录、权限和角色就绪，固定角色快照
    C->>D: 保存创建意图、幂等键与 attemptId
    C->>B: POST /v1/calls（幂等键，只发一次）
    B-->>C: 通话 ID、RTC 入会信息、通话凭证、截止时间
    C->>D: 立即保存通话 ID 与凭证到期时间
    C->>B: 连接控制通道（WSS + 通话凭证）
    B-->>C: 后端事件“通话开始”（初始化已由后端完成，计费已开始）
    C->>R: 使用后端返回的凭证入房，仅发布麦克风
    R-->>C: 入会、音频发布与远端媒体事件
    C->>C: 汇总状态，进入通话中
    C-->>U: 视频、声音与字幕
```

基线采用“先收到通话开始事件，再 RTC 入会”的顺序，避免把未经验证的并行入会当成前提。可以验证安全并行入会以缩短等待，但事件聚合仍分别判断就绪。后端完成初始化到手机首帧之间已经计费，这段准备时间由用户等待体验承担，客户端如实展示“正在准备”。

进入通话中需要控制通道就绪、收到通话开始事件、RTC 入会成功、用户音频发布成功、目标远端音频订阅可用及视频首帧就绪。远端音频就绪以流和订阅状态判断，不要求数字人持续说话或收到非静音音频帧，避免静默时误判未接通。

### 13.2 状态转换

```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> creating: 用户开始且前置校验通过
    creating --> connecting: 后端返回通话 ID 与凭证
    creating --> failed: 后端明确拒绝（额度不足、繁忙、不可用）
    connecting --> joining: 收到后端“通话开始”事件
    joining --> connected: RTC 与远端媒体满足条件
    connected --> recovering: 连接中断，15 秒窗口内
    recovering --> connected: 新凭证重连成功
    connecting --> ending: 取消或后端强制结束
    joining --> ending: 入会失败或取消
    connected --> ending: 用户挂断或后端看门狗强制挂断
    recovering --> ending: 重连失败或超过 15 秒
    ending --> ended: 后端返回结束原因与最终计费
    ended --> idle: 关闭记录
    failed --> idle: 关闭错误
```

强制挂断只来自后端看门狗；客户端的恢复窗口、超时和取消都不会直接终止服务端通话。后端事件到达前，UI 显示“结束中/结算中”并停止接收新指令；结算状态与最终计费只能由后端给出，客户端不再自行核对平台状态。若已释放本地媒体但后端尚未返回结算结果，新建前明确提示上一场结算未完成；不自动重复创建。

### 13.3 事件并发与不变量

协调器用串行事件处理或 reducer 管理状态，所有回调携带 attemptId / generation。不变量如下：

- 每台设备同一时间最多一个创建请求和一个活动 RTC 房间。
- start 重复调用返回同一在途任务；end 重复调用共享同一结束任务。
- 用户取消立即写 cancelRequested 并停止新输入，但已发出的创建请求仍由后台结果处理器接管。
- 旧 generation 的事件不修改新通话 UI；若事件带回旧通话 ID，仍必须持久化并按后端状态结束/核对，不能直接丢弃。
- 音色、动作和字幕都绑定当前 callId，不通过可变全局 ID 路由。
- 资源释放、计时器停止和事件退订集中到一个幂等结束路径，单个步骤失败不阻断其他步骤。

## 14. 取消、结束、失联与账单核对

### 14.1 用户结束

1. 在本地缓存写 endRequestedAt 和原因，阻止新业务命令并清空未发送动作。
2. 控制通道可用时发送挂断帧（type 5），或调用 `POST /v1/calls/{id}/end`；挂断帧没有独立成功回执，不等待一个不存在的 ack。
3. 按顺序关闭控制通道、停止麦克风、解绑远端视图、退出并销毁 RTC；每步有界执行并保留错误。
4. 结束原因与最终计费秒数由后端在结算完成后通过事件或查询返回；客户端据此更新记录并展示。
5. 后端结果到达前显示“结束中/结算中”；本地释放媒体不等于已结算，不用本地时间推定计费。

“立即停止本地采音”和网络关闭顺序可能需要协调：用户结束时先确保采音停止，控制连接仍尽力完成挂断。实现不能因为网络超时而无限保持麦克风采集。

### 14.2 创建过程取消

取消意味着“不进入通话”，不是撤销服务端创建。不丢弃已发出的 `POST /v1/calls` 响应处理：保留请求结果处理器，若随后拿到通话 ID 则落库并走结束路径。后端对创建后 30 秒未接入控制通道的通话会强制挂断且未计费、全额退回，因此不会留下孤立计费会话。

如果网络超时导致未拿到响应，记录 `creationOutcome=unknown`，不换新幂等键重发 POST；用同一键重复提交是安全的（返回同一通话），可通过查询接口核对。客户端不按时间猜测或结束账号下其他通话。

### 14.3 结算与重连

结算以 Vidu 的 billed_seconds 为准，由后端执行（ADR-16）；客户端只依据后端结果把记录标记为已结算并展示计费秒数，不自行查询 Vidu、不折算积分。

控制通道断开后 15 秒内申请新通话凭证重连（§11.1）；超过后由后端按客户端失联强制挂断并结算。App 被强杀或退出后，下次启动向后端查询该账号的未结束通话状态与结算结果，展示最终计费；不再有“本地核对 Vidu 状态”的流程。

## 15. App 生命周期与平台集成

| 场景 | 技术处理 |
| --- | --- |
| 首次麦克风授权 | 在请求创建通话前申请；被拒绝则不发送创建请求 |
| Flutter inactive | 先暂停危险的新操作，结合系统音频中断判断；短暂失焦不立即判为后台 |
| 权限弹窗、相册、音频路由系统界面 | 识别为受控流程；避免一弹窗就触发完整挂断 |
| paused / 确认进入后台 / 锁屏 | 首版尽力走统一结束流程；观察生命周期序列，快速停止采音 |
| Android 系统返回 | 通话页面路由返回与结束命令分离；明确按 PRD 的退出操作执行 |
| iOS 来电或音频会话中断 | 停止用户音频上传，按策略结束当前通话，不自动重建收费通话 |
| resume | 检查协调器并向后端查询未结束通话；不假定之前已结束，也不自动开始新通话 |
| 系统强杀 / 进程崩溃 | 无最后清理保证；后端 15 秒后按失联强制挂断，启动后向后端查询结算结果 |

AppLifecycleCoordinator 只向 CallCoordinator 发送事件，不直接操作 HTTP、WS 和 RTC 组件。真实生命周期可能跳过回调，持久化意图必须早于网络创建，不能只在 dispose 时才保存记录。

Android 需要网络、麦克风及版本适用的音频/蓝牙权限；按插件清单和实际发布 targetSdk 审核合并结果。iOS 提供麦克风用途说明，相册使用系统选择器；默认不启用后台音频模式。SDK 是否静态声明相机权限与 App 是否实际申请/采集分开审查，显示数字人远端视频不主动申请用户摄像头。

## 16. 文字、动作调度与字幕归档

### 16.1 命令通道

聊天入口默认发送 type 102，动作入口发送 type 101。CapabilityMatrix 根据 voice provider 定义允许的操作：qwen 支持 text_msg / text_dialog / text_action，不支持 text_tts；Vidu 国内 doubao 支持 text_action 和 text_tts，不支持 text_msg / text_dialog。错误提示体现当前接入限制，不泛化成豆包所有产品能力。

ActionScheduler 只在控制通道就绪时工作，建议 2 秒发送间隔、最多 3 条待发作为产品初始值。挂断与打断使用高优先级控制路径，不能排在动作冷却计时器后。结束、换角色或 generation 变化清空队列，恢复后不重播之前的动作和聊天。命中敏感词的命令由后端回错误帧，ActionScheduler 不重发被拒内容。

每条命令生成本地 request ID，写出成功标记 sent；连接在写出边界断开时标记 outcomeUnknown。平台未保证幂等，不自动重发未知命令。点击“重新发送”属于用户的新命令，用新的 ID。

### 16.2 转写合并

TranscriptAssembler 以 callId、speaker、平台 messageId（若存在）建立键。已验证为累计文本的帧做替换，增量文本做追加；final 标识存在时按其落为最终消息。不能在未核实 payload 语义时用文本相同作为唯一去重规则。

没有稳定 ID 或最终标识时，协议适配器提供观测状态并保留连接序列辅助，精确归并列为 M0 任务。原始完整帧不默认写日志；需要调试样本时使用去内容的结构信息或专门准备的测试语句。

转写局部状态可每 100～200ms 合并刷新 UI，最终消息立即持久化，临时片段有界批量写入。音频频繁统计更新独立于视频 Widget，避免每个回调触发整个通话页重建。没有对齐时间戳时，字幕不宣称逐字精准同步。

## 17. 知识库与长期记忆（V2 起不在范围）

V2 起知识库与长期记忆管理不在范围（ADR-07，托管服务设计文档 §1.3）；本节原有的 Vidu 知识库接口接入、记忆检索与清空流程随之不再适用，客户端不实现相应页面与请求。

为后续版本保留的基础约定：记忆分区使用服务端用户 ID 与角色 ID（见 §8），由后端生成与传递，客户端不自行拼接分区标识；服务端配置下发的功能开关含记忆开关，默认关闭。固定生日、昵称等用户主动设置的资料随角色 persona 保存，与自动记忆是不同的数据源。

## 18. 历史、同步与备份

HistoryRepository 缓存服务端按 callId 下发的原文和用量，保留角色快照用于角色改名或删除后的历史展示。首版不保存麦克风录音与整场视频。

V1 的本地手动备份/恢复自 V2 起不再适用：角色、历史与对话内容以服务端为准、多设备同步（ADR-17、SYNC-01），跨设备迁移由登录同一账号完成，客户端不再导出或导入备份包。数据删除与保留语义遵循托管服务设计文档 §6.5。本地仍保留：编辑草稿、动作收藏与原图文件；登出或注销时按账号清除缓存。

## 19. 诊断、时间与费用

### 19.1 本地诊断事件

| 事件 | 字段 |
| --- | --- |
| 创建开始/返回 | callId、attemptId、持续时间、结果分类、是否获得通话 ID |
| WS 初始化 | connectionEpoch、重试次数、平台错误分类、controlReady 时间 |
| RTC 过程 | 入会、发布、订阅、首帧、路由与错误码，SDK 版本 |
| 用户结束 | 原因、本地媒体释放时间、平台结束确认结果 |
| 结算 | 后端结算事件：billed_seconds、结束原因、到达时间、是否已结算 |

默认仅存脱敏结构日志，采用大小上限和滚动保留；不记录令牌、通话凭证、角色完整提示词、聊天原文、base64 媒体或文档私密 URL。用户导出诊断前可查看范围，客户端没有集中日志服务器。

首帧时间可由视频回调客观测量；“用户说完到首次可听回复”需要可用的语音结束信号或人工标注测试，不能拿 HTTP 耗时冒充。SDK 首音频帧回调未必等于人耳实际听到；测试报告标清测量口径。

### 19.2 计时与账单

| 时间 | 用途 |
| --- | --- |
| createRequestedAt / createReturnedAt | 创建延迟与不确定结果排查 |
| controlReadyObservedAt | 客户端观测的控制通道就绪时间，仅用于体验指标，不代表计费起点 |
| rtcJoinedAt / firstFrameAt | 媒体链路指标 |
| userEndRequestedAt / localReleasedAt | 用户意图与本地清理耗时 |
| backendEndedAt / settledAt | 后端结束事件与结算结果到达时间 |

客户端展示的通话时长由本地计时器负责，仅用于体验展示；计费起点、计费秒数、额度变化与结束原因全部来自后端（ADR-16）。计费准备阶段、静音阶段、恢复阶段可能仍收费，不能只统计 connected UI phase。服务器时间与本地时钟存在偏差，客户端不用本地时长覆盖服务端计费秒数，也不向用户展示积分价格。

## 20. 测试与验证设计

### 20.1 自动化测试分层与测试缝

客户端测试按托管服务设计文档 §13.3 的四条测试缝组织（ADR-20），全部离线执行：后端用按契约实现的假 API 替代，信令用假控制通道替代，不使用任何真实凭证、不创建真实通话。

| 编号 | 测试缝 | 覆盖 | 不覆盖 |
| --- | --- | --- | --- |
| C1 | 客户端控制器与应用层（假接口、假信令） | 登录、配置、通话流程、断线恢复 | 界面渲染 |
| C2 | 客户端页面与弹窗（widget 测试、布局矩阵、黄金图） | 布局、溢出、中英文、状态展示 | 真机表现 |
| C3 | 生成的 Dart 接口客户端对照 OpenAPI 契约 | 生成包与契约一致，请求与应答的序列化 | 服务端行为 |
| C4 | 本地缓存与迁移（临时 SQLite） | 缓存、迁移 | 服务端 |

| 层 | 必须验证的行为 |
| --- | --- |
| 纯 Dart 单元 | PersonaCompiler 组合与长度校验、幂等键稳定、错误映射、音色兼容性 |
| 通话 reducer / 协调器（C1） | 连点 start、迟到创建响应、取消、后端结束事件、旧回调、重复 end、入会失败清理、15 秒重连预算 |
| 控制通道契约（C1） | 假信令帧解析、未知字段、后端事件帧（from: backend）、错误帧、转写分片、session_update 串行与迟到 ack |
| Repository / SQLite（C4） | 事务、缓存失效、重复消息、按账号隔离、旧 schema 升级 |
| 接口客户端（C3） | 仓库里的生成包与契约重新生成的结果逐文件一致（harness 的 `generated-api`）；七个接口发出的方法、路径、请求体和鉴权头符合契约，应答读得回来；契约外的状态码、没有名字的拒绝、陌生的错误码、读不懂的应答各归其类；同一令牌复用连接，令牌变化时旧连接关闭；失败信息里没有令牌 |
| 生命周期 | inactive 与后台分流、权限弹窗、音频中断、暂停期间创建返回 |
| Widget（C2） | 关键按钮状态、动作/聊天分离、无成功回执的提示、结束原因与结算展示 |
| Riverpod | ProviderContainer override 替换数据/RTC；family 分区；页面退订、切语言或路由重建不创建或销毁活动通话 |
| 多语言 | ARB 键、ICU 占位符完整；zh/en 双语布局、大字号、默认中文、持久化、回退与系统变更；切换后草稿和通话稳定 |

最值得写自动化测试的是并发边界和数据迁移，不能只为每个 getter 或静态页面复制实现写测试。虚拟 RTC 和假 API 用于状态覆盖，不替代真实媒体验证。

### 20.2 真机验证与授权边界

真机 UI 验证覆盖：登录流程、默认中文与语言切换、角色编辑与形象状态展示、额度展示、通话页面交互（静音、音频路由、打断、挂断）、无本地摄像头媒体链路。异常样本包含断网、Wi-Fi/移动网络切换、耳机和蓝牙、系统来电、锁屏/后台、进程强杀、令牌过期、额度不足。

真实收费通话验证未获授权，不在常规验证范围内：涉及真实创建、看门狗强制挂断与结算的项目需运营者按托管服务设计文档 §13.5 单独授权执行；客户端自动化验证一律不发起真实创建。

PRD 的首帧、首回复和动作延迟为建议目标，验证报告分别给出 P50/P95、样本数、失败原因和测量方式。当前文档不把这些建议写成平台 SLA。

## 21. 双端构建与依赖集成

### 21.1 Android

- 使用 Agora 插件声明的 Maven Central 依赖；根工程显式设置 compileSdkVersion=36，避免插件默认 31 与 Flutter AndroidX 依赖不兼容。
- 冻结 Flutter、AGP、Gradle、Kotlin、JDK、compileSdk/targetSdk 的兼容组合；插件当前源码的旧配置不能直接作为新工程目标版本。
- 检查合并后的 Manifest 和实际权限；只采音的首版不主动申请摄像头。
- 交付开发 APK、测试签名构建；applicationId 为 `com.meetwithyu.withyu`（V2 新包名，安装为全新应用，不覆盖旧包名的 V1 版本），正式发布按分发目标构建 APK/AAB 并配置签名。

### 21.2 iOS

- 通过 FlutterGeneratedPluginSwiftPackage 接入 Agora 与其他原生插件；已移除 CocoaPods 及旧火山依赖。
- 在真实设备验证 arm64、构建链接、麦克风权限、音频会话和蓝牙；模拟器可运行 UI 测试，但不作为完整 RTC 验收环境。
- 锁定 Xcode、deployment target 与 SPM Package.resolved，不为首版默认启用后台音频模式。
- Bundle ID 为 `com.meetwithyu.withyu`（V2 新标识）；签名团队、描述文件与分发方式（TestFlight / App Store）在发布阶段配置。Vidu Key 与用户令牌不进入编译参数或打包资源。

### 21.3 CI 与构建产物

PR 检查按工程落地后启用：ARB 键/占位符与缺失翻译检查 → flutter gen-l10n → 数据模型/数据库代码生成 → 格式检查 → flutter analyze → 关键单元/Widget 测试 → Android 调试构建；macOS runner 增加 iOS 无签名编译。发布构建使用对应签名环境，不把“编译成功”等同“真机通话通过”。

当前固定 agora_rtc_engine 6.6.4，两端原生 SDK 4.6.4。iOS 的远端版本由 Package.resolved 记录，Flutter 依赖由 pubspec.lock 记录。

## 22. 实施顺序与交付物

实施顺序按托管服务的执行计划推进；客户端相关阶段如下，客户端改动在 `withyu-hosted` 分支进行，不直接改 `main`。

| 阶段 | 客户端交付 | 对应 PRD |
| --- | --- | --- |
| M1 文档 | 本文档与 PRD 的 V2 改写 | 全文 |
| M2 登录与配置 | 登录注册页、会话与令牌存储、生成的 API 客户端接入、配置下发、默认中文与语言切换、移除自带 Key、更换包名与品牌 | AUTH、L10N、D-10～16 |
| M3 角色与形象 | 角色增删改查（服务端同步）、图片上传、形象创建与状态同步、官方形象、音色目录下发 | CHAR、VOICE、SYNC |
| M4 通话链路 | 创建通话、控制通道、重连与凭证、结束原因展示、额度与用量页面、历史同步 | CALL、QUOTA、END、QUOTA 展示、DATA |
| M5～M6 | 管理后台与合规项主要为后端工作；客户端配合注销、成年确认、上传授权与 AI 标识 | SAFE、AUTH-10 |
| M7 以后 | 真实通话验证、支付接入、上线 | 另行安排，需运营者授权 |

每个阶段以对应测试缝（C1～C4）的测试通过为完成条件；不把“编译成功”或页面截图当成行为验收。

截至 2026-12-15，客户端在 `withyu-hosted` 分支上已完成 M2 的这些部分：登录页与路由守卫、会话与令牌存储、生成的接口客户端接入、默认中文与语言切换、去掉自带 Key 的界面与读取。M2 里还没有做的：把配置下发（最低版本、强制升级）接到界面，更换包名与 Bundle ID。我的页与账号管理页已经显示剩余额度，但“额度与用量”明细页属于 M4。

开发完成后应补充实际 API 契约夹具、真实数据库 schema、依赖锁文件和测试报告，替换本文的候选版本与建议预算；架构设计稿不能作为已实现清单。

## 23. 关键限制与替代路径

| 限制 | 影响与处理 |
| --- | --- |
| 声网通道可用性由运营者与后端保障 | 客户端对通道不可用明确提示；只有明确决定扩展时才接其他 RTC SDK |
| 创建请求响应可能丢失 | 幂等键保证同一键返回同一通话；超时转查询核对，不换键重发 |
| 原生强杀无法执行最终清理 | 后端 15 秒按失联强制挂断并结算；启动后向后端查询最终计费 |
| 会话更新 ack 关联不明确 | 单一在途更新，超时标记未知，不用后续回执覆盖错误请求 |
| 形象图片 90 天保留期 | 后端到期前用原图重建；客户端展示资产状态，不靠 avatar ID 维持角色身份 |
| 客户端限制可被绕过 | 所有额度、并发与时长限制由后端执行；客户端展示不构成安全边界 |
| 新模型或 SDK 升级改变契约 | 版本锁定、适配器边界、OpenAPI 契约对照测试和真机回归 |

真实通话尚未验证、未获授权。以下结论目前只基于文档，向用户收费前需按托管服务设计文档 §13.5 至少验证前五项：

1. 后端初始化、控制转发、挂断与结算在真实平台上的表现。
2. 实时通话是否占用“5 个并发”，第 6 路是被拒还是排队。
3. 挂断后 Vidu 是否立即停止计费。
4. App 被杀后 15 秒强制挂断时的实际计费。
5. 静默时上游连接是否靠 ping 维持。
6. RTC 凭证到期时通话中的表现（以到期时间为硬截止兜底）。

后端已按托管服务建设（Rust，独立仓库）。客户端保留 UI、领域模型与端口抽象，Service 层替换为后端 API 客户端与控制通道；不为客户端绕过后端直接访问平台能力留任何路径。

## 24. 依据与相关文档

- 托管服务设计文档 `wenyan-server/docs/DESIGN.md`（方案送审稿）：账号、额度、控制代理、看门狗、数据保留的权威定义；接口以 `wenyan-server/docs/openapi.yaml` 为准，本仓库保存它的副本 `contracts/openapi.yaml`。
- [PRD V2.0](./PRD.md)：功能优先级、默认行为与验收。
- [App 页面功能列表](./APP_PAGE_FUNCTIONS.md)：首页 / 我的两个 Tab 与二级页面入口。
- [Vidu 实时版快速开始](https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/quick-start)
- [Vidu 实时版参数](https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/parameters)
- [Vidu 图片资产](https://platform.vidu.cn/vidu-stream/doc/image-upload)
- [Vidu 音色目录](https://platform.vidu.cn/vidu-stream/doc/voice-list)
- [Agora Flutter 插件](https://pub.dev/packages/agora_rtc_engine) 与 [SPM manifest](https://github.com/AgoraIO-Extensions/Agora-Flutter-SDK/blob/main/ios/agora_rtc_engine/Package.swift)：已核对 6.6.4 发布包，原生固定 4.6.4。
- [Riverpod](https://riverpod.dev/docs/whats_new)、[Drift 数据迁移](https://drift.simonbinder.eu/migrations/)、[Flutter 国际化](https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization)：状态生命周期、数据库升级与 ARB 资源生成。

Vidu 官方文档保留作平台行为参考；V2 起对其调用全部由后端实现。本仓库按以上架构逐步实现，实际完成范围与验证结果见 README。参考项目只用于设计对照，不复制其源码或素材。真实收费通话验证由运营者授权后进行，客户端不自动发起。
