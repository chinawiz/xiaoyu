# 后端接口契约

`openapi.yaml` 是温言托管服务公共接口的契约，与后端仓库 `wenyan-server` 的 `docs/openapi.yaml` 逐字节相同。后端那边是原件，改接口先改那里。

这份副本是生成接口客户端的唯一输入：

| 东西 | 位置 |
| --- | --- |
| 契约副本 | `contracts/openapi.yaml` |
| 生成配置 | `tool/api_client/tonik.yaml` |
| 生成的包 | `packages/wenyan_api` |
| 重新生成或核对 | `dart tool/api_client.dart`，加 `--check` 只核对 |

## 后端改了接口之后

1. 把后端仓库的 `docs/openapi.yaml` 原样复制过来，不做任何改动，连注释也不加；这样 `diff` 两个文件就能看出是否同步。
2. 运行 `dart tool/api_client.dart`，审阅它列出的改动。
3. 如果契约新增了应答，`lib/data/services/hosted_api.dart` 里对应的 `switch` 会编译失败，把新的应答接上。
4. 运行 `flutter test test/data/services/hosted_api_test.dart`，按新的契约更新其中的应答样本。

`dart run tool/harness.dart check` 的 `generated-api` 一步会核对生成包与这份副本是否一致，所以第 2 步不能省。

## 契约里的两处约定

- 分组名（`tags`）用的是中文“登录”“账号”。它们不能直接当 Dart 类名，生成配置把它们对应成 `AuthApi` 和 `AccountApi`。后端新增或改名分组时，要在 `tool/api_client/tonik.yaml` 里补上对应关系，否则新分组会生成成 `AnonymousApi` 这样的名字。
- 错误码是一个枚举。生成配置给它加了 `unknown` 一档：服务端发来这个版本不认识的错误码时，客户端得到 `unknown`，而不是把应答当成读不懂。
