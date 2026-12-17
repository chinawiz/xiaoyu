# 后端契约缺口提案（M3 为主，附注销、会话列表、用量明细）

**这是提案，不是契约。** 本文档由客户端仓库整理，供 `wenyan-server` 仓库按其契约先行流程评审。一切以 wenyan-server 评审结果为准：评审接受、修改或否决任何一条，客户端都照办。客户端不会单方面往 `contracts/openapi.yaml` 加端点——契约的事实来源在后端仓库（见 `docs/DECISIONS.md` 第 660 行"契约的事实来源是后端，客户端仓库单方面改契约等于编造不存在的服务能力"）。

| 项目 | 内容 |
| --- | --- |
| 整理日期 | 2026-12-16 |
| 提案方 | 客户端仓库 `xiaoyu`（`withyu-hosted` 分支工作副本） |
| 评审方 | `wenyan-server` 仓库 |
| 范围 | 契约缺口梳理与形状草图；不含任何客户端生产代码改动 |

## 1. 背景

### 1.1 契约现状

`contracts/openapi.yaml`（后端 `docs/openapi.yaml` 的逐字节副本，生成器为 `tonik`，复制与再生成流程见 `wenyan-server/PLAN.md` 第 225 行）当前恰好 7 条路径：

| 路径 | 操作 | 契约位置 |
| --- | --- | --- |
| `POST /v1/auth/codes` | requestCode 请求验证码 | `contracts/openapi.yaml:22` |
| `POST /v1/auth/tokens` | exchangeCode 换取令牌 | `contracts/openapi.yaml:51` |
| `POST /v1/auth/refresh` | refreshTokens 轮换刷新令牌 | `contracts/openapi.yaml:87` |
| `DELETE /v1/auth/sessions/{id}` | signOut 退出登录（单会话） | `contracts/openapi.yaml:126` |
| `GET /v1/me` | getAccount 当前账号 | `contracts/openapi.yaml:151` |
| `GET /v1/config` | getConfig 运行配置 | `contracts/openapi.yaml:168` |
| `GET /v1/quota` | getQuota 通话额度余额 | `contracts/openapi.yaml:186` |

契约声明"没有列出的路径和方法不在契约内，它们的响应格式不保证"（`contracts/openapi.yaml:10`）。客户端生成的接口操作也只有对应的 7 个：`packages/wenyan_api/lib/src/operation/` 下 `request_code`、`exchange_code`、`refresh_tokens`、`sign_out`、`get_account`、`get_config`、`get_quota`（`dio_operation.dart` 为基础设施）。本仓库无后端代码。

复核命令与结果（2026-12-16 当场执行）：

```
$ grep -n "^  /" contracts/openapi.yaml
22:  /v1/auth/codes:
51:  /v1/auth/tokens:
87:  /v1/auth/refresh:
126:  /v1/auth/sessions/{id}:
151:  /v1/me:
168:  /v1/config:
186:  /v1/quota:
```

即：M3（角色与形象）的全部服务端端点在契约里缺失，另有注销、会话列表、用量明细三处缺口，逐条见下。

### 1.2 本提案的目的与使用方式

PRD §22.3（`docs/PRD.md:502-511`）规划了完整的接口映射，其中角色、形象、目录下发等端点尚未进入契约。本文按端点逐条给出：建议方法与路径、用途、PRD 依据、请求/响应形状草图、需要评审拍板的"契约评审待定项"。形状草图只是讨论底稿，字段命名、结构与后端现有实现风格冲突的地方一律以后端为准。

评审后的落地顺序沿用 `wenyan-server/PLAN.md` 第 225 行的既有约定：

1. 后端仓库改 `docs/openapi.yaml` 并实现；
2. 把文件原样复制到客户端仓库 `contracts/openapi.yaml`；
3. 客户端仓库 `dart tool/api_client.dart` 重新生成 `packages/wenyan_api` 并接上新增应答。

## 2. M3 缺口：角色与形象（10 个端点）

端点名以 PRD §22.3 的规划为准（`docs/PRD.md:508-509`），全部不在当前契约里。

### 2.1 `GET /v1/characters` — 角色列表

**用途**：拉取服务端角色列表作为本地缓存投影，支撑多设备同步与登录后拉取。

