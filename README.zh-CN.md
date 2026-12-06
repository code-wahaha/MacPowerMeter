# Mac 电耗表

[English](README.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [MIT](LICENSE)

在 Intel Mac 的菜单栏看当前整机功率，分别累计插电和用电池时消耗的电量。程序在本机运行，不需要账号、网络或第三方运行库。

<img src="panel-zh.png" width="350" alt="中文面板显示实时功率、风扇转速、累计用电和小记">

## 编译和运行

需要 Intel Mac、macOS 15 或更新版本，以及能读取的 AppleSMC `PSTR` 功率传感器。编译需要带 Swift 和 macOS 15 或更新版 SDK 的 Xcode 命令行工具。已在 Intel MacBook Pro 上测试。其他机型的传感器可能不同，Apple 芯片机型尚未验证。

下载或克隆仓库，在 `build.sh` 所在目录运行

```sh
zsh build.sh
open build/MacPowerMeter.app
```

脚本会编译 Intel 版应用，在本机做临时签名，并运行计量测试。日常使用时，退出测试副本，把应用移到「应用程序」并从那里打开。想登录后自动启动，可把它加入「系统设置 → 通用 → 登录项与扩展 → 登录时打开」。同一时间只运行一份。

## 怎么用

- 点击菜单栏的瓦数展开面板，再点一次收起。右键可以切换简体中文、English、跟随系统，或退出。
- 插电和电池分别显示累计电量（kWh）和有效计量时长，合计为两项之和。只有展开面板时才读取可用的风扇转速。
- 开始一条有名字的小记，就能记录这段时间整台电脑用了多少电。切换电源后继续计量，点「结束」保存。清空累计会保留全部小记，正在计量的小记也会继续。

## 数字怎么算

程序约每秒读取一次整机功率，用相邻两次功率的平均值乘以经过的时间。平均使用 50 W，持续两小时，累计增加 0.10000 kWh。两种供电模式都估算整机用电，无法直接测量插座取电或单独计量电池充电。显示的小数位数不代表传感器精度。

系统通知电源有变化时，程序会重新读取供电状态。休眠、长时间中断、缺少读数，以及跨越电源切换的那一小段时间都跳过。读不到功率时显示横线。程序不会控制风扇或充电。

累计和小记名称只保存在本机的 `~/Library/Application Support/MacPowerMeter/energy-v1.json`，兼容旧版本。正常退出会立即保存，强制关机可能损失最后约 15 秒的记录。重新启动后接着累计，不补算关闭期间的电量。

## 实机测试

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
```

实机测试用临时记录打开真实面板，等程序自动退出即可。`Tests.swift` 还会检查供电切换、休眠间隔、清空累计和小记恢复。
