local _, ns = ...

ns.AwaySheet = {
  harbour = { file = "AwayScenes", height = 512, x = 0, y = 0, w = 240, h = 82, frames = 4, actor = { x = 155, y = 66, size = 3, pose = "stand" } },
  quiet = { file = "AwayScenes", height = 512, x = 0, y = 84, w = 240, h = 82, frames = 4, actor = { x = 140, y = 69, size = 3, pose = "seated" } },
  winter = { file = "AwayScenes", height = 512, x = 0, y = 168, w = 240, h = 82, frames = 4, actor = { x = 140, y = 69, size = 3, pose = "seated" } },
  rain = { file = "AwayScenes", height = 512, x = 0, y = 252, w = 240, h = 82, frames = 4 },
  meadow = { file = "AwayScenes", height = 512, x = 0, y = 336, w = 240, h = 82, frames = 1, actor = { x = 161, y = 69, size = 4, pose = "stand", pet = true } },
  dungeon = { file = "AwayScenes", height = 512, x = 240, y = 336, w = 240, h = 82, frames = 1, actor = { x = 155, y = 67, size = 3, pose = "stand" } },
  summit = { file = "AwayScenes", height = 512, x = 480, y = 336, w = 240, h = 82, frames = 2, actor = { x = 163, y = 61, size = 4, pose = "stand", pet = true } },
  forest = { file = "AwayScenes", height = 512, x = 0, y = 420, w = 120, h = 56, frames = 2, actor = { x = 61, y = 48, size = 3, pose = "stand", pet = true } },
  lake = { file = "AwayScenes", height = 512, x = 240, y = 420, w = 120, h = 56, frames = 2, actor = { x = 41, y = 43, size = 3, pose = "seated" } },
  forge = { file = "AwayScenes", height = 512, x = 480, y = 420, w = 120, h = 56, frames = 2, actor = { x = 59, y = 49, size = 3, pose = "raise" }, sequence = { 0, 0, 0, 0, 0, 1, 0 }, secondPose = "strike" },
  mail = { file = "AwayScenes", height = 512, x = 720, y = 420, w = 120, h = 56, frames = 2 },
  trail = { file = "AwayTrail", height = 128, x = 0, y = 0, w = 240, h = 82, frames = 4, actor = { x = 162, y = 67, size = 4, pose = "stand", pet = true } },
}
