# 开发引导

## 项目定位

MY-Easy-Pic-Bed 是一个基于 Python/Flask 的个人本地图床项目。核心用户流程是上传文件到 `pics/`，然后通过 `/uploads/<filename>` 获取直链。用户可能直接在文件系统中管理图片；文件系统中的文件是直链访问的事实来源。

## 结构与运行

- `app.py`：Flask 路由、网页/API 上传、直链文件服务和 `app.run()` 启动入口。
- `config.ini`：监听地址、端口、最大请求体大小。
- `templates/bs_index.html`、`static/`：网页和静态资源。
- `pics/`：运行时上传目录，按当前工作目录解析。Windows `start.bat` 应切换到项目根目录后运行。
- `db.py`、`schema.sql`、`instance/my-easy-pic-bed.sqlite`：SQLite 图片元信息及首页计数。数据库不保存文件，也不参与直链服务；当前 app.py 的上传与首页仍查询/写入数据库，不能未改代码就删除数据库。
- `start.bat`、`stop.bat`：Windows 双击入口，PowerShell 实现分别在 `start.ps1`、`stop.ps1`；具体行为和操作说明见下方“Windows 启停脚本说明”。

## 当前接口约定

- `GET /`：渲染首页和数据库记录数。
- `POST /`：网页上传，表单字段为 `file`，成功后 PRG 重定向并显示直链。
- `POST /local_pic_host`：外部上传 API，字段为 `file`，期望成功 JSON 含 `file_data` 直链。此接口原样使用上传文件名，重名会覆盖文件；不要擅自把它描述成安全的通用上传接口。
- `GET /uploads/<filename>`：从配置的 `UPLOAD_FOLDER` 直接发送文件，不查数据库。
- 当前配置默认监听 `127.0.0.1`；不要在未加入认证、限流等保护前建议暴露公网。

## Windows 启停脚本说明

### `start.bat` 和 `start.ps1`

- `start.bat` 是双击入口，只负责切换到项目目录并调用 `start.ps1`；PowerShell 逻辑单独放在 `.ps1` 中，避免在 cmd 中内嵌多行 PowerShell 命令时被 `^`、引号或路径中的空格破坏解析。
- `start.ps1` 查找 `python.exe`，未找到时尝试 `py.exe -3`；需要预先安装 Python、Flask 及项目依赖。
- 在后台启动应用，标准输出写入 `pics-bed.log`，错误输出写入 `pics-bed-error.log`，进程 ID 保存到项目根目录的 `.pics-bed.pid`。
- 再次启动时，若 PID 指向命令行包含 `app.py` 的进程，会报告已在运行而不重复启动；PID 过期时会清理 PID 文件后继续启动。
- 启动后应检查错误日志并访问配置的地址验证服务；脚本的短暂存活检查不等于 HTTP 健康检查。失败时批处理应暂停，避免双击运行后错误窗口立即关闭。

### `stop.bat` 和 `stop.ps1`

- `stop.bat` 是双击入口，调用 `stop.ps1` 执行停止逻辑。
- `stop.ps1` 读取 `.pics-bed.pid`，检查对应进程命令行是否包含 `app.py`，确认后尝试停止；不会按映像名终止所有 Python 进程。
- PID 文件不存在时不停止任何进程；PID 已失效时清理 PID 文件；PID 指向其他程序时拒绝停止，避免误杀。
- 该脚本主要用于停止由当前 `start.bat` 启动并由 PID 文件跟踪的实例。若应用通过命令行、IDE、旧 `startProgram.exe` 或其他任务启动，可能没有对应 PID 文件，需通过实际启动方式停止。

### 开机自启

可在 Windows 任务计划程序中设置用户登录触发，执行项目的 `start.bat`，并将“起始于”设置为项目根目录；也可将快捷方式放入当前用户的启动文件夹。这是在用户登录后启动，不是登录前的系统服务。

上述脚本依赖 Windows cmd 和 PowerShell，仅适用于 Windows。修改 `.bat` 或 `.ps1` 后须在 Windows 环境验证首次启动、重复启动、正常停止、PID 文件清理、错误日志及异常进程保护；不要仅根据静态检查声称脚本行为已验证。

## 修改时的原则

1. 优先满足个人本地使用：上传和稳定直链是核心；避免为了完整管理功能引入不必要依赖。
2. 保持 URL 与 `pics/` 中实际文件映射清楚。注意 `upload_folder` 当前以 `os.getcwd()` 生成，不同工作目录可能产生不同图片目录。
3. 如果移除 SQLite，必须同时修改首页计数和所有上传写库代码，并更新文档；不能只删数据库文件，否则页面/上传会失败。
4. 上传错误应返回明确的 HTTP 状态和一致格式；保存文件与数据库写入失败时需考虑回滚/清理；避免误报成功链接。
5. `/local_pic_host` 当前源码声明 GET/POST，但 GET 分支引用未定义变量；触碰 API 时应修复为 POST-only 或实现有意义的 GET 行为，并保证客户端返回 JSON。
6. `start.bat` / `stop.bat` 不得通过映像名杀掉所有 `python.exe`。启动器应固定工作目录；停止逻辑应准确识别本项目 PID。必须在 Windows 验证脚本，不可声称未执行的验证已通过。
7. README 当前新增的“当前版本”说明优先于旧版历史内容。更新功能时同步维护 README 的接口、配置、启动和数据库描述。
8. 不覆盖用户已有的 `app.py`、`config.ini`、脚本改动；修改前先查看工作区状态与 diff。

## 测试与验证

仓库没有可见的自动化测试套件。改动后至少进行：

- Python 文件语法检查；
- 启动服务后检查 `/`、上传成功/拒绝、`/uploads/<filename>`；API 改动还要检查响应状态、JSON 和重复文件名；
- Windows 脚本必须在 Windows PowerShell/cmd 环境验证启停、PID 清理、错误日志及重复启动；
- 对文件系统/数据库操作区分“数据库记录”和“实际文件”，确认手动复制、删除时行为符合文档。

如环境不能运行应用或批处理，明确说明未执行，勿推断通过。
