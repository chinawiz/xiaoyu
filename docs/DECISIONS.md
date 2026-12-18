# 温言实施决策

2026-11-09，用户确认：

- 产品名称为“小遇”，英文名暂用 Xiaoyu。
- 按 PRD 先跑通流程；有 Vidu API Key，运行时在 App 输入。
- cyber-xiaoya-live 仅作参考，不复用源码或素材。
- 官方形象指 Vidu 平台提供的官方形象，需要在 App 中选择；同时支持用户自建形象。

## 技术文档对照

收到的技术文档与旧项目 docs/TECHNICAL_ARCHITECTURE.md V1.2 内容一致。主技术栈与 PRD 一致。当前仓库副本已更正根目录工程、人设原文优先、M0 提前实现取消/结束核对与本地链接。

官方形象目录使用用户提供的 `https://service.vidu.cn/live/v1/keeper/avatar/roles`，通过 avatar_types=system 选择官方角色。2026-11-09 已验证匿名读取成功，当前返回 15 个角色，不使用用户浏览器 Cookie。此接口属于官网接口，独立封装以应对变更；官网角色 ID 不作为公开 API avatar ID，选中后下载图片并创建用户账号的 API 资产，尚待真实 Key 验证。

M0 必验：Agora 账号通道、无用户摄像头媒体链路、WS 协议 Ping/Pong 是否满足 15 秒活性要求、转写结构、准备期挂断、强杀回收与账单。收费会话只能由用户点击开始创建。

## 2026-11-09：改用 Agora 与 SPM

用户要求在火山不能直接使用 SPM 时采用声网。火山 Flutter 3.60.9 发布包只有 podspec，没有 Package.swift；Agora Flutter 6.6.4 发布包同时提供 SPM manifest，原生 SDK 固定 4.6.4，iris_method_channel 2.2.7 也支持 SPM。

已将会话创建改为 rtc.provider=agora，使用 joinChannelWithUserAccount 原样传递 Vidu 的字符串 user_id，麦克风上行开启、本地摄像头关闭。已移除火山 Flutter/原生依赖、专用 Maven 源、Jetifier 与 iOS Pods 集成，保留 pubspec.lock 和 SPM Package.resolved。

官方证据：
- Agora 发布包：pub.dev/packages/agora_rtc_engine/versions/6.6.4
- Flutter SPM manifest：github.com/AgoraIO-Extensions/Agora-Flutter-SDK/blob/main/ios/agora_rtc_engine/Package.swift
- 原生 SPM manifest：github.com/AgoraIO/AgoraRtcEngine_iOS/blob/main/Package.swift
- Vidu RTC 参数与凭证映射：platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/parameters

账号是否开通 Agora 以及真实音视频/计费仍以 App 内验证为准；503 时不自动重试创建或切到其他通道。

真机发现 permission_handler_apple 的 SPM manifest 将 PERMISSION_MICROPHONE 解析为 0，导致直接返回 denied 而不弹授权。首次媒体验证临时通过 AVFoundation MethodChannel 完成；随后删除该桥接，双端统一使用 permission_handler，曾通过项目内 Apple 插件副本规避配置发现问题。

## 2026-11-10：恢复 pub 官方权限依赖

重新核对 permission_handler 官方 SPM 文档：单一环境应用通过 Info.plist 声明权限即可，Xcode 直接启动的构建可显式配置 PERMISSION_HANDLER_INFO_PLIST，配置或环境变化后须刷新 SPM 缓存。无需复制 Apple 插件。已删除 third_party 副本与 dependency_overrides，恢复 pub 官方依赖；Dart 的 request 调用无需修改。不自动设置全局 launchctl 变量，不修改 pub 缓存，不引入 CocoaPods。操作说明见 [iOS 权限配置](IOS_PERMISSIONS.md)。

## 2026-11-10：本地 Harness 与界面边界

- 开发依赖 analyzer/args/crypto/yaml 分别提供 Dart AST、参数解析、摘要和配置解析；integration_test 使用 Flutter SDK 官方组件。无新增运行时依赖、RTC 切换、权限桥接或本地插件。官方来源：https://pub.dev/packages/analyzer 、https://dart.dev/tools 、https://docs.flutter.dev/testing/integration-tests 。复用现有包，未引入新的测试执行框架。
- LiveApi 移至 domain/call_ports；页面通过 Riverpod presentation 控制器操作仓储、凭证和通话。可注入 HTTP、Socket、RTC 只用于离线验证；生产默认实现不变。
- 有效行覆盖率排除 AST 确认的 `extends Table` 声明式 schema 行：Drift 生成器编译这些声明，运行时使用生成的列；仍统计同文件 AppDatabase 的迁移和运行逻辑。真实 SQLite 创建、约束、重开与持久化由行为测试验证，不调用 schema DSL getter 刷覆盖率。原生权限桥接依赖设备验证，不能以宿主单测冒充。
- 黄金图使用固定离线夹具，系统字体由宿主加载；不使用设计稿示例头像、历史、对话作为用户数据。首轮黄金图只防回退，视觉符合度仍待审查。

- 静态分析增加 unawaited_futures 与 avoid_void_async，导航异步返回显式处理；不增加 ignore。首次黄金基线为双平台 16 张，后续仅专用更新命令可更新。配置及依赖变更必须同时更新本决策文件；机器仅检查记录存在，真实性仍由评审核对。
- iOS 无线设备测试使用 Flutter 官方 `integration_test_driver` + `flutter drive --publish-port --no-uninstall-first`。当前 SDK 的 `flutter test` 不接受 publish-port，且默认可能卸载测试应用，故 Android 测试显式 no-uninstall；无需修改 SDK 或插件。官方参考：https://docs.flutter.dev/testing/integration-tests 、Flutter SDK packages/flutter_tools/lib/src/test/integration_test_device.dart。

- RTC 原生释放抛错后仍执行平台结束/账单核对，但当前协调器阻止再次创建通话，避免释放状态未知时建立另一个原生引擎；需重新启动进程恢复。已补行为断言。

## 2026-11-10：将 Skill 提示改为可检查的动态加载流程

原实现仅检查四个固定 Skill 文件存在，无法发现任务只读 xiaoyu-harness。改为从用户安装的 `.agents/skills/*/SKILL.md` 发现真实元数据，按任务种类、改动路径及显式主题/名称选择，skills --load 读取并输出原文，check 核对任务与文件摘要。全部现有专项技能可通过主题或名称选择；新安装技能自动进入目录，默认路由配置需显式维护。不新增包、不复制或替换用户的专项技能。相比仅在文档中列名，此方案可阻断缺失/过期的文件加载；相比自动执行 AI runner，保持现有本地 Harness 边界。CLI 文件读取不能证明模型遵循，skillApplication 不标记通过，自述不能充当 MCP 证据。新增必测 skills_test.dart 验证这些失败情形，不放宽原有检查。

## 2026-11-10：官方 Liquid Glass Widgets 统一 UI

用户明确指定所有可见控件使用 liquid_glass_widgets。固定官方 1.17.1 与 cupertino_icons（包内密码和导航图标字体所需），不引入其他玻璃库、不复制包源码。官方来源：https://pub.dev/packages/liquid_glass_widgets/versions/1.17.1 、发布包 README、ios/liquid_glass_widgets/Package.swift；Flutter >=3.41、Dart >=3.5、iOS15，与当前工具链及 SPM 相容。启动预热官方 shader，保留 MaterialApp.router 并仅提供透明 Material 基础设施。HTML 为外观基准，额外已有角色功能移至高级设置。实色内容也使用该库的 solid 表面；Premium 用于悬浮控件，测试固定 Standard，不能冒充设备 Premium 效果。相比继续自写 BackdropFilter，此次采用官方公开渲染层和组件；不新建原生桥接。iOS Agora 使用 SDK 已有 FlutterTexture（官方包 src/render/video_view_controller.dart）；Android 保留 TextureView 并使用玻璃库公开 platformViewBackdrop 路径，实际动态画面合成仍须设备验证。

## 2026-11-10 — 本轮仅验收手机竖屏

根据用户“去除大屏和旋转屏的兼容，先把 iOS 和 Android 做好”的最新指示，本轮适配矩阵收敛为 320×568、360×800、402×874 的手机竖屏。保留中文/英文、Android/iOS、1×/2×字体以及键盘操作可达性。移除 430×932 和横屏专项矩阵，不新增方向锁，不将未覆盖的大屏或横屏称为通过。此调整由用户授权，未降低业务覆盖率门槛。

高级设置弹层在页面退出动画期间可能继续重建，因此控制器在打开前捕获；弹层布局使用其自身的 BuildContext，避免读取已停用的编辑页祖先。FlutterError 不再被业务提示吞掉，测试和 MCP 能发现真正的 UI 编程错误。

## 2026-11-11：局部玻璃迁移到 liquid_glass_easy

用户明确授权使用 easy 官方公开 API 重构，不保留旧封装兼容，缺少组件使用 Flutter 自带组件。此决定取代此前全部使用 liquid_glass_widgets 的要求。固定官方 liquid_glass_easy 5.2.0；它只有 Flutter/meta 依赖，没有原生插件，不增加 Pods/SPM 项目或自定义桥接。cupertino_icons 继续用于系统风格图标。

已通过 Dart MCP 核对发布包公开导出、README、按钮、开关、AppBar、TabBar、Dialog 和 Sheet 的实现。来源：https://pub.dev/packages/liquid_glass_easy/versions/5.2.0 、https://pub.dev/packages/liquid_glass_easy/example 、https://github.com/AhmeedGamil/liquid_glass_easy 。采用 ensureLoaded 预热与独立镜片，不启用全屏 capture/View 或复杂 Morph/Blender。替代方案为继续旧库局部使用，但用户已明确选择迁移。

固定导航、玻璃按钮、开关和短确认采用 easy；卡片、表单、列表、大面板及菜单用 Flutter。AppButton 主提交实色、次操作可玻璃；无旧 Quality/主题/平台背景兼容分支。AST 门禁改为阻止旧依赖、私有 API 和自写玻璃渲染，不再禁止普通 Material/Cupertino 控件；覆盖率和其余质量门槛保持不变。增加对应门禁反例，非自动豁免。

宿主截图使用 Skia Lite，Impeller 设备使用实时背景路径；Android 视频按钮 Lite，不能据此宣称真实视频折射兼容。测试与模拟器只使用隔离数据，不创建收费 live。

## 2026-11-11：Scroll Edge 顶栏与系统返回手势

按用户要求，普通页面的胶囊 AppBar 改为 easy 5.2.0 公开的 `LiquidGlassScrollEdge`（top、soft、blur 6），内放 Flutter `NavigationToolbar` 标题、48 点返回按钮及操作按钮。背景渐淡，列表视口保持全屏，初始内容避开标题，滚动后进入模糊层；不自写 BackdropFilter、不新增依赖。首页/我的沿用全屏滚动与各自品牌/头像区，通话保留原视频及控制层。来源：https://pub.dev/documentation/liquid_glass_easy/latest/liquid_glass_easy/LiquidGlassScrollEdge-class.html 、官方 example/lib/scroll_edge_page.dart。相比预留顶栏高度，此方式让内容真正滚过顶栏背后。

项目已使用 go_router。18.1.3 的自动 app 检测引用 `material_ui.MaterialApp`，当前应用使用 Flutter SDK `MaterialApp`，自动回退到 NoTransitionPage，缺少 iOS 交互返回检测器。回归测试复现设置页边缘滑动无法 pop。各 GoRoute 显式使用 SDK `MaterialPage`，保留 pageKey/restorationId、系统平台过渡及 PopScope；不修改 pub 缓存、不增加全屏拖动监听。来源：go_router 发布包 lib/src/pages/material.dart、lib/src/builder.dart，Flutter SDK MaterialPage / CupertinoPageTransitionsBuilder 公开 API。

iOS 从左边缘右滑返回，短滑可取消；Android 使用系统返回。编辑页有未保存修改或任务进行中继续阻止直接离开，避免丢失内容；点击返回可确认保存草稿后退出。这是保留原有保护，不伪装成无条件返回。离线设备场景额外验证账号→设置→原 Tab 的返回链及 Scroll Edge 截图；不涉及收费通话。

## 2026-11-11：数字人菜单使用官方 Morph

按用户提供的官方 morph_page.dart 示例，将角色三点菜单从 PopupMenuButton 改为公开 `LiquidGlassMorph`：48 点按钮从原位置展开为仅有编辑、删除的玻璃面板，内容决定高度、右侧角锚定；接近底部向上展开，面板限制在安全区。Flutter 透明 Dialog 路由只负责覆盖卡片裁切、外部关闭及系统返回，不自己渲染玻璃。Reduce Motion 直接呈现最终形状，普通模式使用官方 plain 弹簧；不复制包实现、不加依赖、不引入全屏背景捕获。编辑继续现有路由，删除继续现有确认和控制器。此决定取代此前“菜单用 Flutter 普通弹出面板”的选择。来源：用户附件与官方 example/lib/morph_page.dart，以及 easy 5.2.0 的公开 LiquidGlassMorph / LiquidGlassMorphMotion API；经 Dart MCP 查阅发布包实现。

## 2026-11-11：精简首页入口和官方角色预填

按用户九项调整，新增角色统一放到品牌标题右侧，移除搜索、首张新增卡、推荐查看更多及卡片聊天/新增按钮。我的角色用懒加载横向列表，图片完整 contain 显示、文字移到下方；点击图片保留现有账号检查、收费确认和通话流程，菜单是独立命中区域。关闭时只有裸三点且保留 48 点触控区域，展开仍使用官方 Morph，仅编辑/红色删除文字。我的历史分割线移除，底部 Tab 去掉额外 24 点空白，保留系统安全区。

官方角色数据按当前公开目录实际响应核对（无 Cookie/Key）：https://service.vidu.cn/live/v1/keeper/avatar/roles?pager.page=0&pager.pagesz=1&avatar_types=system 。选用首个有 uri 的 profile_photos 项作为卡片和编辑图片，其 description 为卡片描述与预填简介。人设优先已有 system_prompt_override/system_prompt/persona；为空时按官方 description、attrs 中的性格、背景、身份、说话风格及 extra 行为准则/知识合并，不虚构人物资料。点击推荐创建本地 UUID 草稿，通过控制器保存并进入现有编辑页；不将网站角色 ID 当作 OpenAPI 图片资产 ID。官网 voice_library 的内部音色与当前 qwen_omni 公开音色不同，保留当前可用默认音色；图片上传、资产就绪校验沿用原流程。无依赖、数据库或原生接口变更。

替代方案为继续跳空白编辑页/使用官网原始 ID，但前者要求重复输入、后者混淆资源域，均不采用。用离线模板验证字段持久化、菜单与图片点击隔离、30 个角色横滑、图片 contain 与安全区；模拟通话不作为真实媒体证据。黄金图通过专用命令更新，人工视觉确认继续单列。

## 2026-11-11：图片叠层与紧凑菜单

按用户后续调整，取代上一版图下文字与实色底板：我的/推荐数字人统一使用 PortraitTile，按解码后的图片比例确定圆角图片边界，图片完整显示，名称/描述浮在图片底部，三点菜单在图片右上角独立响应。仅在图片内部叠渐变帮助文字阅读，无外围背景、边框或多余信息区。图片加载监听在更新/销毁时解绑；头像及图片卡复用来源选择和失败占位，删除不再需要的 Portrait.fit 参数及两套旧卡片样式。横向列表按图片实际宽度排布，保留懒加载。

Morph 菜单按当前语言、字体和字号测量最长文字，加少量内边距决定宽度；弹出方向按实际文本高度和可用安全区决定，移除固定 208 宽、176 高的估算。仍只提供编辑/红色删除，操作区域至少 48 点。不新增依赖或兼容分支。补充图片原始比例、圆角、叠层边界和中英文大字号菜单宽度回归；保留已有预填、删除确认和模拟通话测试。

## 2026-11-11：Tab 固定底部间距

按用户最终要求，Android/iOS 首页与我的 Tab 统一距屏幕底部 12 点，不依据系统底部安全区计算。删除安全区减值及平台分支，只保留固定内边距；顶部、左右及其他页面的安全区行为不变。采用真实布局，不用 Transform 位移，保证绘制、语义与触控区域一致。回归同时核对两平台 34 点安全区和零安全区，位置均为窗口高度减 12。

移动位置回归发现旧 Tab 语义覆盖层只有透传 Listener，点击可能误入下方推荐卡。改为同区域 GestureDetector 显式更新所选 Tab、阻断背景点击，保留唯一语义目标；验证切到“我的”后路由仍为首页且资料区实际可见。

经 Dart MCP 核对 easy 5.2.0 的公开 TabBar 文档及实现，独立 TabBar 会再消费 MediaQuery.padding.bottom，因此外层定位后对底部栏子树 removePadding(bottom)，避免安全区重复叠加造成胶囊裁切。此处仅调整布局环境，不修改包源码。

## 2026-11-11：恢复 Tab 组件原生拖动

用户反馈底部栏无法拖动切换，并要求删除自定义防点击穿透处理。核对官方 liquid_glass_easy 5.2.0 的 LiquidGlassTabBar 与 LiquidGlassAnimatedNavBar：Impeller 玻璃胶囊以内部 Listener 接收按下、移动、释放来完成拖动；项目此前覆盖其上的 opaque GestureDetector 只处理点击，导致库无法收到手势。本次移除该点击处理器，不增加防穿透层、不复制库的手势逻辑。无障碍层只保留语义操作与无回调的 translucent Listener，物理点击/拖动交由官方组件。底部固定 12 点及系统栏保持原样。