**PRD 依据**：§4 第 101 行（角色 P0"服务端角色的模板、创建、编辑、选择、复制、删除，本地缓存"）；SYNC-01 第 235 行（"角色、形象状态、通话历史与对话内容以服务端为准，多设备同步……本地 SQLite 只做缓存与草稿"）；CHAR-05 第 288 行（"完整角色配置以服务端为准，本地缓存"）；§22.2 第 490 行（角色缓存实体：服务端角色 ID、名称、persona、开场白、音色、形象资产 ID 与状态、revision）。

**响应草图**：

```yaml
CharacterList:
  type: object
  required: [characters]
  properties:
    characters:
      type: array
      items:
        $ref: '#/components/schemas/Character'
```

`Character` schema 是本次评审的核心共享结构，建议覆盖 PRD §13.1 的七个字段（详见 §5 边界说明），并带 `revision`（或等价的 `updated_at`）供客户端做缓存核对。

**契约评审待定项**：

- 列表是否需要分页：每账号角色上限是配置项（`wenyan-server/PLAN.md` 第 41 行，默认 5，契约 `AppConfig.max_characters` 已下发，见 `contracts/openapi.yaml:399-403`），规模很小，全量返回可能就够。
- persona 等全量字段是否随列表下发，还是列表只给摘要、单读（§2.3）时再拉完整配置。

### 2.2 `POST /v1/characters` — 创建角色

**用途**：创建角色。覆盖两类来源：模板起稿后的首次保存；官方形象选用后由服务端生成独立角色。

**PRD 依据**：CHAR-01 第 284 行（三套性格模板作为建议初始内容）；CHAR-09 第 292 行（"支持从后端下发的官方推荐形象目录选择……选用后由服务端生成独立角色"）；ID-02 第 192 行（角色 ID 由服务端生成且稳定；"复制角色生成新 ID"）。

**请求草图**（字段名与结构供讨论）：

```yaml
CreateCharacterRequest:
  type: object
  required: [name, prompt, voice]
  properties:
    name:            { type: string }   # PRD §13.1：必填，建议 1~30 字符
    brief:           { type: string }   # 可选，首页与详情展示
    prompt:          { type: string }   # 提示词/persona，见 §5 边界说明与待定项
    opening_prompt:  { type: string }   # 可选，平台 ≤ 200 字符
    action_style:    { type: string }   # 可选
    voice:                              # 语音模型与音色，必须兼容
      type: object
      required: [provider, voice_id]
      properties:
        provider: { type: string }     # 枚举值待定（qwen / doubao）
        voice_id: { type: string }
    avatar_asset_id:          { type: string, format: uuid }   # 自建照片来源
    official_character_id:    { type: string, format: uuid }   # 官方形象来源
    source_character_id:      { type: string, format: uuid }   # 复制来源（若复制走 POST 语义）
```

`avatar_asset_id` 与 `official_character_id` 至多出现一个（角色形象二选一）；二者都不带时是否允许创建"无形象"角色，由评审决定。

**契约评审待定项**：

- **角色复制的落点**（评审须拍板）：PRD CHAR-06 第 289 行要求"复制后使用服务端生成的新角色 ID，不继承原角色对话内容"，但 §22.3（`docs/PRD.md:508`）没有为复制规划独立端点。可选方向：`POST /v1/characters` 带 `source_character_id` 字段；或独立路径（如 `POST /v1/characters/{id}/copy`）。本文不替后端选择，只提请评审明确其一，并写明"不继承对话内容"落在契约描述里。
- **官方形象选用**是否也走本端点（`official_character_id` 参数），还是独立路径。
- 名称/人设/简介保存时过敏感词表、命中即拒绝（SAFE-01 第 246 行，`wenyan-server/PLAN.md` 第 90 行）：拒绝返回什么错误码。现有 `Error` enum（`contracts/openapi.yaml:268-284`）没有对应值，需要新增。
- 校验失败（角色超上限、音色组合不兼容等）是复用 `invalidRequest` 还是细分错误码。

### 2.3 `GET /v1/characters/{id}` — 单角色读取

**用途**：单角色读取与本地缓存核对；换设备登录后进入角色详情时按 ID 拉取。

