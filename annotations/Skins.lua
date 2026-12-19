---@meta
-- Editor-only types: the parts of ElvUI, Eltruism, WindTools and EllesmereUI the styles use
-- (UI\Style.lua), as their own code defines them. Not in the .toc, not in releases.

---A frame with the methods ElvUI's Toolkit gives every frame.
---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: string?)
---@field CreateShadow fun(self: ElvUIFrame, size: number?) a shadow frame in .shadow
---@field shadow Frame

---@class ElvUISkins
---@field HandleNextPrevButton fun(self: ElvUISkins, button: Button, direction: string, color: table?, noBackdrop: boolean?)
---@field HandleCloseButton fun(self: ElvUISkins, button: Button)
---@field HandleIcon fun(self: ElvUISkins, icon: Texture, backdrop: boolean?)

---The profile as far as Eltruism's shadows go.
---@class ElvUIProfile
---@field ElvUI_EltreumUI {skins: {shadow: {enable: boolean, length: number}}}

---The private settings as far as WindTools' shadows go.
---@class ElvUIPrivate
---@field WT {skins: {enable: boolean, shadow: boolean}}

---@class ElvUIEngine
---@field db ElvUIProfile
---@field public private ElvUIPrivate
---@field Media {Textures: table<string, string>}
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type ElvUIEngine[]?
ElvUI = nil

---@class EltruismAddon
---@field ShadowColor fun(self: EltruismAddon, shadow: Frame) colours a shadow as Eltruism's own

---@type EltruismAddon?
ElvUI_EltreumUI = nil

---@class WindToolsSkins
---@field CreateShadow fun(self: WindToolsSkins, frame: Frame)

---@type {Modules: {Skins: WindToolsSkins}}[]?
WindTools = nil

---What EllesmereUI hands a skin callback (SKINNING_API.md in its repository).
---@class EllesmereUISkin
---@field Shell fun(frame: Frame, opts: {noTopBar: boolean?}?)
---@field Panel fun(frame: Frame)
---@field Button fun(button: Button)
---@field CloseButton fun(button: Button)
---@field PageButton fun(button: Button, arrow: string)
---@field SquareIcon fun(icon: Texture, parent: Frame?)
---@field Font fun(text: FontString)

---@class EllesmereUIApi
---@field RegisterSkin? fun(name: string, apply: fun(S: EllesmereUISkin))

---@type EllesmereUIApi?
EllesmereUI = nil
