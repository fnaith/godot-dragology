# SVG vs Godot Node2D/Control 可行性分析

針對 ADR-0001 的三大核心需求（推測渲染、抽屬性、插值）進行逐項對照。

---

## 1. 元素樹與身份

| SVG / React | Godot | 差異與對策 |
|---|---|---|
| `id` 全域唯一（字串） | Node `name` 僅在父層唯一 | **需自建全域 `id` property**（存於 `DragElement`），不可依賴 `name` |
| 樹結構 = JSX 虛擬 DOM | 樹結構 = SceneTree（Node 實例） | 採用 **脫離 SceneTree 的輕量節點物件**（`DragElement`），只在最終同步時映射到真 Node |
| `key` 為 React 專用 | 無對應 | **嚴禁使用 `key`**，ADR 已規定用 `id` |
| `dragologyZIndex` 字串（支援 `"/N"` 絕對層級） | `z_index` 整數 + `CanvasLayer` | **自建 `stacking_path: Array[int]`**，模擬 SVG 疊序邏輯（含絕對路徑 `"/N"`） |

**結論**：✅ 可支撐。需自建 `DragElement` 基類，包含 `id`、`transform_stack`、`stacking_path`、`props: Dictionary`。

---

## 2. Transform 系統

| SVG | Godot | 對策 |
|---|---|---|
| 字串 `"translate(10,20) rotate(45) scale(2)"` | `Transform2D` (3x2 仿射矩陣) | **內部用 `Transform2D` 運算，序列化時轉字串** |
| 右向左套用（最後寫的最先套用） | 矩陣乘法順序：`parent * child` | **`combine_transforms(a, b) = a * b`**（Godot 先套用 a 再 b） |
| `translate`、`rotate(deg, cx, cy)`、`scale(sx, sy)` | 同樣操作，但 rotate 中心點需手動處理 | **移植 `transform.ts` 邏輯**：parse → `Transform[]` → lerp → serialize |
| 插值：逐元件 lerp（translate/rotate/scale 分開） | `Transform2D.interpolate_with()` 只能整體 lerp | **必須自建 `lerp_transforms()`**：解構為元件 → 逐元件 lerp → 重組（同上游） |

**關鍵差異**：Godot `Transform2D` 不支援「以任意中心點旋轉」的單一矩陣表示（需 `translate(-c) * rotate * translate(c)`）。上游 `lerpTransformString` 已處理這點，**直接移植其 parse/serialize/lerp 邏輯到 GDScript** 即可。

**結論**：✅ 可支撐。核心邏輯可 1:1 移植。

---

## 3. 屬性插值系統

上游 `lerpValue(key, a, b, t)` 支援類型：

| 類型 | SVG 例子 | Godot 對應 | 可行性 |
|---|---|---|---|
| 數值 | `opacity="0.5"` `width="100"` | `float` / `int` | ✅ 直接 `lerp(a, b, t)` |
| 顏色 | `fill="#ff0000"` `stroke="rgb(255,0,0)"` | `Color` | ✅ `Color.linear_interpolate()`（但需注意色彩空間，上游用 Lab） |
| 路徑 | `d="M0,0 L100,100"` | `Array[Vector2]` 或 `Curve2D` | ⚠️ **需移植 `d3-interpolate-path` 邏輯**（將 path 字串解析為點陣列 → 對應點 lerp → 序列化） |
| 多邊形點 | `points="0,0 100,0 100,100"` | `PackedVector2Array` | ✅ 解析 → 逐點 lerp → 序列化 |
| Transform | `transform="..."` | `Transform2D` | ✅ 見上節 |
| 字串（非數值） | `font-family="sans"` | `String` | ❌ 不插值，取一方（上游同） |
| 陣列/物件 | `style={...}` `dragologyLerpProps` | `Array` / `Dictionary` | ✅ 遞迴同構插值（上游 `lerpData` 邏輯可移植） |

**特殊挑戰**：
- **SVG Path 插值**：上游用 `d3-interpolate-path`（複雜演算法：對應路徑段、分割、重新參數化）。GDScript 無現成庫。**選項**：(a) 移植簡化版（僅支援線性段）、(b) 限制範例不使用複雜 path、(c) 後期再補。
- **色彩空間**：上游用 `interpolateLab`（感知均勻）。Godot `Color.linear_interpolate()` 是 sRGB 線性插值。**可接受**（視覺差異小），或自行實作 Lab 插值。

**結論**：✅ 核心可支撐。Path 插值需決定取捨。

---

## 4. Bounds / 量測提取

上游 `getLocalBounds(element)` 針對各 SVG 元素類型硬編碼幾何計算：