**PRD 依据**：ID-02 第 192 行（"角色 ID 由服务端生成且稳定……换图、换音色、重建形象不改变角色 ID"）。

**响应草图**：200 返回完整 `Character`（同 §2.1 的 schema，含 `revision`）；404 复用现有 `notFound` 错误码（`contracts/openapi.yaml:142-147` 的既有用法）。

**契约评审待定项**：

- 缓存核对机制：靠 `revision`/`updated_at` 字段就够，还是加 HTTP 层协商（ETag / If-None-Match）。现有 7 条路径没有先例，属新增决定。

### 2.4 `PATCH /v1/characters/{id}` — 编辑保存

**用途**：编辑保存，服务端为准；保存后下一场通话生效，不为编辑自动创建新通话。

**PRD 依据**：§13.3 第 305 行（"未通话时编辑并保存，下一次通话使用新配置……完整人设编辑、角色切换等变化在服务端保存后，下一场通话生效"）；CHAR-11 第 294 行（未保存的编辑不进入首页；晚到上传结果不得新增角色）。

**请求草图**：与 `CreateCharacterRequest` 同形但全部字段可选（部分更新），或采用 JSON Merge Patch（RFC 7386）。两种形态由评审按后端现有风格选择。

**契约评审待定项**：

- 部分更新的形态：稀疏字段对象还是 Merge Patch。
- 并发编辑（多设备同时改同一角色）如何处理：`revision` 乐观锁、后写覆盖，还是别的语义。
- 敏感词拒绝与字段校验错误的错误码（同 §2.2 待定项，两端点应一致）。
- 换音色/换形象时旧形象资产的引用关系如何变化（关联 §2.6 删除语义）。

### 2.5 `DELETE /v1/characters/{id}` — 删除角色

**用途**：服务端删除角色并同步到其他设备；不默认级联删除与其他角色共享的资源。

**PRD 依据**：CHAR-07 第 290 行（"删除角色在服务端生效并同步；不默认级联删除与其他角色共享的资源"）；引用同一云端资产的删除提示见第 301 行（"删除云端资源前提示相关角色可能受影响；删除完成后更新本地缓存状态"）。

**响应草图**：204 无响应体（与 `signOut` 的 204 风格一致，`contracts/openapi.yaml:137-138`）；404 复用 `notFound`。

**契约评审待定项**：

- 客户端做"删除前提示相关角色可能受影响"（PRD 第 301 行），需要知道还有谁引用同一资产。数据从哪来：DELETE 响应返回引用信息（如先查询后删除的两段式）、列表接口足够推断、或另设引用查询端点——由评审决定。
- 删除是否影响进行中的通话（角色正在通话时删除，通话如何收场），如属通话域规则可不进本契约、但请评审确认边界。

### 2.6 `POST /v1/images` — 上传原图

**用途**：把相册选定的原图经后端上传到对象存储，保留可重建的源图。这是形象资产创建与 90 天到期重建的前提。

**PRD 依据**：§4 第 102 行（形象 P0"相册选图、经后端创建云端资产、查询状态、保留原图"）；CHAR-02 第 285 行（从相册选择单人图片，校验格式、压缩大小）；CHAR-08 第 291 行（"平台图片有 90 天保留期，由后端在到期前用原图重建"——重建的前提是原图在服务端）；SYNC-05 第 239 行（"角色原图经后端上传，服务端去除 EXIF 等元数据后存储……客户端不把原图直接上传到第三方地址"）。

**请求/响应草图**：

```yaml
# 方向 A：客户端经后端接口上传（请求体为二进制或 base64，形态待定）
# 方向 B：后端签发自有对象存储的上传地址，客户端向该地址直传，
#         完成后回执 image_id（"第三方地址"的边界由评审认定）
ImageCreated:
  type: object
  required: [image_id]
  properties:
    image_id: { type: string, format: uuid }
```

**契约评审待定项**（本端点待定项最多，评审须先拍）：

- 上传方式：`multipart/form-data` 直传后端，还是签发上传地址的直传模式。现契约 7 条路径全部是 JSON 请求体，二进制上传是契约形态上的新决定。
- 格式与大小限制：拒绝时返回什么错误码。
- 同一张图重复上传的语义：返回新 `image_id` 还是按内容去重复用（影响 §2.7 的资产复用与 CHAR-10"提交复用当前图片、当前账号的资产 ID"）。
- EXIF 去除由后端执行（SYNC-05），契约描述里写明即可，无需客户端参数。

