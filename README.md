# Atlas 24H2 Playbook

> 基于 Atlas 的 Windows 11 24H2 优化配方：全程离线安装，功能开关集中管理。

## 项目简介

**项目目的**：Atlas 后续版本不再支持 24H2，而作者需要长期停留在 24H2，因此以最后一个支持 24H2 的 `0.5.0-hotfix` 为起点维护这个个人版本。实际安装和使用中发现官方配方的许多选项并不适合作者需求；此前还做过一版移除第三方软件安装的改动；再加上借助 DeepSeek 了解并比对了另外 4 个开源优化工具，发现它们各自包含 Atlas 未覆盖或做法不同的功能，于是逐步形成了本项目的开发与调整过程。

- **项目来源**：分支自 [Atlas-OS/Atlas](https://github.com/Atlas-OS/Atlas) 的 [0.5.0-hotfix](https://github.com/Atlas-OS/Atlas/releases/tag/0.5.0-hotfix)，面向 Windows 11 24H2；上游原版说明见存档 [`docs/README-old.md`](docs/README-old.md)。
- **当前配方版本**：`0.5.10`（定义在 `src/playbook/playbook.conf`）。
- **开发工具**：[CodeBuddy](https://www.codebuddy.ai/) + [DeepSeek-V4.1-Flash](https://www.deepseek.com/)。

## 测试规格

| 项目 | 值 |
|---|---|
| 版本 | Windows 11 IoT 企业版 LTSC |
| 版本号 | 24H2 |
| 操作系统版本 | 26100.1742 |

## 如何使用

1. 支持 Windows 11 24H2（26100）/ 25H2（26200）。
2. 下载并安装 **AME Wizard**：官网 <https://amelabs.net>（安装说明另见 Atlas 文档 <https://docs.atlasos.net/getting-started/installation/>）。
3. 安装前满足配方要求（`playbook.conf`）：Defender 已关闭、系统无杀毒软件运行、UCPD 已禁用、已接通电源；本配方已移除联网要求，可离线安装。
4. 从本仓库 Releases 下载已打包好的 `.apbx` 文件。
5. 运行 AME Wizard，加载该 `.apbx`，在向导中勾选所需选项（共 8 项，见[改动内容](#重设用户选项)）并完成安装，期间不要关闭窗口。
6. 安装完成后：
   - 切换某项功能：运行 `C:\Windows\AtlasModules\Scripts\AtlasSettings.ps1`，见[设置面板](#设置面板atlassettingsps1)。
   - 第三方程序（Edge、Chrome、Office 等）遥测防护：运行 [`scripts/启用遥测防护.ps1`](scripts/启用遥测防护.ps1)。
   - 需要启用 / 检查 SMB 服务器共享：运行 [`scripts/启用SMB服务.ps1`](scripts/启用SMB服务.ps1)（加 `-Yes` 自动修复未通过项）。

## 改动内容

### 借鉴开源优化工具

调研并移植了以下开源优化工具的部分功能：

- **[hellzerg/optimizer](https://github.com/hellzerg/optimizer) — Optimizer 17.2**
  - 对照其 11 个分组（系统、常规应用、隐私、磁盘、游戏、触碰、Windows Update、任务栏、附加功能等）逐组补漏
  - 补禁 `diagsvc`、`dmwappushservice` 等服务；补齐遥测残留 7 条、新闻 / 广告 / 搜索建议 6 条；Edge 精简补 `HubsSidebarEnabled`
  - `LowLevelHooksTimeout=1000` 按其思路改用 DWORD 写入（Optimizer 的 REG_SZ 写法实际无效）
  - 刻意不动 `WdiServiceHost`，保留事件查看器的诊断报表
- **[memstechtips/Winhance](https://github.com/memstechtips/Winhance) — Winhance**
  - Edge AI 精简策略（Microsoft Edge AI 分组，10 条，HKLM / HKCU 各一份，对应“精简 Edge AI 功能”选项）
  - 禁止驱动协同安装 `DisableCoInstallers=1`（其“驱动程序协同安装程序”项）
  - 参考其系统服务推荐值调整部分服务；遥测防护脚本的 Office AI 6 项只读检查（Microsoft Office AI 分组）
- **[yasewang1337-svg/winutil-cn](https://github.com/yasewang1337-svg/winutil-cn) — WinUtil CN**
  - Windows AI 禁用：记事本 AI 策略与禁用 `WSAIFabricSvc`
  - 机器级推广应用内容策略 `DisableWindowsConsumerFeatures=1`
  - Edge 精简策略（刻意剔除 `ConfigureDoNotTrack`）
  - 开始菜单隐藏推荐区（取值方向取反，使家庭版 / 专业版也生效）
- **[ZyperWave/ZyperWinOptimize](https://github.com/ZyperWave/ZyperWinOptimize) — ZyperWin++ 4.1**
  - Edge 策略补充：`ComposeInlineEnabled`、`ShowDownloadsInsecureWarningsEnabled`（禁用不安全下载警告，Edge 界面无入口）

### 移除联网行为

初版配方（`0.5.0-hotfix`）中所有需要联网的行为均已移除，安装可完全离线完成：

- **元数据**：去掉 `playbook.conf` 的 `Internet` 前置要求，以及指向 `Atlas-OS/Atlas` 的 `<Git>` 更新检查。
- **下载安装脚本**：删除 `SOFTWARE.ps1`（用 `curl` / 抓页面下载并安装 Atlas Toolbox、Brave、Firefox、Chrome、7-Zip、NanaZip、VC++ 运行库、DirectX）、`LIBREWOLF.ps1`（GitLab API 查版本、GitHub 下载更新器）、`installToolbox.ps1`、`InstallSoftware.ps1`（`winget install`）与 `RemoveEdge.ps1`（访问 `microsoft.com/robots.txt` 做联网检测、调用 `edgeupdates.microsoft.com` API 并下载 Edge 安装包）。
- **桌面工具入口**：随旧版 AtlasDesktop 目录删除 `wingetCheck.cmd`（`ping www.microsoft.com` + `winget search`）及依赖它的 Copilot / FSO / Web Search / Open-Shell / Process Explorer 安装脚本；其中 Open-Shell 入口还会用 `curl` 调 GitHub API 下载 Fluent-Metro 皮肤。
- **默认用户 hive 同步**：`Apply_Default_Hive` 不再从 PSGallery 安装 `FxPSYaml` 模块，改用正则直接提取 HKCU 路径。
- **驱动更新**：删除通过 PSGallery 安装 `PSWindowsUpdate` 模块的 `UpdateDrivers.ps1`，以及带文档跳转链接的 `ToggleDefender.ps1`。

### 移除第三方应用安装

配方只做系统组件与设置调整，不再安装任何第三方应用：

- `playbook.conf` 删除 Atlas Toolbox 安装复选框与浏览器选择页（Brave / Firefox / Chrome / LibreWolf）。
- 删除 `AtlasDesktop/1. Software/`（软件安装菜单、Edge 安装 / 卸载入口），以及 Open-Shell、Process Explorer、Fluent-Metro 皮肤等第三方安装脚本；配方不再借助 `winget` 或下载器安装外部软件。
- 清理第三方应用定制：7-Zip 文件关联、第三方浏览器关联、NVIDIA 专用服务调整。
- 第三方程序的遥测处理（AMD、Chrome、Edge、NVIDIA、Office、Visual Studio）移出安装流程，改为装完对应软件后手动运行 [`scripts/启用遥测防护.ps1`](scripts/启用遥测防护.ps1) 检测并补齐。

### 重构脚本与配置

- **YAML 合并**：`Configuration/` 下约 190 个零散 yml 合并为 19 个，tweaks 按主题归并为 11 个文件（网络、性能、隐私、易用、安全、精简等）。
- **脚本精简**：`Executables/` 按安装流程阶段重新分文件夹，脚本统一为下划线命名、默认静默、去掉交互等待；yml 中带嵌套引号的长命令拆为独立 ps1；清理旧 AtlasDesktop / Toolbox 面板与主题文件，`.reg` 注册表项内联进 Settings 模块。
- **去除主题与壁纸**：删除壁纸包（约 42.8 MB）、5 个 `.theme` 与 Themes 模块，桌面改为纯色、锁屏回退系统默认。
- **清理开发辅助与打包链**：删除 `src/_local`、`src/release-zip`、`src/sxsc-disabled`、旧的本地打包脚本与失效启动配置，同步整理 `.gitignore`、`.gitattributes`、`.editorconfig`。
- **规模变化**：仓库文件总数 559 → 166，yml 191 → 19、cmd 199 → 11、`.reg` 19 → 0、`.url` 48 → 0、`.theme` 5 → 0。
- **设置入口统一**：设置项收拢到单一的 Settings 模块（5 个 Domains、70 项），yml 直接调用设置的次数由 18 次降到 7 次，其余改由安装默认项一次应用。

### 其他改动与修复

- **右键菜单**：`TakeOwnership`、`ContextMenuTerminals` 的 5 个 `.reg`（共 442 条注册表项）内联进 Settings 的 `ContextMenus` 域，并新增“移除添加到收藏夹右键菜单”选项。
- **其他行为调整**：`CDPSvc` 降为手动；补禁 QueueReporting、StartupAppTask、FamilySafetyMonitor 等计划任务；`SmbDirect`、`WindowsMediaPlayer` 改为 DISM 禁用，DirectPlay 保持默认禁用。
- **修复**：SmartScreen 组件包键位与 `ScanWithAntiVirus`；`default.yml` 升级条件导致全新安装跳过默认设置；PowerSaving 交互卡死与缺少工作目录；Mitigations CPU 检测、Battery Flyout 文件名、SMB / 蓝牙服务漏迁；更新版本脚本与远程协助防火墙错误；Spotlight 键名拼写错误。
- **脚本合并**：第三方遥测 6 个应用脚本合并为 `启用遥测防护.ps1`，工具链准备合并进 `构建CBS组件包.ps1`，SMB 体检改名为 `启用SMB服务.ps1`。

### 重设用户选项

由初版的多页单选 / 复选（Defender、CPU 缓解、自动更新、若干 tweaks 复选框、Atlas Toolbox、浏览器选择）精简为 **2 页 × 4 项共 8 个中文复选框**；选项 ID 保持英文供 YAML 门控，界面文字与说明为中文。

**第 1 页：安全、更新与性能**

| 选项 | ID | 默认 | 说明 |
|---|---|---|---|
| 禁用 Defender | `defender-disable` | 勾选 | 移除 Defender 组件（安装 `NoDefender` + `NoTelemetry` CBS 包）；不勾选则只装 `NoTelemetry`，保留 Defender 并恢复保护开关。有第三方杀毒或使用虚拟机时可勾选 |
| 禁用 Windows 自动更新 | `auto-updates-disable` | 勾选 | 停止自动下载与安装更新并排除驱动更新，仍保留更新提醒；不勾选保持 Windows 默认自动更新 |
| 禁用 Windows AI 功能 | `windows-ai-disable` | 勾选 | 关闭 Copilot、Click to Do、AI 代理 / 连接器、画图 / 记事本 AI、Recall（策略 + DISM 功能）、`WSAIFabricSvc` 与 Copilot 键映射等 |
| 最大性能 | `disable-power-saving` | 不勾选 | 关闭节能特性与省电限制并套用性能电源方案，适合台式机或性能优先；不勾选保持默认节能并设为平衡方案 |

**第 2 页：功能与精简**

| 选项 | ID | 默认 | 说明 |
|---|---|---|---|
| 精简 Edge | `edge-bloat-disable` | 勾选 | 关闭 Edge 推广、推荐、Rewards、购物助手与 Copilot 侧边栏策略；不勾选则撤销这些策略 |
| 精简 Edge AI 功能 | `edge-ai-disable` | 勾选 | 关闭 Copilot 上下文、内置 AI API、AI 历史搜索、AI 主题与 DevTools AI 等策略；不勾选则撤销 |
| 禁用 Windows 搜索索引 | `disable-search-indexing` | 勾选 | 停用 `WSearch` 服务并写 `RespectPowerModes=1`，使用 Everything / Listary 等时适合勾选；不勾选恢复完整索引 |
| 禁用手机连接 | `disable-phone-link` | 勾选 | 禁用 Phone Link 相关策略并限制微软账户连接；不勾选则撤销限制，恢复手机连接 |

以上 8 项之外的其余开关（打印、蓝牙、休眠、VBS、CPU 缓解、视觉特效等）不占用安装选项：部分采用固定默认值，安装后均可通过 [`AtlasSettings.ps1`](#设置面板atlassettingsps1) 随时修改。

## 安装流程总览

完整步骤见 [`docs/安装流程总览.md`](docs/安装流程总览.md)。按 `custom.yml` 执行顺序共 9 个阶段：

1. **准备**：挂载默认用户 hive，清理旧 Atlas 目录（仅升级），把 `Executables` 部署为 `C:\Windows\AtlasModules`，暂停更新与通知，预编译 PowerShell，磁盘清理，隐藏不需要的设置页。
2. **系统环境**：加入系统 `PATH`，DISM 禁用 `SmbDirect`、`WindowsMediaPlayer`，移除步骤记录器，清理组件存储。
3. **服务与驱动**：备份默认启动类型，禁用 `OneSyncSvc`、`DiagTrack`、`WerSvc`、`Spooler`、`SysMain` 等服务及部分驱动服务，按选项处理 `WSearch`。
4. **组件与 Defender**：关闭智能应用控制，移除 OneDrive，按选项安装 `NoDefender` / `NoTelemetry` CBS 组件包。
5. **应用移除**：移除 Teams、Copilot 等 35 项 AppX 并反注册，清理缓存。
6. **安装默认项**：单进程应用全部 `AutoApply` 设置（53 项）。
7. **旧版回退（仅升级）**：删除旧版显示策略。
8. **Tweaks**：网络、性能、隐私、易用性、安全、精简、脚本类、杂项 8 组调整。
9. **收尾**：把 HKCU 设置同步到默认用户 hive、卸载 hive，执行策略收紧为 `RemoteSigned`。

## 设置面板：AtlasSettings.ps1

安装后所有功能开关的统一入口。旧版 Atlas 的开关是散落在 `C:\Windows\AtlasDesktop\` 下的成对 `.cmd` 脚本（约 160 个，按 9 个编号目录分类，例如 `3. General Configuration\Hibernation\Disable Hibernation (default).cmd` 与 `Enable Hibernation.cmd`），要改功能得自己翻目录找脚本执行；现在全部收进 `AtlasSettings.ps1`，直接运行即可。

- **位置**：安装后为 `C:\Windows\AtlasModules\Scripts\AtlasSettings.ps1`；开发时也可直接运行仓库内 `src\playbook\Executables\Scripts\AtlasSettings.ps1`。
- **设置项**：常规、界面、高级、安全、右键菜单 5 组共 70 项，定义在 `Scripts\Modules\Settings\`（`Settings.psm1` + 5 个 Domains 文件），每项只定义一次（支持的模式、默认值、检测与写入逻辑）。
- **统一实现**：菜单与命令行共用 `Set-AtlasSetting -Name <项> -Mode <模式>`，修改后自动刷新桌面外壳立即生效。

**使用方式**（普通权限运行即可，需要写 HKLM 时会自动请求提权）：

| 命令 | 作用 |
|---|---|
| `AtlasSettings.ps1` | 交互菜单：选分组 → 选设置项（显示当前状态）→ 选目标模式（标出默认与当前），输入 `0` 返回 |
| `AtlasSettings.ps1 -List` | 列出全部设置：分组、名称、说明、可用模式、默认值与是否自动应用 |
| `AtlasSettings.ps1 -Defaults` | 一次性应用所有自动应用项的默认值，返回失败数量（非零即失败） |

## 后续开发

### Playbook 改动核对：Playbook改动核对.ps1

重构或修改 playbook 时用的只读核对工具（`scripts\Playbook改动核对.ps1`），合并三件事：

- **快照**：安装前后各采一次系统状态（清单涉及的注册表键、关注子树、服务 / 驱动、计划任务、AppX、组件特性、设备等，单次约 1–2 MB），并复制 AME 日志。
- **清单**（`-b`）：静态扫描 playbook 所有会改动 Windows 的语句——yml 动作、cmd / ps1 / reg、Settings Domains 的 `Apply`（AST 展开常量、`foreach`、`ForEach-Object` 与可判定的 `if`）、CBS 组件清单——生成 `改动清单.csv` 和默认 `忽略规则.txt`。
- **比对**（`-c`）：清单 + `before` / `after` 两份快照 + AME 日志，输出 `比对结果.csv`，逐条标记 已生效 / 无需改动 / 未生效 / 未声明-新增 / 未声明-已变化 / 日志异常 等状态，并识别“未生效-未执行”“未生效-疑被组件包覆盖”“未生效-未挂载”等情况。

**推荐流程**：

| 命令 | 作用 |
|---|---|
| `.\scripts\Playbook改动核对.ps1 -b` | 生成 / 更新 `改动清单.csv` 与 `忽略规则.txt` |
| `.\scripts\Playbook改动核对.ps1` | 快照模式（需管理员，会自动提权）：首次记 `before`，第二次记 `after`；已有两份快照时询问标记（`b` 开新一轮、回车继续 `after`） |
| `.\scripts\Playbook改动核对.ps1 -c` | 比对，自动取最新 before / after 快照与对应 AME 日志 |


**参数简写**：`-b` BuildList、`-c` Compare、`-g` Tag（快照标记，可自定义）、`-f` From、`-t` To、`-l` Logs、`-r` Root（playbook 根目录，默认 `..\src\playbook`）、`-o` OutDir（默认 `scripts\改动核对`）、`-n` NoPause。

### 构建 CBS 组件包：构建CBS组件包.ps1

修改 `src/sxsc/` 下的组件包配置后，用于重新生成并替换 `src/playbook/Executables/Packages/` 中的 CBS 组件包（`Z-Atlas-NoDefender-Package*.cab`、`Z-Atlas-NoTelemetry-Package*.cab`，各含 amd64 / arm64 两份）。脚本位于 `scripts\构建CBS组件包.ps1`，工具链、源码目录和产物都相对仓库根定位，在任意目录运行均可。

> [!WARNING]
> **CBS 组件包与注册表写入的冲突**：替换清单里的 `registry_keys` 是组件注册表值的完整声明，不是增量。原 Windows 组件声明过、替换清单没重新声明的值，会在装包时被排定删除，并在 CBS 提交阶段（通常重启后）落盘生效，晚于 playbook 的所有在线写入（即 `!registryValue` 写了也会被删除或覆盖）。因此修改前先查 Windows 原版组件清单：原版声明过的值只能改目标值、不能删声明；也不要对 CAB 清单已声明的同一路径 / 值名在 `Configuration/**` 再写 `!registryValue`。例如 `ScanWithAntiVirus`、`EnableSmartScreen`、`SmartScreenEnabled` 已归 SmartScreen 组件清单管理，`security.yml` 不再重复写入。

**修改配置**（`src/sxsc/`）：

| 文件 | 对应组件包 |
|---|---|
| `Atlas-Defender-Remover.yaml` / `Atlas-Defender-Remover-Arm.yaml` | `Z-Atlas-NoDefender-Package`（移除 Defender / SmartScreen 等组件） |
| `Atlas-NoTelemetry.yaml` / `Atlas-NoTelemetry-Arm.yaml` | `Z-Atlas-NoTelemetry-Package`（移除遥测相关组件） |

- 顶层 `package`、`target_arch`、`version` 决定产物文件名（`<package>31bf3856ad364e35<arch><version>.cab`）。
- `updates` 列出要替换清单的组件（`target_component` + `target_arch` + `version`），`registry_keys` 的注意事项见上方警告。
- 改完配置直接构建即可，脚本会把生成的 CAB 覆盖到 `Executables/Packages/` 同名文件。

**默认用法**（首次先准备工具链，再一键构建全部）：

```powershell
.\scripts\构建CBS组件包.ps1 -s    # 首次/换机器：下载并准备工具链到 _toolchain\（免安装）
.\scripts\构建CBS组件包.ps1 -a    # 构建 src\sxsc 下全部 Atlas-*.yaml，并覆盖 Packages 里的 CAB
```

> 构建会写证书存储并签名，需要管理员权限，脚本会自动请求提权；`-s` 不需要。

流程：sxsc 生成清单 / `update.mum` / `update.cdf` → `makecat` 生成并签名 CAT → `makecab` 打包 → 签名 CAB（复用已有自签证书）→ 覆盖 `Packages` 下同名 CAB，输出 CAB 名、大小与 SHA256。构建后记得同步 Packages 的 SHA256 登记与最终打包。

**参数**：

| 简写 | 全名 | 作用 |
|---|---|---|
| `-s` | `-Setup` | 只准备工具链（Python 3.12 embed + PyYAML + SDK BuildTools + sxsc），不构建 |
| `-p` | `-Proxy` | 代理地址，默认 `http://127.0.0.1:7890`；下载先直连，10 秒无响应再走代理 |
| `-f` | `-Force` | 强制重新下载 / 解压 |
| `-c` | `-Config` | 指定要构建的配置，可多个（文件名或路径） |
| `-a` | `-All` | 构建 `src\sxsc` 下全部 `Atlas-*.yaml` |
| `-t` | `-Thumbprint` | 指定签名证书指纹（LocalMachine\My），不指定则复用已有同用途证书 |
| `-nc` | `-NoCopy` | 构建后不覆盖 `Packages` 里的 CAB |
| `-n` | `-NoPause` | 结束时不等待按回车 |

## 相关文档与链接

- [`docs/README-old.md`](docs/README-old.md)：上游原版 README（项目介绍、特性说明、官方文档与社区链接）
- [`docs/安装流程总览.md`](docs/安装流程总览.md)：安装流程逐条步骤
- [`src/playbook/Executables/README.md`](src/playbook/Executables/README.md)：内置第三方二进制的来源与 SHA256 清单
- [AME Wizard](https://amelabs.net) · [Atlas 文档](https://docs.atlasos.net) · [Atlas-OS/Atlas](https://github.com/Atlas-OS/Atlas)

## 许可与说明

- 本项目基于 [Atlas-OS/Atlas](https://github.com/Atlas-OS/Atlas)，以 **GNU General Public License v3.0** 发布，许可证全文见 [`LICENSE`](LICENSE)。
- 本配方会移除系统组件、禁用服务并修改大量系统设置，建议先在虚拟机快照中验证，使用风险自负。
