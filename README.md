# Pocket Slime · 口袋史莱姆

<div align="center">
  <img src="slime-site/assets/slime.svg" width="180" alt="蓝色史莱姆插画">
  <h3>把一团软乎乎的史莱姆，装进口袋里。</h3>
  <p>点一点、按一按，拎起来，再轻轻甩出去。</p>
  <p>用 Godot 和 GDScript 制作的离线数字玩具，正在打磨第一只史莱姆的触摸手感。</p>
  <p><a href="#效果演示">效果演示</a> · <a href="#现在可以玩什么">当前玩法</a> · <a href="#本地运行">本地运行</a></p>
</div>

<p align="center">
  <img src="https://img.shields.io/badge/Stage-Demo%200.2.0-66bfea" alt="阶段：Demo 0.2.0">
  <img src="https://img.shields.io/badge/Engine-Godot%204.7-478cbf" alt="引擎：Godot 4.7">
  <img src="https://img.shields.io/badge/Script-GDScript-8fbf9f" alt="语言：GDScript">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-eacb89" alt="许可证：MIT"></a>
</p>

---

有时候打开手机，只是想随手揉点什么。

Pocket Slime 想做这样一个小东西：打开后直接进入房间，面前只有一只蓝色史莱姆。碰它一下会弹动，按住会变扁，拎起来会下垂，甩出去会落地、反弹，再慢慢安静下来。没有需要完成的任务，也没有需要照顾的数值，核心体验就是手指与这团软东西之间的反馈。

**当前是仍在开发的可玩原型。** 已支持拖动、形变、甩出和落地反馈。上方图片为展示插画，实际效果见下方运行录屏。

## 效果演示

当前 Demo 的电脑运行录屏，展示拖动、形变、甩出与落地反馈。

<p align="center">
  <a href="assets/demo/pocket-slime-gameplay.mp4"><img src="assets/demo/pocket-slime-gameplay.gif" width="640" alt="Pocket Slime 运行演示：拖动史莱姆后松手，身体随运动形变并落地回弹"></a>
</p>

<p align="center"><a href="assets/demo/pocket-slime-gameplay.mp4">查看 MP4 视频</a> · 约 11 秒 · 无声</p>

## 现在可以玩什么

电脑使用鼠标左键，Android 使用单指触摸。

| 操作 | 当前反馈 |
| --- | --- |
| 轻点身体 | 短促压缩、回弹，并带有表情变化 |
| 按住身体 | 身体逐渐压扁，松手后恢复 |
| 按住并拖动 | 身体跟随触点移动，保留延迟、弹性和局部牵拉形变 |
| 拎离地面 | 身体切换为悬空姿态，呈现下垂和拉伸 |
| 快速拖动后松手 | 根据释放速度甩出，随后受重力下落 |
| 碰到地面或左右边界 | 地面压扁与反弹、边界轻微回弹，余下运动逐渐收住 |
| 停下来观察 | 轻微呼吸、眨眼，以及随离地状态变化的接触阴影 |

场景目前是一间由简单几何元素组成的房间，采用竖屏布局。游戏运行不需要账号、后端或 API Key；Android 导出预设未开启 Internet 权限。

## 本地运行

### 在 Godot 中试玩

1. 安装 [Godot](https://godotengine.org/download/) 标准版，无需 .NET 版本。工程配置声明 Godot **4.7**，项目开发文档记录使用 **4.7.2**；建议优先沿用项目记录的版本，其他版本兼容性需自行验证。
2. 下载或克隆本仓库，在 Godot 项目管理器中选择「导入」，打开根目录的 `project.godot`。
3. 等待首次资源导入完成，按 **F5（运行项目）** 启动主场景 `scenes/main/Main.tscn`。
4. 用鼠标依次尝试轻点、按住、拎起、快速拖动并松手。

若 Godot 已加入 PATH，也可以在仓库根目录运行：

```powershell
godot --editor --path .
```

首次试玩建议观察：点击能否立即响应、抓起时身体是否跟随形变、甩出后能否落地并停稳。再连续快速拖动几次，检查是否出现穿出画面、卡住或持续抖动。

### 导出 Android APK

仓库包含名为 `Android` 的导出预设。导出前需要：

1. 安装与 Godot 版本匹配的导出模板。
2. 按 [Godot Android 导出文档](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) 配置 JDK、Android SDK 和编辑器中的路径。
3. 在「项目 → 导出 → Android」中检查包名、版本、签名和输出路径，再导出到 `export/` 等构建目录。

**现有预设仍含示例包名，输出路径为 `export/.apk`，使用前需填写实际名称。** APK、签名密钥及本机环境配置不随仓库提供；当前预设也不代表已经完成应用商店发布准备。

## 手感是怎样做出来的

这一阶段优先让动作看起来柔软、玩起来直接，再逐步完善物理表现。

- **输入与运动**：识别鼠标和触摸事件，跟随拖动目标，采样松手速度，再处理惯性、重力、摩擦和碰撞。
- **身体形变**：组合 `Polygon2D` 轮廓顶点变形、抓取位置影响和弹簧缩放，让拖动、悬空、按压与落地呈现不同姿态。
- **表情与阴影**：用简单几何图形绘制五官，按交互状态调整表情和接触阴影；空闲时加入克制的呼吸与眨眼。
- **参数调节**：拖动跟随、形变阻尼、释放力度、反弹和摩擦等参数通过 Godot Inspector 暴露，方便反复比较手感。

当前主要逻辑集中在 [`slime_controller.gd`](scripts/slime/slime_controller.gd)。仓库也保留了用于软体验证的 SoftBody2D 插件，但当前主角使用的是自写运动与轮廓形变逻辑；这里展示的效果不应理解为完整的软体物理模拟。

## 工程结构

```text
Pocket Slime/
├── project.godot                   # Godot 项目入口与显示配置
├── export_presets.cfg              # Android 导出预设
├── scenes/
│   ├── main/Main.tscn              # 房间、地面与主场景
│   └── slime/Slime.tscn            # 身体、五官和阴影节点
├── scripts/slime/
│   └── slime_controller.gd         # 输入、运动、形变与反馈
├── addons/softbody2d/              # 保留的软体验证插件及其许可证
├── slime-site/                    # 独立展示网页与插画资源
└── LICENSE                        # MIT 许可证
```

`slime-site/` 是展示页面，不是 Godot 游戏的 Web 导出。根目录另有 `node_2d.tscn`，当前启动入口仍以 `project.godot` 中的主场景配置为准。

## 反馈与参与

欢迎围绕具体手感提供反馈，例如「拎起后跟手太慢」「落地后滑得太远」「某个分辨率下身体被裁切」。描述时附上运行平台、设备或窗口尺寸、Godot 版本和复现步骤，能更容易定位问题；录屏尤其有帮助。

修改代码时，建议一次只调整一个行为，并对照轻点、按压、拖动、甩出和落地这条链路检查反馈是否一致。

## 许可与参考

项目代码采用 [MIT License](LICENSE)。仓库内的第三方内容保留各自许可证：

- [appsinacup/godot-softbody2d](https://github.com/appsinacup/godot-softbody2d)：用于软体验证，插件位于 `addons/softbody2d/`，附有独立的 [MIT 许可证](addons/softbody2d/LICENSE)。