来源：https://pub.dev/packages/liquid_glass_easy ，通过 Dart MCP 读取官方包 liquid_glass_tab_bar.dart、liquid_glass_animated_nav_bar.dart 及 liquid_glass_nav_bar_icon_row.dart。库的宿主 Skia 降级版本只支持点击；拖动回归放在支持 Impeller 的离线设备测试，双向拖动后核对选中页、路由及零收费创建，不能用宿主 Widget 点击测试冒充拖动验证。

## 2026-11-11：取消按压覆盖及长按 Tooltip

用户要求所有按钮和数字人卡片不再出现淡白按压/长按覆盖，也不显示 Tooltip。核对 Flutter Material 和官方 liquid_glass_easy 的 LiquidGlassButton：玻璃按钮内部同样使用 InkWell，并非玻璃折射产生的白色遮罩。主题统一使用 NoSplash、透明 splash/highlight/hover 和按钮 overlayColor；现有带 foregroundColor 的 styleFrom 会自行生成覆盖色，因此四处本地按钮样式也显式使用透明 overlayColor，避免覆盖主题。保留玻璃材质、Tab 选中状态、禁用状态及既有手势。

应用 builder 使用 Flutter 官方 TooltipVisibility 关闭文字浮层；图标的用途改由 Icon.semanticLabel 表达，避免当前 SDK 隐藏 Tooltip 时同时移除其辅助语义。通话 PopupMenuButton 的 tooltip 设为空串，阻止默认提示回填。未增加手势拦截层，无依赖、原生或业务逻辑变更，保留用户设置的 Tab 底部 26 点。

来源：本机 Flutter 3.47.9 的 material/tooltip.dart、tooltip_visibility.dart、icon_button.dart、TextButton.styleFrom 与 FilledButton.styleFrom，以及通过 Dart MCP 读取的官方 liquid_glass_button.dart。补充文本/实色/玻璃/图标按钮、列表行及角色卡按下 100ms、持续 800ms 的像素一致性测试，并验证释放后回调、Tooltip 隐藏和读屏标签。

## 2026-11-11：精简历史记录列表

按用户最新要求重新设计“我的”历史记录及查看全部页面，取代 design.html 的大底板卡片。两处统一 16 点水平间距，删除历史行的实色卡片及内部额外水平内边距；行内保留 48 点头像、名称、时间、状态和进入详情箭头。时间与状态按可用宽度自然换行，名称最多两行，待核对/失败状态仍有文字提示。查看全部入口使用内容自适应的轻量文字按钮，不再固定 106 宽。

PageBody 增加 horizontal 参数，默认仍为 20，仅“我的”设为 16；全部记录使用 ListView.builder 懒加载，预览继续最多四条，详情页及删除/核对行为不变。没有添加分割线、额外业务入口或依赖。新增离线测试验证两处边距、预览数量、懒加载、详情导航和空态；增加双端完整历史列表黄金图，设计对照由独立命令生成，人工审查继续单列。

## 2026-11-11：恢复统一按压反馈，继续关闭 Tooltip

用户最新要求取代此前取消按压覆盖的决定。普通按钮、图标、列表和角色卡采用低透明度淡紫色；玻璃按钮采用更轻的淡白色；浅色主按钮使用深紫色以保持可见，危险操作使用淡红色。按下与持续长按共用同一覆盖色，释放后清除；继续使用 NoSplash，避免扩散水波纹。TooltipVisibility 保持关闭，保留图标语义标签，不新增长按动作。

复用 Flutter 官方主题及 ButtonStyle，玻璃按钮通过局部 Theme.highlightColor 配置官方 LiquidGlassButton 内部 InkWell，无复制包源码或增加手势拦截。来源：Flutter Material 主题/InkWell/ButtonStyle，以及 Dart MCP 核对的 liquid_glass_easy 5.2.0 liquid_glass_button.dart。没有新增依赖、原生或业务改动，保留 Tab 原生拖动及用户设置的底部 26 点。像素测试验证短按可见、长按一致、释放恢复与单次回调，另验证真实菜单长按不弹 Tooltip 且读屏标签保留。

## 2026-11-12：用户品牌启动图与应用图标

按用户指定的两张图片，第一张作为启动图，第二张生成 iOS 所有 AppIcon 尺寸、Android 密度图标及 adaptive icon。保留源图于 assets/branding，不使用 AI 重绘。图片边缘 #08090D 与应用底色一致，iOS storyboard 及 Flutter 使用 aspect fit/contain，避免不同比例手机裁切图片文字。移除 Flutter 默认透明占位启动图片与白色原生背景；不改变运行页面的系统栏配置。

启动时先显示 Flutter 品牌画面，再加载现有 shader 和本地 AppRuntime，成功后进入原应用并执行原有待核对通话恢复；不添加人工停留计时、不触发收费创建。失败仅显示本地化通用错误与显式重试，不打印底层错误。测试通过注入初始化 Future 验证等待、成功切换、只初始化一次及失败重试。未新增依赖、权限、Pods 或原生桥接；相比启动插件，直接使用现有 storyboard/Android 资源和 Flutter 图片即可满足。

官方来源：https://docs.flutter.dev/ui/assets/assets-and-images 、https://docs.flutter.dev/platform-integration/android/splash-screen 、https://developer.android.com/develop/ui/views/launch/splash-screen 、https://developer.apple.com/documentation/xcode/specifying-your-apps-launch-screen 。Android 12+ 系统启动页只允许背景与受遮罩的图标，不能放完整海报，因此原生阶段用新图标，Flutter 首屏显示完整海报。原图自带中文文案按用户要求保留，不将其拆为系统语言文字。

## 2026-11-12：放大品牌图标与启动画面

按用户后续要求，启动图从 contain/aspect fit 改为 cover/aspect fill，保持比例铺满手机屏幕，将底部文字落在屏幕下方，取代此前保留整张背景的决定。Flutter 底部居中，iOS 手机竖屏等高缩放、左右裁切，构图一致。使用实际海报文字边界验证三种手机尺寸，所有文字保留、底部距边约 16–32 点；无固定高度、字体缩放限制或方向锁。

图标改用用户新增的弧形边框参考图，裁去外圈 80 像素空白后生成 1024 正方形，主体线性放大约 19%，保留细边框与圆角周围背景，不把示例图外部空白一起缩小进桌面图标。iOS/Android 各尺寸同步生成；adaptive foreground 将图像置于 108dp 画布中央 72dp，避免边框被系统额外放大后裁掉，最终形状遵从启动器蒙版。Android 系统启动图标保留原安全区。没有新增依赖、桥接或业务代码；继续采用 Flutter Image.fit 与系统原生资源，来源沿用上一条官方文档。

## 2026-11-12：恢复最初构图，仅轻微放大

用户认为上一轮过大，明确要求恢复到它之前的版本再小幅放大。本轮移除新增的弧形边框，恢复最初 1_02PM 图片，裁中央 966×966 后生成各平台尺寸，主体仅比最初放大约 6%。Android adaptive 图层也恢复原始满幅图像结构，不保留边框版的额外内边距。

启动图恢复 contain/aspect fit 居中，Flutter 图片统一缩放 1.06 倍、在窗口内裁切少量左右背景；iOS 图片视图居中、宽高为窗口 1.06 倍，使用 aspect fit，实现相同构图。取消铺满与底部对齐；三种手机尺寸仍验证文字完整、缩放幅度及启动等待/切换/失败重试。没有新增依赖、方向锁、原生桥接或业务变更，替代上一轮约 19% 的图标放大和启动图 cover。

## 2026-11-12：替换为 2_25PM 启动图

按用户最新图片替换 Android/iOS 共用的 Flutter launch.jpg，并同步 iOS 原生 LaunchImage PNG，保持现有 1.06 倍 contain/aspect fit 居中比例及应用图标。新图不含底部平台说明及版权文字，布局测试的实测文字边界同步至 y=1080。Android 12+ 原生阶段继续使用系统规定的图标启动页，Flutter 初始化首屏显示新图。无依赖、业务、权限或平台桥接变更。

## 2026-11-12：提交时准备云端形象

用户发现推荐角色预填后仍不能提交。原因是官网目录仅生成本地草稿与图片地址，提交却直接复用实时通话的就绪校验，遗漏账号形象创建；实际创建入口藏在高级设置。改为提交先校验文本、凭证与账号归属，再复用现有图片下载和 OpenAPI /live/v1/avatars 创建接口。已有 ID 则查询处理状态，不重复创建，旧页面草稿再次提交时优先恢复仓储已持久化的 ID。处理中保留编辑页和草稿，提示稍后再次提交检查；就绪后返回首页，失败提示重新创建或换图。高级设置仍可显式重新创建失败形象。所有自动测试使用内存 HTTP 适配器与假凭证，不创建收费 live。

抽取领域文本校验与形象就绪校验，移除控制器已无调用者的 validate 保存参数；保持目录角色 ID 与账号资产 ID 分离。没有新增依赖、原生桥接或数据库结构。官方依据为现有 Vidu 图片资产接口及 https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/quick-start ，不使用浏览器 Cookie 或官网角色 ID 发起 OpenAPI 通话。

用户已将本机 Flutter 升级到 3.50.0 / Dart 3.14.0，本轮同步 harness 的实际 SDK 版本。flutter pub get 自动更新 SDK 固定的 meta 1.19.0、test_api 0.7.14，保留其他依赖版本，不新增覆盖或降低门槛；新 SDK 的黄金图差异单独验证。

新版 Gradle 会在 android/build/reports 生成问题报告，补充忽略该构建目录，避免将生成报告纳入源码指纹。当前 SDK 对旧 Material/Cupertino 导入的弃用诊断，以及 Android 所需 AGP 最低版本 9.1.1，保留为独立未通过项；本次不跨范围迁移 UI 框架或升级 Android 工具链。


## 2026-11-12 通话界面精简及本地播放静音

