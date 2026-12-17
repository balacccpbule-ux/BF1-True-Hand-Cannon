# 《战地 1》真·手炮 Mod（Obrez 圣沙蒙 75mm 主炮）

**Battlefield 1 — True Hand Cannon Mod (Obrez fires Saint-Chamond 75mm High-Velocity HE Main Cannon Shells)**

将副武器 **Obrez 手枪** 的弹药完整替换为法军重型突击坦克 **圣沙蒙（Saint-Chamond）75mm 高速高爆主炮炮弹**，保留 Obrez 原版手枪装填与持枪手感，让袖珍短截莫辛纳甘真正成为一发轰穿装甲与墙体的「真·手炮」。

---

## 核心特性 / Features

| 项目 | 原版 Obrez (`762x54mmr_pistol`) | 真·手炮（圣沙蒙 75mm 高速 HE） |
| --- | --- | --- |
| 直击伤害 (`Start / End`) | `100 → 45`（10–35m 衰减曲线） | **`180 / 180`**（全距离不衰减，已清空衰减曲线） |
| 爆炸伤害 (`BlastDamage`) | 无 | **`112`** |
| 爆炸半径 (`Inner / Outer`) | 无 | **`1.75 m / 5.0 m`** |
| 冲击力 (`Impact / Blast`) | `25 / 0` | **`1500 / 2000`** |
| 冲击波 (`Radius / Impulse`) | 无 | **`15 m / 500`**（镜头震动 `3 m`，风场强度 `200`） |
| 弹道重力 / 阻力 / 存活 | `-12 / 0.0025 / 1.5s` | **`-9.81 / 0.005 / 10s`** |
| 弹头 / 爆炸材质 (`MaterialPair`) | 普通步枪弹（无法伤坦克/拆楼） | **75mm 坦克穿甲/高爆破坏材质**（支持反甲、炸墙、拆楼、炸坑） |
| 曳光弹道 (`TrailEffect`) | 普通步枪曳光 | **坦克主炮曳光 `fx_wpn_tracer_tank`**（第一/第三人称可见） |
| 爆炸音效 (`DetonationEffect`) | 无 | **`sfx_explosion_medium`**（75mm 坦克炮爆炸音效） |

### 安全性与兼容性 / Compatibility
- **极简无冲突**：仅修改 **1 个 EBX 资源**（`gameplay/weapons/common/bullets/762x54mmr_pistol`），该弹药文件仅被 Obrez 手枪独占引用，不影响莫辛纳甘步枪或其他任何武器、兵种、AI 或地图层。
- **全地图安全**：所引用的 `fx_wpn_tracer_tank` 与 `sfx_explosion_medium` 均位于游戏全局公共武器包 `weaponsbundlecommon`，在非 DLC1 地图（亚眠、阿贡森林、西奈沙漠、流血宴厅等）同样 100% 正常触发，不会因缺包崩溃。
- **可叠加使用**：与 [连发爆炸马提尼 Mod (`BF1-Repeating-Martini`)](https://github.com/balacccpbule-ux/BF1-Repeating-Martini) 及其他武器/AI 模组零资产重叠，可直接在 Frosty Mod Manager 中同时启用。

---

## 安装方法 / Installation

1. 前往 [Releases](https://github.com/balacccpbule-ux/BF1-True-Hand-Cannon/releases) 下载 `BF1-True-Hand-Cannon-v1.0.0.fbmod`（或下载 `.zip` 解压得到 `真手炮.fbmod`）。
2. 打开 **Frosty Mod Manager 1.0.6.3+**（支持原版离线环境或 BF1BOT 离线人机版）。
3. 点击 **Add Mod(s)** 导入 `.fbmod` 文件并勾选 **Apply Mod**。
4. 点击 **Launch** 启动游戏，在副武器栏选择 **Obrez 手枪** 即可体验。

> 也可直接使用本仓库 `release/真手炮.fbmod`，核对校验值见 [SHA256SUMS.txt](SHA256SUMS.txt)。

---

## 可复现构建与校验 / Reproducible Build & Verification

如果你希望从本地原版《战地 1》数据直接重新生成 `.fbmod` 并逐字段校验（需准备 Frosty Mod Manager 1.0.6.3 目录与《战地 1》客户端）：

```powershell
# 1. 从原版游戏数据构建 release\真手炮.fbmod
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build-TrueHandCannon.ps1 `
  -GamePath "C:\Program Files (x86)\Steam\steamapps\common\Battlefield 1" `
  -FrostyDir "C:\Path\To\FrostyModManager"

# 2. 逐字段回读校验 .fbmod（可选附带 -GamePath 校验 FileGuid 与 Obrez 引用关系）
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Verify-TrueHandCannon.ps1 `
  -FrostyDir "C:\Path\To\FrostyModManager" `
  -GamePath "C:\Program Files (x86)\Steam\steamapps\common\Battlefield 1"
```

---

## 相关模组 / Related Mods
- [BF1-Repeating-Martini](https://github.com/balacccpbule-ux/BF1-Repeating-Martini) — 连发爆炸马提尼（25 发弹匣 · 1.85s 丝滑单周期换弹 · 低扩散低后坐 · 100 伤爆炸弹）
- [BF1-Emperor-AI](https://github.com/balacccpbule-ux/BF1-Emperor-AI) — 战地 1 离线人机 AI 增强

## 免责声明 / Disclaimer
本模组仅供 **离线单机 / 本地人机（BF1BOT） / 私人学习娱乐** 使用，**严禁在 EA 官方在线多人服务器中使用**。本仓库不包含任何游戏本体二进制文件或 Frosty 商业资源，仅包含开源构建脚本与单个武器弹药参数补丁。
