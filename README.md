# Octop App

**Octop 手机客户端** —— 腾讯云开源项目 [Octop](https://github.com/TencentCloud/Octop) 的全功能移动客户端。

Octop 是一个自托管、多用户、多 Agent 的 AI 助手平台。本 App 用 Flutter 实现，单代码库出 Android + iOS，目标是把 Web Dashboard 的能力以原生、手势优先、推送友好的方式搬到手机。

## 功能方向

- **全功能对等**：对话、专家管理、定时任务、系统管理，覆盖 Octop 官方 API 的主要能力
- **多实例**：支持保存多个自托管 Octop 实例地址，一键切换
- **实时对话**：基于 WebSocket 的流式输出，支持 mid-turn steering（中途引导/停止）
- **安全**：JWT 令牌加密存储（Keychain / Keystore），自动续期

## 技术栈

- Flutter + Dart
- 状态管理：Riverpod
- 网络：Dio（REST）+ web_socket_channel（聊天流）
- 本地存储：Hive + flutter_secure_storage

## 目录结构

```
lib/
├── main.dart
├── app/            # 主题、路由
├── core/
│   ├── api/        # REST 客户端 + 各领域服务 + 错误封装
│   ├── ws/         # WebSocket 聊天流
│   ├── store/      # 多实例存储 + 令牌安全存储
│   └── notify/     # 本地推送
├── features/
│   ├── auth/       # 登录、多实例
│   ├── chat/       # 对话
│   ├── agents/     # 专家
│   ├── cron/       # 定时任务
│   └── more/       # 系统/设置
└── shared/
```

## 构建

```bash
flutter pub get
flutter run            # 运行
flutter build apk      # Android
flutter build ios      # iOS
```

## API 参考

基于 Octop 官方 API 文档 `docs/api.md`，所有端点挂载于 `/api` 下，认证使用 JWT（Bearer Token）。

## License

MIT