| SVG 元素 | 幾何計算 | Godot 對應 |
|---|---|---|
| `<rect x y width height>` | AABB 直接算 | `Rect2(x, y, w, h)` |
| `<circle cx cy r>` | 圓包圍盒 | `Rect2(cx-r, cy-r, 2r, 2r)` |
| `<ellipse cx cy rx ry>` | 橢圓包圍盒 | `Rect2(cx-rx, cy-ry, 2rx, 2ry)` |
| `<line x1 y1 x2 y2>` | 兩點包圍盒 | `Rect2(min(x1,x2), min(y1,y2), abs(x1-x2), abs(y1-y2))` |
| `<polygon/polyline points>` | 所有點包圍盒 | 遍歷 `PackedVector2Array` |
| `<path d="...">` | **無精確 bounds**（上游回傳 empty） | 同上，或用近似 |
| `<text>` / `<foreignObject>` | **不計算**（回傳 empty） | `Label` 可用 `get_rect()`，但字體度量複雜 |
| 容器 `<g>` | 遞迴子元素 + 套用 child transform | 遞迴 `DragElement` 子樹 |

**關鍵差異**：
- SVG bounds 是 **local space**（未套用自身 transform），上層呼叫 `transformBounds()` 疊加。
- Godot `Control` 有 `rect_size`、`get_rect()`（含 transform），但 **僅限 Control 節點**。
- 自訂 `DragElement` 需實作 `_dragology_get_bounds()` 回傳 **local AABB**，協定已定義。

**結論**：✅ 可支撐。Built-in 元素（Rect, Circle, Line, Polygon, Path）各自實作 `get_local_bounds()`；自訂元件由開發者實作協定。

---

## 5. 推測性渲染（Speculative Rendering）

| 上游流程 | Godot 映射 |
|---|---|
| 1. `Draggable(state)` → JSX 樹 | 1. `render_func(state)` → `DragElement` 樹（脫離 SceneTree） |
| 2. `layerSvg()` → `LayeredSvgx`（扁平化、累積 transform、堆疊路徑） | 2. `layer_elements()` → `Dictionary[id, Layer]`（同邏輯） |
| 3. 對多個目標狀態各做 1-2 | 3. 對多個目標狀態各做 1-2 |
| 4. `lerpLayered()` / `lerpLayeredWeighted()` 按 ID 插值 | 4. `interpolate_layered()` 按 ID 插值（同邏輯） |
| 5. `drawLayered()` 依 stacking_path 排序輸出 | 5. `sync_layer.push_to_scene_tree()` 依 stacking_path 更新真 Node |

**效能關鍵**：
- 上游：JSX 是**不可變資料結構**，建構極快（微秒級）。
- Godot：`DragElement.new()` 建構物件較慢，**必須物件池**（`Array[DragElement]` 池，每幀重用）。

**記憶體模型**：
```
推測樹（每幀 N 棵）          顯示樹（1 棵）
┌─────────────────┐         ┌─────────────────┐
│ DragElement 池  │  混合   │ 真 Node (SceneTree) │
│ - id            │  ───▶   │ - id 對應        │
│ - transform     │         │ - props 更新     │
│ - props         │         │ - z_index 更新   │
│ - children[]    │         └─────────────────┘
└─────────────────┘
```

**結論**：✅ 架構可行。**關鍵工程**：`DragElement` 物件池 + `layer_elements()` / `interpolate_layered()` / `sync_layer` 三模組。

---

## 6. 自訂元件協定

| 上游 | Godot 協定 |
|---|---|
| React Component（opaque） | Godot Node/Scene（transparent via protocol） |
| `dragologyLerpProps` 指定要插值的 props | `_dragology_get_interpolatable_props()` 回傳全部可插值 props |
| 不參與 bounds 計算 | `_dragology_get_bounds()` 必須實作 |
| 不參與插值 | `_dragology_interpolate_props(start, end, t)` 自行插值內部狀態 |

**設計理由**：
- Godot Node 本身可攜帶狀態（`_ready`、信號、物理體），若完全 opaque 會失去 Godot 原生優勢。
- 協定讓開發者**選擇參與度**：簡單元件只回傳 `position`/`rotation`/`scale`；複雜元件可插值內部參數（如 shader uniform、skeleton pose）。

**結論**：✅ 協定設計合理，比上游更強。

---

## 7. 文字與字體

| SVG | Godot | 差異 |
|---|---|---|
| `<text x y font-size font-family>` | `Label` / `RichTextLabel` | **字體度量不同**（baseline、行高、字距） |
| 文字內容可插值（字串不插值，取一方） | 同 | ✅ |
| `getLocalBounds()` 不計算 text | `Label.get_rect()` 可得 | ⚠️ **需同步字體設定**（或要求開發者自行實作 bounds） |

**建議**：Built-in `TextElement` 封裝 `Label`，同步 `font_size`/`font`/`horizontal_alignment`；bounds 用 `Label.get_rect()`。**注意**：Godot 預設字體與 Web 不同，視覺會有差異。

---

## 8. 圖片與外部資源

| SVG | Godot |
|---|---|
| `<image href="url" x y width height>` | `TextureRect` / `Sprite2D` |
| URL 載入非同步 | `Texture2D` 預載或 `ResourceLoader.load()` |

**結論**：✅ 可支撐。Built-in `ImageElement` 對應 `TextureRect`。

---

## 9. 事件與輸入

