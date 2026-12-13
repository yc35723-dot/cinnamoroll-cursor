# Cinnamoroll Cursors 大耳狗游標組

把 `../images` 裡的 16 張大耳狗圖案做成 Windows 滑鼠游標，只要雙擊就能套用或還原。

## 使用方式
- 安裝完或是解除安裝完一定要登出，尺寸才會正確
- 安裝(想試試看別的大小可以直接再運行一次這個腳本) 影片如下
https://github.com/user-attachments/assets/4928a0ae-c446-4f8a-a716-befe05aa3dba
- 解除安裝(恢復原來樣式) 影片如下
https://github.com/user-attachments/assets/9a14ec18-a5a9-4ed3-b003-3432131460da



| 動作 | 做法 |
| --- | --- |
| 套用游標 | 雙擊 **install.bat**，輸入想要的指標大小（1／2／3）後按 Enter |
| 還原預設 | 雙擊 **uninstall.bat**，按 `Y` 確認 |

- 不需要系統管理員權限，只會修改「目前登入的使用者」設定（HKCU），別台電腦的使用者不受影響。
- 換到任何 Windows 10 / 11 電腦都一樣：整個資料夾複製過去，雙擊 install.bat 即可。
- 游標檔會複製到 `%LOCALAPPDATA%\CinnamorollCursor\`，所以資料夾放在唯讀的網路磁碟或壓縮檔預覽裡也能安裝。
- 如果在某些視窗還看到舊游標，把滑鼠移過去或登出再登入即可；Windows 有時要重新載入才會全部更新。

## 16 個狀態對照

| 圖檔 | 狀態 | Windows 角色 | 出現時機 |
| --- | --- | --- | --- |
| `Normal.cur` | Normal | 標準指標 | 一般選取 |
| `Help.cur` | Help | 說明選取 | 指向需要說明的項目 |
| `Working.cur` | Working | 背景忙碌 | 程式背景處理中 |
| `Busy.cur` | Busy | 忙碌 | 系統忙碌中 |
| `Precision.cur` | Precision | 精確選取 | 十字準心 |
| `Text.cur` | Text | 文字選取 | 可輸入文字處（I 型） |
| `Handwriting.cur` | Handwriting | 手寫筆 | 手寫／手寫筆輸入 |
| `Unavailable.cur` | Unavailable | 無法使用 | 禁止放置／不可用 |
| `Move.cur` | Move | 移動 | 可拖曳移動 |
| `Horizontal.cur` | Horizontal | 水平調整大小 | 左右拉框 |
| `Diagonal.cur` | Diagonal | 斜向調整大小（↗↙） | 左上／右下角拉框 |
| `Vertical.cur` | Vertical | 垂直調整大小 | 上下拉框 |
| `Diagonal2.cur` | Diagonal2 | 斜向調整大小（↖↘） | 右上／左下角拉框 |
| `Alternate.cur` | Alternate | 替代指標 | 程式指定的替代箭頭 |
| `Link.cur` | Link | 連結選取 | 滑到超連結上 |
| `Extra.cur` | Extra | 人員選取 | Person 角色（部分程式使用） |

對照圖裡有兩隻都標成「Diagonal」，檔名不能重複，所以第二隻（斜躺那隻）存成 `Diagonal2.cur`，套用時給另一個斜向角色 `SizeNWSE`，兩隻都會用到。

## 游標大小

每支 `.cur` 內含 32、40、48、56、64、72、80、88、96、112、128、160、192、224、256 px 共 15 種尺寸，Windows 會依「設定 → 協助工具 → 滑鼠指標」的大小自動挑最清楚的尺寸，放大也不會模糊。
install.bat 的 1／2／3 就是幫你設定這個指標大小（32／64／96 px）。部分 Windows 版本要登出再登入才會套用新尺寸。

圖案本身會填滿約 88% 的游標方框（比預設箭頭 12×19 大很多），並且加了一圈白色描邊，深色和淺色桌布上都看得清楚。

## 想改圖重做

```bat
python build-cursors.py
```

會讀取 `../images/*.png`（檔名需與上表相同），重新產生 16 支 `.cur` 和 `preview.png`。需要 Python 與 Pillow、numpy。

## 檔案說明

```
cinnamoroll-cursor/
├─ install.bat          雙擊安裝（含大小選單）
├─ uninstall.bat        雙擊還原預設游標
├─ apply-cursor.ps1     安裝實際動作（install.bat 會呼叫）
├─ restore-cursor.ps1   還原實際動作（uninstall.bat 會呼叫）
├─ build-cursors.py     從 ../images 重新產生游標
├─ preview.png          16 種狀態預覽
├─ README.md            本說明
└─ *.cur                16 個游標檔
```

## 還原機制

安裝時會先把原本的游標設定匯出成 `backup\cursors-before-install.reg`（放在資料夾或 `%LOCALAPPDATA%\CinnamorollCursor\`）。`uninstall.bat` 會匯入這份備份，把電腦恢復成安裝前的樣子；如果沒有備份（例如只把 `.cur` 複製到新電腦），會改回 Windows Aero 預設游標。
