---@meta
-- Editor-only types: the parts of ElvUI and EllesmereUI the styles use (UI\Styles), as their own
-- code defines them. Not in the .toc, not in releases.

---A frame with the methods ElvUI's Toolkit gives every frame.
---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: string?)

---@class ElvUISkins
---@field HandleNextPrevButton fun(self: ElvUISkins, button: Button, direction: string, color: table?, noBackdrop: boolean?)
---@field HandleCloseButton fun(self: ElvUISkins, button: Button)
---@field HandleIcon fun(self: ElvUISkins, icon: Texture, backdrop: boolean?)

---@class ElvUIEngine
---@field Media {Textures: table<string, string>}
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type ElvUIEngine[]?
ElvUI = nil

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