- 按用户截图和 design.html：高级设置、声音选择等底部面板移除标题右侧 X，保留系统返回、遮罩与拖拽关闭；通话前确认只移除 Vidu 品牌字样，保留费用、10 分钟上限与权限说明。
- 通话顶部使用 easy 公开 LiquidGlassLens，把名称、状态、时长合成一枚玻璃胶囊；删除通话更多菜单（打断、换音色、全文弹窗）及音源选择面板。编辑角色的声音选择、通话内字幕和历史正文仍有入口。
- 声音按钮通过领域端口 RtcSession.mutePlayback、CallCoordinator.togglePlayback 调用 Agora 官方 adjustPlaybackSignalVolume(0/100)，只改变本地远端混音播放。SDK 来源：[Agora Flutter API](https://api-ref.agora.io/en/video-sdk/flutter/6.x/API/class_irtcengine.html#api_irtcengine_adjustplaybacksignalvolume) 及当前官方包 agora_rtc_engine.dart 的方法说明。替代方案取消订阅会影响 audioReady，切换扬声器/听筒不等于静音，因此均不采用。麦克风状态独立，失败不更新状态，重复点击与取消后晚到结果有保护。
- 连接页以 CustomPainter 的 repaint 动画驱动粒子亮度和轻微呼吸，不重建视频或头像；减少动态效果/TickerMode 关闭时停止。取消按钮为白色 56pt 圆形、红 X 与下方说明。
- 布局矩阵用 call_muted 状态替换已删除的 route 面板，仍验证相同数量页面组合及操作可达性；黄金图由 harness golden-update 更新并检查对照。


## 2026-11-12 通话字幕与输入区毛玻璃补充

按用户新截图，顶部只保留名称与时间，移除状态文案与圆点。字幕和输入区采用 easy 公开 LiquidGlassLite（blur 10、25% 深色半透明底、边缘高光），输入框取消默认 filled 实色，保留 Flutter TextField 的输入、焦点、键盘和大字号换行。高对比度使用更深的半透明底保证可读性。范围只限这两个通话覆盖层，其他表单/卡片仍沿用现有组件决策。
来源：当前 liquid_glass_easy 官方包 LiquidGlassLite API 文档及实现；它提供背景模糊、着色与高光，无额外折射 shader，适合字幕等文字覆盖层。替代方案是每块使用完整折射 Lens；此处优先与按钮一致的毛玻璃观感和文字可读性，避免为两块文字面板增加折射成本。

## 2026-11-12：通话期间阻止自动熄屏

用户反馈无触摸后到达系统自动锁屏时间会中断通话。代码未持有屏幕唤醒状态；自动锁屏触发 AppLifecycleState.paused，现有 app_background 路径随即结束会话。使用官方 wakelock_plus 1.8.2，仅在前台创建、初始化、加入和连接阶段保持屏幕亮起；结束中、失败、待核对、后台及组件释放恢复系统休眠。临时 inactive（权限或系统覆盖）不结束通话，resumed 重新声明所需状态。串行执行原生操作，防止晚到 enable 覆盖挂断后的 disable；插件错误上报运行时诊断，后续状态变化可重试，不冒充开启成功。

官方依据：https://pub.dev/packages/wakelock_plus ，通过 Dart MCP 核对公开 toggle/enabled API、iOS SPM Package.swift（最低 iOS 13）、Android FLAG_KEEP_SCREEN_ON 及 iOS idleTimerDisabled 实现。该包无需额外权限；pub 正常解析新增其声明的七项依赖，保留既有版本。替代方案是自写 iOS/Android 原生桥接，或放开后台通话；前者重复官方能力，后者改变用户主动锁屏/后台结束及计费策略，均不采用。未增加 Pods、后台音频模式、前台服务或收费会话自动重试。

回归覆盖各通话阶段、无交互、系统覆盖/恢复、后台结束、原生失败重试及晚到操作释放；设备离线集成读取真实原生屏幕标志，验证连接与通话开启、挂断/后台关闭，并将两项证据纳入 Harness 必验。宿主推进时间不能模拟系统锁屏，真实手机超过自动锁屏时长的验收仍需单列，不以模拟媒体测试冒充真实 RTC。

为使 Android 能构建本次修复，将 AGP 从 9.1.0 升至最低要求的补丁版本 9.1.1。依据为本机 Flutter 3.50 官方 DependencyVersionChecker（errorAGPVersion=9.1.1、errorGradleVersion=9.3.1）及 Google Maven 的 9.1.1 发布 POM；保留当前 Gradle 9.3.1 和 Kotlin 配置，不使用跳过依赖校验开关。iOS 首次 SPM 更新遇到远端网络失败，使用 xcodebuild -skipPackageUpdates -onlyUsePackageVersionsFromResolvedFile 从缓存解析后构建成功，锁定的 Agora 版本未变。

## 2026-11-13：迁移 Flutter 3.50 弃用 API

用户要求提交前先修复严格分析中的弃用诊断。依据官方 [material_ui 迁移说明](https://pub.dev/packages/material_ui)、[cupertino_ui 迁移说明](https://pub.dev/packages/cupertino_ui)，以及 Dart MCP 读取的已安装包 README 和公开 API，执行 `dart fix --apply --code=migrate_design_widgets`，将应用、测试及离线设备测试导入迁移至独立的官方设计库。两个包原已由依赖图引入；现在显式声明 `material_ui: ^1.10.0` 和 `cupertino_ui: ^1.1.6`，保留锁文件中的现有版本。连接动画改读 Flutter 官方 `TickerMode.valuesOf(context).enabled`，继续尊重祖先动画开关与系统减少动态效果设置。

本机 Flutter 3.50 的 `gen_l10n_templates.dart` 仍固定生成旧版 Material/Cupertino 本地化委托。通过官方 `l10n.yaml` 的 `header-file` 配置，使用两个导入前缀解析生成器原有的委托名称，分别指向官方设计库的公开委托；生成头文件中的库文档同时让语言子文件保留有效引用。`flutter gen-l10n`、`flutter pub get` 和自动构建仍走标准生成流程，不手改生成文件、修改 SDK、添加依赖覆盖或忽略弃用诊断。重新生成后严格分析通过。替代方案包括手改生成结果、维护 SDK 模板副本或关闭弃用门禁，均不采用。后续官方生成器迁移完成后可移除这一生成配置及两个委托转接文件。

官方 `liquid_glass_easy` 当前最新版本仍为 5.2.0，按钮和对话框辅助函数内部引用旧版 Material。实际回归发现其按钮读不到现代主题的按压色，`showLiquidGlassDialog` 也要求旧类型的本地化。改为由公开 `LiquidGlassLens` 渲染按钮玻璃，官方现代 `Material`/`InkWell` 负责原有焦点、点击、按压和禁用交互；短确认仍使用公开 `LiquidGlassAlertDialog`，显式传入现有标题、正文样式，并通过现代 `showGeneralDialog` 展示，保留安全区、主题捕获、禁止遮罩关闭及缩放淡入。没有新增折射实现或私有导入。依据为 Dart MCP 读取的官方包实现、pub.dev 包元数据和 material_ui 迁移说明。官方推荐的 `MaterialUiCompatibilityBridge` 本身也已弃用，且不能完整映射项目按压主题，因此不引入全局兼容层。更新大字号测试的玻璃节点定位后，继续检查同样的文字边界；弹窗操作、长按高光、角色菜单和返回手势的原有断言全部保留。

工具状态：Dart MCP 项目根已注册，包文档与实现读取成功；连接旧 IDE 的 DTD 后未发现运行中的 App，首次连接临时 DTD 曾因进程结束被拒绝，热重载与运行时错误检查无可用目标。CLI 静态分析、宿主测试、双端构建和模拟器离线流程分别记录实际结果，不将无目标的 MCP 请求视为通过，也不触发收费通话。

## 2026-11-17：按官方国内实时目录选择 Qwen / 豆包音色

来源：Vidu 官方音色目录 https://platform.vidu.cn/vidu-stream/doc/voice-list 与实时版参数 https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/parameters 。核对公开页面载荷及页面供应商映射，国内目录为 ali→qwen_omni（56 个）、doubao3→doubao（293 个）；doubao2 为海外音色，async 为非实时音色。界面语言不改变 api.vidu.cn 区域。

必要性：旧选择器写死四个名称，分类按钮为占位，创建请求固定 qwen_omni，不能正确使用豆包。新增可复现的离线目录快照与生成脚本，记录日期/摘要，保留官方名称、场景、语言及原始 ID；列表惰性渲染并提供供应商与关键词筛选。官方缺少统一性别/试听元数据，不伪造性别分类或试听能力。替代方案：运行时抓官网会受网页变化、网络及鉴权边界影响；账号 voices 接口仅用于自定义音色，不能代替预置目录。本次无新增依赖或原生桥接。

Character 在既有 config JSON 增加 voiceProvider，旧记录默认为 qwen_omni；用户明确选择音色时原子更新 provider/voice，创建前校验组合，保持 persona、角色 ID、记忆分区不变。未在当前目录中的历史 Cherry/Chelsie 仅保留已保存偏好并提示可用性待确认，不擅自替换或宣称已验证。

官方要求音色与供应商匹配且会话创建后供应商不可变。豆包国内版 text_dialog 不支持、session_update 不支持修改 voice，因此界面说明文字聊天限制，保留语音与动作；应用层同样拦截文字聊天/通话换音色，不偷换为朗读、不发送无效命令。现有请求未传豆包不支持的 vad/llm。旧 Qwen 行为继续保留。

验证包含目录全部条目的请求映射、错误组合拦截、数据库重开、旧角色兼容、选择取消与搜索、供应商能力保护、布局与黄金图。Dart MCP 已连接正在运行的 iPhone 17 Pro 模拟器，热重载成功，runtime_errors 返回无错误；当前普通入口未启用 Flutter Driver 扩展，get_health 报不可用，页面交互改用独立离线集成入口验证，不为普通入口添加测试扩展。实际收费音色尚未逐个真机验证。


## 2026-11-17：按用户反馈恢复紧凑音色弹窗

用户要求音色弹窗沿用原页面风格，只保留简单列表。恢复原圆角半屏、紫色选中底色、渐变波形图标和行尾小型选择按钮；千问/豆包使用既有 AppButton 胶囊样式，取消 ChoiceChip。隐藏搜索、ID、语种、风格、计数及说明文字，官方目录和 provider/voice 原子保存、接口映射保持原实现。长列表继续惰性渲染，当前选择优先显示，支持大字号、小屏及无障碍选择状态。离线回归同步改为直接滚动选择，取消仍不修改旧音色；不触发收费 live。


## 2026-11-17：豆包头像与试听

按用户提供的 Speakers 列表将 VoiceType 精确匹配当前 293 个豆包音色，全部匹配 TrialURL 和 Avatar。将匹配项的公开地址保存为生成器输入，生成 trialUrl/avatarUrl；不手改生成文件，不保留原接口账号元数据。千问媒体待后续用户提供。紧凑列表不增加技术字段或说明，点击左侧头像试听，选择按钮仍只负责选择。

新增 audioplayers 6.8.1（锁定当前官方版本，MIT），通过 Dart MCP 阅读其 README、AudioPlayer 公开 play/UrlSource/stop/dispose/完成事件、audioplayers_darwin 6.5.0 Package.swift（原生 SPM，最低 iOS 13），并搜索源码确认音频上下文 API。来源：https://pub.dev/packages/audioplayers 、https://pub.dev/packages/audioplayers_darwin 。远端 GitHub 原文抓取被连接重置，改读 pub 官方发布包源码。必要性是无需 Key/Agora App ID 的独立媒体试听。现有 Agora 的混音需要 RTC 引擎上下文，会耦合通话资源及权限；自写原生桥接重复现有播放器能力，因此均不采用。保持 Agora 通话与 iOS SPM，不增加 Pods、后台音频模式或麦克风权限。

领域定义播放器端口，data 层包装官方插件，application 层处理单音频切换、晚到结果、失败及释放，Riverpod 暴露控制器和状态；UI 通过控制器操作，不直接调用原生播放器。播放器仅在点击试听时创建，音频使用 iOS playback / Android speech + transient focus；关闭、选择、分类切换及后台停止。自动测试离线注入假播放器/头像，原生模拟器验证使用临时合成 WAV，不读真实 Key、不创建收费 live。


## 2026-11-17：合并阿里试听音频

用户提供阿里 HTML 表格，按每行 code 精确匹配当前 voice_type，56 个千问音色全部匹配。用标准库 HTMLParser 解析 audio/src、data-src 和嵌套 source，重复相同链接去重，不猜测未匹配或多音频的地址。输入映射独立保存 ali_media.json，生成器同时合并两家媒体后生成 g.dart；阿里无头像，保留默认渐变图标，豆包头像和音频不变。复用已验证的 Riverpod 试听控制器与 audioplayers，无新依赖、桥接或权限。回归将千问从“不可试听”更新为检查实际 URL 播放及默认头像，保留无链接场景的能力保护；模拟器仍用假远程播放器及本地 WAV，不创建收费通话。

## 2026-11-17 选图后提前创建形象资产

按用户提供的图片上传文档及 [官方形象接口](https://platform.vidu.cn/vidu-stream/doc/image-upload)，选定相册照片后通过既有 `POST /live/v1/avatars` 创建资产，允许 name 为空，沿用带 MIME 前缀的 base64 image_uri。编辑资料期间后台预处理，当前图片返回的 ID 最终用于现有实时创建请求的 avatar.id；生成成功与角色文字校验仍是通话前提。本次不增加组件版或新依赖，不把“已上传”显示成“已就绪”，也不承诺实时会话零等待。

继续使用现有 Riverpod presentation 命令与仓储。仓储按角色、图片路径、来源和账号合并并发上传；通过事务校验当前图片/资产和凭证，仅合并资产字段，避免晚到响应覆盖新图、已保存的编辑或已删除角色。表单保存也保留同图后台已收到的 ID。上传中的提交等待同一请求，不重复 POST。页面关闭/后台停止前台轮询，已发出的请求仍处理晚到结果；切换账号或图片后不将结果绑定到当前角色。旧云端资产不自动删除，避免误删共享资源；本地保留原图，90 天保留期规则不变。

轮询采用三秒间隔、最多两分钟，终态停止，网络错误不自动重试；已有 ID 可以再次提交或刷新查询。POST 结果未知落为 uploadUnknown，阻止自动重发；高级设置保留查已有形象和显式重新创建。替代方案“选图后等上传完成才能编辑”会阻塞资料填写，“提交时才上传”不能提前处理图片，因此采用后台准备。离线测试使用假凭证、延迟响应、临时图片和内存数据库；模拟器请求走本地适配器，不创建真实资产或收费 live。

### 2026-11-18：角色仅在显式保存后进入首页

按用户确认的新交互，进入空白编辑页或点击推荐模板不再创建可见草稿。每次编辑使用独立仓储会话，将工作副本及提前上传状态保存在 Settings 的 characterEdit 命名空间，正式角色表只接收明确保存草稿或提交后的配置；不增加数据库迁移或依赖。表单无变化直接返回；有变化弹出沿用现有玻璃风格的“保存草稿 / 放弃修改 / 继续编辑”，恢复原字段值不算修改，选图、选音色及形象选择计入修改。编辑已有角色也使用工作副本，放弃后保留最后一次明确保存的配置。

上传仍在选图后开始，提交复用本次编辑的资产 ID。显式保存并离开时保留正在执行的请求上下文，晚到响应仅合并匹配图片、资产及账号的资产字段到已保存角色；放弃则删除编辑会话，晚到结果不得新增角色或覆盖原配置。已保存角色若被删除或换图，同样不得被旧结果恢复。会话结束后释放临时元数据，启动时清理上次中断的编辑会话；原图及云端形象不自动删除，避免误删共享资源。选择放弃不等于撤销已发送的云端请求；已有形象可通过既有列表重新选择。旧版本已保存的草稿不擅自批量删除。依据为本次用户确认、PRD CHAR-10/CHAR-11 和现有 Vidu 图片资产接口；替代方案“进入页面即保存”会污染首页，“返回即删角色”不能可靠恢复已有角色且容易与晚到响应竞争，因此不采用。

## 2026-11-18：Harness 构建副本的保守保留策略

用户指出运行目录重复保存 APK/iOS ZIP 且没有回收策略。核查现有 build 实现与本机产物后，增加独立 `gc` 预览/执行命令，并在耗时验证命令开始前自动执行。默认每平台保留最近十份，额外保护运行中、最新分类证据、发布/活动任务 pin、文本交接记录和跨报告依赖。锁内规划并复核候选；引用异常、未知状态及符号链接采用保守停止或保留。无新依赖、无原生或产品行为变化。

回收范围仅限 Harness 自己复制的 APK/ZIP；报告先标记证据过期再删除二进制，保留日志、截图、历史命令状态及摘要，验证器明确拒绝过期报告。这样可以追查旧执行结果，但不能在缺少原产物时继续宣称构建证据有效。来源为现有 `tool/harness.dart` 的产物/验证实现、Dart `FileLock` 和文件原子重命名 API；行为详见 HARNESS.md，回归在临时目录离线验证保护与失效边界。

替代方案：每次 `flutter clean` 会丢失增量缓存；整删 runs 会破坏诊断和被引用证据；只按天数或数量删除会误删发布版本。本次不采用这些方式。内容哈希 blob 去重能进一步减少相同产物，但需要另行迁移报告路径与校验协议，本次先落实可预览、可固定、可验证的保留清理。日志体积远小于构建副本，暂不自动删除，后续按实际增长评估分级策略。

### 同日调整：保留三份并回收过期运行目录

用户明确要求每平台改为最近三份，并清理无用历史。此指令取代上文的十份和永久保留全部日志策略：安装包保留三份，各命令/平台的诊断保留三轮，过期且未被引用的运行目录整体删除。诊断保留不再自动固定其中的安装包；汇总清单不充当 pin，只有仍保留的报告传播跨报告依赖。保留源码版本的最近结果，防止清掉失败后误用较早成功。目录删除前核对报告摘要并标为失效；缺失产物或已回收报告不能作为通过依据。

本轮同步删除已过时的本地探针、对照图、发布检查副本和交接记录，解除上一轮代理自动添加、已不需保留的旧调试构建 pin；保留当前任务、Skill 记录、正式文档、测试黄金图及近期证据。对已无对应进程且停留在 11 月 10 日的 running 记录，人工核对后标为中断，再纳入回收。另一次性清理旧 SDK 产生的过期 Flutter 构建目录、无用 Profile/Release 输出和重复安装包，常规自动 GC 仍限于 Harness 运行目录，不每次清空有效增量缓存。

## 2026-11-18：通话时长局部刷新

按用户要求，将 CallScreen 的每秒 setState 移入独立时间文字组件。页面经既有 Riverpod 控制器提供 Stopwatch 读取回调及运行状态，组件只在整秒值变化时刷新自己的 Text，复用原分秒格式、字色和等宽数字。业务计时仍由控制就绪时启动、结束清理时停止的 CallCoordinator Stopwatch 决定；定时器只负责界面采样，不按回调次数累加秒数，不改变创建、限时、计费或 RTC 生命周期。

时间采样与 presenceAnimationProvider 分离，关闭呼吸动画或系统减少动态效果仍正常显示时长。连接准备没有时间组件，结束中及终态取消采样，组件卸载释放定时器。已有状态变更仍按原 callProvider 更新页面，秒数变化不触发视频、背景和按钮 build。替代方案是把秒数广播到全局 CallSnapshot，但会使所有监听者每秒更新，因此采用最小范围的局部 State，无新依赖。离线回归通过可控时钟核对跨分钟、延迟采样、停止/卸载和重建范围，并保留既有黄金图与布局门槛。

## 2026-11-18：固化局部刷新与资源所有权规则

通话绿点原来在每次 build 中创建 CurvedAnimation，父控制器因此保留未移除的状态监听。改为使用已有的缓存 CurveTween 驱动链，保持透明度 0.4～1、单程 1400ms 和系统减少动态效果行为。离线回归覆盖连续二十次通话状态变化复用同一动画、呼吸效果和卸载；这与上面的计时局部刷新是两个独立修复。

按用户要求，将“最小刷新边界、资源明确所有者、同生命周期安全复用、对应解绑和释放”写入 AGENTS.md、xiaoyu-harness Skill 与 HARNESS.md 的执行审查步骤，并将已有 call_duration_test 加入必需测试清单。来源为本次重建/对象生命周期复现、Flutter 3.50 CurvedAnimation 构造/dispose、RenderAnimatedOpacity 的监听替换及 AnimationController.dispose 实现；官方 API：https://api.flutter.dev/flutter/animation/CurvedAnimation-class.html 、https://api.flutter.dev/flutter/animation/CurveTween-class.html 。

不采用“禁止所有页面重建”“缓存所有对象”或仅按关键字拦截 dispose 的方案：业务变化仍需刷新，普通 Widget 可重复构建，且资源可能由共享服务或异步生命周期持有。规则由日常审查与相关行为测试共同落实；现有静态门禁不能证明任意路径无泄漏，截图与 Skill 加载也不能代替运行证据。没有新增依赖、原生桥接或产品行为。

## 2026-11-18：已保存形象状态自动同步

用户报告编辑页已就绪但首页仍显示处理中，只有再次提交才更新。离线复现确认：首页只监听正式角色表，选图轮询随编辑页退出而停止；重新打开时新编辑会话的 published=false 又使云端进度仅写入临时副本。将用户表单的显式发布与云端资产客观进度分开：GET 状态只在图片、资产 ID、凭证均匹配时合并到已有正式角色，保留正式文本和音色；不新增角色，不发布新图片，终态不被晚到 processing 响应回退。旧编辑副本再次保存时采用同资产已有终态。

应用组合层持有一个 AvatarStatusSync，通过已有 Riverpod charactersProvider 和仓储 refresh 工作，复用页面的角色数据流，不额外订阅数据库；仅首页路由前台激活。每轮三秒、每角色/资产最多四十次，完成/失败、离开首页或后台停止，返回/恢复时立即补查并开启新窗口。无状态变化不写数据库，不为轮询 setState 或重建整页。并发引用同一账号和资产的 GET 在根仓储与编辑仓储之间共享，在途请求完成或失败即移除；查询完成后重新检查来源，避免删除、换图、换资产或账号后的旧结果覆盖。应用销毁移除路由监听、取消定时器和 Provider 订阅，已发出的 GET 可以完成但不能重新启动轮询。

依据为用户授权、PRD CHAR-10～12、已有 Vidu GET /live/v1/avatars/{id}，以及通过 Dart MCP 核对的 go_router 18.1.3 GoRouterDelegate/GoRouteInformationProvider 公开监听接口。初始化时等待非空路由配置再读取当前路由。不新增依赖、原生桥接、后台任务或收费创建；替代方案“永久后台轮询”“每张卡片独立 Timer”增加无用请求，“每次提交重新上传”则破坏资产复用，均不采用。离线测试覆盖自动完成、正式状态与未保存字段隔离、并发 GET 合并、失败有界重试、终态保护、生命周期及过期响应，设备流程额外验证首页自动核对已保存 processing 快照。

## 2026-11-18：通话时长由平台控制

按用户确认的 API 规则，单次会话最长 7200 秒，由服务到期主动关闭。移除 CallCoordinator 内写死的 10 分钟挂断计时器及其释放逻辑，不添加本地两小时计时器或时长设置；此决定取代早期 PRD 的默认 10 分钟及可选时长方案，也取代此前确认弹窗保留 10 分钟上限的描述。通话前中英文说明改为平台两小时上限。继续复用已有 type=6 平台结束事件、RTC 清理和 GET live 结束核对，不自动重建收费会话；本次不改变空闲超时和后台/锁屏结束策略。

来源为用户本次提供并确认的接口约束，以及现有实时版参数文档 https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/parameters 。离线回归用虚拟时间验证超过 10 分钟及到达两小时时客户端不会自行挂断，随后模拟平台结束通知验证资源释放与结束核对；不以该测试代替真实两小时云端验收。

## 2026-11-20：main 推送自动发布 Android APK

按用户要求增加 GitHub Actions 自动构建和 Releases 分发；用户当前没有 Apple 付费开发者账号，本次仅接入 Android。此要求取代此前文档中“无云端 CI”的现状描述，保留原有本地 Harness、离线测试和验收门槛。

来源：[GitHub push 事件](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#push)、[GitHub Actions Secrets](https://docs.github.com/en/actions/how-tos/security-for-github-actions/security-guides/using-secrets-in-github-actions)、[Flutter Android 发布与签名](https://docs.flutter.dev/deployment/android)、[GitHub 托管运行器](https://github.com/actions/runner-images)、[Flutter SDK 安装 Action](https://github.com/subosito/flutter-action)。第三方 Actions 固定到已查询的提交摘要，Flutter/Dart 沿用项目固定版本。

采用 macOS 15 完整检查、Linux 构建及独立发布任务：现有黄金图使用 macOS 苹方，不能因 Linux 字体不同而删除或跳过测试。缺少字体或检查失败直接停止发布。仅发布任务有 contents:write；签名 Secrets 只提供给构建步骤，签名文件不进入构建素材或仓库，Vidu 运行时凭证不进入 CI。发布先创建草稿，附件齐全后公开为预发布版本，标签和版本码按运行编号唯一生成。

未发现小遇专用正式签名，仅有通用 debug 密钥及另一项目签名；按用户“有则沿用、无则生成”的授权创建小遇专用 JKS，并保留本地私有记录。未配置签名时仅本地开发保留既有调试签名；CI 缺少 Secrets 必须失败，避免每次构建更换签名导致不能覆盖升级。此前调试签名的安装包需要卸载后安装新签名版本，文档说明本地数据影响。

替代方案：每次运行创建 debug 密钥会破坏覆盖升级；把签名文件放入公开源码不适合该仓库；直接在 Linux 上接受不同黄金图或跳过检查会降低验收门槛；每次 main 推送标为正式稳定版会混淆内测与正式发布。IPA 需要另行确定签名和分发条件，不能把未签名产物宣称为可直接安装的 iOS 安装包。

首次 GitHub 构建在字体定位步骤失败：运行器的苹方不位于原先假定的 Fonts/Font7 路径。改用系统 CoreText 的 CTFontCopyAttribute / kCTFontURLAttribute 查找真实注册路径，并遍历 AssetsV2 中的不同字体资产版本及隐藏字体文件；不下载或复制本机字体到公开仓库，不跳过黄金图。来源：[CoreText](https://developer.apple.com/documentation/coretext)、[CTFontCopyAttribute](https://developer.apple.com/documentation/coretext/ctfontcopyattribute(_:_:))。实际是否通过以新的 CI 检查为准。


按用户对 APK 打包范围的要求，将 Android 发布与完整 UI/Harness 验证拆成独立工作流。发布在 Ubuntu 执行格式、静态分析、签名准备及普通测试后构建签名 APK；macOS 保留完整生成校验、覆盖率门槛和黄金图对比，字体错误只影响 UI 验证状态。普通测试动态发现，仅将 golden_test.dart 路由到独立验证，不删除或禁用测试。替代方案：继续把 macOS 字体作为 APK 前置条件会阻塞无字体需求的构建；移除黄金图验证会丢失视觉回归检查。来源：[GitHub Actions 工作流语法](https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions)。


按用户要求，Android 发布仅构建 arm64-v8a，使用 Flutter 官方 --target-platform android-arm64 --split-per-abi 参数，保留全部 Agora 扩展。附件标注架构，发布前检查 ZIP 内 lib 的架构集合恰为 arm64-v8a，防止意外恢复通用包。仅收集 app-arm64-v8a-release.apk。target-platform 限制 Flutter 编译目标，split-per-abi 同时过滤插件原生库；仅用前者仍会打入其他架构的 Agora 库。ARM64 分包版本码在基础值上加 2000，保留 Flutter 官方规则。替代方案：多架构通用包约 248 MiB，包含用户不需要的 ARM32/x86_64 原生库；裁剪 Agora 扩展另需功能验证，本次不做。来源：[Flutter Android 发布文档](https://docs.flutter.dev/deployment/android)及本机 flutter build apk --help。

按用户选择，新增 GitHub iOS 未签名 IPA 发布，macOS 15 使用 `flutter build ios --release --no-codesign` 和既有 SPM/Agora 依赖，不读取 Apple 私钥或描述文件。Flutter `build_ios.dart` 明确在 `build ipa --no-codesign` 时跳过 IPA 导出，因此用 CI 辅助脚本将真机 `Runner.app` 封装到 `Payload/Runner.app`，保留符号链接与可执行权限，并拒绝模拟器、缺少可执行文件及带主应用签名/描述文件的输入。产物及 Release 标注 unsigned，提供摘要，要求用户自行有效重签；不将构建通过等同重签安装或真实 RTC 验收。替代方案：TestFlight/Ad Hoc 需要另行提供账号、证书、描述文件及设备授权，不符合本次未签名选择；直接压缩 `.app` 根目录不是正确 IPA 布局。来源：[Flutter iOS 发布文档](https://docs.flutter.dev/deployment/ios)及本机 Flutter 3.50.0 的 `packages/flutter_tools/lib/src/commands/build_ios.dart`；无新增依赖或原生桥接。Dart MCP 包读取此前因未注册工程根目录不可用，使用本机 Flutter 与现有插件 SPM manifest 源码核对，未伪造工具或设备通过。


按用户最新要求，GitHub Actions 停止运行 UI、布局和黄金图测试，删除独立 UI 工作流及仅供 CI 使用的字体定位脚本；本地测试与完整 Harness 门槛保留。Android CI 选择 domain/application/data/presentation 和非布局 Harness 逻辑测试，不将虚拟时间业务测试误判为页面测试。此决定取代此前独立 macOS UI 工作流方案，避免把 CI 覆盖率文件误称完整 Harness 门槛通过。另修复 iOS 打包 lipo 参数顺序：输入文件必须在 -verify_arch arm64 之前，否则文件路径会被解析为架构名称。来源：GitHub Xcode 16.4 错误日志中的 lipo 使用说明及本机 xcrun lipo 检查。


按用户要求，将 Android 与 iOS 发布合并为一个 Mobile release 工作流。共享任务输出同一版本、标签和安装包文件名，逻辑检查只执行一次；Linux APK 与 macOS 未签名 IPA 并行构建，唯一发布任务依赖两端成功，收集两份安装包并生成联合 SHA256SUMS，再发布同一 Release。任一端失败不执行发布，重试同次运行复用标签。保留原 android-release.yml 路径及运行编号连续性，避免新工作流重置 Android 版本码；删除独立 iOS 工作流。替代方案：仅把两个独立发布任务放入同一 YAML 仍会创建两个 Release；复用标签但由两端分别公开会暴露暂缺另一端附件的版本。因此采用唯一汇总发布任务。来源：[GitHub Actions 工作流依赖语法](https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions#jobsjob_idneeds)。继续只发布 ARM64 APK、未签名 IPA，GitHub 不运行 UI 测试。

## 2026-11-27：构建期选择 Vidu 国内或国际环境

来源：Vidu 官方实时版快速开始 https://platform.vidu.com/vidu-stream/doc/s2-avatar/realtime/quick-start 写明默认使用国内环境（api.vidu.cn），可切换海外环境（api.vidu.com），且国内环境用国内 Key、国外环境用国外 Key；官方示例 quickstart.py 的 ENV_BASES 同样只有这两项，HTTP 与 WebSocket 共用同一 base、路径一致。实时版参数页 https://platform.vidu.com/vidu-stream/doc/s2-avatar/realtime/parameters 的能力表写明 Doubao 的 text_msg、text_dialog 为国内不支持、海外支持，session_update 修改 voice 仍不支持，rtc.provider 取值包含 agora。两个站点的音色页内嵌同一份 717 个音色的载荷（ali 56、doubao3 293、doubao2 66、async 302），仅展示语言不同。国际站 service.vidu.com 的官方形象接口于 2026-11-27 匿名读取成功，返回 24 个角色，结构与国内一致、内容为英文，不随 accept-language 变化。

必要性：用户使用 platform.vidu.com 注册的账号，应用三处写死 vidu.cn，“检查连接”向 api.vidu.cn 发送海外 Key 得到 401。新增领域枚举 ViduPlatform（cn/intl），承载接口与信令域名、官方形象目录域名、实时音色目录及 Doubao 文字对话能力，由 `--dart-define=VIDU_PLATFORM=intl` 在构建期选择。未指定时为国内，未知取值在首次读取时抛出 ArgumentError，不静默回落到另一环境。AppRuntime 把同一个平台交给 ViduApi、ViduSignaling、OfficialCatalog 和 CallCoordinator，页面经 ScreenController 读取。HTTP 与目录请求改用平台拼接的绝对地址，使注入的离线客户端也落到对应环境。无新增依赖或原生桥接。

音色：生成器新增 `--platform cn|intl|all`，国际快照写入独立的 voice_catalog_intl_data.g.dart，国内生成文件保持原样。国际目录为 ali→qwen_omni（56 个，ID 与国内一致）与 doubao2→doubao（66 个），元数据取自国际站英文页面。两个 Doubao 目录有 2 个相同 ID，其余互不重叠；不属于当前环境的音色在创建收费会话前拒绝。千问试听沿用按 ID 精确匹配的 ali_media.json，海外 Doubao 只保留 doubao_media.json 中恰好同 ID 的媒体，不猜测链接。默认音色 Serena 在两边的千问目录中都存在，历史 Cherry/Chelsie 的保留规则不变。

能力：豆包的 text_dialog 仅在国际环境放行，国内仍提示不支持；通话中更换音色对两个环境的豆包都继续拒绝。快捷动作（text_action）两边均支持，保持不变。

替代方案：在应用内增加运行时切换，需要同时处理已保存角色、凭证与音色的归属，并改动界面、文案和黄金图，本次不做；直接把域名改成国际版会使国内账号不可用，不采用；注册国内账号可以不改代码，是用户可选的另一条路。

验证：默认构建下原有测试、黄金图与请求域名不变；新增测试覆盖平台解析与未知取值、两套目录及其交集、跨环境音色拒绝、HTTP/信令/官方目录按环境取域名且不向目录服务发送凭证、运行时装配一致性、国际环境豆包文字输入面板与音色列表。带 `VIDU_PLATFORM=intl` 编译可选中国际环境。本次会话没有可用的 Dart MCP，以 CLI 静态分析和 flutter test 代替。离线测试不证明平台接受请求，真实鉴权、音色与收费通话仍需用户在国际版构建上验证。

## 2026-11-27：黄金图基线迁移到当前开发机

来源：用户确认在本机重新生成基线。本机为 macOS 27.2，苹方位于 /System/Library/AssetsV2/com_apple_MobileAsset_Font8，原基线由另一版本的系统字体渲染。未改动的 f2f3f7f 在本机运行时，30 张黄金图全部出现 0.01%～0.18%（48～636 像素）的差异，Android 与 iOS 同名页面数值完全相同，说明差异来自字体渲染而非布局。

处理：test/support/fonts.dart 改为在 com_apple_MobileAsset_Font* 各版本目录中按名称顺序查找 PingFang.ttc，找不到时给出指向 XIAOYU_TEST_FONT 的明确错误；XIAOYU_TEST_FONT 仍然优先，只有 Font7 的宿主取到的文件与原来相同。随后用专门的 golden-update 命令重新生成 test/ui/goldens 的 30 张图，新基线与重新生成前失败用例的 testImage 逐字节一致。新旧对照保存在被忽略的 build/harness/golden-review-20261127（原图、新图、隔离差异、遮罩差异各 30 张），仅供审查，不构成视觉确认。

边界：基线现在对应 macOS 27.2 的苹方与 Flutter 3.50.0；其他系统字体版本的宿主须按 HARNESS.md 重新对照，不能直接比较。GitHub 工作流不运行黄金图，不受影响。替代方案是保留原基线并接受本机 check 长期失败，或放宽比较阈值，均不采用。

## 2026-11-27：Harness 的 analyzer 检查移到独立进程

来源：test/harness/skills_test.dart 的 “CLI emits installed bodies…” 用例在默认 30 秒超时内顺序启动三次 harness 命令行。tool/harness.dart import 了 package:analyzer（只有 check 的分层检查和覆盖率统计用到），每次启动都从源码即时编译它：2026-11-27 在本机实测单次约 22 秒 CPU、峰值内存 1.1 GB，同一命令用预编译 kernel 执行只要 1 秒。当天该用例在完整 check 中两次超时、单独运行三次超时，其余 755 个测试通过；上游没有相关修复。

处理：新增入口 tool/harness/policy_check.dart，调用 inspectProject、coverageResult、executionResult 并输出一行 JSON；tool/harness.dart 不再 import policy.dart，check 通过子进程取得结果。检查规则、判定条件、步骤名称和证据文件不变；子进程失败或没有输出时 policy 与 coverage 记为失败，不会变成通过。实测主脚本启动降到约 3 秒、约 400 MB。

同次修改：ios-permissions 原先只读取 permission_handler_apple.build/Debug-iphoneos/permission_handler_apple.build 下的宏参数，Xcode 27.2 把该模块目录命名为 permission_handler_apple-t.build，步骤因此得到空列表。现改为读取该 target 下所有模块目录的 common-args.resp，新旧命名都覆盖；对宏值的要求不变。

显式超时：修复后该用例单独运行三次均在 8 秒内完成，但在全部测试并发运行时三次冷启动仍超过默认的 30 秒（同日完整 check 再次超时，其余 759 个测试通过）。30 秒是给进程内单元测试的默认值，因此按用户决定给这一个用例显式的 3 分钟预算；断言不变，其余测试保持默认超时。

替代方案：只放宽该用例的超时而不移出 analyzer，命令启动仍然很慢，在较慢的机器上继续临界，不采用；把 policy.dart 拆成有无 analyzer 的两个文件，改动面更大且 coverageResult 本身依赖 AST，不采用。

验证：新增进程内测试覆盖子进程入口的 JSON 输出、参数校验、命令日志首行解析和两种目录命名；harness 自测 54 个全部通过，原超时用例单独运行三次均在 8 秒内完成。子进程入口另在真实项目上手工执行：policy 返回 0 条发现，results 返回覆盖率 92.86%（17 个文件，无低于 60%）以及上次测试日志的执行统计。

## 2026-12-13：改造为托管服务 WithYu

背景：现有产品是“用户自带 Vidu Key、App 直连 Vidu”的开源应用，没有后端和账号。用户确认改造为账号制的托管服务：品牌 WithYu，Vidu Key 只保存在新建后端，用户以邮箱验证码注册登录（内测邀请制），额度由运营后台发放，后端创建通话、代理控制信令、执行看门狗强制挂断，并按 Vidu 实际计费秒数结算；音视频媒体仍由 App 直连声网。完整方案见 `wenyan-server/docs/DESIGN.md`（方案送审稿），本仓库只实现客户端。

决定：

- 账号与令牌：邮箱验证码注册登录，内测仅限受邀邮箱；访问令牌 15 分钟、刷新令牌 30 天且使用即轮换，存系统安全存储；必须登录使用，无游客模式；应用内注销并删除数据。
- 额度：按秒记账、展示为分钟；发起冻结 60 秒，之后每 60 秒冻结 60 秒与可用余额较小者；额度用尽由后端强制挂断；结算以 Vidu billed_seconds 为准，余额不为负，未覆盖秒数由运营方承担；每账号单路通话，全平台并发默认 5，单次上限 60 分钟或 RTC 凭证到期前 60 秒；购买后续接入，首版额度仅由后台发放。
- Vidu Key 归属：Key 只在后端环境配置，App 不输入、不存储、不传输；Vidu 的 HTTP 与信令实现移到后端，客户端只对后端通信，通话初始化握手由后端完成。
- 控制通道：App 连接后端控制代理（帧格式沿用 Vidu，按类型白名单转发），识别带 `from: backend` 的后端事件帧；断线 15 秒内换新通话凭证重连。
- 数据：角色、历史、对话内容以服务端为准、多设备同步，本地 SQLite 只做缓存与草稿；对话内容服务端加密；本地手动备份恢复不再适用。
- 海外与平台：面向海外用户，接入 Vidu 国际版，服务器在新加坡；界面默认简体中文，可切换简体中文 / English / 跟随系统，按设备保存。
- 品牌与标识：Android applicationId 与 iOS Bundle ID 均为 `com.meetwithyu.withyu`，产品品牌 WithYu；首版不迁移 V1 本地数据。
- 仓库策略：本仓库保持 AGPL-3.0 公开，不再合并上游；客户端改动在 `withyu-hosted` 分支进行，不直接推送 `main`（向 `main` 推送会自动发布 APK）。

来源：Vidu 实时数字人 Live 文档（国际版）https://platform.vidu.com/vidu-stream/doc/s2-avatar/realtime/parameters 与国内版 https://platform.vidu.cn/vidu-stream/doc/s2-avatar/realtime/parameters ；官方接入指南 https://github.com/shengshu-ai/vidu-s-api （写明 Key 留在可信服务器、代理控制消息）；Vidu 国际版定价 https://platform.vidu.com/docs/overview/pricing ；Vidu 国际版使用条款 https://platform.vidu.com/docs/terms-and-policies/terms-of-use （允许商用并授权最终用户使用）；Apple 审核条款 https://developer.apple.com/app-store/review/guidelines （3.1.1 内购、4.8 登录方式、5.1.1(v) 应用内注销）。

必要性：官方接入指南要求 Key 留在可信服务器；App 持有 Key 无法执行额度、并发与强制挂断，运营方也无法控制 Vidu 侧成本。账号制是多设备同步、封禁、应用内注销、成年确认与后续收费的前提；音色目录与官方形象改由后端下发后，客户端不再依赖构建期选择平台环境。

替代方案：把 Vidu 的 client_secret 直接交给 App——国际平台文档没有提供该凭证，后端也无法执行额度与看门狗，官方指南亦建议由服务器代理，不采用；保留自带 Key 模式——无法账号化、同步与收费，运营者无法管理成本，不采用。后端语言选择 Rust 是运营者的决定，客户端不受影响。

影响：D-05（Key 由用户输入、App 直连、不自建后端）被取代，技术架构 ADR-01 同步修订；PRD 与技术架构文档按 V2.0 改写，新增 AUTH、QUOTA、END、SYNC、SAFE、UPD 需求。更换包名与 Bundle ID 后安装为全新应用，不覆盖 V1 安装。客户端 V2 尚未实现；真实通话未验证、未获授权，自动化测试全部离线对着假 API 执行，不以本条记录冒充实现证据。

## 2026-12-13：品牌更名为“温言 / Wenyan”

背景：产品自立项名为“小遇 / Xiaoyu”，上条记录的托管服务方案以 WithYu 作为新品牌的工作名，当时只查过域名和应用商店重名。用户从候选名单中选定“温言”，英文名 Wenyan。

决定：

- 用户可见的品牌文字统一为“温言 / Wenyan”：iOS 与 Android 的中英文显示名、麦克风权限说明、应用内 `appName`、`about`、`privacyBody`、启动图主标与 iOS LaunchImage、design.html 标识、README 和各文档的标题及正文。
- 发布产物同步改名：Release 标题与说明使用“温言”，APK 与 IPA 文件名前缀由 `xiaoyu-` 改为 `wenyan-`，只影响之后的 Release。
- 技术标识本次不改：Dart 包名 `xiaoyu` 与 `package:xiaoyu/` 导入、Android applicationId 与 iOS Bundle ID（现为 `com.hsuehly.xiaoyu`，计划值 `com.meetwithyu.withyu`）、iOS `CFBundleName`、本地数据库名、签名文件名 `xiaoyu-release.jks`、`XIAOYU_TEST_FONT`、`Xiaoyu*` 类名，以及 harness 技能 `xiaoyu-harness` 及其技能文件。
- 测试夹具中名为“小遇”的示例数字人是角色名，不是应用品牌，保持不变；这样黄金图只有首页品牌标题一处预期变化。
- 本条取代上条记录中“品牌 WithYu”的表述。PRD 与技术架构文档里的产品名和服务名已同步为温言。

来源：用户 2026-12-13 指令。重名粗查使用 Apple 国区与美区 App Store 搜索接口：未搜到名为“温言”的应用，“Wenyan”只有 1 个不相关的应用。未做商标检索，未查安卓各商店、备案和社交账号名。

必要性：WithYu 的两个自然中文名“与你”“予你”在国区应用商店都已有同名 App；“小遇”由用户决定更换。商标检索和注册仍是上线前的前置事项。

替代方案：沿用 WithYu 或“小遇”，用户不采用。本次不改 Dart 包名和 Bundle ID：改动会使现有安装成为另一个应用，而且新包名依赖尚未确定的域名，留到托管服务的换包名环节一并处理。

影响：`withyu-server` 的仓库名和设计稿仍使用 WithYu；计划包名 `com.meetwithyu.withyu` 基于旧工作名，是否随新品牌调整待用户决定。启动图的“温言”主标是过渡方案，用 Noto Sans SC ExtraBold（SIL OFL 1.1）重排，插画没有重绘，过程见 `assets/branding/README.md`。README 的真机截图仍显示旧名，需要重新截图。

## 2026-12-14：托管账号的会话与接口客户端（只做逻辑）

背景：M2 客户端部分的第一步。页面、导航和自带 Key 的旧逻辑都还没有动。

决定：

- 应用层新增 `AccountSession`：这台设备上唯一的登录，也是唯一接触令牌的地方。它经领域端口 `LoginStore` 读写登录，`SecureLoginStore` 用 flutter_secure_storage 实现这个端口；整个登录存在一个键 `hosted.session` 里。
- 接口客户端 `HostedClient` 先手写（dio），按后端契约文件 `docs/openapi.yaml` 的形状读写。是否改为由契约文件生成，待运营者决定。（已由下方“接口客户端按后端契约生成”一条取代。）
- 服务的地址取自编译期定义 `WENYAN_API_BASE_URL`。域名未定，所以没有默认值；没有地址时每次调用都报 `serviceNotConfigured`，不伪装成网络错误。
- 需要令牌的调用一律经 `AccountSession.authorized`：访问令牌在到期前 30 秒就换新；同时赶到的调用等待同一次换新；服务端拒绝令牌时换新一次并重放一次；换新被拒即清除本地登录并报 `unauthorized`。
- 请求验证码按地址各自计时 60 秒，由应用时钟判断。倒计时的起点交给页面，由页面用真实时钟显示。
- 退出登录先清本机，再尽力通知服务端；通知不到不影响本机。
- 安全存储里读不懂的登录当作没有登录，并清掉。

来源：PRD 的 AUTH-01、03、05、07；后端设计文档 4.1、4.2 节；后端决策记录“登录会话的建模”一条，其中写明同一个刷新令牌提交两次会让后端结束整次登录。

与 PRD 原文的两处出入，PRD 已随之修改：

- AUTH-05 原写“触发限流时展示明确提示”。但后端对被限流的请求返回与正常相同的结果，客户端无从得知。改为客户端自己倒计时，不自动重试。
- AUTH-07 补上“同一时刻只有一个刷新请求”。

替代方案：

- 在 dio 的拦截器里处理 401 并刷新。并发请求会各自触发刷新，难以保证刷新令牌只提交一次，也不便用假时钟测试。
- 把访问令牌、刷新令牌等拆成多个键分开存。更新不是一步完成的，中途失败会留下半套令牌。

验证：`test/application/account_session_test.dart` 26 条、`test/data/services/hosted_api_test.dart` 11 条、`test/presentation/account_providers_test.dart` 2 条，全部对着假服务、假安全存储和假时钟；`check` 通过，新增文件的行覆盖率在 85% 以上。没有连过真实服务端：它还没有可执行入口，发信适配器也按运营者指示搁置。

## 2026-12-14：后端仓库改名为 `wenyan-server`

背景：“品牌更名为温言”一条的影响栏写着 `withyu-server` 的仓库名仍使用工作名；后端当时的决定是等域名确定后再改。

决定：

- 后端仓库的目录名改为 `wenyan-server`，crate 名、Rust 模块前缀、环境变量前缀，以及本地开发数据库的容器、卷、用户名和库名都改用 `wenyan`。改动的明细和验证记在后端仓库的 `docs/DECISIONS.md`。
- 本仓库只改文档引用：PRD、技术架构文档和本记录里指向后端设计文档的路径，由 `withyu-server/` 改为 `wenyan-server/`；PRD 与技术架构文档同时指明接口以后端的 `docs/openapi.yaml` 为准。
- 保留不改：后端方案送审稿正文里的工作名 WithYu（送审时的原文）；本仓库的分支名 `withyu-hosted`；包名与 Bundle ID 仍待域名确定后再定，计划值 `com.meetwithyu.withyu` 没有变。

来源：用户 2026-12-14 的指令“目录名和前缀不等域名现在就改”。

必要性：域名没有时间表，继续沿用工作名会让之后新写的代码、配置和文档不断累积旧名字，改得越晚要改的越多。

替代方案：维持后端原决定，等域名确定后连同包名一并改。用户不采用。

影响：后端仓库还没有提交和远端，改名只是移动本机目录并替换标识符；本地开发库重建为空库，原库里只有测试数据。本仓库的代码里没有写死后端目录名的地方，只有三处文档引用。

## 2026-12-14：接口客户端按后端契约生成

背景：“托管账号的会话与接口客户端”一条里，接口客户端 `HostedClient` 先手写，是否改为按契约生成留待运营者决定。运营者随后指示按契约生成。

选型。下表的结论来自在真实的契约文件上试跑，不是只看文档：

| 候选 | 试跑结果 |
| --- | --- |
| OpenAPI Generator 7.28.0 的 `dart-dio`（官方标注稳定） | 需要 Java 和 32 MB 的 jar。默认的 built_value 方案能用，但不解析错误应答，错误体仍要手写解码，输出里还有两条分析警告。`json_serializable` 选项生成的代码构建失败：它给可选的空字段输出了需要更新语言版本的写法，而自己声明的 SDK 下限更低。`freezed` 选项读不了“空对象”应答 |
| `tonik` 0.11.1 | 纯 Dart，不需要 Java。契约里的每个状态码对应一个带类型的应答，错误码是枚举；契约之外的应答明确分成“没到达”和“读不懂”两类；没有二次代码生成。不足：版本号在 1.0 之前，社区小；中文的分组名要靠配置换成 Dart 类名；不能按次调用传请求头 |
| `swagger_dart_code_generator` 4.1.2 | 只看了文档：基于 chopper，会再引入一套 HTTP 栈，代码生成在应用包内部。没有试跑 |

决定：

- 生成器用 `tonik` 0.11.1，版本在 `pubspec.yaml` 里钉死，它的运行库 `tonik_util` 同样钉死。契约文件另外用 OpenAPI Generator 7.28.0 自带的校验命令校验过，无问题；此前只用脚本做过粗检。
- 契约的副本放在 `contracts/openapi.yaml`，与后端仓库的 `docs/openapi.yaml` 逐字节相同。生成配置在 `tool/api_client/tonik.yaml`。
- 生成的包 `packages/wenyan_api` 是仓库里的独立子包，以路径依赖接入，不放进 `lib/`：生成代码带着自己的分析选项和被压制的检查，按仓库的规则不能出现在 `lib/`、`test/` 下；放进去还会拉低 domain、application、data 的单文件覆盖率。根目录的 `flutter analyze` 会按它自己的分析选项一并检查它。
- `dart tool/api_client.dart` 重新生成，加 `--check` 只核对。重新生成只替换或删除能确认是生成器写的文件：新鲜输出里的、首行带生成标记的，以及 `pubspec.yaml`、`analysis_options.yaml` 两个配套文件。包里别的文件原地保留并提示，因为悄悄删掉别人手写的文件不可接受。写完再核对一次，仍有出入时返回 65。
- harness 的 `check` 增加 `generated-api` 一步，在临时副本里运行 `--check`。手改生成文件、改了契约没有重新生成、包里多出文件，都会失败。
- 改了一处 harness 的依赖策略，这是它的决定记录。那条策略原本拒绝一切带 `path` 或 `git` 来源的依赖，没有例外，`check` 因此在策略一步失败。现在允许且仅允许 `wenyan_api` 以仓库内的相对路径接入；git 来源、仓库外的路径、既带 `path` 又带 `git` 的写法，以及任何其他包的路径依赖照旧失败，两个方向都有测试。改它而不是绕开它：那条规则要防的是第三方的本地副本，而生成的包是本仓库自己的代码。绕开的办法是把包放进 `lib/`，但那要在分析选项里排除整个目录，还要把生成代码重新格式化，改动更大也更不透明。
- `HostedClient` 改成生成客户端之上的适配层：按令牌取连接，把生成的类型转成领域对象，把应答归为应用的失败。路径、请求体和应答的形状都来自契约。
- 生成客户端不生成鉴权代码，也不支持按次调用传请求头，所以适配层维护连接：不带登录的调用共用一条；需要令牌的调用用当前访问令牌专用的那条，令牌变化时关闭旧的、换一条。进行中的请求会跑完，新的请求不会落在已关闭的连接上。
- 领域层不再解析服务的应答。`Quota.fromJson`、`AppConfig.fromJson` 和接收登录用的 JSON 解析都删了；`HostedTokens` 与 `Account` 的 JSON 读写只用于在本机保存登录。
- 契约里的错误码枚举开了 `unknown` 一档。

与手写时不同的四处行为：

- 没有名字的 401。以前报 `unauthorized`，会结束本机登录；现在，服务端答了但读不懂是 `protocol`，应答不是约定的形状（空应答体、非 JSON）是 `network`。只有具名的 `unauthorized` 才结束登录。
- 某个接口在契约里没有的状态码。以前只要应答体里有 `error` 就按名字报告，比如 `/v1/me` 返回 404 报 `notFound`；现在归为 `network`，因为契约里的 `/v1/me` 没有 404。
- 这个版本不认识的错误码。以前原样当作错误码；现在是 `unknown`。
- 签名时没给设备名。以前省略这个字段；现在按契约的默认值发送空串。后端对两者同等对待。

来源：用户 2026-12-14 的指令“按契约生成”。`tonik` 的官方文档（pub.dev 页面，以及 GitHub 仓库 `t-unit/tonik` 的 `docs/configuration.md`、`docs/authentication.md`）；OpenAPI Generator 的 `dart-dio` 生成器文档。

必要性：手写时，线上格式的知识在契约文件、适配器和领域层的 `fromJson` 里各有一份，靠人保持一致；生成的客户端让契约成为唯一来源，契约一变，对应的 `switch` 就因不再穷尽而编译失败。

替代方案：

- 继续手写。见上。
- OpenAPI Generator。除了上表的不足，每次重新生成都要有 Java，harness 的离线副本也要有。
- 把生成的包放进 `lib/`。见上。
- 命令用 `dart run tool/api_client.dart` 启动。实测它会先构建整个依赖图的原生资产（`sqlite3` 要联网下载预编译库），在干净的副本里直接失败，离线环境和 CI 也会如此。`dart run tonik` 和直接执行脚本都不触发，所以命令一律写成 `dart tool/api_client.dart`。
- 让 `check` 直接调用生成函数，而不是在副本里运行命令。在副本里运行，核对的才是提交的内容本身，与 l10n、Drift 的现有做法一致。

影响与风险：

- 生成器的版本号在 1.0 之前。升级要显式进行：改版本、重新生成、审阅差异。
- 应用多了一个运行时依赖 `tonik_util`，外加生成包声明、但这次的模型没有用到的 `big_decimal`；原有的包版本一个都没变。新增的包里，`tonik` 系列、`big_decimal`、`change_case` 是 MIT，`charset` 是 Apache-2.0，`code_builder` 是 BSD。
- 契约连同其中的说明文字进入公开的客户端仓库。客户端保持公开是既定的策略，安装包里本来也带着这些内容；但一份规整的契约文件让编写第三方客户端更容易。这一点提请运营者知悉。
- 生成的输出保持生成器原样，不再格式化。CI 的格式检查不覆盖 `packages/`。
- 重新生成不会删除别人放进包里的手写文件，所以那样的文件要自己处理；在处理之前 `--check` 一直失败。

验证：`test/harness/api_client_test.dart` 14 条，覆盖比较与重新生成的规则和命令的退出码，并在真实仓库上运行一次核对；`test/data/services/hosted_api_test.dart` 19 条，对着假连接核对七个接口发出的方法、路径、请求体和鉴权头，以及应答与失败的归类；harness 自测共 70 条通过。另在仓库外的副本上演练了手改生成文件、契约变更、包里放入个人文件、契约损坏四种情况。没有连过真实的服务端。整体验证以 harness 的 `check` 记录为准。

## 2026-12-15：客户端界面改为托管账号

背景：M2 客户端的界面部分。此前已有 `AccountSession` 和生成的接口客户端，页面、导航和自带 Key 的界面还是 V1 的。界面按 design.html 的现有设计语言实现，没有引入新的组件库。

决定，按主题分：

语言

- 默认简体中文，不跟随系统；可选 简体中文 / English / 跟随系统，按设备保存。偏好是领域里的枚举 `LanguagePreference`，存在本机 settings 表的 `language` 键，值为 `zh`、`en`、`system`；读不出或不认识时按 `zh`。把系统语言列表解析成界面语言的规则是纯函数 `resolveLanguage`：按顺序取第一个 zh 或 en，都没有时回退 en。
- 当前偏好由 Riverpod 的 `Notifier` `LocaleController` 持有，选择即生效并写入存储。只有“跟随系统”时 `MaterialApp` 才不指定 `locale`。
- 语言页是独立路由 `/language`，从设置和登录页都能进：还没登录的人也要先看得懂登录页。
- 启动时的兜底页固定用中文：那时存储还没打开，读不到偏好。

登录页与路由

- `/login` 是受邀邮箱、验证码、获取验证码和登录。页面写明内测期间仅限受邀邮箱。邮箱格式先在本机校验，不合格不发请求。
- 60 秒倒计时：会话按地址记下上次请求的时刻（`AccountSession.codeRequestedAt`），各地址各算各的；页面用真实时钟算出还剩几秒，倒计时组件 `ResendCountdown` 自己持有一个每秒的定时器，只重绘自己，时间到了通知页面换回按钮。不自动重试。
- 路由守卫是纯函数 `guardPath(path, signedIn)`，接在 GoRouter 的 `redirect` 上；`refreshListenable` 接一个随登录变化的监听对象，登录一变就重新判定当前位置。未登录只能停在 `/login` 和 `/language`；已登录进 `/login` 会被送回首页。

登录状态的展示

- `accountStateProvider` 由流 Provider 改成同步的 `Notifier`：`build()` 直接返回会话当前的状态，再订阅它的变化。改的原因是实测发现 Riverpod 3 会暂停无人监听的流的订阅。用流展示登录状态有三个毛病：首帧是加载态；按账号选取时，首屏会把额度问两次；页面直接读容器时，等它出值的写法永远等不到。登录状态本来就是同步可得的，不该为它多一层异步。

额度

- `quotaProvider` 只在账号变化时重新读取；没有登录时直接报 `unauthorized`，不发请求；一通通话结束后重新读取；账号管理页每次打开也重新读取，除非正在读取。重新读取期间旧答案留在原位；换了账号则不显示旧答案（`shownSeconds` 只认已经拿到的那一份数据）。
- 显示单位是分钟，最多一位小数，向下取整（`minutesShown`），不把秒数进位成比实际更多的分钟。读不到就不显示数字。没有购买入口，页面写明额度由运营发放。

页面

- 我的：头像下面是账号的昵称，没有昵称时是邮箱。名字下面是通往账号管理的宽玻璃入口，位置与样式沿用 design.html 里“账号设置”那一行，右侧的小胶囊显示剩余分钟。
- 账号管理（`/account`）取代 V1 的账号设置：头像、昵称、有昵称时另示邮箱、剩余额度与说明、退出登录。退出前弹确认框并说明只退出这台设备；退出后由路由守卫送回登录页。
- 设置页去掉账号那一行：账号从“我的”进，而设置页不需要登录就能看。
- 两页共用头像 `BrandAvatar`。宽玻璃入口做成通用控件 `AppEntry`，大字号时说明文字放到标题下面。

去掉自带 Key

- 删除 V1 的 `AccountScreen`，以及 `ScreenController` 的 `checkKey`、`saveAccount`、`clearKey`、`remembered`、`hasCredentialProfile`、`nickname()`。
- 删除 17 条只服务于自带 Key 的文案。失败码 `missingKey` 的文案改为“此功能当前版本还不能用。”：这个版本没有任何途径输入 Key，直连平台的操作（通话、云端形象）都走不到，这句话对用户是实情。码名暂时保留，它写在数据层和多处测试里；M3、M4 把这些路径换成服务端的路径时一并改名。
- 首页点角色时，没有可用的平台凭证就提示上面这句话并留在首页，不再跳到账号页。
- “关于数据”改为如实描述这个版本：登录时发送邮箱和验证码；角色、对话和设置只在本机；还不能通话，不向 Vidu 发送用户数据。删除角色的提示不再提云端形象、知识库和记忆。

托管版不再读旧 Key

- `AppRuntime.open()` 不再调用 `CredentialRepository.load()`。核对未确认通话的两处（启动时的 `reconcileKnownCalls` 和历史页的 `reconcile`）只用内存里的当前凭证，不再按 id 去安全存储里取。结果是这个版本里应用从不持有 Vidu Key，也就不可能发送它。
- 旧版本留在安全存储里的 Key 不读也不删。V2 是新应用，不迁移旧数据（PRD UPD-04），正常情况下不会有；包名确定之前如果覆盖安装，要不要主动清除，待定。
- `CredentialRepository` 的 `load`、`forId`、`save`、`clear` 还留在数据层，应用代码已经不用。它们和 Vidu 直连的数据层一起，在 M3、M4 换成服务端路径时删除。
- `AppRuntime.open()` 多了两个可注入的存储参数（`secure`、`openStorage`），只为了让“不读旧 Key”能在测试里验证；生产入口的调用方式不变。

没有做的（契约里没有对应接口）

- 修改昵称、注销账号、成年确认、额度与用量明细：等后端接口，计划在 M4～M6。账号管理页因此没有编辑入口。

来源：PRD 的 AUTH-02、05、07、11，QUOTA-01、10，L10N-01～03，D-05、D-12，UPD-04；design.html 的“我的”一屏；AGENTS.md 里玻璃的使用范围和局部刷新的规则；技术架构文档 3.2、8、20.1、22、23 节，其中 23 节写明“不为客户端绕过后端直接访问平台能力留任何路径”。

与原有测试的关系。下面改的是编码了旧需求的测试，不是为了让测试通过而删掉它们：

- “我的只在设置里露出账号设置”和“未配置 Key 时首页对话跳到账号设置”所描述的行为，被 PRD 的“我的页有账号管理入口”和“应用内不再有 Key”取代，改写成新的行为。
- “我的”页显示“本地个人资料”的三处断言，改为显示账号名。
- “刷新被拒即回登录页”一条原来先断言停在首页，再手动发起一次需要令牌的调用。现在应用一打开就会为“我的”页读额度，所以这一条改为直接断言结果。
- 布局矩阵的键盘用例里，账号页上要够得着的操作由“保存”改为“退出登录”；登录页的键盘用例此前误用了已登录的夹具，一并改正。

替代方案：

- 保留 V1 的账号页，只把 Key 一栏藏起来。那样还留着一条通往平台凭证的路，与 D-12 相悖。
- 旧 Key 继续可用，只是没有界面。那样额度显示的是服务的账，通话却走用户自己的 Key，两边对不上，也违反“不留绕过后端的路径”。
- 额度只在账号管理页显示。design.html 在“我的”的那个位置放的就是账号入口的状态，换成剩余分钟更贴近原设计。
- 打开账号管理页时不重新读取。运营发放额度之后，用户要重启应用才看得到。

影响与风险：

- `missingKey` 的码名和文案暂时对不上，见上。
- “关于应用”仍是“温言 · 接入验证版”；通话确认、历史用量、创建结果未知等文案仍按直连平台写成。这些路径这个版本走不到，留到对应的里程碑一起改。
- 编辑页里“知识库 · 暂未接入”和“记忆保存在 Vidu 云端”的文案没动，属于 M3（角色与形象）。
- 配置下发（最低版本、强制升级）还没有接到界面上，不在这次任务里。
- “我的”页始终挂在首页里，所以每次启动都会读一次额度；访问令牌过期时也因此在启动时换新，换新被拒就直接回到登录页。
- 新增的通用控件 `AppEntry` 目前只有一个使用处。

验证：全部对着假服务、假安全存储和假时钟，没有连接过真实服务端。

- 全量单元测试 888 条通过。
- 这次新写和改写的测试共 59 条：`language_test`（domain）3、`hosted_account_test` 1、`locale_controller_test` 2、`route_guard_test` 2、`runtime_test` 4、`account_providers_test` 2、`quota_test` 5、`controllers_test` 1、`language_test`（ui）3、`sign_in_test` 10、`login_gate_test` 4、`account_ui_test` 6、`account_management_test` 8、`words_test` 3、`widget_test` 5。
- 其中 11 条写下的当时就是通过的，没有先看到它失败：`sign_in_test` 的“倒计时只重绘倒计时”“正确的验证码登录成功”“连不上服务”“从登录页换语言”“换新被拒”，`account_ui_test` 的“没有昵称时显示邮箱”“读不到时不显示数字”“新账号显示 0 分钟”，`account_management_test` 的“没有昵称时只显示邮箱”，`quota_test` 的“按分钟显示”和“为已登录的账号读取额度”。
- 黄金图经 `golden-update` 更新。“我的”一页前后对照：名字由“本地个人资料”变为账号昵称，多出玻璃账号入口和剩余分钟胶囊，历史列表随之下移，其余不变。新增登录、语言、账号管理三页，以及登录、账号管理两页的大字图。
- 布局矩阵多出登录、语言两页，共 440 条通过。
- `integration_test/offline_smoke_test.dart` 改成已登录起步，并把两处旧断言换成新页面。它需要设备，没有执行。
- `check` 与双端构建的结果以 harness 的报告为准。

## 2026-12-16：依赖任务“接口客户端按后端契约生成”经用户授权结办

该任务的 `check` 与双端构建均已通过，真机测试没有跑：任务期间始终没有连接手机。用户明确授权结办，原话：“同意结办依赖任务，android真机已连接”。

决定：按已完成结办。`device.android`、`device.ios` 在这个任务的报告里仍是未验证，没有记成通过。依据：那次改动只涉及纯 Dart 依赖，离线测试与双端构建通过。真机证据在之后的任务里，用接上的设备补。

## 2026-12-16：并回后的三项收尾决定

来源：用户在 2026-12-16 对三项收尾问题的答复。界面改动已于 2026-12-16 从工作副本并回本目录。

- **“关于应用”改为“温言 · 内测版 / Wenyan · Beta”。** 原文是“接入验证版 / Integration preview”，接入验证已经做完，这个说法不再贴切。替代方案是保留到正式发布前再统一改，用户没有选。只改 ARB 的 `about` 一个词条，本地化文件用 `flutter gen-l10n` 生成；设置页没有黄金图，不涉及黄金图更新。
- **旧版本留在安全存储里的 Vidu Key 保持不读也不删。** 清除不可恢复，而包名与覆盖安装的方案还没定（PRD UPD-04：V2 是新应用，不迁移旧数据）。等包名确定、确认会覆盖安装时再单独处理。托管版启动时不读它的依据见“客户端界面改为托管账号”一条（PRD D-05、D-12）。
- **配置下发（最低版本、强制升级，PRD UPD-01）不并入这次收尾。** 另开一个任务，测试先行。在此之前，M2 里它仍是未完成项。

验证：`test/ui/words_test.dart` 新增两条，中文、英文各一条，都从设置页读文案，先红后绿。此后的 `check`、双端构建与 Android 真机测试见 harness 报告；iOS 没有设备，仍是未验证。

## 2026-12-16：启动图测试改为等到初始化开始

`test/app/bootstrap_test.dart` 原先固定等 100 毫秒真实时间让启动图预加载，再断言 `initialize` 已被调用一次。机器负载高时（实测 1 分钟负载 42，来自桌面应用）图片来不及加载完，断言得到 0：完整 `check` 失败 1 次，单独运行 3 次失败 1 次。这条测试和被测的 `XiaoyuBootstrap` 都不是这次任务改的。

决定（用户指示“修”）：断言一条不变，把固定等待换成 `waitForInitialization`：每 100 毫秒检查一次初始化是否已开始，最多等 10 秒。同文件三处用同一种写法的地方一并改了。被测代码没有改动。

对照：用 `taskpolicy -b` 把测试进程降到后台优先级来模拟慢机器，修改前 4 次里失败 1 次（同一条断言），修改后 4 次全过；不节流时修改后连跑 10 次全过。

## 2026-12-16：iOS 用模拟器验证，界面任务经用户授权结办

来源：用户在 2026-12-16 的三条指令：“ios用模拟器验证”，“提交；界面任务结办；删除副本目录”，以及对“iOS 模拟器连续失败时怎么结办”的答复“照实记为未通过并结办”。

- **iOS 的设备证据来自模拟器，结办时没有通过。** 没有 iPhone，用户指示用模拟器验证：iPhone 17（iOS 27.2），harness 的身份记录里是 `emulator: true`。离线集成测试在源码摘要 `909ce4424a` 上通过过一次（运行目录 `build/harness/runs/1797398835718004`，23 张页面截图一并留存；更早一次因为冷构建超过 5 分钟上限被记为阻塞）。加上这条记录之后（摘要 `4f031eb136`，代码没有变），同一个测试在模拟器上连续三次失败在同一处：`integration_test/offline_smoke_test.dart` 第 273 行，`expect(initializationStarted, isTrue)`。原因是那里只等界面没有新帧要画就断言初始化已开始，而启动图是真实加载的，机器负载到 40 至 60 时图片来不及加载完。这一行不是这次任务改的；这个对机器速度的依赖还在，没有修。用户决定照实记为未通过并结办，所以 `device.ios` 在结办时不是通过。`docs/HARNESS.md` 写的是“device 必须指定已连接手机”，用模拟器是用户明确指令下的例外；模拟器本来也代替不了真机的权限弹窗、音视频和耗电。Android 那一项是真机（Redmi K30 5G）。
- **界面任务（M2 客户端界面）按已完成结办。** 对 `ui` 类任务，`visualReview`、`glassRefraction`、`realVideoComposition` 在 CLI 里写死为 unverified（见 `tool/harness.dart`），`finish` 不会放行，结办时间由助手按用户授权写入。结办时的状态：`code`、`build.android`、`build.ios`、`device.android`、`skillLoading` 通过；`device.ios` 未通过（模拟器，见上）；`visualReview`、`glassRefraction`、`realVideoComposition`、`mcpEvidence`、`skillApplication` 未验证。没有把任何一项记成超过实际的通过。助手看过模拟器上的三张截图（账号管理、“我的”、设置），不算用户做的视觉审查。
- **这个任务里没做完、另作安排的**：配置下发（PRD UPD-01，用户决定单开任务）；换包名与品牌（等域名和包名定下来）；集成测试第 273 行对机器速度的依赖（修法与 `test/app/bootstrap_test.dart` 相同：等到初始化开始再断言，断言不变）。

结办前的 `check`、双端构建与 Android 真机测试见 harness 报告。

## 2026-12-16：集成测试启动图断言改为轮询等待，任务经用户授权结办

`integration_test/offline_smoke_test.dart` 原先只 `pumpAndSettle`（等界面没有新帧）就断言 `initialize` 已开始（修前第 268、273 行），机器负载高时启动图还没加载完，断言得到 false：这正是上一条记录里 iOS 模拟器连续三次失败在第 273 行的直接原因。修法（用户拍板）与 `test/app/bootstrap_test.dart` 的 `waitForInitialization` 相同：每 100 毫秒轮询一次初始化是否已开始，最多 10 秒（`tester.runAsync` 真实时间延迟），之后再 `pumpAndSettle`；断言 `expect(initializationStarted, isTrue)` 一字未改。全文件只有这一处这种写法（`initializationStarted` 仅在第 274-288 行一处），没有其他位置要改。被测代码（`lib/`）零改动，`git diff` 只有该测试文件 +16/-1。

验证：`dart analyze` 无问题；`check` 全过（报告 `build/harness/runs/1797406124002857`，含 format、analyze、generated 一致性、全部必测测试与覆盖率）；双端构建通过（`build/harness/runs/1797406387014636`）；Android 真机 Redmi K30 5G 上 harness device 流程跑 `integration_test/offline_smoke_test.dart` 两次通过——普通优先级一次（`build/harness/runs/1797405780552784`）、`taskpolicy -b` 把测试进程降到后台优先级再跑一次（`build/harness/runs/1797405939686653`），两次日志均为 "All tests passed!"。设备一项按任务指令取"Android 真机或 iOS 模拟器"其一，本任务用真机；`device.ios` 照实记未验证。

结办依据：用户于 2026-12-16 授权（仅限本运行、仅限可核验验收全部通过的 ui 类任务）由助手写入结办时间。`finish` 门控对 ui 类任务结构性不可通过：`tool/harness.dart` 第 804-806 行把 `visualReview`、`glassRefraction`、`realVideoComposition` 写死为 unverified，第 865-866 行只在 `ready` 为真时写 `completedAt`，与 M2 结办记录所述一致。结办时的状态：`code`、`build.android`、`build.ios`、`device.android`、`skillLoading` 通过；`device.ios` 未验证；`visualReview`、`glassRefraction`、`realVideoComposition`、`mcpEvidence`、`skillApplication` 未验证。没有把任何一项记成超过实际的通过。改动留在工作副本，未 git commit。

## 2026-12-16：版本门控的版本号来源与降级策略（UPD-01）

实现 PRD UPD-01 的客户端版本门控时，需要拿到"当前构建的版本号"。决定用官方 `package_info_plus`（pubspec 固定 `10.2.2`，该版本本就是依赖树中的传递依赖；声明为直接依赖后，`pubspec.lock` 仅该包条目的依赖类别由 transitive 变为 "direct main"，解析结果不变——版本号 10.2.2 与 sha256 均未变，对照 `git diff pubspec.lock` 仅此一行）。

依据：Flutter 构建时把 pubspec 的 `version: 0.1.0+1` 注入 iOS `CFBundleShortVersionString` 与 Android `versionName`，`PackageInfo.fromPlatform()` 读到的正是商店页面显示的同一个号，单一事实来源在 pubspec，不会与构建产物漂移。替代方案 `--dart-define` 构建注入被否：每个构建入口（本地、CI 的 Release 工作流）都得记得传参，漏传时版本号为空且门控会静默失效（fail-open 方向危险），而平台已有的版本号无需任何注入。`BuildNumber`（`+1` 后缀）不参与比较，按契约阈值只有三段式版本号。适配层 `lib/data/services/app_version.dart` 把"平台不回答"收敛为空字符串（不可读的版本不设门），`UpdateGate` 只捕 `AppFailure`（`lib/application/update_gate.dart` 的 `_refresh`）。

降级策略（均有测试）：当前版本号或阈值解析失败 → 不设门（`test/domain/version_gate_test.dart`）；config 拉取失败 → 状态维持原样不阻断（PRD §21"后端不可达提示网络"，`test/application/update_gate_test.dart`）；强制升级页只显示两个版本号与"重新检查"，不伪造下载入口（契约 `AppConfig.app` 只有 `min_version`/`force_update_version`，无商店地址字段，`contracts/openapi.yaml` 第 356-374 行）。阈值全部来自服务端 config，客户端未写死任何升级策略；`0.0.0` 依契约表示"暂不限制"，由比较语义自然得出，无需特判。

验证：全量 `flutter test` 929 通过（新增 39 项：`test/domain/version_gate_test.dart`、`test/application/update_gate_test.dart`、`test/data/services/app_version_test.dart`、`test/ui/update_gate_test.dart` 合计 39，其中 domain 22、application 12、data 2、ui 3；先写测试确认红——实现缺失时三个文件编译失败——再实现到绿）；`flutter gen-l10n` 通过；`dart analyze` 无问题。

## 2026-12-16：UPD-01 版本门控任务结办记录（ui 类门控结构性不可通过，经本运行用户授权）

任务"实现配置下发的客户端版本门控（UPD-01）"（harness kind logic，开始于 2026-12-16T07:42:59Z）的可核验验收全部通过：39 项新测试先红后绿（实现缺失时 test/domain/version_gate_test.dart、test/application/update_gate_test.dart、test/ui/update_gate_test.dart 三文件编译失败为红；实现后全绿，连同 test/data/services/app_version_test.dart 合计 39 项），全量 `flutter test` 929 项通过，`flutter gen-l10n` 通过，`dart analyze` 无告警。证据（终版源码树上各跑一轮全过；文本随记录更新，最新一轮以 `build/harness/summary.json` 与最新 runs 报告为准）：`check` 全过（含 format、analyze、generated 一致性、测试与覆盖率；首轮 skill-routing 因改动范围扩大未重载技能而失败，按仓库规则重跑 `skills --load` 后全过），其中一轮报告 `build/harness/runs/1797410247149547`；双平台 `build` 全过，其中一轮 `build/harness/runs/1797410434897234`；harness device 流程在 Redmi K30 5G 真机（其中一轮 `build/harness/runs/1797410504495482`）与 iPhone 18 Pro 模拟器 iOS 27.2（其中一轮 `build/harness/runs/1797410617037699`，约 4 分钟完整离线流程、24 张截图）均通过，`device.ios` 的证据是模拟器，照 harness 实际记录，不夸大为真机。

`finish` 门控对本任务结构性不可通过：`tool/harness.dart` 第 803-806 行把 `visualReview`、`glassRefraction`、`realVideoComposition` 在改动含 `lib/ui/` 时写死为 unverified，第 865-866 行只在 `ready` 为真时写 `completedAt`。最终状态：`code`、`build.android`、`build.ios`、`device.android`、`device.ios`、`skillLoading` 通过；`visualReview`、`glassRefraction`、`realVideoComposition`、`mcpEvidence`、`skillApplication` unverified。没有把任何一项记成超过实际的通过。

结办依据：本运行内用户已授权（dwfq-efd9c3dc-1 答复，要点"授权结办"）——对可核验验收已全部通过、只剩门控写死为 unverified 项的 ui 类任务，由子代理写入 completedAt 结办，状态照实记录。待办照实保留：`visualReview` 保持 unverified——新增的升级阻断页与可关闭升级提示尚未经用户视觉审查，模拟器截图仅助手过目，不算用户审查；用户下次查看界面时可对照 `build/harness/device-screenshots/` 的最新截图。改动留在工作副本，未 git commit。

## 2026-12-16：注销账号被后端契约缺口阻塞（AUTH-10 暂缓，不伪造接口调用）

背景：PRD 把"注销账号"列为 P0（§4 第 99 行"退出与注销"、§7 AUTH-10 第 189 行"应用内提供注销账号并删除数据"、§10 SYNC-03 第 237 行、§11 SAFE-08 第 253 行、验收标准第 537、547 行），§22.3 第 505 行的接口映射也写着 `DELETE /me`（注销）。实现前复核契约发现该端点不存在，决定暂缓客户端实现并如实记录，不在生产代码伪造接口调用，也不单方面往契约里加端点。

证据（2026-12-16 复核，全部当场读过）：

- `contracts/openapi.yaml` 全部路径恰好 7 个（第 22、51、87、126、151、168、186 行）：`/v1/auth/codes`、`/v1/auth/tokens`、`/v1/auth/refresh`、`/v1/auth/sessions/{id}`、`/v1/me`、`/v1/config`、`/v1/quota`。没有任何"删除账号"路径。
- 唯一的账号域 DELETE 是 `/v1/auth/sessions/{id}` 的 `signOut`（第 128-129 行），其描述（第 131-133 行）是"结束当前设备上的一次登录……其他设备上的登录不受影响"——这是退出登录（单会话登出），不删除账号与数据，不是注销。
- `/v1/me` 只有 `GET / getAccount`（第 151-167 行）。PRD §22.3 期望的 `PATCH /me`、`DELETE /me` 都不在契约里。
- 在 `contracts/openapi.yaml`、`packages/wenyan_api`（生成的接口客户端）与 `lib/` 全文检索 `deleteAccount`、`注销`、`delete_account`、`deactivate`，均无结果（含生成文件）。客户端不存在可调用的注销接口。

必要性：契约副本与后端仓库 `wenyan-server` 逐字节相同（见 2026-12-14"接口客户端按后端契约生成"一条），后端不在本仓库；客户端单方面加端点既造成契约漂移，调用也必然失败。伪造调用更不可接受：用户会以为账号与数据已永久删除，实际后端账号仍在，与 AUTH-10"注销前明确确认范围"的承诺直接冲突。所以客户端能做的只有退出登录（signOut 已实现），注销必须等后端。

替代方案（已否决）：

- 在契约里补 `DELETE /me` 再生成客户端。否决：契约的事实来源是后端，客户端仓库单方面改契约等于编造不存在的服务能力。
- 复用 `signOut` 冒充注销。否决：语义是会话登出，账号与云端数据不受影响，冒充会让用户数据暴露在被期待已删除的账号下。
- 先做 UI 骨架调用一个假端口。否决：为不可达的后端能力引入死代码与假成功路径，比没有入口更危险；等端点落地后按现有分层接入即可（见下）。

后续接入路径（后端补端点后）：`contracts/openapi.yaml` 更新 → `dart tool/api_client.dart` 重新生成 `packages/wenyan_api` → `HostedClient` 适配层加注销方法（沿用现有令牌连接管理）→ application 控制器发起命令并在成功后清本地会话回登录页（沿用 AUTH-07 刷新被拒即清登录的既有路径）→ 账号管理页加危险区入口与短确认弹窗（玻璃按钮与短确认弹窗用 `liquid_glass_easy` 公开 API，其余组件用 Flutter 自带）→ 文案进 `app_zh.arb`/`app_en.arb` 后 `flutter gen-l10n`。

影响：PRD"当前阶段"状态行已注明该阻塞；AUTH-10、SYNC-03、SAFE-08 的验收在端点落地前无法完成，属外部依赖，不是客户端实现缺陷。本次只改 `docs/DECISIONS.md` 与 `docs/PRD.md` 两个文档，无生产代码改动。

验证：以上契约与 PRD 行号均为本条记录当日当场读取与检索的结果；文档任务无代码、无测试门控，以 `dart run tool/harness.dart check` 通过为准。

## 2026-12-16：版本门控竞态与解析健壮性的复审修复（UPD-01 后续）

独立复审第 1 轮对 UPD-01 实现提出三处问题，逐条修复如下。

- **reset 后晚到 config 响应套上旧账号裁决（`lib/application/update_gate.dart`）。** 原实现里 `refresh()` 把在途检查的完成回调写成无条件 `_checking = null`，`_refresh` 完成时也无条件 `_set(next)`：登出瞬间 config 还在途时，晚到响应会给已清空的状态（或刚登录的新账号）套上一个账号的裁决，且旧检查的完成回调会把新检查的"在途"槽提前清空，破坏"并发 check 只拉一次 config"的去重。修复：给门控加登录世代计数（`_logins`），检查在创建时记下自己的世代，`reset()` 让世代加一并清空在途槽，响应落地时世代不符即丢弃；完成回调改为仅当在途槽仍持有本检查这个 future 时才清空。新增两条回归测试（晚到响应不落状态、旧检查不占用新检查的去重槽且新登录以自己的答案为准），修前红（晚到响应把 forced 裁决套回清空状态）、修后绿。
- **超大数字段解析溢出抛异常（`lib/domain/version_gate.dart`）。** 原实现 `tryParseVersion` 对 `"999999999999999999999999"` 这类段在 `int.parse` 处抛 FormatException（超出 64 位整数），与自身"读不了的版本返回 null、读不了的阈值不设门"的 fail-open 契约矛盾，且 `updateVerdict` 不捕获，异常会以未处理异步错误漏到 `unawaited(gate.refresh())` 与"重新检查"按钮。修复：段内改用 `int.tryParse`，溢出与不可读同样返回 null。新增回归测试（`tryParseVersion` 溢出返回 null；阈值溢出与当前版本溢出均不设门；`compareVersions` 对溢出段仍按其自身契约抛 FormatException），修前红（复现 `FormatException: Positive input exceeds the limit of integer`，`lib/domain/version_gate.dart:24`）、修后绿。
- **决策条目与 `pubspec.lock` 实际变化相抵（本文档上一条 UPD-01 记录）。** 原文写"`pubspec.lock` 无扰动"，而该任务实际把它从 transitive 改为 direct main。按复审建议改述为"仅依赖类别由 transitive 变为 'direct main'，解析结果不变"；对照依据：`git diff pubspec.lock` 全部变化恰为该一行，版本号 10.2.2 与 sha256 未变。

验证（本轮当场执行）：`flutter test test/application/update_gate_test.dart test/domain/version_gate_test.dart` 先红后绿（终态 40 项全过，新增 6 项：命名用例 5 条与 compareVersions 坏值循环加溢出串一条）；全量 `flutter test` 935 项通过；`dart run tool/harness.dart check` 结果见本轮任务报告。改动留在工作副本，未 git commit。

## 2026-12-16：M3 离线可做部分——角色域切托管端口的域/应用/数据三层与测试缝

范围：只做 domain/application/data 三层与离线测试，不改 lib/ui、l10n、contracts/ 与 packages/wenyan_api。依据：PRD §13.1/§22.2（`docs/PRD.md:266-299`、`:485-498`）、`docs/BACKEND_CONTRACT_PROPOSAL.md` §2（同日整理的契约缺口提案）、`wenyan-server/PLAN.md` §7/§8。

决定与理由：

- **域模型并行新增，不替换旧 Character**。`lib/domain/hosted_character.dart` 新增 `HostedCharacter`（§13.1 七字段 + `revision` + 服务端 ID 语义，无 credentialId/memory）、`CharacterDraft`/`CharacterPatch`、`AssetStatuses`（服务端四词 + 本地工作状态词汇）与发送前校验。旧的 `lib/domain/models.dart` Character 保留：`lib/ui/account_editor.dart` 仍读 `c.memory` 与 `credentialId`（第 478-485、106、202 行），去掉字段必然牵出 UI 改动，属"待 UI"后续项；wire 形状逐字段标注"契约落地后复核"。
- **端口扩展走 HostedApi，真实适配器显式拒答**。`lib/domain/hosted_ports.dart` 新增 characters/avatars/officialCharacters/voices 十个方法与 `HostedSession`（accountId + authorized）。`lib/data/services/hosted_api.dart` 对新方法统一抛 `AppFailure('contractPending')`：契约未落地（`contracts/openapi.yaml` 仍只有 7 条路径）时不能伪造任何服务端答案，也不能让调用静默走错。替代方案（独立端口接口拆分）否决：任务要求"在 HostedApi 端口上新增方法签名"，且拆分会造成两个并列端口。
- **Drift schema v2 只增表不改旧表**。`HostedCharacters` 表（accountId+服务端 ID 复合主键，含 revision/imageId/imagePath/资产状态等列；`imagePath` 是 PRD §13.1"头像与原图保存 App 私有目录副本"的本地投影）与旧 `Characters` 表并存，迁移只 `createTable`，v1 数据原样保留——旧版本仓库仍由 V1 栈读写，删列会破坏现役 UI。迁移测试用 sqlite3 直连按 v1 精确 DDL 建库再升级（`test/data/local/hosted_schema_migration_test.dart`）。
- **新增 `sqlite3: ^3.9.1` 仅入 dev_dependencies**。迁移测试需要按 v1 DDL 直建数据库；sqlite3 是 drift 的既有传递依赖，锁内版本 3.9.1 不变（`git diff pubspec.lock` 仅依赖类别 transitive→direct dev，无解析变化）。官方来源 https://pub.dev/packages/sqlite3 。
- **端口仓库与 V1 仓库并存，不做运行时接线**。`lib/data/hosted_character_repository.dart` 面向 HostedApi + `HostedCharacterCache` 实现晚到响应不回填、换图护栏、结果不明不重发、编辑工作副本、账号分区（CHAR-10/11/12、ID-01/02/03），V1 的行为断言迁移为 `test/data/hosted_character_repository_test.dart` 34 项（先红后绿）。`AppRuntime`/`ScreenController` 仍接 V1 仓库：切接会改现役 UI 的数据流并牵出界面任务，列为待 UI 接线；届时旧 `character_preparation_test.dart`/`character_submit_test.dart` 随 V1 仓库一并退役。
- **音色目录可注入**。`lib/domain/voice_catalog.dart` 加 `VoiceCatalogSnapshot`/`VoiceCatalogSource`/`BundledVoiceCatalogSource` 与 `ActiveVoiceCatalog`（服务端交付优先，打包目录兜底，VOICE-01/PLAN.md 第 231 行）；`lib/application/voice_catalog.dart` 负责拉取与安装、失败保底、登出重置。`voicesFor/findVoice/isCompatibleVoice` 签名不变，`lib/ui/voice_picker.dart` 无需改动（第 104 行仍读 `voicesFor`）。
- **AvatarStatusSync 从凭证作用域改为账号 ID 作用域**。`credential: Credential? Function()` → `owner: String? Function()`；`lib/app/app.dart` 接线改传 `credentials.current?.id`。对现役 V1 数据流是等价重构（credentialId 字段仍是过滤键）；托管账号接线下传服务端账号 ID 即可复用同一循环。

## 2026-12-17：升级门控 UI 视觉审查通过（用户过目）

来源：用户对四张升级门控截图的审查答复"通过，记录存档"（2026-12-17）。

- **审查对象与取证方式**：UPD-01 版本门控的强制升级墙与建议升级提示，简中/英文各一张，存档于 `docs/images/gate-review-2026-12-17/`。取证为 iPhone 18 Pro 模拟器跑真实 App：`--dart-define=WENYAN_API_BASE_URL` 指向本机 stub（仅绑定 127.0.0.1，按契约形状实现七个端点及运行中切档的控制端点），真实 HTTP 登录/登出、语言切换持久化、强制页"重新检查"按钮重读配置；截图由 App 写出，stub 与驱动脚本都在 `build/`（git 忽略），取证时仓库零改动。
- **结论**：升级门控 UI 的 `visualReview` 记通过。此前 harness 对 ui 类任务把该项写死为 unverified（`tool/harness.dart`，视觉审查须在宿主由用户确认，CLI 不接受自填 passed），历次结办记录里它一直是未验证；本次通过依据是用户本人过目，不是自述，与该约束不冲突。
- **非阻塞观察两条，留作后续**：① 强制升级墙暂无"去更新"外部入口（商店/下载页链接），内测期没有分发渠道，自洽；渠道就绪后需补。② 建议升级采用模态玻璃弹窗（不点掉不能用首页），用户接受该形态；若日后要被动横幅属新改动。
- **取证说明**：简中截图里首页卡片名"Review role one/two"为英文，是截图时注入的离线假目录数据（避免真实外网请求），不是本地化缺陷；真实目录由后端下发（VOICE-01、CHAR-09）。

验证：本条只改 `docs/DECISIONS.md` 与新增 `docs/images/gate-review-2026-12-17/` 四张 PNG，无生产代码改动；以 `dart run tool/harness.dart check` 通过为准。

## 2026-12-17：角色/形象/音色的 UI 数据流切到托管服务栈

范围：`AppRuntime`/`ScreenController` 与首页、编辑页、`AvatarStatusSync` 的角色读写全部改走 `HostedCharacterRepository`（CHAR-05/10/11/12、ID-01/02/03 由仓库层保证，UI 不重实现）；`VoiceCatalogService.refresh` 经 `hostedCatalogSyncProvider` 在登录变化时拉取角色列表与音色目录。依据：docs/DECISIONS.md 2026-12-16 "M3 离线可做部分" 既定切接方案；contracts/openapi.yaml 角色组契约与 wenyan_api 生成客户端已落地（前一任务，测试全绿）。替代方案（继续读写 V1 `CharacterRepository`）否决：服务是权威（CHAR-05），V1 端口没有任何可用的 Vidu 凭证。

决定与理由：

- **域模型并行不动**。旧 `Character`（lib/domain/models.dart）保留给 V1 通话路径（CallCoordinator/历史快照仍是 M4 前形状），UI 不再读其 `memory`/`credentialId` 字段；`Portrait` 改收图片路径字符串，因为托管端没有 `sourceImageUrl`，官方推荐角色在服务端持有图片（CHAR-09）。
- **`charactersProvider` 挂账号 ID**。提供者在登录变化时重开缓存流（登录页态时它曾订阅在空流上）；`hostedCatalogSyncProvider` 只在"行动账号变化"时重拉列表与音色，不被令牌续换触发的登录事件重入（否则一次续期事件重拉一次）。`AvatarStatusSync` 的 owner 即会话账号 ID（DECISIONS 2026-12-16 既定）。
- **矩阵删除 `assets` 页并下线编辑页"已有形象"**（harness.yaml `matrix.pages`、`AssetPicker` 类）。依据：契约（contracts/openapi.yaml 角色/形象组）没有"列出账号已有形象资产"的端点，V1 的 `existing()` 走 Vidu 凭证直连，托管栈无数据来源；保留入口等于提供一个必然失败的按钮。替代方案（保留按钮+固定假数据）否决：伪造服务能力。受影响的 `avatarUploadUnknown` 文案同步改为不再指向"查询已有形象"。此为默认矩阵的调整，依据记录于本条。
- **空音色目录视为"没有交付"**。`VoiceCatalogService.refresh` 只安装非空快照：服务端一个空目录不应清空页面音色（VOICE-01，PLAN.md 第 231 行打包兜底），新增测试覆盖。
- **错误码补三条**：`tooManyCharacters`/`imageTooLarge`/`platformUnavailable` 进 `app_zh.arb`/`app_en.arb`（语气按 PRD §21：稍后重试、不指责、不暗示用户去 Vidu），`flutter gen-l10n` 重新生成。
- **离线集成测试用进程内 `FakeHostedApi` 而非本地 HTTP stub**。理由：该测试本来就用 `FakeHostedApi` 顶登录，fake 已实现十个真实方法并通过契约形状测试；本地 HTTP stub 会在第二处复刻同一契约，多一层进程编排却不增加覆盖。SQLite 恢复段落改在托管缓存表上断言，V1 表段落保留（表还在，恢复行为未变）。

验证：全量 `flutter test` 994 项通过（含布局矩阵与既有黄金图——编辑页可见布局未变，黄金图零更新）；`dart analyze` 无告警；`flutter gen-l10n` 通过。harness `check`/`build`/`device` 证据见任务报告。

## 2026-12-17：设备证据补齐时的两处修正（UI 切接任务收尾）

来源：设备冒烟测试（Redmi K30 5G，38796745）解锁后首次真实运行暴露的问题，按用户"继续"指令处理。

- **冒烟测试断言用错 id 语义。** `integration_test/offline_smoke_test.dart` 把 `hostedApi.avatarCreations.single`（fake 记录的**原图 id**，如 `image-1`）当作形象资产 id 去比对缓存角色的 `avatarId`（真实资产 id，如 `avatar-1`），永不匹配。应用行为本身正确：角色引用的是资产 id（CHAR-03/12 的资产语义）。修法：fake 新增 `createdAvatarIds`（fake 铸造的资产 id 列表），测试改用它比对；`avatarCreations` 维持图片 id 语义，其余使用点不动。
- **harness 设备超时从 300 秒提到 900 秒**（harness.yaml `timeouts_seconds.device`，与 `build` 的 900 对齐）。依据：设备流包含增量 assembleDebug（实测 126–255 秒，改树后更慢）+ 安装（约 11 秒）+ 测试（约 5 分钟内），300 秒装不下，连续两次 `blocked`（本文件 2026-12-16 已有冷构建超限的前例）。`check`/`build` 门槛不变。
- **其余**：失败诊断靠把缓存内容写进断言 reason 拿到数据后定位；设备运行 `device-android: passed (0)`（build/harness/runs/1797510053577513，exit 0）。`device.ios` 仍无设备未验证；`visualReview` 待用户过目切接后的界面。

## 2026-12-17：UI 切接任务经用户授权结办

来源：用户对结办方式的答复"授权结办（推荐）"（2026-12-17）。结办时状态：`code`、`build.android`、`build.ios`、`device.android`（Redmi K30 5G 真机冒烟，build/harness/runs/1797510053577513）、`skillLoading` 均在最终树上通过（check 1797510464408741、build 1797511306720654）；`device.ios` 无 iPhone 未验证；`visualReview`/`glassRefraction`/`realVideoComposition` 为 ui 类门控写死的 unverified——切接只换数据流、可见布局零变更（黄金图零更新），但正式过目仍属用户，未记通过。没有把任何一项记成超过实际的通过。

## 2026-12-18：M4 通话链路客户端接入托管服务（C-2~C-6）

范围：HostedApi 六个通话端点方法（走生成包 api.CallApi）、HostedSignaling（`GET /v1/calls/{id}/ws`，connector 注入缝）、CallCoordinator 改造（去 conn_init/NOT_READY 轮询、15 秒窗口票据重连、END-01~10、幂等键不自动重试、晚到响应）、Drift v3 迁移（幂等键/服务端身份/结算列）、通话历史切 `GET /v1/calls` 分页。依据：contracts/openapi.yaml 通话组、wenyan-server crates/server/src/calls.rs 与 crates/core/src/call.rs（只读参考）、DESIGN §5.4/§5.6/§7.2。

- **契约补丁：`/v1/calls/{id}` 系四条路径补 path 参数声明**。原契约（与 wenyan-server/docs/openapi.yaml 字节一致的版本）没有给 `{id}` 声明 `in: path` 参数，tonik 生成的四个操作把字面 `{id}` 拼进路径，客户端无法寻址任何一通通话（对照 `/v1/characters/{id}` 的既有声明样式补齐）。本仓库 `contracts/openapi.yaml` 已修复并重新生成 `packages/wenyan_api`（`dart tool/api_client.dart`，生成器校验 0 差异）。**服务端 docs/openapi.yaml 需要同步同一补丁**——服务端仓库本任务只读，未代改，属服务端待办。
- **客户端不发 conn_init（type 1），也不发 type 2 ack**。任务描述中"服务端消费 type 2（客户端发 ack）"与 server 实码不符：`calls.rs` 的 `CLIENT_ALLOWED_TYPES = [5, 7, 97, 101, 102]`，type 1/2 都会收到 `rejected` 错误帧；conn_init 握手是后端对平台做的（CALL-16）。客户端上行只发白名单类型，`HostedSignaling.send` 对白名单外类型直接抛 `frameNotAllowed`（与服务端同因拒绝，测试覆盖）。
- **控制通道就绪以 `active` 事件为准**。后端 `from: backend` 事件帧只有 `active`/`ending`/`rejected` 三种（`calls.rs` 821/863/909 行）；`active` 才意味着计费开始、指令可发。RTC 入会不等 `active`（创建应答即带 rtc 四字段），`connected` 相位要求 `active` + 全部媒体回调，两者到达顺序不敏感（`_advance` 统一判定）。计费时钟以 `active` 到达时启动 Stopwatch（真实时钟，非 Timer 累加）。
- **45 秒准备超时保留**。服务端 W3 看护是"创建后 30 秒未接入控制通道"（END-04）；客户端准备超时覆盖 创建 HTTP + WS 接入 + 首帧媒体 全程，取 45 秒 > 30 秒保证客户端自己的守卫永不与服务端 no-join 看护抢跑（测试：准备超时后晚到应答仍被记录、`POST /end` 恰好一次）。
- **15 秒断连窗内做一次票据重连，预算 12 秒**。WS 掉线（type -1）→ 解绑旧订阅并关闭旧 socket → `POST /v1/calls/{id}/ticket` → 新 ticket 重连，全程 `reconnectBudget = 12s < 15s`（CALL-19），留 3 秒余量给失败后的本地收尾。`callEnded` 拒绝 → 采纳服务端记录结束；其余失败 → 本地结束并 `POST /end` 结算。不重连 RTC（rtc 事实未变，媒体未离开房间）。重连期间旧通道事件不可达（订阅已取消，测试验证）。
- **幂等键不自动重试**。UUID 键在 `store.begin`（磁盘）之后、POST 之前生成，丢失应答不换键重发：网络类失败（outcomeUnknown）留 pending 等对账，具名拒绝（callActive/insufficientQuota 等）直接 failed；取消后晚到应答记录 serverCallId 并 `POST /end` 恰好一次（测试覆盖）。
- **`POST /end` 的确认语义**：合同规定 end 幂等且对已结束通话返回当前状态，故清理流程固定一次 `POST /end`（无论谁先挂断），应答状态非 open（created/provisioning/prepared/active 之外）即确认 ended；`ending` 也算确认（服务已受理、结算在后），金额数字由对账/历史刷新补齐。`reconcile`（GET 详情）同口径。服务端给出的 end_reason 覆盖客户端临时词（测试：client_lost、quota_exhausted、max_duration）。
- **END-01~10 文案映射**：`endReasonName` select 进 `app_zh.arb`/`app_en.arb`（含客户端本地原因 rtc_failure/prepare_timeout/connection_lost/app_background/app_exit 与 other 兜底），`flutter gen-l10n` 重新生成；历史瓦片与详情页展示映射文案，从不裸显服务端词。另补 `callActive`/`platformBusy`/`insufficientQuota`/`characterNotReady`/`callEnded`/`frameNotAllowed` 错误文案与 `usageSeconds`/`loadOlder`。
- **Drift v3 只增列不改旧列**：calls 表新增 idempotency_key/server_call_id/server_status/vidu_end_reason/deducted_seconds/uncovered_seconds/deadline_at 七个可空列；迁移 v2→v3 仅 addColumn，v1/v2 行原样可读（迁移测试按 v1/v2 精确 DDL 直建再升级，服务端 CallDetail 字段对照）。legacy 行（有 liveId 无 serverCallId）启动对账跳过不触碰（键永不读，PRD D-05/D-12）。
- **历史页数据源切 `GET /v1/calls` 分页**：`CallHistoryRepository.page`（before 游标翻页）为页面真相，落库镜像写穿到本地缓存（协调器已开的行按 server_call_id 原位更新，避免同通话两行）；角色头像/名称由本机 `HostedCharacters` 缓存 join，未缓存的角色显示存根（id 唯真，不编造）。**合并取舍（从简）**：仅 `network`/`serviceNotConfigured` 失败回退本地缓存窗口（无游标），其余具名失败原样抛出；本版本删除仍是本地行为（服务端无删除端点），他端删除的记录翻页时会回来。历史列表离线不可翻页属已知限制。转写详情仍读本机 messages 表（GET /calls/{id}/messages 接线未做，列未尽事项）。
- **发起通话入口换登录门**：`ScreenController.start(HostedCharacter)` 要求 signedIn（账号即计费主体），设备侧仍做字段/音色兼容/就绪校验（省掉注定失败的付费 POST），服务端重验一切并具名拒绝。移除 `hasCredential`（Vidu 自持键时代已终结）；`buildSession` 随会话体移交服务端（lib.rs `live_session`）而删除，相关测试改为校验字符段（asset 提交产物、音色环境兼容、长度上限不截断），无一删除行为断言。
- **结办记录（2026-12-18，用户授权）**：harness 对触 `lib/ui/` 的任务把 `visualReview`/`glassRefraction`/`realVideoComposition` 硬编码为 `unverified`（CLI 不接受自填 passed，视觉审查须宿主确认），`ready` 结构性永假。经用户明示授权手写 `completedAt`（与 M2 两次、UI 切换一次同一先例），三个视觉状态照实保留 `unverified` 不填 passed；`device.ios` 首次以真实通过入证据（iPhone 18 Pro 模拟器）。同树证据：analyze 0、1031 测试、双端构建、Android 真机 + iOS 模拟器冒烟 passed。真实 RTC 媒体与计费未验收，属 M7 待运营者授权。提交：xiaoyu `8400ab5`、wenyan-server `bca0245`（均未推送）。

## 2026-12-18：后续批次（转写服务端化、官方目录切托管、账号/用量、V1 退役、历史删除接线）

范围：服务端 DELETE /v1/calls/{id} + 敏感词表 + 主密钥轮换（另仓提交）；客户端转写详情切 GET /v1/calls/{id}/messages、首页官方目录切 GET /v1/official-characters、AUTH-10 注销流与昵称编辑、额度与用量页、V1 栈退役、历史删除切服务端生效。依据：PRD §4/§5/§13（132 行"删除（服务端生效）"、SYNC-06、AUTH-10）、PLAN §3.5（敏感词）、DESIGN §6.2/§11.6（轮换）。

- **历史删除改服务端生效**：`CallHistoryRepository.delete` 先 `gateway.delete`（DELETE /v1/calls/{id}，活跃通话 409 `callActive` 原样抛出、本地不动），后删本机镜像行与转写行（按 serverCallId/本机 id 双匹配）；`ending`（结算中）的通话可删，结算不受影响。删除是单条行为非清空。详情页确认后调用并刷新历史页。
- **转写详情服务端优先**：`TranscriptController` 分页拉 GET /v1/calls/{id}/messages（seq 游标），写穿进本机表；仅 `network`/`serviceNotConfigured` 回退本机（含服务端历史页镜像），具名失败原样抛。跨设备同一份转写。
- **官方目录切托管（SYNC-06）**：首页推荐走 `officialCharacters()`，Vidu 官网抓取器 `official_catalog.dart` 删除；目录为空是正常态（平台未预建），UI 照实呈现；选用走既有 `official_character_id` 创建流。
- **账号/用量（AUTH-10、PRD §4/§5）**：注销确认先列范围（角色/图片/对话内容立即删除、流水脱敏保留、同邮箱重注册为全新账号），服务端删除后清本机缓存回登录态；昵称编辑走 PATCH /v1/me（null/'' 均清空）；额度与用量页余额（分钟、真实数字不作假）+ 台账分页（id 游标 loadOlder），购买入口仅服务端开关开启时出现。
- **V1 栈退役**：`vidu_api.dart`、`vidu_signaling.dart`、`official_catalog.dart` 删除，AppRuntime 去 ViduApi 参数，credentialId 残留清理；54 个随 V1 行为消失的旧测试一并退役（无一行为断言被删除——行为已不存在）。Drift 旧表未动（避免不必要的 schema 迁移，代码路径已无读者）。
- **官方条目假件补 description**：冒烟测试的官方目录 override 原只带 id+name，编辑器预填人设为空（'Offline companion prompt 0' 断言失败）——假件数据补齐 description，产品代码无改。
- **测试基建**：`FakeGateway.delete`（协调器/历史 fakes）、`FakeHostedApi.deleteCall`；新增测试 19 项（线级 7、usage 页 6、AUTH-10/昵称 2、转写仓库 2、删除接线 2）。
- **harness.yaml 必备测试清单随 V1 退役调整**：移除 `vidu_api_test`/`vidu_signaling_test`（行为与其实现一并删除）；`character_preparation_test` 的角色准备断言在 M4 会话移交时已迁入编辑器/草稿测试（`character_draft_test`），原文件删除，必备清单改指现址。依据 AGENTS.md"默认路由调整须记录依据"。
- **账号页分层修正**：`account_management.dart` 违 ui-boundary（直读 `lib/app/runtime.dart`）——注销的"服务端删除+本机清理"组合改由 presentation 层 `accountDeletionProvider` 暴露，页面不再触 runtime。
- **结办记录（2026-12-18，用户授权）**：后续批次任务经用户明示授权手写 `completedAt`（同一结构性视觉门，先例第六次）；三个视觉状态照实保留 `unverified`。最终树证据：analyze 0、998 测试、双端构建、Android 真机 + iOS 模拟器冒烟 passed、check 16 关全过。真实 RTC/计费未验收，属 M7。

## 2026-12-18：M6 合规客户端切片（SAFE-02/04/05/06/07）

范围：成年确认门、照片上传授权确认、通话内 rejected 具名、角色卡与通话页 AI 标识。依据 PRD SAFE 表 246-253 行、§6 首次旅程（156 行）、§127 角色详情；服务端 wenyan-server master d49903a 已上线敏感词与配置开关，本任务零契约变更、零 wenyan_api 重新生成。

- **成年确认门（SAFE-04）用覆盖层而非路由**：`AdultGateOverlay` 挂在 `MaterialApp.builder`（`UpdateGateOverlay` 之内、页面之外），条件为"已登录且未确认"。理由：确认态在首帧前读取（`main` 里与语言同一时机读 `storedAdultConfirmation()`，override `storedAdultConfirmationProvider`），路由守卫需要可刷新的 listenable 且要处理加载中闪现；覆盖层与既有 update-gate 同构，登录页不受拦（PRD §6.1 旅程：登录 → 确认 → 选角色）。门页仅一个确认按钮（"我已满 18 周岁"）+ 返回登录（`signOut`）+ 退出应用（`SystemNavigator.pop`），无跳过路径；页面被全屏 scrim + AbsorbPointer 盖住，tap 不穿透。
- **确认持久化取舍不得跟随账号**：存本机 `settings` 表键 `adultConfirmed`（项目既有 KV 设施，无 shared_preferences 新依赖）。退出登录不清（换账号/重登不重问）；`clearAccountData`（注销 AUTH-10）连带删除该键——注销后同邮箱重新注册是全新账号，须重新确认，测试钉住键的清除。换设备重问一次属预期（键不随服务端走）。
- **上传授权确认（SAFE-05）拦在导入之前**：`choosePhoto` 增加可选 `authorizeUpload` 回调，在相册选择成功之后、本机导入/存草稿之前询问；取消按"取消选图"同一分支返回（零导入、零 `uploadImage`，测试钉住 fake 的 imageUploads 为空）。保存/重建形象的确认用同一 UI 问询（`_ensureUploadConsent`），触发条件是"这次保存真的会把照片字节发出去"：`imagePath 非空 && imageId 空 &&（avatarId 空 || 高级设置重建条目）`——imageId 已存在时服务端已有原图，重建资产不再上传字节，不重复问。
- **会话内授权记忆按"本机副本路径"计**：`uploadConsentProvider`（内存 Set，不持久化）以导入后的 imagePath 为键。同一张照片重复提交/重建不再弹；重新从相册选图得到新副本路径，重新询问（取舍：无法按内容哈希判等，路径是项目里照片身份的既有口径）；新一次运行重新询问。
- **rejected 具名（SAFE-02）**：`CallCoordinator` 读 `rejected` 帧的 `reason`，`sensitiveWord` → snapshot error `'sensitiveWord'`（走既有 error select），其余（含无 reason、`frameNotAllowed`、type 103）保持 `commandRejected` 兜底。通话页发送失败可见：CallComposer 的 `ref.listen` 把通话快照上**新出现的** error 映射进既有发送行内提示（`call-composer-error`），不弹全局；CallScreen 既有 error 横幅同时可见。
- **sensitiveWord 文案改为语境中性 + 补英文缺口**：原中文"名称、简介或人设里有不允许的词…"只覆盖保存角色语境，通话内展示会误导；改为"内容里有不允许的词，未被接受，请修改后重试。"（同一键两处复用）。**发现并修复潜在缺口：app_en.arb 的 error select 从未包含 `sensitiveWord` 分支**（英文一直落到 other 兜底），本次补齐。
- **AI 标识（SAFE-06）三处、共享一枚 `AiBadge`**：PortraitTile（角色卡=角色详情，自有+官方角色都出）、通话页状态胶囊（接通中）、连接中页姓名下方（等待阶段）。文案走 arb（zh "AI 虚拟角色"/"本角色由 AI 生成"，en "AI virtual character"/"This character is AI-generated"）。badge 放 Stack 顶层（InkWell 之后），hitTestable 断言不被遮挡；与卡片菜单（右上）不同角。
- **通话胶囊 badge 用 Flexible + FittedBox(scaleDown)**：320px 窗 + 2 倍文本下胶囊 Row 会溢出 98px（既有 golden 小屏大字矩阵抓到）；badge 交给 Flexible 收缩，正常字号下按自然宽度渲染，不引入新的遮挡面积。
- **SAFE-07 口径**：深度合成标识由服务端烧进视频帧，客户端约束是"不新增遮挡元素、不裁剪视频"。本次唯一新增的通话页元素（badge）固定在顶部 chrome（测试断言 connected 相位 badge 位于窗口上 40% 带）；既有底部渐变属 design.html 已交付外观，未动；视频渲染仍 `renderModeHidden`，无客户端裁剪。
- **黄金图经专门命令更新**：`dart run tool/harness.dart golden-update`（run 1797609261934427，步骤 passed），20 张基线更新——恰为含 badge 的六屏组合（home×3、call/connecting/composer/call_food 及其小屏大字变体，双平台）。已人工过目新基线：badge 位置/文案正确、无其他像素变化源。更新后需重跑 check。
- **测试基建**：`Fixture` 增 `adultConfirmed` 参数（默认 true，模拟已确认设备；门测试传 false）；三个自带 ProviderContainer 的编辑器套件（photo_preparation/character_draft/character_submit）补同键 override。原测试零断言删除：photo_preparation/character_draft 的 upload-photo 点击后新增授权确认交互（确认后原断言不变）；新增测试 16 项（成年门 5、上传授权 4、AI 标识 4、rejected 具名 1、composer 拒绝展示 1、协调器原有断言扩 1）。
- **M6 结办与支付占位定性（2026-12-19）**：M6 客户端切片经用户预授权序列结办（completedAt 手写，先例延续）；支付接口占位定性为**现有实现即占位**——购买入口由服务端配置开关控制（默认关）、入口点击展示"暂未开放"，不另建必死的订单端点；真实支付本就不在 V2 范围（PRD D-11/77 行）。真机冒烟成为 SAFE-04/05 的设备级证据：新装首启必经成年门（拦主界面、确认放行、键落盘不再拦），照片字节仅在授权确认后离开设备（有界弹窗等待——准备轮询期间 pumpAndSettle 永不静默，照 ASCII 教训沿用）。