### 2.7 `POST /v1/avatars` — 创建 Vidu 形象资产

**用途**：由后端持 Key 创建 Vidu 形象资产；客户端只提交已上传的原图引用。

**PRD 依据**：§4 第 102 行；CHAR-10 第 293 行（"登录后选定照片立即经后端创建形象资产，无需先填写名称与人设……提交复用当前图片、当前账号的资产 ID，等待就绪后才允许发起通话"）；§22.1 第 483 行（"Vidu Key 只存在于后端环境配置……客户端不签发任何平台凭证"）；`wenyan-server/PLAN.md` 第 35 行、第 238 行（密钥只通过服务器环境文件注入）。

**请求/响应草图**：

```yaml
CreateAvatarRequest:
  type: object
  required: [image_id]
  properties:
    image_id: { type: string, format: uuid }   # 来自 §2.6
AvatarCreated:
  type: object
  required: [avatar_id, status]
  properties:
    avatar_id: { type: string, format: uuid }
    status:    { type: string }                # 枚举值待定，见 §2.8
```

请求只含 `image_id`，不含任何平台凭证——这是与 §22.1 约束一致的硬边界。

**契约评审待定项**：

- 同一图片重复提交：复用已有资产 ID（CHAR-10 的"复用当前图片、当前账号的资产 ID"）如何体现在响应里——返回既有 `avatar_id`，还是单独标记。
- 创建失败（Vidu 拒绝、审核失败）的响应形态：同步错误码还是异步 `failed` 状态（关联 §2.8）。
- 资产与账号的归属绑定写进契约描述（资产不可跨账号访问）。

### 2.8 `GET /v1/avatars/{id}` — 形象处理状态查询

**用途**：查询形象资产的处理状态（处理中/成功/失败）。客户端不把创建响应等同就绪。

**PRD 依据**：CHAR-03 第 286 行（"创建形象后显示处理中、成功或失败，状态经后端查询，不将创建响应等同就绪"）；第 297 行选图预处理（编辑页前台每三秒查询、最长两分钟；关闭或进入后台停止轮询）；第 299 行已保存形象状态同步（首页前台统一查询、每轮三秒、每角色/资产组合最多四十次、共享在途 GET）；CHAR-12 第 295 行（已保存角色的形象处理进度自动同步）。

**响应草图**：

```yaml
AvatarStatus:
  type: object
  required: [avatar_id, status]
  properties:
    avatar_id:     { type: string, format: uuid }
    status:        { type: string }   # 枚举待定：processing / succeeded / failed 之类
    failure_reason: { type: string }  # 仅失败时，错误码形态待定
```

**契约评审待定项**：

- 状态枚举的命名与取值（含"待核对"这类客户端侧状态是否需要服务端表达）。
- 失败原因是否结构化：`wenyan-server/PLAN.md` 第 92 行"形象图片依赖 Vidu 自带的审核，后端记录审核失败"——审核失败是否是可返回给客户端的独立错误码，还是统一 `failed`。
- 轮询频率与超时是客户端行为（每三秒、最长两分钟/四十次，PRD 第 297、299 行），契约只提供 GET 本身；是否加条件请求（ETag）降低轮询成本，由评审决定。首页多个角色引用同一资产时的共享在途 GET 是客户端聚合行为，不进契约。

### 2.9 `GET /v1/official-characters` — 官方推荐形象目录

**用途**：官方推荐形象目录下发（带版本号）；客户端首页展示、选用后经 `POST /v1/characters` 生成独立角色。

**PRD 依据**：CHAR-09 第 292 行；§4 第 101 行（角色"模板"）；§22.3 第 509 行；SYNC-06 第 240 行（"官方推荐形象由后端统一预建，所有用户共用，由后端定时刷新。客户端从后端接口获取官方形象目录，不再读取 Vidu 官网页面"）；`wenyan-server/PLAN.md` 第 85 行、第 231 行（"音色目录与官方形象走独立接口并带版本号"）。

**响应草图**：

