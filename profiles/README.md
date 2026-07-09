# Malleable C2 Profiles

将 Malleable C2 Profile 文件（`.profile`）放置到此目录。

TeamServer 容器会将此目录挂载为 `/app/profiles/`。

## 使用方法

在 `.env` 文件中设置：

```bash
COBALT_STRIKE_PROFILE=/app/profiles/your-profile.profile
```

## 注意事项

- Profile 文件包含 C2 基础设施的配置信息，请妥善保管
- `.profile` 和 `.c2` 扩展名的文件已被添加到 `.gitignore`，不会被提交到版本控制
- 修改 Profile 后需要重启 TeamServer 容器才能生效：
  ```bash
  docker compose restart teamserver
  ```
