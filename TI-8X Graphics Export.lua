local sprite = app.activeSprite
-- Globals to be considered as constants
local TILE = 1
local MAP = 0
local spriteFullPath
local spriteFileName

--Grab the title of our aseprite file
if sprite then
    spriteFullPath = sprite.filename
    spriteFilePath = spriteFullPath:match("(.+)%..+$")
    spriteFileName = spriteFullPath:match("([^/\\]+)$"):match("(.+)%..+$")
end

-- Get a copy of the current sprite as a single layer
local frame = app.activeFrame
local img = Image(sprite.width, sprite.height, sprite.colorMode)
img:drawSprite(sprite, frame)


-- Function for getting our tile data etc
local function recordBitmap(bitmapTable, img, sprite)
    -- Set up variables
    local currentX = 0
    local currentY = 0
    local currentByte = 1
    local pixelOff = 0
    local pixelOn = 1
    local pixelsWritten = 0
    local palette = sprite.palettes[1]
    -- A byte for writing the tile pattern one bit at a time
    local pixelOnBit = 0x80
    local tilePatternByte = 0x00

    -- Go across 8 pixels in a single tile
    for pixel = 0, sprite.width*sprite.height - 1, 1 do
        -- Grab the pixel color
        pixelStatus = img:getPixel(currentX, currentY)
        
        -- Write either a ZERO or a ONE to the current TilePatternByte
        if pixelStatus == palette:getColor(1).index then
            tilePatternByte = tilePatternByte | pixelOnBit
        end
        -- Right shift, since we are working through our tile LEFT to RIGHT
        pixelOnBit = pixelOnBit >> 1

        -- Update our Coordinates
        if currentX >= sprite.width - 1 then
            -- Save bitmap
            currentX = 0
            currentY = currentY + 1
            -- Save our Tile Pattern Byte to the buffer
            bitmapTable[currentByte] = tilePatternByte
            -- Reset pattern savers
            pixelOnBit = 0x80
            tilePatternByte = 0x00
            currentByte = currentByte + 1
        elseif pixelOnBit == 0 then
            -- Save our Tile Pattern Byte to the buffer
            bitmapTable[currentByte] = tilePatternByte
            -- Reset pattern savers
            pixelOnBit = 0x80
            tilePatternByte = 0x00
            currentByte = currentByte + 1
            currentX = currentX + 1
        else
            currentX = currentX + 1
        end
        
    end
    
end

-- Function to write the Color Map Data to inc files for use in SG-100/MSX projects
local function writeBitmapToIncFile(file, bitmapData, sprite)

    local colorIncFile = io.open(file, "w")
    -- Header comment message
    colorIncFile:write("; Bitmap file for use with TI-8X Z80 Assembly programs\n; By Steelfinger Studios\n \n")
    -- Copy map data to Inc File
    local rowByte = 1
    -- Beginning of the first row of tiles
    colorIncFile:write(".DB ")
    for byte = 1, #bitmapData, 1 do
        colorIncFile:write("$" .. string.format("%02X", bitmapData[byte]))
        rowByte = rowByte + 1
        -- The screen is 12 bytes wide
        if rowByte > sprite.width / 8 and byte ~= #bitmapData then
            colorIncFile:write(" \n")
            colorIncFile:write(".DB ")
            rowByte = 1
        elseif byte ~= #bitmapData then
            colorIncFile:write(", ")
        end
    end
    colorIncFile:close();

end


-- Export drawing as a background
local function exportBitmap(img, sprite)
    --Menu that pops up in Aseprite
    local dlg = Dialog()
    dlg:file{ id="bitmapFile",
            label="Bitmap-File",
            title="TI-8X Export File",
            open=false,
            save=true,
            filename= spriteFilePath .. "Bitmap",
            filetypes={ "inc" }}
    dlg:button{ id="ok", text="OK", focus = true}
    dlg:button{ id="cancel", text="Cancel" }
    dlg:show()
    local data = dlg.data

    if data.ok then
        -- Tile patterns for each 1/3 of the screen
        local bitmapTable = {}
        -- First 256 tiles
        recordBitmap(bitmapTable, img, sprite)
        -- Write to file
        writeBitmapToIncFile(data.bitmapFile, bitmapTable, sprite)
    end

end


-- Start user interaction

-- Check constrains
if sprite == nil then
  app.alert("No Sprite...")
  return
end
if sprite.colorMode ~= ColorMode.INDEXED then
  app.alert("Sprite needs to be indexed")
  return
end

exportBitmap(img, sprite)