```yaml
OfficialCharacterCatalog:
  type: object
  required: [version, items]
  properties:
    version: { type: string }   # 或 integer；格式待定
    items:
      type: array
      items:
        type: object
        required: [id, name]
        properties:
          id:      { type: string, format: uuid }
          name:    { type: string }
          preview: { type: string }   # 预览图；URL 形态待定
          # 是否直接带可引用的 avatar 资产 ID，见待定项
```

**契约评审待定项**：

- 条目结构：官方形象是否直接带已就绪的 avatar 资产引用（选用即用），还是只在 `POST /v1/characters` 时由服务端按 `official_character_id` 解析。
- 版本号的类型与格式，以及是否支持 304 协商（`If-None-Match` 带版本号）。
- 预览图的分发方式（对象存储 URL、契约内描述缓存语义）。

### 2.10 `GET /v1/voices` — 兼容音色目录

**用途**：兼容音色目录下发（带版本号），默认 Qwen、可选豆包；客户端据此渲染音色面板并校验"语音模型与音色必须兼容"（PRD §13.1）。

**PRD 依据**：VOICE-01 第 313 行（"音色目录由后端下发并带版本号，默认 Qwen、可选豆包……目录内容以 Vidu 国际站为准"）；§4 第 103 行（音色 P0"Qwen/豆包兼容音色选择、按供应商保存、搜索（目录由后端下发）"）；§22.3 第 509 行；`wenyan-server/PLAN.md` 第 231 行（"音色目录与官方形象走独立接口并带版本号。试听音频仍随 App 打包，没有音频的音色只允许选择、不显示试听"）。

**响应草图**：

```yaml
VoiceCatalog:
  type: object
  required: [version, providers]
  properties:
    version: { type: string }
    providers:
      type: array
      items:
        type: object
        required: [provider, voices]
        properties:
          provider: { type: string }   # 枚举待定：qwen / doubao
          voices:
            type: array
            items:
              type: object
              required: [id, name]
              properties:
                id:    { type: string }
                name:  { type: string }
                style: { type: string }   # 风格描述（VOICE-02 第 314 行）
                # 试听状态如何表达，见待定项
```

**契约评审待定项**：

- 试听状态的表达：`wenyan-server/PLAN.md` 第 231 行说试听音频随 App 打包，那么目录里要不要 `preview_available` 字段，还是客户端按音色 ID 匹配本地素材自行判断（VOICE-02 第 314 行只要求"展示可用试听状态"）。
- `provider` 枚举值与音色 ID 的命名空间（同一 ID 在不同供应商下是否可能冲突）。
- 版本号与 304 协商（同 §2.9）。

## 3. 其它缺口（3 项）

### 3.1 `PATCH /v1/me` 与 `DELETE /v1/me` — 账号资料与注销

**现状**：PRD §22.3 第 505 行规划 `GET /me`、`PATCH /me`、`DELETE /me`（注销），`wenyan-server/PLAN.md` 第 214 行同样规划；契约里 `/v1/me` 只有 GET（`contracts/openapi.yaml:151-167`）。此缺口已有结办记录：`docs/DECISIONS.md:645-668`（"注销账号被后端契约缺口阻塞（AUTH-10 暂缓，不伪造接口调用）"），客户端只实现到退出登录——`lib/ui/account_management.dart:35-44` 的 `_signOut` 走确认弹窗后调 `signOut()`，无注销入口。

**用途**：`PATCH` 编辑昵称等资料；`DELETE` 应用内注销并删除数据。

**PRD 依据**：AUTH-10 第 189 行（"应用内提供注销账号并删除数据：角色、图片、对话内容立即删除，通话流水脱敏保留。注销前明确确认范围；注销后本地缓存清除"）；`wenyan-server/PLAN.md` 第 40 行同义；§22.3 第 505 行。`Account` schema 已有可空的 `nickname`（`contracts/openapi.yaml:341-354`），`PATCH` 的最小形状可以只是它。

**请求/响应草图**：

```yaml
# PATCH /v1/me
UpdateAccountRequest:
  type: object
  properties:
    nickname: { type: string, nullable: true }

# DELETE /v1/me
# 请求体（若需要显式确认参数）：
DeleteAccountRequest:
  type: object
  properties:
    confirm: { type: boolean }   # 是否要求显式确认字段，待定
# 响应：202（受理后异步删除）或 204（同步完成），待定
```

