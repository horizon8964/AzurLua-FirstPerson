# AzurLua-FirstPerson

**第一人称** · camera.firstperson **0.1.2**

Author: **horizon8964** · [MIT](LICENSE) · Windows x64

This repository contains only this optional mod. The loader and EXE manager are maintained separately in **AzurLua**.

## 安装 / Install

1. 先安装独立仓库 AzurLua 的 EXE 加载器（推荐 0.2.19，运行时脚本需 0.2.12+）。
2. 从本仓库 Releases 下载 `camera.firstperson-0.1.2.zip`。
3. 在管理器点击 **导入 Lua 模组**，选择 ZIP 后勾选启用；导入默认关闭。
4. 正常启动游戏进入大世界，在管理器打开此模组配置。

## 使用

默认 **F7** 切换第一／第三人称，可自定义快捷键。隐藏头部、头发及关联头饰，保留身体和原角色骨骼、碰撞。支持视野、眼位高度、水平前移和稳定机位。机位以实际头颈定位，绘制前校正移动跟随。菜单、拍照和演出相机期间暂停，停用或还原后恢复相机和模型。已修正脖子偏心、前进跟随和低头看到模型内部，用户实测反馈正常。

## HUD 隐藏

HUD 功能已内置，无需另装 hud.hide。默认 **F9** 独立显示／隐藏 HUD，在第一人称和第三人称都可使用。F7 与 F9 均可在同一配置页自定义，支持 Ctrl、Alt、Shift 组合。

配置页可选择“进入第一人称时自动隐藏 HUD”（默认关闭）。开启后，进入第一人称会暂时隐藏 HUD；F9 可手动恢复。退出第一人称时恢复进入前的 HUD 选择。默认仍保留 F9 独立控制方式。

支持同时隐藏世界标记、名字和血条，以及启用模组时自动隐藏。地图、背包、弹窗与加载界面保留；输入文字或游戏未获焦点时不触发快捷键。停用时同时恢复相机、角色模型和 HUD。

相机设置继续使用原有键名；新增 HUD 设置位于同一份 `config/camera.firstperson.ini`，以 `hud_` 开头。旧独立 HUD 模组应停用，避免重复接管；原 `config/hud.hide.ini` 可留作备份。配置页需要 AzurLua 0.2.19+。

## 配置扩展接口

模组自带 `mod/config.ui.json`，AzurLua 0.2.19+ 会自动生成配置页，无需为此模组注册专用窗体。INI 键名与旧版一致，已有设置继续使用，默认快捷键仍为 F7。旧管理器继续使用原有第一人称配置窗体；旧版在线下载器不接收此新增 JSON，请先升级加载器或手动导入 ZIP。

## Tests and packaging

Build the separate AzurLua source, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\test.ps1 -LoaderRoot ..\AzurLua
python tools/package.py --output release
```

The test fixture/runtime are supplied by the loader tree; module source is only under `mod/`. Packaging creates one ZIP that the manager can import and refuses to overwrite an existing archive.

## Compatibility

Currently tested on the Chinese client. Other clients and game versions require runtime/API validation. No game models, textures, executables, personal configuration or runtime logs are included.