| SVG / React | Godot |
|---|---|
| `onPointerDown` / `onPointerMove` / `onPointerUp` | `_gui_input(event)` / `_unhandled_input(event)` |
| `dragologyOnDrag` 屬性綁定 | `DragElement` 掛 `drag_spec_callback: Callable` |
| 事件冒泡到最近祖先 | Tree order 遞迴查找 |

**結論**：✅ Godot 輸入系統更完善（支援觸控、游戲手把、多點觸控擴展）。

---

## 10. 風險與缺口總結

| 風險 | 等級 | 緩解方案 |
|---|---|---|
| **SVG Path 插值演算法複雜** | 高 | Phase 1 只支援線性段（`M L H V Z`），複雜曲線 Phase 2 再移植 `d3-interpolate-path` 核心邏輯 |
| **推測樹建構效能**（N 狀態 × 每幀） | 中 | 物件池 + 避免 Dictionary 熱路徑 + 僅建構必要屬性 |
| **字體度量差異**導致視覺回歸失敗 | 中 | 基準圖用 Godot 渲染產生；字體嵌入專案（`.ttf`/`otf`） |
| **自訂元件協定實作負擔** | 中 | 提供 `DragElement` 基類預設實作（position/rotation/scale/color），常見情況無需寫協定方法 |
| **Stacking path 與 Godot z_index 映射** | 低 | `sync_layer` 統一處理：stacking_path → 扁平化 z_index（含 CanvasLayer 絕對層級） |
| **COBYLA 最佳化器移植** | 中 | 上游 `cobyla.js` 約 300 行，GDScript 直譯即可（純數學） |

---

## 11. Godot 特有優勢（超越 SVG）

| 能力 | SVG 無 / 弱 | Godot 強 |
|---|---|---|
| **2D 物理**（剛體、碰撞、關節） | ❌ | ✅ Jolt Physics |
| **3D / Viewport** | ❌ | ✅ World3D、Camera3D |
| **動畫系統**（Tween、AnimationPlayer、AnimationTree） | ❌ | ✅ 內建 |
| **多執行緒** | ❌ | ✅ Thread、WorkerThreadPool |
| **遊戲手把 / 觸控 / 多點觸控** | 弱 | ✅ 原生 |
| **場景組合與繼承** | 弱 | ✅ `.tscn` 機制 |
| **Shader / 視覺特效** | 弱 (CSS filter) | ✅ CanvasItemMaterial、ShaderMaterial |
| **音效同步** | ❌ | ✅ AudioStreamPlayer |
| **匯出桌面/行動/網頁** | 僅網頁 | ✅ 全平台 |

---

## 12. 實作優先順序建議

| 階段 | 交付物 | 驗收 |
|---|---|---|
| **P0: 核心骨架** | `DragElement`、`DragElementProtocol`、`layer_elements()`、`interpolate_layered()`、`sync_layer`、物件池 | 兩個 `DragElement` 樹可按 ID 插值、同步到 SceneTree |
| **P1: Built-in 元素** | `RectElement`、`CircleElement`、`LineElement`、`PolygonElement`、`PathElement`、`TextElement`、`GroupElement`、`ImageElement` | 各元素 `get_local_bounds()`、`get_interpolatable_props()` 正確 |
| **P2: Transform & 插值** | `parse_transform()`、`serialize_transform()`、`lerp_transforms()`、`lerp_props()`（含色彩、路徑簡化版） | `d.between` toggle switch 動畫正確 |
| **P3: Specs & Ops** | `DragSpec` AST、`DragSpecBuilder (d.*)`、`DragSpecToBehavior`、6 個 primitive、combinators、modifiers | 6 個驗收範例全部跑通 |
| **P4: 效能與工具** | 物件池優化、Beckett 視覺化（spec tree、drop zones）、fuzz/bench 基礎 | 100-state init <500ms、無視覺回歸 |
| **P5: 擴展** | COBYLA 完整移植、Path 完整插值、自訂元件範例、3D/物理整合 Demo | 論文 Figure 2 級範例可跑 |

---

## 13. 結論

**Godot Node2D/Control + 自建 `DragElement` 模型 完全能支撐 ADR-0001 的三大需求**：

1. ✅ **推測性渲染** → 脫離 SceneTree 的 `DragElement` 樹 + 物件池
2. ✅ **抽取視覺屬性** → 協定 `_dragology_get_bounds()` / `_dragology_get_interpolatable_props()` + built-in 幾何計算
3. ✅ **屬性插值** → 移植上游 `lerpValue`/`lerpTransforms` 邏輯 + `Color.linear_interpolate()` + 簡化 Path 插值

**主要工程投入**：
- Transform 解析/插值/序列化（~200 行 GDScript）
- 層疊化 `layer_elements()` + 插值 `interpolate_layered()`（~150 行）
- 同步層 `sync_layer`（~100 行）
- 8 個 built-in 元素類別（各 ~50 行）
- COBYLA 移植（~300 行）
- 22 個 operator 類別（各 ~50-150 行）

**無阻礙**，可著手建骨架。