**契约评审待定项**：

- 删除的同步/异步语义：角色、图片、对话内容"立即删除"而通话流水脱敏保留（AUTH-10），大删除量走 202+异步任务还是 204 同步返回。
- 是否要求确认参数防误删（客户端另有确认弹窗，二者是否都要）。
- 注销时有活动通话的处理（创建侧已有"账号没有活动通话"校验，`wenyan-server/PLAN.md` 第 46 行；注销侧行为待定）。
- `PATCH` 是否还有 nickname 之外的字段（PRD §5 第 124 行账号管理页有"昵称等资料"，当前契约 `Account` 只有 `nickname` 可改的空间）。

### 3.2 `GET /v1/auth/sessions` — 多设备会话列表（口径待定，属可选项）

**现状**：PRD §22.3 第 504 行与 `wenyan-server/PLAN.md` 第 212 行本身都只规划了 `DELETE /v1/auth/sessions/{id}` 单会话端点，没有列表端点。客户端也缺会话列表/管理界面，只有退出当前设备。**注意：PRD AUTH-08 第 187 行硬性要求的只是"每台设备是独立会话；退出登录只结束当前设备的会话，不影响其他设备"，该要求现有契约已满足**（`contracts/openapi.yaml:131-133` 的 signOut 描述即此语义）。会话列表页是否属于 P0 口径待定，本提案只把它列为候选缺口，不主张必须做。

**用途（若做）**：列出各设备会话，支撑"我的设备"管理界面；可否远程登出其他设备另议。

**响应草图**：

```yaml
SessionList:
  type: object
  required: [sessions]
  properties:
    sessions:
      type: array
      items:
        type: object
        required: [session_id]
        properties:
          session_id:   { type: string, format: uuid }
          device_name:  { type: string }   # 来自登录时的 device_name（contracts/openapi.yaml:305-309）
          created_at:   { type: string, format: date-time }
          last_seen_at: { type: string, format: date-time }   # 是否可得，待定
          current:      { type: boolean }   # 是否本次登录
```

**契约评审待定项**：

- 是否进 P0（口径决定，优先于一切技术待定项）。
- 若做：`last_seen_at` 是否记录并下发；远程登出其他会话是复用现有 `DELETE /v1/auth/sessions/{id}`（其 404 语义只挡"属于别的账号"，同账号其他会话在语义上可删，`contracts/openapi.yaml:133`）还是维持只能删当前会话。

### 3.3 `GET /v1/quota/entries` — 用量明细

**现状**：PRD §22.3 第 507 行规划 `GET /quota/entries`，`wenyan-server/PLAN.md` 第 215 行同、第 201 行数据表含 `quota_entries`；契约 `/v1/quota` 只返回 `available_seconds`/`frozen_seconds` 两个数（`contracts/openapi.yaml:420-435` 已复核）。客户端缺"额度与用量"明细页，现只有账号管理页的剩余分钟行（`lib/ui/account_management.dart:96-125` 的 `_QuotaRow`）；`docs/TECHNICAL_ARCHITECTURE.md:734` 明确该明细页属 M4。

**用途**：用量明细下发，支撑"额度与用量"页（PRD §5 第 125 行：剩余额度（分钟）、用量明细）。

**PRD 依据**：QUOTA-01 第 203 行（"额度以秒记账，界面以分钟展示剩余额度。不向用户展示秒数账本或积分价格"——明细按分钟口径展示是客户端职责，契约按秒下发）；QUOTA-05 第 207 行（"客户端展示的计费秒数来自后端"）；§22.3 第 507 行。

**响应草图**：

```yaml
QuotaEntries:
  type: object
  required: [entries]
  properties:
    entries:
      type: array
      items:
        type: object
        required: [type, delta_seconds, occurred_at]
        properties:
          type:          { type: string }   # 枚举待定：发放 / 冻结 / 扣减 / 退回
          call_id:       { type: string, format: uuid }   # 与通话关联时
          delta_seconds: { type: integer, format: int64 }
          balance_after: { type: integer, format: int64 }  # 是否下发，待定
          occurred_at:   { type: string, format: date-time }
    # 分页字段（游标或页码），见待定项
```

