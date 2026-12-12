local addonName, SlerneNotesViewer = ...

SlerneNotesViewer.Flipbooks = {
    {
        season = "Midnight S2",
        clips = {
            { label = "Nek'zali Downstairs",    file = "midnight_s2\\NekzaliDownstairs.png",
              rows = 10, cols = 12, frames = 111, fps = 7.5, w = 448, h = 413 },
            { label = "Sentinels Intermission", file = "midnight_s2\\SentinelsIntermission.png",
              rows = 7, cols = 7,  frames = 47, fps = 7.5, w = 448, h = 390 },
            { label = "Sentinels Debuffs",      file = "midnight_s2\\SentinelsDebuffs.png",
              rows = 6, cols = 8,  frames = 48, fps = 7.5, w = 448, h = 400 },
            { label = "Sentinels Group Soak",   file = "midnight_s2\\SentinelsGroupSoak.png",
              rows = 8, cols = 12, frames = 93, fps = 7.5, w = 448, h = 283 },
            { label = "Vashnik Froth",          file = "midnight_s2\\VashnikFroth.png",
              rows = 7, cols = 11, frames = 76, fps = 7.5, w = 448, h = 374 },
            { label = "Vashnik Totems",         file = "midnight_s2\\VashnikTotems.png",
              rows = 4, cols = 8,  frames = 31, fps = 7.5, w = 448, h = 288 },
            { label = "Twin Fangs Soak",        file = "midnight_s2\\FangsSoak.png",
              rows = 6, cols = 12, frames = 72, fps = 7.5, w = 448, h = 370 },
            { label = "Coiled Altar P1",        file = "midnight_s2\\CoiledAltarP1.png",
              rows = 6, cols = 10, frames = 58, fps = 7.5, w = 448, h = 400 },
            { label = "Coiled Altar P2",        file = "midnight_s2\\CoiledAltarP2.png",
              rows = 7, cols = 7,  frames = 49, fps = 7.5, w = 448, h = 397 },
            { label = "Coiled Altar P3",        file = "midnight_s2\\CoiledAltarP3.png",
              rows = 8, cols = 10, frames = 80, fps = 7.5, w = 448, h = 384 },
            { label = "Coiled Altar Ghosts",    file = "midnight_s2\\CoiledAltarGhosts.png",
              rows = 7, cols = 9,  frames = 62, fps = 7.5, w = 448, h = 342 },
            { label = "Ula'tek P1",             file = "midnight_s2\\UlatekP1.png",
              rows = 9, cols = 10, frames = 89, fps = 7.5, w = 448, h = 352 },
            { label = "Ula'tek Tethers",        file = "midnight_s2\\UlatekTethers.png",
              rows = 6, cols = 8,  frames = 47, fps = 7.5, w = 448, h = 416 },
            { label = "Ula'tek Soaks",          file = "midnight_s2\\UlatekSoaks.png",
              rows = 8, cols = 11, frames = 87, fps = 7.5, w = 448, h = 411 },
        },
    },
}

function SlerneNotesViewer.GetFlipbook(file)
    if not file or file == "" then return nil end
    for _, season in ipairs(SlerneNotesViewer.Flipbooks) do
        for _, clip in ipairs(season.clips or {}) do
            if clip.file == file then return clip end
        end
    end
    return nil
end
