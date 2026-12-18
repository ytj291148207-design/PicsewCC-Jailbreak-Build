# Picsew-cc模块 1.2.0

面向 iOS 15–17.3.1、CCSupport。作者：Ntonia。

## 系统适配

- 部署目标 iOS 15.0，使用 iOS 16.5 SDK 编译；支持 iOS 15–17.3.1。
- 使用的 `CCUIToggleModule` 接口从 iOS 11 起存在；ReplayKit 的 `setupSystemBroadcastWithExtension:handler:` / `startSystemBroadcastWithHandler:` / `stopSystemBroadcastWithHandler:` 在 iOS 15–17 的 ReplayKit 运行时类中均存在（私有接口，仍需真机验证）。
- `rootless` 与 `roothide` 两种包分别生成；iOS 15–17.3.1 的 rootless/roothide 越狱环境可选择对应架构。

## 功能

- 第一次点击模块：2 秒后启动 Picsew 广播扩展 `com.sugarmo.ScrollClip.ScreenRecording`，第一次震动代表开始录制；
- 再次点击模块：停止广播，第二次震动代表停止，模块恢复关闭状态；
- 不弹系统 App 选择面板；
- 不包含无触摸自动停止；
- 录制结束后等待 Picsew 弹窗，在 Picsew 查看长截图。

## 磁贴图标

- 1.2.0 恢复使用稳定的 stock `CCUIToggleModule` 模块类，避免自定义内容控制器在设备上导致模块消失。
- 图标使用完整 56×56 pt 透明画布；1.2.0 按不透明度 96 过滤发光边缘，只裁出实心 P 轮廓并居中绘制，修正光学偏左。
- 设置页滑杆：8–48 pt，实时刷新图标大小；
- 设置页“用 Filza 打开图标素材目录”动态解析当前 roothide `.jbroot-XXXX`，路径为 `Library/ControlCenter/Bundles/PicsewCC.bundle/CustomIcons`；
- 支持透明 `Icon@3x.png`（144×144）、`Icon@2x.png`（96×96）、`Glyph@3x.png` 等；替换后返回设置页或点“刷新磁贴图标”刷新。

## 安装

卸载旧版 `com.minis.picsewcc`，Respring，安装对应包（roothide 用 roothide 包），再 Respring。

直接启动/停止广播调用 ReplayKit 私有接口，仍需目标设备验证。