**契约评审待定项**：

- **数据窗口与分页**：返回全量还是按时间窗口；分页用游标还是页码；默认与最大页大小。（这是本端点最需要评审先拍的一条。）
- 条目类型枚举是否对应 `quota_entries` 表的全部变动类别（发放、冻结、扣减、退回；含"未覆盖秒数"是否作为独立类型，关联 QUOTA-06 第 208 行）。
- `balance_after` 是否下发（客户端可自行累加，但下发更不易漂移）。
- 与 `GET /v1/calls`（M4 通话域，本提案范围外）的关联字段如何呼应。

## 4. 与 wenyan-server PLAN.md 现有约定的一致性说明

本提案刻意不引入与后端计划冲突的决定，以下各点与现有约定对齐：

1. **音色目录与官方形象独立接口并带版本号**：`wenyan-server/PLAN.md` 第 231 行原文。§2.9、§2.10 的两个 GET 即按此设计，版本号进响应 schema；客户端不做本地编造目录。
2. **配置下发已含角色上限**：§8（`wenyan-server/PLAN.md` 第 229 行）的 `GET /v1/config` 已返回角色上限，契约 `AppConfig.max_characters` 已实现（`contracts/openapi.yaml:399-403`）。本提案不为角色上限新增端点或参数，创建入口的超限控制由客户端按配置执行 + 服务端校验兜底。
3. **密钥只在后端**：`wenyan-server/PLAN.md` 第 35 行（"Vidu Key 只存在于后端的环境配置，App 永远拿不到"）、第 238 行（密钥只通过服务器环境文件注入）；PRD §22.1 第 483 行。`POST /v1/avatars`（§2.7）的请求只含 `image_id`，任何平台凭证都不出现在请求里；`POST /v1/images` 不产生向第三方地址的原图直传（SYNC-05 第 239 行）。
4. **服务端为准、本地缓存**：`wenyan-server/PLAN.md` 第 82 行、PRD SYNC-01 第 235 行、§22.2 第 490 行。character schema 的 `revision`（§2.1 草图）对应角色缓存实体的 revision 字段，供缓存核对；客户端不把缓存当已确认的服务端状态（SYNC-02 第 236 行）。
5. **原图保留与 90 天到期重建**：`wenyan-server/PLAN.md` 第 84 行、PRD CHAR-08 第 291 行。`POST /v1/images` 与 `POST /v1/avatars` 分离（§2.6、§2.7）正是为了保留可重建的源图；重建是后端定时行为，不进 REST 契约。
6. **官方形象后端预建、定时刷新**：`wenyan-server/PLAN.md` 第 85 行、PRD SYNC-06 第 240 行。`GET /v1/official-characters` 只是目录下发，预建与刷新都在后端。
7. **错误结构沿用现有模式**：稳定错误码 + `Error` schema（`contracts/openapi.yaml:268-284`）。本提案多处需要新增错误码（敏感词拒绝、格式/大小拒绝等），新增值进 `error` enum 由评审统一决定，客户端按码分支、不匹配文字说明。
8. **每账号同时一路通话、上限 5 角色是配置项**：`wenyan-server/PLAN.md` 第 41、73 行。本提案不引入会改变这两条语义的字段。
9. **契约先行流程不变**：`wenyan-server/PLAN.md` 第 225 行。评审通过哪些条目，就由后端按序改 `docs/openapi.yaml` 并实现，再原样复制到本仓库 `contracts/openapi.yaml`，客户端 `dart tool/api_client.dart` 重新生成。

## 5. 边界说明（不在本提案 REST 范围内的项）

