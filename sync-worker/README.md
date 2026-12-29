# pomodoro-ultra-sync

「专注一下 Ultra」的轻量单人账号与云同步服务（Cloudflare Worker + D1）。

- 首次部署后通过 `SETUP_CODE` 注册唯一账号，之后注册入口自动关闭
- 密码使用 PBKDF2-SHA256（10 万次迭代）+ 随机盐存储，登录令牌仅存哈希
- 同步接口用 `baseRev` 做乐观锁，冲突时返回 409 供客户端合并后重试
- 接口：`/api/health`、`/api/register`、`/api/login`、`/api/logout`、`/api/me`、`/api/sync`

部署：

```bash
# 1. 创建 D1 后把 database_id 写进 wrangler.toml，再执行 schema.sql
npx wrangler@3 d1 execute pomodoro-ultra-sync --remote --file=schema.sql
# 2. 设置首次注册口令（不要提交到仓库）
npx wrangler@3 secret put SETUP_CODE
# 3. 部署
npx wrangler@3 deploy
```
