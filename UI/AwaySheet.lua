local _, ns = ...

ns.AwaySheet = {
  harbour = { x = 0, y = 0, w = 240, h = 82, frames = 4, actor = { x = 155, y = 66, size = 3, pose = "stand" } },
  quiet = { x = 0, y = 84, w = 240, h = 82, frames = 4, actor = { x = 140, y = 69, size = 3, pose = "seated" } },
  winter = { x = 0, y = 168, w = 240, h = 82, frames = 4, actor = { x = 140, y = 69, size = 3, pose = "seated" } },
  rain = { x = 0, y = 252, w = 240, h = 82, frames = 4 },
  meadow = { x = 0, y = 336, w = 240, h = 82, frames = 1, actor = { x = 161, y = 69, size = 4, pose = "stand", pet = true } },
  dungeon = { x = 240, y = 336, w = 240, h = 82, frames = 1, actor = { x = 155, y = 67, size = 3, pose = "stand" } },
  summit = { x = 480, y = 336, w = 240, h = 82, frames = 2, actor = { x = 163, y = 61, size = 4, pose = "stand", pet = true } },
  forest = { x = 0, y = 420, w = 120, h = 56, frames = 2, actor = { x = 61, y = 48, size = 3, pose = "stand", pet = true } },
  lake = { x = 240, y = 420, w = 120, h = 56, frames = 2, actor = { x = 41, y = 43, size = 3, pose = "seated" } },
  forge = { x = 480, y = 420, w = 120, h = 56, frames = 2, actor = { x = 59, y = 49, size = 3, pose = "raise" }, sequence = { 0, 0, 0, 0, 0, 1, 0 }, secondPose = "strike" },
  mail = { x = 720, y = 420, w = 120, h = 56, frames = 2 },
}