1. **通话内切音色等走 M4 的 WS 控制通道**：VOICE-04/05/06（PRD 第 316-318 行：同供应商通话内切音色等待 `session_update_ack`、播报中切换提示、创建后不更换供应商）属于 M4 通话链路的控制通道行为（PRD §22.3 第 511 行 `GET /calls/{id}/ws`），不是 M3 REST 契约缺口，本提案不为其提议端点。
2. **§13.1 角色七字段须被 character schema 覆盖**：角色名、头像与原图、角色简介、提示词、开场提示、动作风格、语音模型与音色（`docs/PRD.md:268-276`）。其中两条语义需要在契约里落地，已分别列为 §2.2 与 §2.4 的待定项：
   - **persona 拼接模板落在哪层**：PRD 第 278 行要求"产品中的姓名、用户原始提示词与必要应用上下文如何拼成 persona，需要可预测的模板；用户输入原文单独保留"。契约须决定：客户端上传结构化原文、由服务端按模板拼 persona 并存储；还是客户端拼好最终 persona 字符串上传、原文另存。这决定 `POST/PATCH /v1/characters` 的 `prompt` 字段语义与 `GET` 返回结构。
   - **5 万字上限校验语义**：PRD 第 278 行"人设上限遵循平台当前文档的 5 万字，客户端应在发送前校验，不能通过截断悄悄丢失用户设置"。契约须决定服务端是否同样校验、超限返回什么错误码（不能靠静默截断）。
3. **角色缓存实体的本地投影**（§22.2 第 490 行）是客户端 Drift 表设计，不是契约对象；契约只需提供核对所需的稳定字段（ID、revision 等）。
4. **通话域端点**（`POST /v1/calls` 等，PRD §22.3 第 510-511 行）属 M4，不在本提案范围。

## 6. 契约评审待定项汇总

评审时可按下表逐项拍板；每条详情见对应小节。

| # | 待定项 | 所在小节 |
| --- | --- | --- |
| 1 | 角色列表是否分页；列表下发全量还是摘要 | §2.1 |
| 2 | 角色复制是 POST 语义（`source_character_id`）还是独立路径 | §2.2 |
| 3 | 官方形象选用是否走 `POST /v1/characters`（`official_character_id`） | §2.2 |
| 4 | 敏感词拒绝与字段校验的新错误码取值 | §2.2、§2.4 |
| 5 | 单角色读取的缓存核对机制（revision 字段 vs ETag） | §2.3 |
| 6 | PATCH 形态（稀疏对象 vs Merge Patch）与并发编辑语义 | §2.4 |
| 7 | 删除角色前"共享资产引用"信息的数据来源 | §2.5 |
| 8 | 删除角色与进行中通话的边界 | §2.5 |
| 9 | 图片上传方式（multipart vs 签发直传）与格式/大小限制错误码 | §2.6 |
| 10 | 同图重复上传的幂等语义 | §2.6 |
| 11 | 重复提交创建形象时既有资产的复用表达 | §2.7 |
| 12 | 形象创建失败的响应形态与审核失败是否结构化 | §2.7、§2.8 |
| 13 | 形象状态枚举命名；轮询配套是否加条件请求 | §2.8 |
| 14 | 官方形象目录条目结构（是否带就绪资产引用）与版本号/304 协商 | §2.9 |
| 15 | 音色目录的试听状态表达、provider 枚举与版本号/304 协商 | §2.10 |
| 16 | 注销的同步/异步语义、确认参数、活动通话时的处理；PATCH /me 字段范围 | §3.1 |
| 17 | 会话列表是否属于 P0（口径决定）；若做，远程登出语义与 last_seen_at | §3.2 |
| 18 | 用量明细的数据窗口与分页、条目类型枚举、balance_after 是否下发 | §3.3 |
| 19 | persona 拼接模板落在客户端还是服务端；5 万字上限的服务端校验与错误码 | §5 |

## 7. 证据状态说明

- 本文所有行号均为 2026-12-16 在客户端仓库工作副本当场读取的结果：`contracts/openapi.yaml` 全文、`docs/PRD.md` 相关章节、`wenyan-server/PLAN.md` 全文、`docs/DECISIONS.md` 第 645-668 行、`docs/TECHNICAL_ARCHITECTURE.md` 第 734 行、`lib/ui/account_management.dart` 相关行、`packages/wenyan_api/lib/src/operation/` 目录列表。
- 未做后端实现核验：本仓库无后端代码，`wenyan-server` 侧当前实现进度（哪些端点已有内部代码但未进契约）本文不了解，以评审方自查为准。
- 本文不改动契约文件、后端仓库与任何生产代码；客户端侧的接入（重新生成客户端、控制器、界面）等评审结果落地后另行开任务。
